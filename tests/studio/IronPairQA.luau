-- Studio only. Place the LocalScript IronPairClient under this Script.
local run=game:GetService("RunService")
if not run:IsStudio() or not run:IsServer() or game.PlaceId~=135027250674115 then return end
local test=game:GetService("StudioTestService")
if test:GetTestArgs()~="IronLegacyBenchPair" then return end
local players=game.Players
local phase="waiting for two clients"
local report={}
local function finish(message)
    report.status=message
    report.phase=phase
    test:EndTest(game:GetService("HttpService"):JSONEncode(report))
end
task.delay(65,function() finish("timeout") end)
local function waitFor(fn)
    local limit=time()+18
    repeat task.wait(.08) until fn() or time()>limit
    assert(fn(),"timeout at "..phase)
end
local function check()
    assert(not game.ServerScriptService.Server.AthleteService:GetAttribute("StudioDataStore"))
    waitFor(function() return #players:GetPlayers()==2 end)
    local a,b=table.unpack(players:GetPlayers())
    local prompt=workspace.Gym.Bench.Use.Train
    local ready={}
    local bridge=Instance.new("RemoteFunction")
    bridge.Name="IronPairBridge"
    bridge.OnServerInvoke=function(p) ready[p]=true end
    bridge.Parent=game.ReplicatedStorage
    phase="loading test profiles"
    for i,p in {a,b} do
        waitFor(function()
            return p:GetAttribute("AthleteStatus")=="Studio session" and p.Character
                and p.Character:FindFirstChild("HumanoidRootPart") and p:FindFirstChild("PlayerGui")
        end)
        p.Character:PivotTo(CFrame.new(prompt.Parent.Position+Vector3.new(i==1 and -2 or 2,2,2)))
        script.IronPairClient:Clone().Parent=p.PlayerGui
    end
    waitFor(function() return ready[a] and ready[b] end)
    task.wait(.8)
    local function ask(p,key,arg)
        phase=p.Name.." "..key
        local r=bridge:InvokeClient(p,key,arg)
        assert(r and r.ok,r and r.error or "client gone")
        return r.answer
    end
    phase="simultaneous interaction"
    local start=workspace:GetServerTimeNow()+1.2
    local responses={}
    for _,p in {a,b} do
        task.spawn(function()
            responses[p]=bridge:InvokeClient(p,"race",start)
        end)
    end
    waitFor(function() return responses[a] and responses[b] end)
    assert(responses[a].ok and responses[b].ok,"race command")
    local winner=if a:GetAttribute("AtBench") then a else b
    local other=if winner==a then b else a
    assert(winner:GetAttribute("AtBench") and not other:GetAttribute("AtBench"))
    assert(responses[winner].answer.owns and not responses[other].answer.owns)
    assert(winner.Character.HumanoidRootPart.Anchored and not other.Character.HumanoidRootPart.Anchored)
    assert(not prompt.Enabled)
    report.raceWinner=winner.Name
    report.inputGap=math.abs(responses[a].answer.time-responses[b].answer.time)
    ask(winner,"exit")
    task.wait(.55)
    ask(a,"join",60)
    assert(a:GetAttribute("AtBench") and not prompt.Enabled)
    ask(b,"interfere")
    assert(not b:GetAttribute("AtBench") and not b.Character.HumanoidRootPart.Anchored)
    ask(a,"brace",60)
    report.protected=true
    ask(b,"observe",a)
    report.lift=ask(a,"lift")
    report.hands=ask(b,"measure")
    -- Keep the bench occupied while the other athlete uses the rack.
    local squat=workspace.Gym.Squat.Use
    local saved=b.Character:GetPivot()
    b.Character:PivotTo(CFrame.new(squat.Position+Vector3.new(0,2,1.5)))
    task.wait(.8)
    ask(b,"squatStart")
    assert(not prompt.Enabled and not squat.Train.Enabled)
    assert(a:GetAttribute("AtBench") and b:GetAttribute("AtBench"))
    ask(a,"foreignSquat")
    report.squat=ask(b,"squatRep")
    assert(not prompt.Enabled and squat.Train.Enabled and a:GetAttribute("AtBench"))
    b.Character:PivotTo(saved)
    task.wait(.8)
    ask(a,"exit")
    assert(prompt.Enabled and not a:GetAttribute("AtBench"))
    ask(b,"join",40)
    report.handoff=true
    ask(b,"brace",40)
    ask(b,"leave")
    phase="disconnect while holding the bar"
    waitFor(function() return not b.Parent and prompt.Enabled end)
    ask(a,"join",60)
    ask(a,"exit")
    report.reclaimed=prompt.Enabled and not a:GetAttribute("AtBench")
    assert(report.reclaimed)
end
local ok,err=pcall(check)
finish(if ok then "passed" else tostring(err))
