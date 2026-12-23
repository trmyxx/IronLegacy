--!strict
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local event=game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("AthleteState") :: RemoteEvent
local ui=require(script.Parent:WaitForChild("AthleteUI"))
local function send(key:string,x:any?,y:any?)
    event:FireServer(key,x,y)
end
local toggle,receive=ui.start(send)
event.OnClientEvent:Connect(receive)
local context=Instance.new("InputContext")
context.Name="AthleteInput"
context.Priority=2020
context.Enabled=true
context.Parent=script.Parent
local action=Instance.new("InputAction")
action.Name="ToggleAthlete"
action.Type=Enum.InputActionType.Bool
local key=Instance.new("InputBinding")
key.KeyCode=Enum.KeyCode.P
key.Parent=action
action.Parent=context
action.Pressed:Connect(function()
    if not Gui.MenuIsOpen and not Input:GetFocusedTextBox() then toggle() end
end)
send("Read")