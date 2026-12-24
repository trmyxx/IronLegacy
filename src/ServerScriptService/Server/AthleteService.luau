--!strict
-- The bench owns the attempt. Only this module owns the permanent athlete.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local Data=game:GetService("DataStoreService")
local A=require(script.Parent.Athlete)
local Store=require(script.Parent.ProgressStore)
local Appearance=require(script.Parent.AthleteAppearance)
local event=game:GetService("ReplicatedStorage").Remotes.AthleteState :: RemoteEvent
local Service={}
local studio=Run:IsStudio()
local sandbox=studio and script:GetAttribute("StudioDataStore")~=true
local records:{[Player]:any}={}
local memory:{[string]:any}={}
local function clone(t:any):any
    if type(t)~="table" then return t end
    local out:any={}
    for k,v in t do out[k]=clone(v) end
    return out
end
local function backend():any
    if sandbox then
        return {UpdateAsync=function(_:any,key:string,fn:any)
            local nextValue=fn(clone(memory[key]),nil)
            if nextValue then memory[key]=clone(nextValue) end
            return nextValue
        end}
    end
    return Data:GetDataStore(if studio then "IronLegacy_Studio" else "IronLegacy_Athletes")
end
local function status(r:any,value:string)
    r.state=value
    if r.player.Parent==Players then r.player:SetAttribute("AthleteStatus",value) end
end
local function sync(r:any,details:boolean?)
    if not r.data or r.closing or r.player.Parent~=Players then return end
    local now=os.time()
    A.recover(r.data,now)
    local s=A.summary(r.data)
    local p=r.player
    p:SetAttribute("Readiness",math.round(s.readiness))
    if not r.busy and p.Character and p:HasAppearanceLoaded() then Appearance.apply(p.Character,s) end
    if details then
        s.nextRest=math.max(0,r.nextRest-now)
        s.status=r.state
        s.last=r.result
        s.levers=A.modifiers(r.data)
        event:FireClient(p,"Profile",s)
    end
end
local function save(r:any,release:boolean)
    if not r.writable or not r.data or r.saving then return end
    r.saving=true
    local function commit(payload:any,final:boolean):boolean
        for attempt=1,3 do
            local ok,why=r.handle:save(os.time(),payload,final)
            if ok then
                r.pending=nil
                status(r,if sandbox then "Studio session" elseif studio then "Studio saved" else "Saved")
                return true
            end
            if why~="error" and why~="busy" then
                r.writable=false
                status(r,"Session only")
                warn("[Athlete] Save blocked",why)
                return false
            end
            if attempt<3 then task.wait(attempt) end
        end
        status(r,"Retrying save")
        return false
    end
    -- Retry unknown commits with the same payload before sending a newer revision.
    if not r.pending or commit(r.pending,false) then
        r.pending=clone(r.data)
        commit(r.pending,release)
    end
    r.saving=false
end
local function join(p:Player)
    if records[p] or p.Parent~=Players then return end
    local r:any={player=p,busy=false,loading=true,closing=false,nextRest=0,limit=0,refresh=0}
    records[p]=r
    status(r,"Loading")
    r.spawn=p.CharacterAppearanceLoaded:Connect(function()
        task.defer(sync,r,false)
    end)
    local ok,db=pcall(backend)
    local why="unavailable"
    if ok then
        r.handle=Store.new(db,p.UserId,Http:GenerateGUID(false),A.valid)
        for i=1,4 do
            r.data,why=r.handle:load(os.time(),function() return A.new(os.time()) end)
            if r.data or r.closing or (why~="error" and why~="locked") then break end
            if i<4 then task.wait(i) end
        end
    end
    r.writable=r.data~=nil
    if not r.data then
        -- Never overwrite an inaccessible or newer profile with the fallback.
        r.data=A.new(os.time())
        status(r,"Session only")
        warn("[Athlete] Profile unavailable, saving disabled",why)
    else
        status(r,if sandbox then "Studio session" elseif studio then "Studio saved" else "Saved")
    end
    r.loading=false
    sync(r,true)
    r.due=time()+45
end
local function leave(p:Player)
    local r=records[p]
    if not r or r.closing then return end
    r.closing=true
    if r.spawn then r.spawn:Disconnect() end
    while r.loading or r.saving do task.wait(.1) end
    save(r,true)
    records[p]=nil
end
function Service.reserve(p:Player):boolean
    local r=records[p]
    if not r or not r.data or r.closing or r.busy then return false end
    r.busy=true
    p:SetAttribute("AtBench",true)
    return true
end
function Service.begin(p:Player,exercise:string?)
    local r=records[p]
    A.recover(r.data,os.time())
    r.started=time()
    if exercise=="Squat" then return A.squatModifiers(r.data) end
    return A.modifiers(r.data)
end
function Service.finish(p:Player,sim:any,exercise:string?):boolean
    local r=records[p]
    if not r or not r.started then return false end
    local duration=time()-r.started
    r.started=nil
    if not sim.begun and sim.phase~="Failed" then return false end
    local accuracy=math.clamp(1-.85*sim.peakTilt-.65*(sim.peakDrift or 0),0,1)
    local result:any=A.finish(r.data,{exercise=exercise,weight=sim.weight,grip=sim.grip or 0,reps=sim.reps,form=sim.form,
        fatigue=sim.fatigue,failed=sim.phase=="Failed",reason=sim.failure,accuracy=accuracy,seconds=duration},os.time())
    result.exercise=exercise or "Bench"
    result.reps=sim.reps
    result.weight=sim.weight
    result.id=Http:GenerateGUID(false)
    r.estimate=result.rir
    result.rir=nil
    result.rpe=nil
    result.pending=sim.reps>0 and sim.phase~="Failed"
    if not result.pending and sim.phase=="Failed" then result.rir=0 result.rpe=10 end
    r.result=result
    r.notify=true
    return true
end
function Service.release(p:Player)
    local r=records[p]
    if not r then return end
    r.busy=false
    r.started=nil
    p:SetAttribute("AtBench",false)
    sync(r,true)
    if r.notify and p.Parent==Players then
        r.notify=nil
        event:FireClient(p,"Set",r.result)
    end
end
local function integer(v:any,low:number,high:number):boolean
    return type(v)=="number" and v>=low and v<=high and v%1==0
end
event.OnServerEvent:Connect(function(p:Player,key:any,x:any,y:any)
    local r=records[p]
    if not r or r.busy or r.closing or not r.data then return end
    if time()<r.limit and key~="Read" then return end
    if key~="Read" then r.limit=time()+.1 end
    if key=="Read" then
        if time()<r.refresh then return end
        r.refresh=time()+.65
    elseif key=="Build" and type(x)=="table" then
        local nextBody=table.clone(r.data.body)
        for k in nextBody do
            if k=="hair" or k=="face" then
                if not integer(x[k],0,1) then return end
            elseif not integer(x[k],if k=="look" then 0 else -2,2) then return end
            nextBody[k]=x[k]
        end
        r.data.body=nextBody
        r.limit=time()+.35
    elseif key=="Rest" and os.time()>=r.nextRest then
        r.nextRest=os.time()+30
        A.rest(r.data,os.time())
    elseif key=="Guess" and r.result and r.result.pending and x==r.result.id and integer(y,0,5) then
        local result=r.result
        result.pending=false
        result.rir=r.estimate
        result.rpe=10-result.rir
        result.guessed=y
        result.award=A.guess(r.data,result.rir,y)
        event:FireClient(p,"Set",result)
    else return end
    sync(r,true)
end)
-- All stations share one profile lifecycle, regardless of script start order.
local stations:{(Player)->()}={}
local function cancel(p:Player)
    for _,release in stations do release(p) end
end
function Service.start(release:(Player)->())
    table.insert(stations,release)
    if #stations>1 then return end
    Players.PlayerAdded:Connect(join)
    Players.PlayerRemoving:Connect(function(p)
        cancel(p)
        leave(p)
    end)
    for _,p in Players:GetPlayers() do task.spawn(join,p) end
    game:BindToClose(function()
        for p in records do
            cancel(p)
            task.spawn(leave,p)
        end
        local limit=time()+25
        while next(records) and time()<limit do task.wait(.1) end
    end)
    task.spawn(function()
        while task.wait(5) do
            for _,r in records do
                if not r.loading and not r.closing then
                    if not r.busy then sync(r,false) end
                    if r.writable and time()>=r.due and not r.saving then
                        r.due=time()+45
                        task.spawn(save,r,false)
                    end
                end
            end
        end
    end)
end
return Service