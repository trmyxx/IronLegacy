--!strict
local Tweens=game:GetService("TweenService")
local camera=workspace.CurrentCamera
local C={}
local mode=""
local oldFov=70
local oldType=Enum.CameraType.Custom
local tween:Tween?=nil
local V=Vector3.new
function C.show(view:string)
    if mode==view then return end
    if tween then tween:Cancel() end
    if view=="" then
        camera.CameraType=oldType
        camera.FieldOfView=oldFov
    else
        if mode=="" then oldFov=camera.FieldOfView oldType=camera.CameraType end
        camera.CameraType=Enum.CameraType.Scriptable
        local pos,look,fov=V(6.8,6.15,-24.3),V(-1.65,3.34,-36.6),47
        if view=="Lift" then
            pos,look,fov=V(4.4,7.3,-26.1),V(0,2.58,-36.5),45
        elseif view=="Side" then
            pos,look,fov=V(10.2,6.9,-30.2),V(0,2.35,-36.3),43
        end
        tween=Tweens:Create(camera,TweenInfo.new(.48,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),
            {CFrame=CFrame.lookAt(pos,look),FieldOfView=fov})
        tween:Play()
    end
    mode=view
end
return C