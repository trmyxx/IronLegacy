--!strict
local cfg=require(game.ReplicatedStorage.Shared.BenchConfig)
local gym=workspace:WaitForChild("Gym") :: Model
local bar=gym:WaitForChild("Bar") :: Model
local bench=gym:WaitForChild("Bench")
local V=Vector3.new
local C=CFrame.new
local Equipment={}
local loaded=0
local plates=bar:FindFirstChild("Plates") or Instance.new("Folder")
plates.Name="Plates"
plates.Parent=bar
local function disc(at:CFrame,width:number,diameter:number,hex:string)
    local d=Instance.new("Part")
    d.Name="Plate"
    d.Shape=Enum.PartType.Cylinder
    d.Size=V(width,diameter,diameter)
    d.Anchored=true
    d.CanCollide=false
    d.CanTouch=false
    d.CanQuery=false
    d.Material=Enum.Material.SmoothPlastic
    d.Color=Color3.fromHex(hex)
    d.CFrame=at
    d.Parent=plates
    return d
end
-- The template pivot sits at the end of the stack, facing local +X.
local function mountFace(template:Model,at:CFrame,kg:number,hex:string,diameter:number)
    local face=template:Clone()
    local color=Color3.fromHex(hex)
    for _,p in face:GetChildren() do
        if (p.Name=="Enamel" or p.Name=="Dish") and p:IsA("BasePart") then
            p.Color=color
        elseif p.Name=="Mass" or p.Name=="Unit" or p.Name=="Wordmark" then
            local label=p:FindFirstChildWhichIsA("TextLabel",true)
            if label then
                if p.Name=="Mass" then label.Text=tostring(kg) end
                if color.R>.55 and color.G>.55 then label.TextColor3=Color3.fromHex("141922") end
            end
        end
    end
    face:ScaleTo(diameter/1.95)
    face:PivotTo(at)
    face.Parent=plates
end
function Equipment.load(weight:number,level:number)
    local rack=cfg.rack(level)
    bar:PivotTo(rack)
    local heights={Hook=4.07,HookLip=4.203,Stop=4.308}
    for _,part in bench:GetChildren() do
        local base=heights[part.Name]
        if base and part:IsA("BasePart") then
            part.Position=V(part.Position.X,base+cfg.rackY-4.25+level*.16,part.Position.Z)
        end
    end
    if weight==loaded then return end
    loaded=weight
    plates:ClearAllChildren()
    local stack=cfg.loadout(weight)
    local trim=game.ServerStorage:FindFirstChild("ForgePlate")
    local clamp=game.ServerStorage:FindFirstChild("ForgeClamp")
    for _,sign in {-1,1} do
        local x=3
        for i,plate in stack do
            local width=plate[4] :: number
            local diameter=plate[3] :: number
            local at=rack*C(sign*(x+width*.5),0,0)
            local d=disc(at,width,diameter,plate[2] :: string)
            d.Name=tostring(plate[1]).." kg"
            x+=width+.014
            if i==#stack and trim and trim:IsA("Model") and clamp and clamp:IsA("Model") then
                local side=rack*CFrame.Angles(0,if sign>0 then 0 else math.pi,0)
                local endPose=side*C(x-.014,0,0)
                local inner=side*C(3,0,0)*CFrame.Angles(0,math.pi,0)
                local first=stack[1]
                mountFace(trim,inner,first[1] :: number,first[2] :: string,first[3] :: number)
                mountFace(trim,endPose,plate[1] :: number,plate[2] :: string,diameter)
                local lock=clamp:Clone()
                lock:PivotTo(endPose*C(.06*(diameter/1.95-1),0,0))
                lock.Parent=plates
            elseif i==#stack then
                disc(rack*C(sign*x,0,0),.028,diameter*.82,"171C22")
                disc(rack*C(sign*(x+.016),0,0),.03,diameter*.73,plate[2] :: string)
                for _,side in {-1,1} do
                    local face=Instance.new("SurfaceGui")
                    face.Face=if side==1 then Enum.NormalId.Right else Enum.NormalId.Left
                    face.CanvasSize=Vector2.new(256,256)
                    face.LightInfluence=.18
                    face.Parent=d
                    local label=Instance.new("TextLabel")
                    label.Size=UDim2.fromScale(.55,.15)
                    label.Position=UDim2.fromScale(.225,.155)
                    label.BackgroundTransparency=1
                    label.Text=tostring(plate[1])
                    label.TextScaled=true
                    label.Font=Enum.Font.GothamBlack
                    label.TextColor3=Color3.new(1,1,1)
                    label.TextStrokeTransparency=.3
                    label.Parent=face
                    face.ZOffset=.09
                end
            end
        end
        if #stack==0 or not (trim and trim:IsA("Model") and clamp and clamp:IsA("Model")) then
            disc(rack*C(sign*(x+.1),0,0),.12,.37,"B1BEC7").Material=Enum.Material.Metal
        end
    end
end
function Equipment.unrack(level:number,progress:number,tilt:number,drift:number,rom:number)
    local origin=cfg.rack(level)
    local high=C(0,3.94+.16*level,-37.72)
    local t=math.min(1,progress/.34)
    local pose=origin:Lerp(high,t*t*(3-2*t))
    if progress>.34 then
        t=(progress-.34)/.66
        pose=high:Lerp(C(0,2.87+.89*rom,-37.09),t*t*(3-2*t))
    end
    local freedom=math.clamp((progress-.18)/.42,0,1)
    bar:PivotTo(pose*C(0,0,drift*.55*freedom)*CFrame.Angles(0,0,-tilt*.166*freedom))
end
function Equipment.move(height:number,tilt:number,path:number,fatigue:number,t:number,rom:number)
    local tremor=math.max(0, fatigue-.3)*math.sin(t*27)*.034
    local y=2.87+height*.89*rom+tremor
    local z=-36.42-height*.67+path*.55
    bar:PivotTo(C(0,y,z)*CFrame.Angles(0,0,-tilt*.166+tremor*.35))
end
function Equipment.blend(from:CFrame,to:CFrame,t:number)
    bar:PivotTo(from:Lerp(to,t*t*(3-2*t)))
end
function Equipment.pose(character:Model,grip:number,feet:number)
    local hum=character:FindFirstChildOfClass("Humanoid") :: Humanoid
    local root=character:FindFirstChild("HumanoidRootPart") :: BasePart
    local created:{Instance}={}
    local function anchor(parent:BasePart,world:Vector3)
        local a=Instance.new("Attachment")
        a.Name="BenchTarget"
        a.Position=parent.CFrame:PointToObjectSpace(world)
        a.Parent=parent
        table.insert(created,a)
        return a
    end
    local function chain(first:string,last:string,parent:BasePart,pos:Vector3,pole:Vector3)
        local a,b=character:FindFirstChild(first),character:FindFirstChild(last)
        if not a or not b then return end
        local ik=Instance.new("IKControl")
        ik.Type=Enum.IKControlType.Position
        ik.ChainRoot=a
        ik.EndEffector=b
        ik.Target=anchor(parent,pos)
        ik.Pole=anchor(root,pole)
        ik.SmoothTime=.018
        if last=="LeftHand" or last=="RightHand" then
            local gripPoint=b:FindFirstChild((last:gsub("Hand","GripAttachment")))
            if gripPoint and gripPoint:IsA("Attachment") then
                ik.EndEffectorOffset=CFrame.new(gripPoint.Position)
            end
            ik.Name=last.."BarGrip"
            ik:AddTag("BenchHandIK")
            ik.SmoothTime=0
        end
        ik.Priority=10
        ik.Parent=hum
        table.insert(created,ik)
    end
    local shaft=bar:FindFirstChild("Shaft") :: BasePart
    local oldRotate=hum.AutoRotate
    local oldPlatform=hum.PlatformStand
    hum.AutoRotate=false
    hum.PlatformStand=true
    root.CFrame=C(0,2.22,-36.56)*CFrame.Angles(0,math.pi,0)*CFrame.Angles(math.pi*.5,0,0)
    for _,sign in {-1,1} do
        local side=if sign==1 then "Left" else "Right"
        chain(side.."UpperArm",side.."Hand",shaft,shaft.CFrame:PointToWorldSpace(V(sign*cfg.gripWidth[grip],0,0)),V(sign*3,1.6,-35.7))
        chain(side.."UpperLeg",side.."Foot",root,V(sign*(1.28+feet*.15),.45,-34.68-feet*.38),V(sign*1.65,2.6,-32.5))
    end
    return function()
        for _,v in created do v:Destroy() end
        if hum.Parent then hum.AutoRotate=oldRotate hum.PlatformStand=oldPlatform end
    end
end
return Equipment