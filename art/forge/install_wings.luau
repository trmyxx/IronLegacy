-- In Edit. Fill __GEOMETRY__ from wings.json and __PART_FACTORY__ from install.luau.
assert(game.PlaceId==135027250674115 and game.GameId==10793510998,"Wrong place")
assert(not game:GetService("RunService"):IsRunning(),"Stop Play first")
local data=game:GetService("HttpService"):JSONDecode([==[__GEOMETRY__]==])
local gym=workspace.Gym
local room=gym.Room
local old=gym:FindFirstChild("ForgeWings")
assert(not old or old:GetAttribute("ForgeWidth")==12,"Unrelated model")
__PART_FACTORY__
local walls={Wall=true,Mirror=true,Rail=true,Cap=true,Mullion=true,
    ZoneWord=true,ZoneCode=true,ZonePinstripe=true,ZoneFascia=true}
local relocate={}
local light=room:FindFirstChildWhichIsA("SurfaceLight",true)
assert(light,"Missing ceiling lighting")
for _,p in room:GetDescendants() do
    if p:IsA("BasePart") and walls[p.Name] then
        local x=math.abs(p.Position.X)
        if x>16.4 and x<17 then table.insert(relocate,p) end
    end
end
assert(#relocate==30 or (old and #relocate==0),"Unexpected side wall layout: "..#relocate)
local model=Instance.new("Model")
model.Name="ForgeWings"
model:SetAttribute("ForgeWidth",12)
local solid={Subfloor=true,RubberFloor=true,PortalColumn=true,Rear=true,Ceiling=true,
    Seat=true,Pad=true,Deck=true,DB03Deck=true,Mat=true}
for _,name in {"West","East","U03","Backrest"} do
    local group=Instance.new("Model")
    group.Name=name
    group.Parent=model
    group.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
    for _,row in data[name] do
        part(group,row)
    end
    for _,p in group:GetChildren() do
        if solid[p.Name] then
            p.CanCollide=true
            p.CanQuery=true
        end
        if p.Name=="Diffuser" then light:Clone().Parent=p end
        -- TextScaled caps the font size. Large wall numbers need fewer pixels per stud.
        local gui=p:FindFirstChildWhichIsA("SurfaceGui")
        if gui then
            if p.Name=="Number" then gui.CanvasSize=Vector2.new(130,81) end
            gui.MaxDistance=if p.Name=="EntranceWord" then 100 else 66
        end
        if p.Name=="Bell" or p.Name=="Ball" then p.Shape=Enum.PartType.Ball end
        if p.Name=="Mat" then
            local prompt=Instance.new("ProximityPrompt")
            prompt.Name="ForgeRest"
            prompt.ActionText="Active rest   +25s"
            prompt.ObjectText="04   /   Recovery"
            prompt.RequiresLineOfSight=false
            prompt.MaxActivationDistance=5
            prompt.HoldDuration=.32
            prompt.Parent=p
        end
    end
end
local hinge=model.U03.Hinge
local prompt=Instance.new("ProximityPrompt")
prompt.Name="Adjust"
prompt.ObjectText="U-03   /   30°"
prompt.ActionText="Adjust incline"
prompt.RequiresLineOfSight=false
prompt.MaxActivationDistance=5.5
prompt.Parent=hinge
model.Backrest.WorldPivot=C(hinge.Position)*CFrame.Angles(math.rad(30),0,0)
for _,p in relocate do
    p.CFrame+=V(math.sign(p.Position.X)*12,0,0)
end
if old then old:Destroy() end
model.Parent=gym
return {wallsMoved=#relocate,parts=#model:GetDescendants(),width=58}
