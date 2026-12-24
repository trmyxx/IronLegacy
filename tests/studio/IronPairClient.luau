-- Installed into PlayerGui only by the paired Studio test.
local run=game:GetService("RunService")
if not run:IsStudio() or game.PlaceId~=135027250674115 then return end
local p=game.Players.LocalPlayer
local rs=game.ReplicatedStorage
local bridge=rs:WaitForChild("IronPairBridge")
local prompt=workspace.Gym.Bench.Use.Train
local shaft=workspace.Gym.Bar.Shaft
local d={}
local squat={}
rs.Remotes.SquatState.OnClientEvent:Connect(function(data) squat=data end)
rs.Remotes.BenchState.OnClientEvent:Connect(function(...) d={...} end)
local function send(k,v) rs.Remotes.BenchAction:FireServer(k,v) end
local function waitFor(fn)
    local start=time()
    repeat task.wait(.025) until fn() or time()-start>5
    assert(fn(),"unexpected state "..tostring(d[1]).." / "..tostring(d[9]))
end
local connection
local peak,n,lo,hi=0,0,math.huge,-math.huge
local function act(key,arg)
    if key=="race" then
        local clock=workspace:GetServerTimeNow()
        while clock<arg do
            run.Heartbeat:Wait()
            clock=workspace:GetServerTimeNow()
        end
        prompt:InputHoldBegin()
        task.wait(.25)
        prompt:InputHoldEnd()
        task.wait(.7)
        return {time=clock,owns=d[1]=="Setup"}
    elseif key=="join" then
        waitFor(function() return prompt.Enabled end)
        prompt:InputHoldBegin()
        task.wait(.25)
        prompt:InputHoldEnd()
        waitFor(function() return d[1]=="Setup" end)
        send("Weight",arg)
        waitFor(function() return d[2]==arg end)
    elseif key=="interfere" then
        waitFor(function() return not prompt.Enabled end)
        send("Weight",140)
        send("F")
        send("R")
        task.wait(.55)
        assert((not d[1] or d[1]=="Exit") and not p:GetAttribute("AtBench") and not prompt.Enabled,"foreign state")
    elseif key=="brace" then
        assert(d[1]=="Setup" and d[2]==arg,"foreign action changed setup")
        send("F")
        waitFor(function() return d[1]=="Brace" end)
    elseif key=="observe" then
        local c=arg.Character
        local h=c:FindFirstChildOfClass("Humanoid")
        local grips={}
        for _,side in {"Left","Right"} do
            local ik=h:WaitForChild(side.."HandBarGrip",4)
            assert(ik and ik.Target and ik.Target.Parent==shaft,"missing target")
            table.insert(grips,{c[side.."Hand"][side.."GripAttachment"],ik.Target})
        end
        local camera=workspace.CurrentCamera
        camera.CameraType=Enum.CameraType.Scriptable
        camera.CFrame=CFrame.lookAt(Vector3.new(6,5,-30),Vector3.new(0,2.6,-36.8))
        task.wait(2)
        connection=run.Heartbeat:Connect(function()
            for _,g in grips do
                peak=math.max(peak,(g[1].WorldPosition-g[2].WorldPosition).Magnitude)
                n+=1
            end
            lo=math.min(lo,shaft.Position.Y)
            hi=math.max(hi,shaft.Position.Y)
        end)
    elseif key=="lift" then
        send("Q",true) send("E",true) task.wait(.97)
        send("Q",false) send("E",false) task.wait(.12)
        send("W",true)
        waitFor(function() return d[1]=="Lift" end)
        send("W",false)
        waitFor(function() return d[25] end)
        send("S",true)
        waitFor(function() return d[9]=="Pause" end)
        send("S",false) send("W",true) send("Shift",true)
        waitFor(function() return d[10]==1 end)
        send("W",false) send("Shift",false)
        return {weight=d[2],reps=d[10]}
    elseif key=="measure" then
        connection:Disconnect()
        workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
        assert(n>0 and hi-lo>.6,"observer did not see bar travel")
        assert(peak<.05,"hands separated from bar by "..peak)
        return {maxError=peak,samples=n,range=hi-lo}
    elseif key=="exit" then
        send("R",true)
        waitFor(function() return d[1]=="Exit" and prompt.Enabled end)
    elseif key=="squatStart" then
        local t=workspace.Gym.Squat.Use.Train
        t:InputHoldBegin()
        task.wait(.25)
        t:InputHoldEnd()
        waitFor(function() return squat.mode=="Setup" end)
        rs.Remotes.SquatAction:FireServer("Weight",50)
        waitFor(function() return squat.weight==50 end)
        rs.Remotes.SquatAction:FireServer("F",true)
        waitFor(function() return squat.mode=="Lift" end)
    elseif key=="foreignSquat" then
        rs.Remotes.SquatAction:FireServer("R",true)
        task.wait(.8)
        assert(d[1]=="Lift" and d[2]==60 and d[10]==1)
    elseif key=="squatRep" then
        local act=rs.Remotes.SquatAction
        assert(squat.mode=="Lift" and squat.weight==50)
        act:FireServer("S",true)
        waitFor(function() return squat.phase=="Bottom" end)
        act:FireServer("S",false)
        act:FireServer("W",true)
        waitFor(function() return squat.reps==1 end)
        local result={weight=squat.weight,reps=squat.reps}
        act:FireServer("R",true)
        waitFor(function() return squat.mode=="Exit" and workspace.Gym.Squat.Use.Train.Enabled end)
        return result
    elseif key=="leave" then
        local test=game:GetService("StudioTestService")
        assert(test:CanLeaveTest())
        task.delay(.35,function() test:LeaveTest() end)
    else error("unknown test command") end
    return true
end
bridge.OnClientInvoke=function(key,arg)
    local ok,value=pcall(act,key,arg)
    if ok then return {ok=true,answer=value} end
    return {ok=false,error=tostring(value)}
end
bridge:InvokeServer()
