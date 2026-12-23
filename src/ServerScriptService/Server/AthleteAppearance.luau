--!strict
-- Derive each adjustment from the avatar's original measurements, never from the previous pump.
local Tween=game:GetService("TweenService")
local Appearance={}
-- Store the baseline on the rig so Lua GC cannot discard it between updates.
local baseValue="IronOriginalValue"
local baseSize="IronOriginalSize"
local palette={Color3.fromHex("F34D60"),Color3.fromHex("79BFFF")}
local function source(item:Instance,value:any):any
    local before=item:GetAttribute(baseValue)
    if before==nil then
        item:SetAttribute(baseValue,value)
        return value
    end
    return before
end
local function effect(g:any):number
    return math.clamp((g.mass-20)*.004+g.pump*.0012,0,.21)
end
local function shape(c:Model,name:string,dx:number,dy:number,dz:number)
    local part=c:FindFirstChild(name)
    if not part or not part:IsA("BasePart") then return end
    local start=part:GetAttribute(baseSize) or part.Size
    if part:GetAttribute(baseSize)==nil then part:SetAttribute(baseSize,start) end
    local target=start*Vector3.new(1+dx,1+dy,1+dz)
    if (target-part.Size).Magnitude>.0004 then
        Tween:Create(part,TweenInfo.new(.32,Enum.EasingStyle.Sine),{Size=target}):Play()
    end
end
function Appearance.apply(c:Model,s:any)
    local hum=c:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health<=0 then return end
    local b=s.body
    local tint=palette[b.look]
    for _,item in c:GetChildren() do
        if item:IsA("Clothing") then
            local before=source(item,item.Color3)
            item.Color3=tint or before
        elseif item:IsA("Accessory") then
            local kind=item.AccessoryType
            if kind~=Enum.AccessoryType.Hair and kind~=Enum.AccessoryType.Face then continue end
            local hide=if kind==Enum.AccessoryType.Hair then b.hair==1 else b.face==1
            for _,p in item:GetDescendants() do
                if p:IsA("BasePart") then
                    local before=source(p,p.Transparency)
                    p.Transparency=if hide then 1 else before
                end
            end
        elseif item:IsA("BasePart") and item.Name=="Head" then
            local face=item:FindFirstChildWhichIsA("Decal")
            if face then
                local before=source(face,face.Transparency)
                face.Transparency=if b.face==1 then 1 else before
            end
        elseif item:IsA("BasePart") and (item.Name=="UpperTorso" or item.Name=="LowerTorso") then
            local before=source(item,item.Color)
            item.Color=tint or before
        end
    end
    if hum.RigType~=Enum.HumanoidRigType.R15 then return end
    local height=hum:FindFirstChild("BodyHeightScale")
    if height and height:IsA("NumberValue") and hum.AutomaticScalingEnabled then
        local base:number=source(height,height.Value)
        local target=base*(1+.025*b.height)
        if math.abs(height.Value-target)>.0001 then
            -- Roblox recalculates the R15 rig and accessory offsets when the scale changes.
            for _,p in c:GetChildren() do
                local original=p:GetAttribute(baseSize)
                if p:IsA("BasePart") and original then
                    p.Size=original
                    p:SetAttribute(baseSize,nil)
                end
            end
            height.Value=target
        end
    end
    local g=s.groups
    local chest,back,shoulder=effect(g[1]),effect(g[2]),effect(g[3])
    local arms,forelegs=.35*effect(g[4])+.65*effect(g[5]),effect(g[7])
    local bulk=.029*b.build
    local h=if height and hum.AutomaticScalingEnabled then 0 else .016*b.height
    shape(c,"UpperTorso",bulk+.033*b.shoulders+.35*shoulder+.37*back+.28*chest,h,bulk+.72*chest+.28*back)
    shape(c,"LowerTorso",bulk*.8+.52*effect(g[8]),h,bulk+effect(g[8]))
    for _,side in {"Left","Right"} do
        local reach=h+.014*b.arms
        local length=h+.013*b.legs
        shape(c,side.."UpperArm",bulk+.68*arms+.32*shoulder,reach,bulk+arms)
        shape(c,side.."LowerArm",bulk*.6+effect(g[6]),reach,bulk*.6+effect(g[6]))
        shape(c,side.."UpperLeg",bulk+forelegs,length,bulk+forelegs)
        shape(c,side.."LowerLeg",bulk*.6+forelegs*.6,length,bulk*.6+forelegs*.6)
    end
end
return Appearance