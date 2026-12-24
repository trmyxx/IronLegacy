--!strict
local players=game:GetService("Players")
local run=game:GetService("RunService")
local rs=game:GetService("ReplicatedStorage")
local config=require(rs.Shared.BenchConfig)
local athletes=require(script.Parent.AthleteService)
local physics=require(script.Parent.Squat)
local pose=require(script.Parent.SquatPose)
local rack=require(script.Parent.SquatRack)
local station=rack.build()
local bar=station:WaitForChild("Bar") :: Model
local use=station:WaitForChild("Use") :: BasePart
local prompt=use:WaitForChild("Train") :: ProximityPrompt
local hooks=station:GetPivot()*CFrame.new(0,4.28,-1.3)
local safety=station:GetPivot()*CFrame.new(0,2.45,-.4)
local input=rs.Remotes:WaitForChild("SquatAction") :: RemoteEvent
local state=rs.Remotes:WaitForChild("SquatState") :: RemoteEvent
local current:any=nil
local last:{[Player]:number}={}
local function report(s:any)
    local m=s.sim
    state:FireClient(s.owner,{mode=s.mode,weight=m.weight,reps=m.reps,depth=m.depth,
        tilt=m.tilt,fatigue=m.fatigue,phase=m.phase,hint=m.hint,failure=m.failure,
        qualified=m.deepest>=physics.minDepth and m.phase~="Top"})
end
local function record(s:any)
    if s.recorded or not s.rig then return end
    s.recorded=true
    if athletes.finish(s.owner,s.sim,"Squat") then last[s.owner]=s.sim.weight end
end
local function clear(s:any)
    if s~=current then return end
    record(s)
    if s.rig then s.rig.clear() end
    bar:PivotTo(hooks)
    if s.root.Parent then
        s.root.CFrame=s.exit
        s.root.AssemblyLinearVelocity=Vector3.zero
        s.root.AssemblyAngularVelocity=Vector3.zero
        s.root.Anchored=false
    end
    current=nil
    prompt.Enabled=true
    if s.owner.Parent==players then state:FireClient(s.owner,{mode="Exit"}) end
    athletes.release(s.owner)
end
local function returnBar(s:any)
    if s.mode=="Rack" then return end
    record(s)
    s.mode="Rack"
    s.start=time()
    s.from=bar:GetPivot()
    s.depth=s.sim.depth
    table.clear(s.keys)
end
athletes.start(function(p)
    if current and current.owner==p then clear(current) end
    last[p]=nil
end)
bar:PivotTo(hooks)
prompt.Triggered:Connect(function(p)
    if current or not prompt.Enabled then return end
    local char=p.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not char or not hum or not root or not root:IsA("BasePart") or root.Anchored then return end
    if hum.Health<=0 or hum.Sit or hum.RigType~=Enum.HumanoidRigType.R15 then return end
    if (use.Position-root.Position).Magnitude>7 or not athletes.reserve(p) then return end
    local weight=last[p] or config.defaultWeight
    local s={owner=p,root=root,hum=hum,exit=root.CFrame,mode="Setup",sim=physics.new(weight),
        keys={},stamp=time(),start=time(),budget=12,acc=0,network=0}
    current=s
    prompt.Enabled=false
    root.Anchored=true
    rack.load(weight)
    report(s)
end)
local allowed={S=true,W=true,A=true,D=true}
input.OnServerEvent:Connect(function(p,key,value)
    local s=current
    if not s or s.owner~=p or type(key)~="string" or #key>8 then return end
    if key=="R" then
        if s.mode=="Setup" then clear(s) elseif s.mode=="Lift" then returnBar(s) end
        return
    end
    if s.budget<1 and not (value==false and s.keys[key]) then return end
    s.budget=math.max(0,s.budget-1)
    if s.mode=="Setup" then
        if key=="Weight" and type(value)=="number" and value>=20 and value<=160 and value%5==0 then
            if s.sim.weight~=value then
                s.sim=physics.new(value)
                rack.load(value)
            end
        elseif key=="F" and p.Character and p.Character==s.root.Parent then
            s.sim=physics.new(s.sim.weight,athletes.begin(p,"Squat"))
            s.rig=pose.bind(station,p.Character)
            s.mode="Lift"
            s.start=time()
            s.sim.hint="Unracking"
        else return end
    elseif s.mode=="Lift" and allowed[key] and type(value)=="boolean" then
        s.keys[key]=value
    else return end
    s.stamp=time()
end)
run.Heartbeat:Connect(function(dt)
    local s=current
    if not s then return end
    if not s.root.Parent or s.root.Parent~=s.owner.Character or s.hum.Health<=0
        or (s.root.Position-use.Position).Magnitude>10 or time()-s.stamp>config.timeout then
        clear(s)
        return
    end
    s.budget=math.min(12,s.budget+dt*14)
    local t=time()-s.start
    local m=s.sim
    if s.mode=="Lift" then
        if t>=.55 then
            s.acc+=math.min(dt,.1)
            while s.acc>=1/60 do
                physics.step(m,s.keys,1/60)
                s.acc-=1/60
            end
        end
        local u=math.min(1,t/.55)
        s.rig.move(m.depth,m.tilt,u*u*(3-2*u))
        if m.phase=="Failed" then
            s.mode="Fail"
            s.start=time()
            s.from=bar:GetPivot()
        end
    elseif s.mode=="Fail" then
        local u=math.min(1,t/.42)
        s.rig.move(m.depth+(1-m.depth)*u,m.tilt*(1-u),1)
        bar:PivotTo(s.from:Lerp(safety,u*u))
        if t>1.5 then
            returnBar(s)
            s.depth=1
        end
    elseif s.mode=="Rack" then
        local u=math.min(1,t/1.1)
        local v=u*u*(3-2*u)
        s.rig.move(s.depth*(1-v),m.tilt*(1-v),1-v)
        if m.phase=="Failed" then bar:PivotTo(s.from:Lerp(hooks,v))
        elseif v>.75 then bar:PivotTo(bar:GetPivot():Lerp(hooks,(v-.75)*4)) end
        if u>=1 then clear(s) return end
    end
    s.network+=dt
    if s.network>=1/15 then
        s.network=0
        report(s)
    end
end)
