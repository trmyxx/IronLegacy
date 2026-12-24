-- Run from the Client command bar in solo Studio Play with a disposable profile.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and game.PlaceId==135027250674115)
local p=game.Players.LocalPlayer
assert(#game.Players:GetPlayers()==1 and p:GetAttribute("AthleteStatus")=="Studio session")
assert(not p:GetAttribute("AtBench") and workspace.Gym.Squat.Use.Train.Enabled)
local c=p.Character
local h=c.Humanoid
local g=workspace.Gym.Squat
local ev=game.ReplicatedStorage.Remotes
local d,prof={},nil
local obs=ev.SquatState.OnClientEvent:Connect(function(x) d=x end)
local stats=ev.AthleteState.OnClientEvent:Connect(function(k,v) if k=='Profile' then prof=v end end)
local function send(k,v) ev.SquatAction:FireServer(k,v) end
local function waitFor(fn)
 local t=time() repeat task.wait(.02) until fn() or time()-t>4
 assert(fn(),tostring(d.mode)..' / '..tostring(d.phase)..' / '..tostring(d.failure))
end
local log={} local peak=0 local low=10 local high=-1 local points=0
local function sample()
 for _,side in {'Left','Right'} do
  local ik=h:FindFirstChild(side..'SquatGrip')
  if not ik or not ik.Target then continue end
  local hand=c[side..'Hand'][side..'GripAttachment']
  local foot=c[side..'Foot']
  peak=math.max(peak,(ik.Target.WorldPosition-hand.WorldPosition).Magnitude)
  low=math.min(low,foot.Position.Y-foot.Size.Y/2)
  high=math.max(high,foot.Position.Y-foot.Size.Y/2)
  points+=1
 end
end
local function start(w)
 local t=g.Use.Train
 t:InputHoldBegin() task.wait(.22) t:InputHoldEnd()
 waitFor(function() return d.mode=='Setup' end)
 send('Weight',w)
 waitFor(function() return d.weight==w end)
 send('F',true)
 waitFor(function() return d.mode=='Lift' end)
 task.wait(.8)
end
local function finish()
 waitFor(function() return d.mode=='Exit' and not p:GetAttribute('AtBench') end)
 task.wait(.4)
 table.insert(log,{weight=prof.last.weight,exercise=prof.last.exercise,reps=prof.last.reps,total=prof.reps,squat=prof.squatReps,skill=prof.squatTechnique,bench=prof.technique,legs=prof.groups[7].fatigue,free=g.Use.Train.Enabled and not c.HumanoidRootPart.Anchored,ik=tostring(h:FindFirstChild("LeftSquatGrip")),barY=g.Bar.Shaft.Position.Y})
end
c:PivotTo(CFrame.new(g.Use.Position+Vector3.new(0,2,1.5))) task.wait(.85)
start(60)
local link=game:GetService('RunService').Heartbeat:Connect(sample)
send('S',true)
waitFor(function() return d.depth>.35 end)
send('S',false) send('W',true)
waitFor(function() return d.phase=='Top' end)
assert(d.reps==0,'partial counted')
send('W',false) task.wait(.23)
send('S',true)
waitFor(function() return d.phase=='Bottom' end)
task.wait(.36)
send('S',false) send('W',true)
waitFor(function() return d.reps==1 end)
send('W',false)
link:Disconnect()
send('R',true)
finish()
start(160)
send('S',true)
waitFor(function() return d.phase=='Bottom' or d.mode=='Fail' end)
send('S',false) send('W',true)
waitFor(function() return d.mode=='Fail' end)
task.wait(.65)
table.insert(log,{reason=d.failure,safety=g.Bar.Shaft.Position.Y})
finish()
obs:Disconnect() stats:Disconnect()
return {log=log,peak=peak,n=points,footLow=low,footHigh=high}
