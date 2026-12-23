--!strict
local Input=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local Controller={}
local focused=true
local captured=false
local priorBehavior=Enum.MouseBehavior.Default
local priorIcon=true
local function release()
    if not captured then return end
    captured=false
    Run:UnbindFromRenderStep("IronBenchMouse")
    Input.MouseBehavior=priorBehavior
    Input.MouseIconEnabled=priorIcon
end
function Controller.track(active:boolean,onMove:(number)->())
    if not active or not focused or Gui.MenuIsOpen or Input:GetFocusedTextBox() then
        release()
        return
    end
    if captured then return end
    captured=true
    priorBehavior=Input.MouseBehavior
    priorIcon=Input.MouseIconEnabled
    local sum,elapsed=0,0
    local lastX:number?=nil
    local skip=true
    Run:BindToRenderStep("IronBenchMouse",Enum.RenderPriority.Camera.Value+1,function(dt)
        if not focused or Gui.MenuIsOpen or Input:GetFocusedTextBox() then release() return end
        Input.MouseBehavior=Enum.MouseBehavior.LockCenter
        Input.MouseIconEnabled=false
        if skip then skip=false return end
        local dx=Input:GetMouseDelta().X
        -- Only compare consecutive position-only frames in Studio.
        -- LockCenter can recenter the cursor after capture or a real delta.
        if dx==0 and Run:IsStudio() then
            local x=Input:GetMouseLocation().X
            if lastX and x>=0 then
                local travel=x-lastX
                if math.abs(travel)<=70 then dx=travel end
            end
            lastX=if x>=0 then x else nil
        else
            lastX=nil
        end
        sum=math.clamp(sum+dx,-40,40)
        elapsed+=dt
        if elapsed>=1/30 then
            if math.abs(sum)>=.1 then onMove(sum) end
            sum=0
            elapsed=0
        end
    end)
end
function Controller.bind(parent:Instance,onKey:(string,boolean)->())
    local context=Instance.new("InputContext")
    context.Name="BenchInput"
    context.Enabled=false
    context.Priority=3000
    context.Sink=true
    context.Parent=parent
    for _,key in {Enum.KeyCode.F,Enum.KeyCode.S,Enum.KeyCode.W,Enum.KeyCode.R,
        Enum.KeyCode.Q,Enum.KeyCode.E,Enum.KeyCode.H,Enum.KeyCode.C,
        Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.LeftShift} do
        local action=Instance.new("InputAction")
        local name=if key==Enum.KeyCode.LeftShift then "Shift" else key.Name
        action.Name=name
        action.Type=Enum.InputActionType.Bool
        local bind=Instance.new("InputBinding")
        bind.KeyCode=key
        bind.Parent=action
        if name=="Shift" then
            local right=Instance.new("InputBinding")
            right.KeyCode=Enum.KeyCode.RightShift
            right.Parent=action
        end
        action.Parent=context
        action.Pressed:Connect(function()
            if focused and not Gui.MenuIsOpen and not Input:GetFocusedTextBox() and context.Enabled then onKey(name,true) end
        end)
        action.Released:Connect(function()
            if context.Enabled then onKey(name,false) end
        end)
    end
    local function reset()
        release()
        if context.Enabled then
            for _,name in {"W","S","Q","E","Shift"} do onKey(name,false) end
        end
    end
    Input.WindowFocusReleased:Connect(function() focused=false reset() end)
    Input.WindowFocused:Connect(function() focused=true end)
    Input.TextBoxFocused:Connect(reset)
    Gui.MenuOpened:Connect(reset)
    script.Destroying:Connect(release)
    return context
end
return Controller