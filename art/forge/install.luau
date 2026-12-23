-- In Edit, substitute the generated forge.json for the geometry token below.
assert(game.PlaceId==135027250674115 and game.GameId==10793510998, "Wrong place")
assert(not game:GetService("RunService"):IsRunning(), "Stop Play before installing")
local data=game:GetService("HttpService"):JSONDecode([==[__GEOMETRY__]==])
local gym,storage=workspace.Gym,game.ServerStorage
local bar,bench=gym.Bar,gym.Bench
local cfg=require(game.ReplicatedStorage.Shared.BenchConfig)
local scriptSource=game.ServerScriptService.Server.Equipment
assert(scriptSource.Source:find("ForgePlate",1,true), "Update Equipment first")
assert((bar:GetPivot().Position-cfg.rack(0).Position).Magnitude<.01, "Rack bar at zero first")
local V,C=Vector3.new,CFrame.new
local function part(parent,row)
    local k,name,pos,size,col,mat,extra,bg=table.unpack(row)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    p.Color=Color3.fromHex(col)
    p.CFrame=C(table.unpack(pos))
    if k=="L" then
        local w,h=size[1],size[2]
        p.Transparency=1
        p.Size=if mat=="Right" or mat=="Left" then V(.01,h,w) else V(w,h,.01)
        if mat=="Top" then
            p.CFrame*=CFrame.Angles(-math.pi/2,0,0)
            mat="Back"
        end
        local gui=Instance.new("SurfaceGui")
        gui.Face=Enum.NormalId[mat]
        gui.CanvasSize=Vector2.new(math.ceil(w*160),math.ceil(h*160))
        gui.LightInfluence=.12
        gui.ZOffset=.006
        gui.MaxDistance=if w>1 then 65 else 24
        gui.Parent=p
        local label=Instance.new("TextLabel")
        label.Size=UDim2.fromScale(1,1)
        label.Text=extra
        label.Font=Enum.Font.GothamBlack
        label.TextColor3=p.Color
        label.TextScaled=true
        if bg=="" then label.BackgroundTransparency=1 else label.BackgroundColor3=Color3.fromHex(bg) end
        label.Parent=gui
    else
        p.Size=V(table.unpack(size))
        p.Material=Enum.Material[mat]
        if k=="C" then
            p.Shape=Enum.PartType.Cylinder
            if extra=="Y" then p.CFrame*=CFrame.Angles(0,0,math.pi/2)
            elseif extra=="Z" then p.CFrame*=CFrame.Angles(0,math.pi/2,0) end
        else
            p.CFrame*=CFrame.Angles(math.rad(extra[1]),math.rad(extra[2]),math.rad(extra[3]))
        end
        if p.Size.Magnitude<.55 or mat=="Neon" then p.CastShadow=false end
    end
    p.Parent=parent
end
local marker="IronLegacyForge"
local pending={}
local function assemble(parent,name,rows)
    local old=parent:FindFirstChild(name)
    assert(not old or old:GetAttribute(marker), "Name in use "..name)
    local m=Instance.new("Model")
    m.Name=name
    m:SetAttribute(marker,true)
    for _,row in rows do part(m,row) end
    table.insert(pending,{parent,m,old})
    return m
end
assemble(bench,"ForgeStation",data.station)
assemble(gym.Room,"ForgeHall",data.hall)
assemble(gym.Equipment,"ForgeFreeWeights",data.freeweights)
assemble(bar,"ForgeBar",data.bar)
local trim=assemble(storage,"ForgePlate",{})
local clamp=assemble(storage,"ForgeClamp",{})
local lock={Collar=true,Lock=true,Washer=true,Lever=true}
for _,row in data.plates do
    if row[3][1]>0 and row[2]~="Core" then part(if lock[row[2]] then clamp else trim,row) end
end
trim.WorldPivot=C(3.15,3.71,-37.85)
clamp.WorldPivot=trim.WorldPivot
local original=storage:FindFirstChild("ForgeOldStack")
assert(not original or original:GetAttribute(marker), "Backup name in use")
if not original and bar:FindFirstChild("Plates") then
    local archive=bar.Plates:Clone()
    archive.Name="ForgeOldStack"
    archive:SetAttribute(marker,true)
    archive.Parent=storage
end
-- Keep physics, interaction anchors, accessories and the adjustable hooks in place.
local function hide(p)
    if p:IsA("BasePart") and p:GetAttribute("ForgeTransparency")==nil then
        p:SetAttribute("ForgeTransparency",p.Transparency)
        p.Transparency=1
    elseif p:IsA("SurfaceGui") and p:GetAttribute("ForgeEnabled")==nil then
        p:SetAttribute("ForgeEnabled",p.Enabled)
        p.Enabled=false
    end
end
local function mask(group,names)
    for _,p in group:GetChildren() do
        if names[p.Name] and not p:GetAttribute(marker) then
            hide(p)
            for _,child in p:GetDescendants() do hide(child) end
        end
    end
end
mask(bench,{Footrests=true,Rubber=true,Socket=true,Stripe=true,Spine=true,Pad=true,Runner=true,
    Cap=true,Crossbeam=true,Plate=true,PinHole=true,Upright=true,Stand=true,Support=true,
    Stitch=true,End=true,Piping=true,Catch=true,Foot=true,Bumper=true,Frame=true,Bolt=true})
mask(bar,{Grip=true,Sleeve=true,Cap=true,Shaft=true,Bevel=true,Stamp=true,Ring=true,Flange=true})
mask(gym.Equipment,{Post=true,Tray=true,Head=true,Mark=true,Handle=true})
local counts={}
for _,item in pending do
    if item[3] then item[3]:Destroy() end
    item[2].Parent=item[1]
    counts[item[2].Name]=#item[2]:GetChildren()
end
-- Fresh module avoids the command bar's require cache on re-install.
local build=scriptSource:Clone()
build.Name="ForgeLoader"
build.Parent=scriptSource.Parent
local ok,err=pcall(function() require(build).load(cfg.defaultWeight,0) end)
build:Destroy()
assert(ok,tostring(err))
return {models=counts,pivot=tostring(bar:GetPivot()),stack=#bar.Plates:GetChildren(),gym=#gym:GetDescendants()}
