-- Run on a private Studio Play server with a free bench.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==135027250674115)
local gym=workspace.Gym
local bar=gym.Bar
local cfg=require(game.ReplicatedStorage.Shared.BenchConfig)
local eq=require(game.ServerScriptService.Server.Equipment)
assert(gym.Bench.Use.Train.Enabled and #game.Players:GetPlayers()<=1,"Busy")
local function check()
    local n,maxOffset=0,0
    for weight=cfg.minWeight,cfg.maxWeight,.5 do
        local stack=cfg.loadout(weight)
        local level=n%3-1
        eq.load(weight,level)
        assert((bar:GetPivot().Position-cfg.rack(level).Position).Magnitude<.001)
        local faces,locks,cores=0,0,0
        local x=3
        local mass=20
        for _,plate in stack do
            x+=plate[4]+.014
            mass+=2*plate[1]
        end
        assert(mass==weight,"Loadout mass at "..weight)
        local reverse={}
        for _,v in bar.Plates:GetChildren() do
            if v.Name=="ForgePlate" then
                local px=bar:GetPivot():PointToObjectSpace(v:GetPivot().Position).X
                local inside=math.abs(px)<3.01
                local direction=math.sign(px)*(if inside then -1 else 1)
                assert(v:GetPivot().RightVector.X*direction>.999,"Face orientation at "..weight)
                local key=(if inside then "i" else "o")..tostring(math.sign(px))
                assert(not reverse[key],"Duplicate face")
                reverse[key]=true
                assert(math.abs(math.abs(px)-(if inside then 3 else x-.014))<.002,"Offset")
                local plate=if inside then stack[1] else stack[#stack]
                assert(v.Mass.SurfaceGui.TextLabel.Text==tostring(plate[1]),"Number")
                assert(v.Enamel.Color:ToHex():lower()==plate[2]:lower(),"Paint")
                assert(math.abs(v:GetScale()-plate[3]/1.95)<.001,"Size")
                faces+=1
            elseif v.Name=="ForgeClamp" then
                local px=bar:GetPivot():PointToObjectSpace(v:GetPivot().Position).X
                local key="lock"..tostring(math.sign(px))
                assert(not reverse[key],"Duplicate clamp")
                reverse[key]=true
                local target=x-.014+.06*(stack[#stack][3]/1.95-1)
                assert(math.abs(math.abs(px)-target)<.002,"Clamp offset at "..weight)
                assert(v.Collar.Size.Y>.22,"Clamp")
                locks+=1
            elseif v.Name:match(" kg$") then cores+=1 end
        end
        assert(cores==#stack*2 and faces==(if weight>20 then 4 else 0) and locks==(if weight>20 then 2 else 0))
        local before={}
        for _,v in bar:GetDescendants() do
            if v:IsA("BasePart") then before[v]=bar.Shaft.CFrame:ToObjectSpace(v.CFrame) end
        end
        local function offsets()
            for v,cf in before do
                local now=bar.Shaft.CFrame:ToObjectSpace(v.CFrame)
                maxOffset=math.max(maxOffset,(now.Position-cf.Position).Magnitude)
                assert(now.RightVector:Dot(cf.RightVector)>.9999,"Relative rotation")
            end
        end
        eq.unrack(level,1,.08,.12,1)
        offsets()
        eq.move(.4,.35,.12,.45,.3,1)
        offsets()
        n+=1
    end
    assert(maxOffset<.001,"Slipped")
    return {weights=n,maxOffset=maxOffset}
end
local ok,result=pcall(check)
eq.load(cfg.defaultWeight,0)
assert(ok,tostring(result))
return result
