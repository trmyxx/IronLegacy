--!strict
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Config=require(RS.Shared.BenchConfig)
local Physics=require(script.Parent.Exercise)
local Athletes=require(script.Parent.AthleteService)
local Equipment=require(script.Parent.Equipment)
local gym=workspace.Gym
local prompt=gym.Bench.Use.Train
local action=RS.Remotes.BenchAction
local state=RS.Remotes.BenchState
type Session={
    owner:Player,root:BasePart,hum:Humanoid,exit:CFrame,mode:string,pressed:{[string]:boolean},mouse:number,mouseTokens:number,
    weight:number,rack:number,grip:number,feet:number,paused:boolean,
    start:number,stamp:number,from:CFrame,budget:number,cleanup:(()->())?,sim:Physics.State,
}
type Record={sets:number, fatigue:number,rest:number,lastReps:number,lastWeight:number}
local profiles:{[Player]:Record}={}
local current:Session?=nil
local function report(s:Session)
    local sim=s.sim
    local rec=profiles[s.owner]
    state:FireClient(s.owner,s.mode,s.weight,s.rack,s.grip,s.feet,s.paused,sim.back,sim.core,
        sim.phase,sim.reps,sim.height,sim.tilt,sim.drift,sim.effort,sim.fatigue,sim.legs,
        sim.hint,sim.failure,rec.sets+1,if rec.sets>0 then math.floor(time()-rec.rest) else -1,rec.lastReps,rec.lastWeight,sim.unrack,sim.form,sim.released,
        sim.driveWindow>0 and not sim.shiftSpent,sim.shiftSpent and s.pressed.Shift==true)
end
local function restore(s:Session)
    if s.cleanup then s.cleanup() s.cleanup=nil end
    if s.root.Parent then
        s.root.CFrame=s.exit
        s.root.AssemblyLinearVelocity=Vector3.zero
        s.root.AssemblyAngularVelocity=Vector3.zero
        s.root.Anchored=false
    end
    if s.owner.Parent==Players then state:FireClient(s.owner,"Exit") end
    current=nil
    prompt.Enabled=true
    Athletes.release(s.owner)
end
local function enter(s:Session,mode:string)
    s.mode=mode
    s.start=time()
    s.from=gym.Bar:GetPivot()
    table.clear(s.pressed)
end
local function record(s:Session)
    local rec=profiles[s.owner]
    if s.mode=="Lift" or s.mode=="Fail" then
        if not Athletes.finish(s.owner,s.sim) then return end
        rec.sets+=1
        rec.lastReps=s.sim.reps
        rec.lastWeight=s.weight
        rec.fatigue=s.sim.fatigue
        rec.rest=time()
    end
end
local function cancel(s:Session)
    record(s)
    gym.Bar:PivotTo(Config.rack(s.rack))
    restore(s)
end
local tickTime,network=0,0
Equipment.load(Config.defaultWeight,0)
prompt.Triggered:Connect(function(p:Player)
    if current or not prompt.Enabled then return end
    local char=p.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or root.Anchored or not hum or hum.Health<=0 or hum.Sit then return end
    if (root.Position-gym.Bench.Use.Position).Magnitude>10 then return end
    if not Athletes.reserve(p) then return end
    profiles[p]=profiles[p] or {sets=0,fatigue=0,rest=0,lastReps=0,lastWeight=0}
    -- Restore the last working weight on re-entry.
    tickTime=0
    local rec=profiles[p]
    local w=if rec.lastWeight>0 then rec.lastWeight else Config.defaultWeight
    local s:Session={owner=p,root=root,hum=hum,exit=root.CFrame,mode="Setup",pressed={},mouse=0,mouseTokens=4,weight=w,rack=0,grip=0,
        feet=0,paused=false,start=time(),stamp=time(),from=gym.Bar:GetPivot(),budget=30,
        cleanup=nil,sim=Physics.new(w,0,false)}
    current=s
    prompt.Enabled=false
    root.Anchored=true
    Equipment.load(w,0)
    report(s)
end)
local allowed={Q=true,E=true,W=true,S=true,Shift=true}
action.OnServerEvent:Connect(function(p:Player,key:unknown,value:unknown)
    local s=current
    if not s or p~=s.owner or type(key)~="string" or #key>15 then return end
    -- Never lose a release or the exit command during quick corrections.
    if key=="Mouse" then
        if s.mode~="Lift" and (s.mode~="Brace" or s.sim.unrack==0) then return end
        if type(value)~="number" or value~=value or math.abs(value)>40 or s.mouseTokens<1 then return end
        s.mouseTokens-=1
        s.mouse=math.clamp(s.mouse+value,-38,38)
        s.stamp=time()
        return
    end
    if s.budget<1 and key~="R" and not (value==false and s.pressed[key]) then return end
    s.budget=math.max(0,s.budget-1)
    s.stamp=time()
    if key=="R" then
        if s.mode=="Setup" then restore(s) return end
        if s.mode~="Rack" then record(s) enter(s,"Rack") end
    elseif s.mode=="Setup" then
        if key=="Weight" and type(value)=="number" and value>=20 and value<=Config.maxWeight and value*2%1==0 then
            s.weight=value
            Equipment.load(s.weight,s.rack)
        elseif key=="Rack" then
            s.rack=if s.rack==1 then -1 else s.rack+1
            Equipment.load(s.weight,s.rack)
        elseif key=="Grip" then s.grip=if s.grip==1 then -1 else s.grip+1
        elseif key=="Feet" then s.feet=if s.feet==1 then -1 else s.feet+1
        elseif key=="Pause" then s.paused=not s.paused
        elseif key=="F" and p.Character then
            local fatigue=s.sim.fatigue
            s.sim=Physics.new(s.weight,s.grip,s.paused,Athletes.begin(p),s.feet)
            s.sim.fatigue=fatigue
            s.sim.back,s.sim.core,s.sim.form=0,0,0
            s.sim.hint="Hold Q + E to set up"
            s.cleanup=Equipment.pose(p.Character,s.grip+2,s.feet)
            enter(s,"Brace")
        end
    elseif (s.mode=="Brace" or s.mode=="Lift") and allowed[key] and type(value)=="boolean" then
        if key=="Shift" and s.mode~="Lift" then return end
        if value and (key=="Q" or key=="E") and (s.mode~="Brace" or s.sim.unrack>0) then return end
        s.pressed[key]=value
    end
end)
Athletes.start(function(p)
    if current and p==current.owner then cancel(current) end
    profiles[p]=nil
end)
local function update(s:Session,dt:number)
    local elapsed=time()-s.start
    s.budget=math.min(30,s.budget+dt*18)
    s.mouseTokens=math.min(4,s.mouseTokens+dt*36)
    if not s.root.Parent or s.hum.Health<=0 or not s.owner.Character or s.root.Parent~=s.owner.Character
        or time()-s.stamp>Config.timeout or (s.root.Position-gym.Bench.Use.Position).Magnitude>12 then
        cancel(s)
        return
    end
    local sim=s.sim
    if s.mode=="Setup" then
        local rec=profiles[s.owner]
        sim.fatigue=math.max(0,rec.fatigue-(time()-rec.rest)*Config.restRate)
    elseif s.mode=="Brace" or s.mode=="Lift" then
        local bracing=s.mode=="Brace"
        tickTime+=math.min(dt,.1)
        while tickTime>=1/60 do
            -- Consume relative travel exactly once at the fixed simulation rate.
            local dx=math.clamp(s.mouse,-5,5)
            s.mouse-=dx
            local input={W=s.pressed.W,S=s.pressed.S,Shift=s.pressed.Shift,Mouse=dx/5}
            if bracing then
                if sim.unrack==0 then
                    input.Q=s.pressed.Q
                    input.E=s.pressed.E
                end
                Physics.prepare(sim,input,1/60)
                if sim.unrack>0 then
                    s.pressed.Q=nil
                    s.pressed.E=nil
                else s.mouse=0 end
            else
                Physics.step(sim,input,1/60)
            end
            tickTime-=1/60
        end
        local anchor=CFrame.new(0,2.22+.082*sim.core,-36.56-.17*sim.back)
        s.root.CFrame=anchor*CFrame.Angles(0,math.pi,0)*CFrame.Angles(math.pi*.5,0,0)
        if bracing then
            Equipment.unrack(s.rack,sim.unrack,sim.tilt,sim.drift,if sim.athlete then sim.athlete.rom else 1)
            if sim.unrack>=1 then
                -- Preserve W until its release, without copying any setup inputs.
                s.mode="Lift"
                s.start=time()
                sim.elapsed=0
            end
        else
            Equipment.move(sim.height,sim.tilt,sim.drift,sim.fatigue,sim.clock,if sim.athlete then sim.athlete.rom else 1)
            if sim.phase=="Failed" then enter(s,"Fail") end
        end
    elseif s.mode=="Fail" and elapsed>1.8 then
        record(s)
        enter(s,"Rack")
    elseif s.mode=="Rack" then
        local alpha=math.min(elapsed/1.1,1)
        local high=CFrame.new(0,4.07+s.rack*.16,-37.39)
        if alpha<.62 then Equipment.blend(s.from,high,alpha/.62)
        else Equipment.blend(high,Config.rack(s.rack),(alpha-.62)/.38) end
        if alpha>=1 then restore(s) return end
    end
    network+=dt
    if network>=1/15 then network=0 report(s) end
end
Run.Heartbeat:Connect(function(dt)
    local s=current
    if s then update(s,dt) end
end)