-- Run on the client in an isolated Studio Play with a disposable profile.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient() and game.PlaceId==135027250674115)
local players=game.Players
local p=players.LocalPlayer
local char=p.Character
local hum=char:FindFirstChildOfClass("Humanoid")
local bench=workspace.Gym.Bench.Use
local shaft=workspace.Gym.Bar.Shaft
local rs=game.ReplicatedStorage
local cfg=require(rs.Shared.BenchConfig)
local remotes=rs.Remotes
local state,profile={},nil
local arms=0 -- run once per length: -2, 0, 2
assert(hum.RigType==Enum.HumanoidRigType.R15 and #players:GetPlayers()==1)
assert(p:GetAttribute("AthleteStatus")=="Studio session" and bench.Train.Enabled)
local old=char:GetPivot()
local a=remotes.BenchState.OnClientEvent:Connect(function(...) state={...} end)
local b=remotes.AthleteState.OnClientEvent:Connect(function(key,data)
    if key=="Profile" then profile=data end
end)
local function waitFor(test,description)
    local start=time()
    repeat task.wait() until test() or time()-start>4
    assert(test(),description)
end
local function send(key,value) remotes.BenchAction:FireServer(key,value) end
local function exit()
    if p:GetAttribute("AtBench") then send("R",true) end
    waitFor(function() return not p:GetAttribute("AtBench") and bench.Train.Enabled end,"release")
    task.wait(.25)
    assert(not hum:FindFirstChild("LeftHandBarGrip") and not hum:FindFirstChild("RightHandBarGrip"),"IK cleanup")
end
local function trial(grip)
    bench.Train:InputHoldBegin()
    task.wait(.2)
    bench.Train:InputHoldEnd()
    waitFor(function() return state[1]=="Setup" end,"enter")
    send("Weight",40)
    for _=1,grip%3 do send("Grip") end
    waitFor(function() return state[4]==grip and state[2]==40 end,"grip")
    send("F")
    waitFor(function() return state[1]=="Brace" end,"brace")
    task.wait(.45)
    local pairs={}
    for _,side in {"Left","Right"} do
        local ik=hum[side.."HandBarGrip"]
        local t=ik.Target
        local x=cfg.gripWidth[grip+2]*(if side=="Left" then 1 else -1)
        assert(t.Parent==shaft and math.abs(t.Position.X-x)<.001,"grip target")
        table.insert(pairs,{char[side.."Hand"][side.."GripAttachment"],t})
    end
    local samples,peak,frames=0,0,{}
    local function sample()
        local key=if state[1]=="Brace" then "Setup" else state[9]
        frames[key]=(frames[key] or 0)+1
        for _,pair in pairs do
            local err=(pair[1].WorldPosition-pair[2].WorldPosition).Magnitude
            peak=math.max(peak,err)
            samples+=1
        end
    end
    local start=time()
    send("Q",true) send("E",true)
    local phase=0
    repeat
        run.Heartbeat:Wait()
        sample()
        if phase==0 and time()-start>.98 then
            send("Q",false) send("E",false) send("W",true)
            phase=1
        elseif phase==1 and state[1]=="Lift" then
            send("W",false)
            phase=2
        elseif phase==2 and state[25] then
            send("S",true)
            phase=3
        elseif phase==3 and state[9]=="Pause" then
            send("S",false) send("W",true) send("Shift",true)
            phase=4
        end
    until state[10]==1 or state[1]=="Fail" or time()-start>9
    assert(state[10]==1 and frames.Lower and frames.Press,"incomplete rep")
    exit()
    return {arms=arms,grip=grip,samples=samples,maxError=peak}
end
local original=nil
local ok,result=pcall(function()
    remotes.AthleteState:FireServer("Read")
    waitFor(function() return profile end,"profile")
    original=table.clone(profile.body)
    local build=table.clone(original)
    build.arms=arms
    remotes.AthleteState:FireServer("Build",build)
    waitFor(function() return profile.body.arms==arms end,"build")
    char:PivotTo(CFrame.new(bench.Position+Vector3.new(0,2,2)))
    task.wait(.85)
    local results={}
    for _,g in {-1,0,1} do table.insert(results,trial(g)) end
    return results
end)
a:Disconnect()
b:Disconnect()
if p:GetAttribute("AtBench") then exit() end
if original then remotes.AthleteState:FireServer("Build",original) end
char:PivotTo(old)
assert(ok,tostring(result))
return result
