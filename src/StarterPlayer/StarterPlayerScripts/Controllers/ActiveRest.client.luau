-- A floor shortcut for the existing server-validated Active rest action.
local player = game:GetService("Players").LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("Remotes"):WaitForChild("AthleteState")
local prompts = game:GetService("ProximityPromptService")
local shown, readyAt, pending = nil, 0, 0
local function refresh()
    if not shown or not shown.Parent then return end
    local remaining = math.ceil(readyAt-time())
    shown.ActionText = if remaining>0 then "Rest ready in "..remaining.."s" else "Active rest   +25s"
end
event.OnClientEvent:Connect(function(key, profile)
    if key~="Profile" then return end
    readyAt = time()+(profile.nextRest or 0)
    refresh()
end)
prompts.PromptShown:Connect(function(prompt)
    if prompt.Name~="ForgeRest" then return end
    shown = prompt
    refresh()
    event:FireServer("Read")
    while shown==prompt and prompt.Parent do
        task.wait(.4)
        refresh()
    end
end)
prompts.PromptHidden:Connect(function(prompt)
    if shown==prompt then shown=nil end
end)
prompts.PromptTriggered:Connect(function(prompt, who)
    if prompt.Name~="ForgeRest" or who~=player or player:GetAttribute("AtBench") then return end
    if time()<readyAt or time()<pending then return end
    pending = time()+.75
    event:FireServer("Rest")
end)
