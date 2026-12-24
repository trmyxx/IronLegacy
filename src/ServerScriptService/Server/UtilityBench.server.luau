-- A single shared hinge drives the seat back and its telescopic support.
local bay = workspace:WaitForChild("Gym"):WaitForChild("ForgeWings")
local bench = bay:WaitForChild("U03")
local pad = bay:WaitForChild("Backrest")
local hinge = bench.Hinge
local prompt = hinge.Adjust
local angles = {0, 15, 30, 45, 60, 75}
local index = 3
local zero = CFrame.new(hinge.Position)
local function adjust(angle: number)
    pad:PivotTo(zero * CFrame.Angles(math.rad(angle), 0, 0))
    local a,b = bench.Anchor.Position, pad.Socket.Position
    bench.Strut.Size = Vector3.new(.24,.23,(a-b).Magnitude)
    bench.Strut.CFrame = CFrame.lookAt((a+b)*.5,b)
end
local busy = false
prompt.Triggered:Connect(function(player)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    if busy or not hum or hum.Health<=0 or not root or player:GetAttribute("AtBench") then return end
    if (root.Position-hinge.Position).Magnitude>prompt.MaxActivationDistance+1 then return end
    busy = true
    prompt.Enabled = false
    local previous = angles[index]
    index = index%#angles+1
    local nextAngle = angles[index]
    for n=1,12 do
        local alpha = .5-.5*math.cos(n*math.pi/12)
        adjust(previous+(nextAngle-previous)*alpha)
        task.wait(.028)
    end
    prompt.ObjectText = "U-03   /   "..nextAngle.."°"
    prompt.Enabled = true
    busy = false
end)
