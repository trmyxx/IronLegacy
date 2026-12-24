--!strict
-- Station 02. The hall already has a rubber floor at Y = .10.
local cfg=require(game.ReplicatedStorage.Shared.BenchConfig)
local gym=workspace:WaitForChild("Gym")
local storage=game:GetService("ServerStorage")
local C,V=CFrame.new,Vector3.new
local center=C(10.6,0,-35.5)
local hooks=center*C(0,4.28,-1.3)
local steel,black,rubber,red,white="485361","171C24","090D13","E62639","F2F4F6"
local rack={}

local function part(parent:Instance,name:string,at:CFrame,size:Vector3,hex:string,round:boolean?)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    p.CastShadow=size.Magnitude>.6
    if round then p.Shape=Enum.PartType.Cylinder end
    p.Material=if hex==rubber then Enum.Material.SmoothPlastic else Enum.Material.Metal
    p.Color=Color3.fromHex(hex)
    p.Size=size
    p.CFrame=at
    p.Parent=parent
    return p
end

local function label(parent:Instance,at:CFrame,w:number,h:number,text:string,bg:string?)
    local p=part(parent,"Mark",at,V(w,h,.01),black)
    p.Transparency=1
    local g=Instance.new("SurfaceGui")
    g.Face=Enum.NormalId.Back
    g.CanvasSize=Vector2.new(math.ceil(w*160),math.ceil(h*160))
    g.LightInfluence=.12
    g.MaxDistance=if w<1 then 28 else 64
    g.Parent=p
    local t=Instance.new("TextLabel")
    t.Size=UDim2.fromScale(1,1)
    t.BackgroundTransparency=if bg then 0 else 1
    if bg then t.BackgroundColor3=Color3.fromHex(bg) end
    t.Text=text
    t.TextScaled=true
    t.TextColor3=Color3.fromHex(white)
    t.Font=Enum.Font.GothamBlack
    t.Parent=g
end

local function frame(model:Model)
    local function box(name:string,x:number,y:number,z:number,w:number,h:number,d:number,hex:string)
        return part(model,name,center*C(x,y,z),V(w,h,d),hex)
    end
    box("Header",0,7.08,-1.84,5.46,.65,.4,black)
    box("Reveal",0,6.77,-1.625,5.36,.045,.035,red)
    label(model,center*C(0,7.09,-1.624),3.16,.37,"IRON LEGACY")
    box("RearTie",0,.29,-3.05,5.2,.28,.32,black)
    local flat=CFrame.Angles(-math.pi/2,0,0)
    label(model,center*C(-1.65,.14,3.43)*flat,1.12,.87,"02",red)
    label(model,center*C(.72,.14,3.43)*flat,2.91,.79,"SQUAT")
    for _,s in {-1,1} do
        local x=s*2.47
        box("Lane",s*4.74,.117,-.38,.055,.016,6.91,red)
        for i=0,2 do
            part(model,"Slash",center*C(s*(3.07+.39*i),.122,3.43)*CFrame.Angles(0,-s*.42,0),
                V(.21,.018,.82),red).Material=Enum.Material.SmoothPlastic
        end
        box("Runner",x,.26,-.5,.43,.31,5.4,black)
        for _,z in {-3.05,2.05} do
            box("Boot",x,.28,z,.56,.36,.54,rubber)
            box("AnchorPlate",x,.476,z,.47,.04,.39,steel)
            part(model,"Anchor",center*C(x,.52,z)*CFrame.Angles(0,0,math.pi/2),V(.065,.15,.15),"BBC6D0",true)
        end
        box("Column",x,3.74,-1.84,.38,6.9,.38,black)
        box("Web",x+s*.196,3.95,-1.84,.023,5.78,.20,red)
        box("Socket",x,.79,-1.84,.51,.84,.51,red)
        box("SocketLip",x,1.22,-1.84,.54,.08,.54,steel)
        part(model,"Gusset",center*C(x,.97,-2.31)*CFrame.Angles(.93,0,0),V(.23,1.52,.22),black)
        box("Channel",x,3.97,-1.64,.19,5.22,.025,steel)
        for i=0,16 do
            local y=1.5+i*.31
            part(model,"Hole",center*C(x,y,-1.62)*CFrame.Angles(0,math.pi/2,0),V(.02,.123,.123),rubber,true)
            if i%4==0 then box("Index",x+s*.14,y,-1.64,.065,.025,.029,white) end
        end
        label(model,center*C(x,7.09,-1.62),.4,.37,"02",red)
        box("Cup",x,4.12,-1.37,.36,.13,.69,red)
        box("CupLiner",x,4.195,-1.37,.32,.02,.59,rubber)
        box("CupLip",x,4.24,-1.06,.35,.16,.075,red)
        box("Backstop",x,4.32,-1.595,.33,.51,.072,rubber)
        -- The .15 diameter shaft rests on the liner at Y = 2.45.
        box("Safety",x,2.18,-.13,.32,.29,3.28,red)
        box("StrikePad",x,2.35,-.13,.335,.05,3.28,rubber)
        box("Stop",x,2.31,1.46,.36,.55,.11,black)
        box("Stand",x,1.2,1.32,.26,1.7,.26,black)
        box("SafetyLock",x,2.18,-1.84,.5,.52,.54,red)
        for _,y in {.65,.95,2.18,4.1,6.58} do
            part(model,"Pin",center*C(x+s*.247,y,-1.84),V(.09,.15,.15),"C8D2D8",true)
        end
    end
end

local function makeBar():Model
    -- Clone only the visual shell. It contains no bench attachments or weights.
    local source=gym:FindFirstChild("Bar")
    local shell=source and source:FindFirstChild("ForgeBar")
    local bar=if shell and shell:IsA("Model") then shell:Clone() else Instance.new("Model")
    bar.Name="Bar"
    local chrome=bar:FindFirstChild("Chrome")
    local shaft=if chrome and chrome:IsA("BasePart") then chrome
        else part(bar,"Shaft",hooks,V(8.8,.15,.15),"DFE5EA",true)
    shaft.Name="Shaft"
    bar.PrimaryPart=shaft
    bar:PivotTo(hooks)
    Instance.new("Folder",bar).Name="Plates"
    return bar
end

local function face(parent:Instance,template:Model,at:CFrame,plate:{number|string})
    local m=template:Clone()
    local color=Color3.fromHex(plate[2] :: string)
    for _,v in m:GetChildren() do
        if (v.Name=="Enamel" or v.Name=="Dish") and v:IsA("BasePart") then
            v.Color=color
        else
            local t=v:FindFirstChildWhichIsA("TextLabel",true)
            if t then
                if v.Name=="Mass" then t.Text=tostring(plate[1]) end
                if color.R>.55 and color.G>.55 then t.TextColor3=Color3.fromHex(black) end
            end
        end
    end
    m:ScaleTo((plate[3] :: number)/1.95)
    m:PivotTo(at)
    m.Parent=parent
end

local function load(bar:Model,weight:number)
    local plates=bar:FindFirstChild("Plates")
    assert(plates,"Missing squat plate folder")
    if plates:GetAttribute("Weight")==weight then return end
    local trim=storage:FindFirstChild("ForgePlate")
    local clamp=storage:FindFirstChild("ForgeClamp")
    local stack=cfg.loadout(weight)
    plates:ClearAllChildren()
    for _,s in {-1,1} do
        local side=bar:GetPivot()*CFrame.Angles(0,if s>0 then 0 else math.pi,0)
        local x=3
        for _,v in stack do
            local width,diameter=v[4] :: number,v[3] :: number
            local p=part(plates,tostring(v[1]).." kg",side*C(x+width/2,0,0),
                V(width,diameter,diameter),v[2] :: string,true)
            p.Material=Enum.Material.SmoothPlastic
            x+=width+.014
        end
        local edge=side*C(x-.014,0,0)
        if #stack>0 and trim and trim:IsA("Model") and clamp and clamp:IsA("Model") then
            face(plates,trim,side*C(3,0,0)*CFrame.Angles(0,math.pi,0),stack[1])
            face(plates,trim,edge,stack[#stack])
            local lock=clamp:Clone()
            lock:PivotTo(edge*C(.06*((stack[#stack][3] :: number)/1.95-1),0,0))
            lock.Parent=plates
        else
            part(plates,"Collar",edge*C(.11,0,0),V(.12,.37,.37),"B1BEC7",true)
        end
    end
    plates:SetAttribute("Weight",weight)
end

function rack.build():Model
    local existing=gym:FindFirstChild("Squat")
    if existing then
        assert(existing:IsA("Model") and existing:GetAttribute("IronLegacySquat"),"Gym.Squat already in use")
        return existing
    end
    local model=Instance.new("Model")
    model.Name="Squat"
    model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
    model:SetAttribute("IronLegacySquat",true)
    frame(model)
    local use=part(model,"Use",center*C(0,2,2.4),V(.2,.2,.2),black)
    use.Transparency=1
    local prompt=Instance.new("ProximityPrompt")
    prompt.Name="Train"
    prompt.ActionText="Train"
    prompt.ObjectText="02  /  Squat"
    prompt.KeyboardKeyCode=Enum.KeyCode.F
    prompt.MaxActivationDistance=6
    prompt.RequiresLineOfSight=false
    prompt.Parent=use
    local bar=makeBar()
    load(bar,cfg.defaultWeight)
    bar.Parent=model
    model.WorldPivot=center
    model.Parent=gym
    return model
end

function rack.load(weight:number)
    assert(weight>=cfg.minWeight and weight<=cfg.maxWeight and weight*2%1==0,"Invalid squat weight")
    local bar=rack.build():FindFirstChild("Bar")
    assert(bar and bar:IsA("Model"),"Squat bar missing")
    load(bar,weight)
end

return rack
