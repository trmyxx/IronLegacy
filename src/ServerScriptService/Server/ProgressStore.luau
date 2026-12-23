--!strict
-- One handle and a unique session ID per join. now is Unix time in seconds.
-- The caller schedules retries and renewals. Callbacks must never yield.
local Store = {}
local VERSION = 1
local LEASE = 150
local MAX_REV = 9007199254740991

type Validate = (any) -> boolean
type Action = (any) -> (any, string)
export type Handle = {
    load: (Handle, number, () -> any) -> (any, string),
    save: (Handle, number, any, boolean) -> (boolean, string),
}

local function integer(n: any): boolean
    return type(n) == "number" and n >= 0 and n <= MAX_REV and n % 1 == 0
end

local function same(a: any, b: any): boolean
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in a do
        if not same(v, b[k]) then return false end
    end
    for k in b do
        if a[k] == nil then return false end
    end
    return true
end

function Store.new(backend: any, id: number, session: string, valid: Validate): Handle
    assert(session ~= "" and id % 1 == 0, "A user ID and unique session are required")
    local key = "User_" .. tostring(id)
    local revision = 0
    local pending: number? = nil
    local closed = false
    local busy = false

    local function accepts(data: any): boolean
        if type(data) ~= "table" then return false end
        local ok, result = pcall(valid, data)
        return ok and result == true
    end

    local function check(old: any): string?
        if type(old) ~= "table" then return "corrupt" end
        if old.version ~= VERSION then return "version" end
        if not integer(old.revision) or old.revision < 1 or old.revision >= MAX_REV
            or type(old.session) ~= "string" or old.session == ""
            or not integer(old.expires) or not accepts(old.payload) then
            return "corrupt"
        end
        return nil
    end

    local function envelope(data: any, rev: number, expires: number)
        return {version=VERSION, revision=rev, session=session, expires=expires, payload=data}
    end

    local function update(action: Action): (any, string)
        if busy then return nil, "busy" end
        busy = true
        local status = "error"
        local proposed: number? = nil
        local confirmed: any = nil
        local ok, record = pcall(function()
            return backend:UpdateAsync(key, function(old: any, info: any)
                -- Roblox may invoke this more than once after a competing write.
                local nextValue, result = action(old)
                status = result
                proposed = if nextValue then nextValue.revision else nil
                confirmed = if result == "confirmed" then old else nil
                local metadata = if info then info:GetMetadata() else nil
                return nextValue, {id}, metadata
            end)
        end)
        busy = false
        if not ok then
            -- A timeout can arrive after the write committed. Keep its fence.
            if proposed then pending = proposed end
            return nil, "error"
        end
        if confirmed then
            record = confirmed
        elseif proposed == nil then
            return nil, status
        end
        if type(record) ~= "table" or record.session ~= session
            or record.revision ~= (proposed or pending) then
            if proposed then pending = proposed end
            return nil, "error"
        end
        revision = record.revision
        pending = nil
        closed = record.expires == 0
        return record, status
    end

    local function load(_self: Handle, now: number, fresh: () -> any): (any, string)
        if closed then return nil, "closed" end
        if revision ~= 0 then return nil, "loaded" end
        if not integer(now) then return nil, "invalid" end
        local record, status = update(function(old: any): (any, string)
            if old == nil then
                local data = fresh()
                if not accepts(data) then return nil, "invalid" end
                return envelope(data, 1, now + LEASE), "new"
            end
            local reason = check(old)
            if reason then return nil, reason end
            if old.expires > now then
                if old.session == session and old.revision == pending then
                    return nil, "confirmed"
                end
                return nil, "locked"
            end
            return envelope(old.payload, old.revision + 1, now + LEASE), "loaded"
        end)
        if not record then return nil, status end
        return record.payload, if status == "confirmed" then "loaded" else status
    end

    local function save(_self: Handle, now: number, payload: any, release: boolean): (boolean, string)
        if closed then return false, "closed" end
        if revision == 0 then return false, "not_loaded" end
        if not integer(now) or type(release) ~= "boolean" or not accepts(payload) then
            return false, "invalid"
        end
        local record, status = update(function(old: any): (any, string)
            if old == nil then return nil, "conflict" end
            local reason = check(old)
            if reason then return nil, reason end
            if old.session ~= session then return nil, "conflict" end
            if old.revision == pending then
                -- Acknowledge the exact retry without writing another revision.
                if (old.expires == 0) == release and same(payload, old.payload)
                    and (release or old.expires > now) then
                    return nil, "confirmed"
                end
            elseif old.revision ~= revision then
                return nil, "conflict"
            end
            if old.expires <= now then return nil, "conflict" end
            return envelope(payload, old.revision + 1, if release then 0 else now + LEASE), "saved"
        end)
        if not record then return false, status end
        return true, if release then "released" else "saved"
    end

    return {load=load, save=save}
end

return table.freeze(Store)
