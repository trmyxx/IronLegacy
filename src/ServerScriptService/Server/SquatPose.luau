--!strict
-- Feet stay on the platform while the hips travel back and down.
local Pose={}
local C=CFrame.new
local angle=CFrame.Angles

function Pose.bind(station:Model,character:Model)
    local bar=station:FindFirstChild("Bar") :: Model
    local shaft=bar.PrimaryPart :: BasePart
    local base=station:FindFirstChild("Use") :: BasePart
    local root=character:FindFirstChild("HumanoidRootPart") :: BasePart
    local hum=character:FindFirstChildOfClass("Humanoid") :: Humanoid
    local platform=station:GetPivot()
    local standing=math.clamp(hum.HipHeight+root.Size.Y*.5,2.7,3.8)
    local scale=standing/3.15
    local previousAuto,previousPlatform=hum.AutoRotate,hum.PlatformStand
    local created:{Instance}={}
    local function anchor(parent:BasePart,at:CFrame)
        local attachment=Instance.new("Attachment")
        attachment.Name="SquatTarget"
        attachment.CFrame=parent.CFrame:ToObjectSpace(at)
        attachment.Parent=parent
        table.insert(created,attachment)
        return attachment
    end
    local function link(side:string,arm:boolean,sign:number)
        local first=character:FindFirstChild(side..(if arm then "UpperArm" else "UpperLeg"))
        local last=character:FindFirstChild(side..(if arm then "Hand" else "Foot"))
        if not first or not last or not last:IsA("BasePart") then return end
        local ik=Instance.new("IKControl")
        ik.Name=side..(if arm then "SquatGrip" else "SquatFoot")
        ik.ChainRoot=first
        ik.EndEffector=last
        ik.SmoothTime=0
        ik.Priority=15
        if arm then
            ik.Type=Enum.IKControlType.Position
            ik.Target=anchor(shaft,shaft.CFrame*C(sign*1.77,0,0))
            local grip=last:FindFirstChild(side.."GripAttachment")
            if grip and grip:IsA("Attachment") then ik.EndEffectorOffset=C(grip.Position) end
            ik.Pole=anchor(root,root.CFrame*C(-sign*2.1,-1.1,1.3))
            ik:AddTag("SquatHandIK")
        else
            ik.Type=Enum.IKControlType.Transform
            ik.Target=anchor(base,platform*C(sign*.85,.11+last.Size.Y*.5,.23)*angle(0,math.pi+sign*.2,0))
            ik.Pole=anchor(base,platform*C(sign*1.32,1.28,2.9))
            ik:AddTag("SquatFootIK")
        end
        ik.Parent=hum
        table.insert(created,ik)
    end
    local function move(depth:number,tilt:number,step:number)
        local flex=depth*(1.25-.25*depth)
        local lean=.06+.52*flex+.24*tilt
        local hip=platform*C(0,.1+standing-(standing-1.62)*depth,-.70*flex+.22*tilt-.76*(1-step))
        root.CFrame=hip*angle(lean,0,0)*angle(0,math.pi,0)
        local support=hip*angle(lean,0,0)*C(0,1.02*scale,-.47*scale)
        bar:PivotTo(C(support.Position))
    end
    hum.AutoRotate=false
    hum.PlatformStand=true
    move(0,0,0)
    for _,side in {"Left","Right"} do
        local sign=if side=="Left" then 1 else -1
        link(side,false,sign)
        link(side,true,sign)
    end
    local function clear()
        for _,item in created do item:Destroy() end
        if hum.Parent then
            hum.AutoRotate=previousAuto
            hum.PlatformStand=previousPlatform
        end
    end
    return {move=move,clear=clear}
end
return Pose
