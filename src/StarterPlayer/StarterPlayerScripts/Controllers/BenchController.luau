--!strict
local RS=game:GetService("ReplicatedStorage")
local controls=require(script.Parent:WaitForChild("InputController"))
local camera=require(script.Parent:WaitForChild("CameraController"))
local ui=require(script.Parent:WaitForChild("WorkoutUI"))
local cfg=require(RS:WaitForChild("Shared"):WaitForChild("BenchConfig"))
local remotes=RS:WaitForChild("Remotes")
local action=remotes:WaitForChild("BenchAction") :: RemoteEvent
local state=remotes:WaitForChild("BenchState") :: RemoteEvent
require(script.Parent:WaitForChild("BarGripController")).start()
local data:{any}={"Exit"}
local side,hints=false,true
local step=1
local gains={0.75,1,1.25}
local sensitivity=2
local function show()
    local mode=data[1]
    camera.show(if mode=="Exit" then "" elseif mode=="Setup" then "Setup" elseif side then "Side" else "Lift")
end
local function send(key:string,value:any?)
    if data[1]=="Exit" then return end
    if key=="C" then side=not side show()
    elseif key=="H" then hints=not hints
    elseif key=="Sensitivity" then
        if data[1]=="Setup" then sensitivity=sensitivity%#gains+1 end
    elseif key=="Step" then step=step%#cfg.steps+1
    elseif key=="Plus" or key=="Minus" then
        local nextWeight=math.clamp(data[2]+(if key=="Plus" then 1 else -1)*cfg.steps[step],cfg.minWeight,cfg.maxWeight)
        data[2]=nextWeight
        action:FireServer("Weight",nextWeight)
    else action:FireServer(key,value) end
end
local update=ui.build(send)
local function balance(dx:number)
    action:FireServer("Mouse",math.clamp(dx*gains[sensitivity],-40,40))
end
local context=controls.bind(script.Parent,function(key:string,down:boolean)
    if (key=="Q" or key=="E") and (data[1]~="Brace" or (down and data[23]>0)) then return end
    if not down and data[1]~="Lift" and data[1]~="Brace" then return end
    if not down and (key=="C" or key=="H" or key=="R") then return end
    if key=="Left" or key=="Right" then
        if down and data[1]=="Setup" then send(if key=="Left" then "Minus" else "Plus",nil) end
        return
    end
    send(key,down)
end)
state.OnClientEvent:Connect(function(...)
    data={...}
    local enabled=data[1]~="Exit"
    if context.Enabled~=enabled then context.Enabled=enabled end
    if not enabled then side=false end
    show()
    controls.track(data[1]=="Lift" or (data[1]=="Brace" and data[23]>0),balance)
    update(data,cfg.steps[step],hints,gains[sensitivity])
end)