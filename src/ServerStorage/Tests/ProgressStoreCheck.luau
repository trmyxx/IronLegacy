--!strict
-- Run on the Studio server with require(ProgressStoreCheck)(ProgressStore).
-- Never contacts Roblox services. The fake copies records as a network boundary.
local function copy(value: any): any
    if type(value) ~= "table" then return value end
    local result: {[any]: any} = {}
    for key, child in value do result[key] = copy(child) end
    return result
end

local function fresh()
    return {stats={reps=0}}
end

local function valid(data: any): boolean
    return type(data) == "table" and type(data.stats) == "table"
        and type(data.stats.reps) == "number" and data.stats.reps >= 0
end

local function fake()
    local db: any = {writes=0, calls=0}
    function db:UpdateAsync(key: string, transform: any)
        self.calls += 1
        self.key = key
        if self.reject then error("request rejected") end
        local info = {GetMetadata=function() return {tag="retained"} end}
        local value, ids, metadata = transform(copy(self.value), info)
        if self.race then
            self.value = self.race
            self.race = nil
            value, ids, metadata = transform(copy(self.value), info)
        end
        if not value then return nil end
        self.writes += 1
        self.value, self.ids, self.metadata = copy(value), ids, metadata
        if self.timeout then
            self.timeout = false
            error("acknowledgement lost")
        end
        return copy(value)
    end
    return db
end

return function(Store: any)
    local result = {passed=0, failed=0, errors={} :: {string}}
    local function run(name: string, test: (any, any, any) -> ())
        local db = fake()
        local a = Store.new(db, 123, "A", valid)
        local b = Store.new(db, 123, "B", valid)
        local ok, msg = pcall(test, db, a, b)
        if ok then
            result.passed += 1
        else
            result.failed += 1
            table.insert(result.errors, name .. " " .. tostring(msg))
        end
    end

    run("first load and isolation", function(db, a)
        local data, status = a:load(10, fresh)
        assert(status == "new" and data.stats.reps == 0)
        data.stats.reps = 12
        assert(db.key == "User_123" and db.ids[1] == 123 and #db.ids == 1)
        assert(db.metadata.tag == "retained" and db.value.payload.stats.reps == 0)
        assert(db.value.expires == 160 and db.value.version == 1)
    end)
    run("renewal and lock boundary", function(db, a, b)
        local data = a:load(10, fresh)
        data.stats.reps = 5
        assert(a:save(55, data, false))
        local blocked, status = b:load(204, fresh)
        assert(blocked == nil and status == "locked" and db.writes == 2)
        assert(b:load(205, fresh).stats.reps == 5)
        assert(not a:save(206, data, false))
    end)
    run("release and rejoin", function(db, a, b)
        local data = a:load(1, fresh)
        data.stats.reps = 42
        assert(a:save(2, data, true))
        assert(db.value.expires == 0 and db.ids[1] == 123)
        assert(not a:save(3, fresh(), false))
        assert(b:load(3, fresh).stats.reps == 42)
        assert(db.writes == 3)
    end)
    run("failed load never writes defaults", function(db, a)
        db.reject = true
        local data, status = a:load(4, fresh)
        assert(data == nil and status == "error")
        db.reject = false
        assert(not a:save(5, fresh(), true) and db.writes == 0)
        assert(a:load(6, fresh) and db.writes == 1)
    end)
    run("unknown version", function(db, a)
        db.value = {version=99, payload=fresh()}
        local data, status = a:load(7, fresh)
        assert(not data and status == "version")
        assert(not a:save(8, fresh(), true) and db.writes == 0)
    end)
    run("invalid stored payload", function(db, a, b)
        a:load(7, fresh)
        db.value.payload.stats.reps = -1
        local data, status = b:load(500, fresh)
        assert(not data and status == "corrupt")
        assert(not a:save(8, fresh(), false) and db.writes == 1)
    end)
    run("invalid envelope", function(db, a, b)
        a:load(1, fresh)
        db.value.expires = "broken"
        assert(not b:load(200, fresh) and db.writes == 1)
    end)
    run("invalid local payload", function(db, a)
        a:load(1, fresh)
        assert(not a:save(2, {stats={}}, false))
        assert(db.calls == 1 and db.writes == 1)
    end)
    run("lost load acknowledgement", function(db, a, b)
        db.timeout = true
        assert(not a:load(1, fresh))
        assert(not a:save(2, fresh(), false))
        assert(not b:load(2, fresh))
        assert(a:load(3, fresh) and db.writes == 1)
        assert(a:save(4, fresh(), true))
    end)
    run("lost save acknowledgement", function(db, a)
        local data = a:load(1, fresh)
        db.timeout = true
        data.stats.reps = 7
        assert(not a:save(10, data, false))
        assert(a:save(12, copy(data), false))
        assert(db.writes == 2 and db.value.revision == 2)
        assert(a:save(20, data, true) and db.writes == 3)
    end)
    run("new snapshot after timeout", function(db, a)
        local data = a:load(1, fresh)
        db.timeout = true
        assert(not a:save(10, data, false))
        data.stats.reps = 8
        assert(a:save(11, data, true))
        assert(db.writes == 3 and db.value.payload.stats.reps == 8)
    end)
    run("lost release acknowledgement", function(db, a)
        local data = a:load(1, fresh)
        db.timeout = true
        assert(not a:save(2, data, true))
        assert(a:save(3, data, true) and db.writes == 2)
        assert(not a:save(4, data, false))
    end)
    run("stale writer after another release", function(db, a, b)
        a:load(1, fresh)
        local data = b:load(151, fresh)
        data.stats.reps = 51
        assert(b:save(152, data, true))
        assert(not a:save(153, fresh(), true))
        assert(db.writes == 3 and db.value.payload.stats.reps == 51)
    end)
    run("CAS replay rejects moved fence", function(db, a)
        local data = a:load(1, fresh)
        db.race = copy(db.value)
        db.race.revision += 1
        db.race.payload.stats.reps = 33
        local ok, status = a:save(2, data, false)
        assert(not ok and status == "conflict")
        assert(db.writes == 1 and db.value.payload.stats.reps == 33)
    end)
    run("missing key never resurrected", function(db, a)
        a:load(1, fresh)
        db.value = nil
        assert(not a:save(5, fresh(), true) and db.writes == 1)
    end)
    return result
end
