--!strict
-- Resolve the remaining IK error in joint space after animation, before physics.
-- Only a station with server-created grip targets can activate this layer.
local Run=game:GetService("RunService")
local Tags=game:GetService("CollectionService")
local grip={}
local function segment(origin:Vector3,finish:Vector3,startLocal:Vector3,endLocal:Vector3)
    local bone=(endLocal-startLocal).Unit
    local direction=(finish-origin).Unit
    local axis=bone:Cross(direction)
    local angle=math.acos(math.clamp(bone:Dot(direction),-1,1))
    local rot=if axis.Magnitude>.0001 then CFrame.fromAxisAngle(axis.Unit,angle) else CFrame.identity
    -- Split any small reach excess between the two joint anchors.
    return CFrame.new((origin+finish)*.5)*rot*CFrame.new(-(startLocal+endLocal)*.5)
end
local function bind(character:Model,side:string,ik:IKControl)
    local leg=ik:HasTag("SquatFootIK")
    local hand=character:FindFirstChild(side..(if leg then "Foot" else "Hand"))
    local palm=hand and hand:FindFirstChild(side.."GripAttachment")
    local target=ik.Target
    local root=character:FindFirstChild("HumanoidRootPart")
    if not (root and root:IsA("BasePart") and hand and hand:IsA("BasePart")
        and target and target:IsA("Attachment")) then return end
    if not leg and not (palm and palm:IsA("Attachment")) then return end
    local offset=if palm and palm:IsA("Attachment") then palm.Position else Vector3.zero
    type JointData={joint: AnimationConstraint | Motor6D,origin:CFrame,tip:CFrame,inv:CFrame,base:CFrame,frame:CFrame}
    local joints:{JointData}={}
    local chain=if leg then {"Root",side.."Hip",side.."Knee",side.."Ankle"}
        else {"Root","Waist",side.."Shoulder",side.."Elbow",side.."Wrist"}
    for _,name in chain do
        local j=character:FindFirstChild(name,true)
        if not j or not (j:IsA("AnimationConstraint") or j:IsA("Motor6D")) then return end
        local a,b
        if j:IsA("AnimationConstraint") then
            if not j.Attachment0 or not j.Attachment1 then return end
            a=j.Attachment0.CFrame
            b=j.Attachment1.CFrame
        else
            a=j.C0
            b=j.C1
        end
        table.insert(joints,{joint=j,origin=a,tip=b,inv=b:Inverse(),base=CFrame.identity,frame=CFrame.identity})
    end
    local function reset()
        for i=#joints-2,#joints do
            local part=joints[i]
            if part.joint.Parent then part.joint.Transform=part.base end
        end
    end
    local applied=false
    local count=#joints
    local upper,fore,wrist=joints[count-2],joints[count-1],joints[count]
    local l1=(fore.origin.Position-upper.tip.Position).Magnitude
    local l2=(wrist.origin.Position-fore.tip.Position).Magnitude
    if math.min(l1,l2)<.05 then return end
    local sign=if side=="Left" then 1 else -1
    local squat=ik:HasTag("SquatHandIK")
    ik.Enabled=false
    local before=Run.PreAnimation:Connect(function()
        if applied then reset() applied=false end
    end)
    local after=Run.PreSimulation:Connect(function()
        if not target.Parent or not hand.Parent or not root.Parent or not ik.Parent then return end
        local result=root.CFrame
        for _,part in joints do
            if not part.joint.Parent then return end
            part.base=part.joint.Transform
            part.frame=result*part.origin
            result=part.frame*part.base*part.inv
        end
        local shaft=target.Parent :: BasePart
        local gripRotation=shaft.CFrame.Rotation*CFrame.Angles(0,sign*math.pi/2,0)*CFrame.Angles(math.pi,0,0)
        local handFrame=if leg then target.WorldCFrame else CFrame.new(target.WorldPosition)*gripRotation*CFrame.new(-offset)
        local shoulder=upper.frame.Position
        local joint=(handFrame*wrist.tip).Position
        local ray=joint-shoulder
        local d=ray.Magnitude
        if d<.05 or d>4 then return end
        local pole=if leg then Vector3.new(sign*.24,.22,1)
            elseif squat then Vector3.new(sign*.35,-1,-.65) else Vector3.new(sign*.96,-.48,.90)
        local bend=ray.Unit:Cross(pole):Cross(ray.Unit)
        if bend.Magnitude<.001 then return end
        local along=math.clamp((l1*l1-l2*l2+d*d)/(2*d),.02,d)
        if d>l1+l2 then along=d*l1/(l1+l2) end
        local elbow=shoulder+ray.Unit*along+bend.Unit*math.sqrt(math.max(0,l1*l1-along*along))
        local a=segment(shoulder,elbow,upper.tip.Position,fore.origin.Position)
        local b=segment(elbow,joint,fore.tip.Position,wrist.origin.Position)
        upper.joint.Transform=upper.frame:ToObjectSpace(a*upper.tip)
        fore.joint.Transform=(a*fore.origin):ToObjectSpace(b*fore.tip)
        wrist.joint.Transform=(b*wrist.origin):ToObjectSpace(handFrame*wrist.tip)
        applied=true
    end)
    return function()
        if ik.Parent then ik.Enabled=true end
        before:Disconnect()
        after:Disconnect()
        if applied then reset() end
    end
end
function grip.start()
    local active:{[Instance]:()->()}={}
    local function connect(object:Instance)
        if not object:IsA("IKControl") then return end
        local side=if object.Name:sub(1,4)=="Left" then "Left" else "Right"
        -- Instances may arrive on different simulation frames when streaming.
        for _=1,30 do
            if active[object] or not object:IsDescendantOf(workspace) then return end
            local character=object:FindFirstAncestorOfClass("Model")
            if character and character:IsA("Model") then
                local release=bind(character,side,object)
                if release then
                    active[object]=release
                    return
                end
            end
            task.wait(.1)
        end
    end
    for _,tag in {"BenchHandIK","SquatHandIK","SquatFootIK"} do
        Tags:GetInstanceAddedSignal(tag):Connect(connect)
        Tags:GetInstanceRemovedSignal(tag):Connect(function(object)
            local release=active[object]
            if release then
                active[object]=nil
                release()
            end
        end)
        for _,ik in Tags:GetTagged(tag) do task.spawn(connect,ik) end
    end
end
return grip