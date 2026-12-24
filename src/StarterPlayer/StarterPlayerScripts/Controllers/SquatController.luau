--!strict
local player=game:GetService("Players").LocalPlayer
local input=game:GetService("UserInputService")
local guiService=game:GetService("GuiService")
local tweens=game:GetService("TweenService")
local remotes=game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local action=remotes:WaitForChild("SquatAction") :: RemoteEvent
local state=remotes:WaitForChild("SquatState") :: RemoteEvent
local mode,weight="Exit",60
local dark,slate,white,soft,red,mint="10141C","2C3544","F2F4F7","AEB9CA","EF3246","59E1B2"
local rgb=Color3.fromHex
local gui=Instance.new("ScreenGui")
gui.Name="SquatUI"
gui.Enabled=false
gui.ResetOnSpawn=false
gui.Parent=player:WaitForChild("PlayerGui")

local function box(parent:Instance,name:string,x:number,y:number,w:number,h:number,color:string,r:number)
    local f=Instance.new("Frame")
    f.Name=name
    f.Position=UDim2.fromOffset(x,y)
    f.Size=UDim2.fromOffset(w,h)
    f.BackgroundColor3=rgb(color)
    f.BorderSizePixel=0
    if r>0 then Instance.new("UICorner",f).CornerRadius=UDim.new(0,r) end
    f.Parent=parent
    return f
end
local function label(parent:Frame,text:string,x:number,y:number,w:number,h:number,size:number,color:string,center:boolean?)
    local l=Instance.new("TextLabel")
    l.BackgroundTransparency=1
    l.Position=UDim2.fromOffset(x,y)
    l.Size=UDim2.fromOffset(w,h)
    l.Text=text
    l.TextColor3=rgb(color)
    l.TextSize=size
    l.Font=if size>=21 then Enum.Font.GothamBlack else Enum.Font.GothamBold
    l.TextXAlignment=if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
    l.Parent=parent
    return l
end
local function bottom(name:string,w:number,h:number)
    local f=box(gui,name,0,0,w,h,dark,12)
    f.AnchorPoint=Vector2.new(.5,1)
    f.Position=UDim2.new(.5,0,1,-14)
    return f
end
local setup=bottom("Loadout",600,128)
box(setup,"Stripe",18,16,4,20,red,2)
label(setup,"Back squat",33,10,206,30,22,white)
label(setup,"←   →    5 kg steps        C    View",305,12,276,28,14,soft).TextXAlignment=Enum.TextXAlignment.Right
local load=label(setup,"",66,47,144,44,25,white,true)
load.Name="Weight"
label(setup,"S   Squat down        W   Stand up        A / D   Balance        Aim for the green depth mark",15,96,570,24,13,soft,true)
local function choose(delta:number)
    if mode~="Setup" then return end
    local nextWeight=math.clamp(weight+delta,20,160)
    if nextWeight==weight then return end
    weight=nextWeight
    load.Text=weight.." kg"
    action:FireServer("Weight",weight)
end
local function button(name:string,text:string,x:number,w:number,accent:boolean,fn:()->())
    local b=Instance.new("TextButton")
    b.Name=name
    b.Text=text
    b.Size=UDim2.fromOffset(w,44)
    b.Position=UDim2.fromOffset(x,47)
    b.BackgroundColor3=rgb(if accent then red else slate)
    b.TextColor3=rgb(white)
    b.TextSize=if w<60 then 22 else 16
    b.Font=Enum.Font.GothamBold
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    b.Activated:Connect(function() if mode=="Setup" then fn() end end)
    b.Parent=setup
end
button("Minus","−",18,46,false,function() choose(-5) end)
button("Plus","+",212,46,false,function() choose(5) end)
button("Start","F    Start set",274,180,true,function() action:FireServer("F",true) end)
button("Cancel","R    Leave",464,118,false,function() action:FireServer("R",true) end)

local stats=box(gui,"Set",16,12,218,112,dark,12)
label(stats,"BACK SQUAT",15,10,186,19,13,soft)
local score=label(stats,"",15,30,194,35,22,white)
score.Name="Score"
local fatigue=label(stats,"",15,66,190,19,12,soft)
local fatigueBar=box(box(stats,"Track",15,91,188,7,slate,3),"Fatigue",0,0,0,7,red,3)
local metrics=box(gui,"Metrics",0,0,218,112,dark,12)
metrics.AnchorPoint=Vector2.new(1,0)
metrics.Position=UDim2.new(1,-16,0,12)
local depth=label(metrics,"",15,10,190,20,13,soft)
local track=box(metrics,"Depth",15,36,188,8,slate,3)
local level=box(track,"Level",0,0,0,8,"72B4FF",3)
local goal=box(track,"Goal",0,-4,3,16,mint,1)
goal.Position=UDim2.new(.88,-1,0,-4)
label(metrics,"A     BACK",15,58,93,21,12,soft)
label(metrics,"FORWARD     D",103,58,100,21,12,soft).TextXAlignment=Enum.TextXAlignment.Right
local line=box(metrics,"Balance",15,86,188,7,slate,3)
box(line,"Stable",61,0,66,7,"28755E",3)
local needle=box(line,"Needle",91,-4,6,15,white,3)
local cue=bottom("Cue",454,90)
local stage=label(cue,"",12,7,430,19,12,soft,true)
local tip=label(cue,"",12,26,430,31,21,mint,true)
local help=label(cue,"",12,59,430,22,13,soft,true)
local scale={}
for _,panel in {setup,stats,metrics,cue} do
    table.insert(scale,Instance.new("UIScale",panel))
end
local function resize()
    local size=gui.AbsoluteSize
    local factor=math.clamp(math.min((size.X-28)/600,size.Y/470),.45,1)
    for _,s in scale do s.Scale=factor end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()

local side=false
local focus=Vector3.new(10.6,2.9,-35.5)
local saved:{camera:Camera,kind:Enum.CameraType,frame:CFrame,fov:number}?=nil
local animation:Tween?=nil
local function show()
    local camera=workspace.CurrentCamera
    if not camera then return end
    if not saved or saved.camera~=camera then
        saved={camera=camera,kind=camera.CameraType,frame=camera.CFrame,fov=camera.FieldOfView}
    end
    if animation then animation:Cancel() end
    camera.CameraType=Enum.CameraType.Scriptable
    local offset=if side then Vector3.new(-8,.7,4) else Vector3.new(-5.6,1.35,7.3)
    animation=tweens:Create(camera,TweenInfo.new(.36,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),
        {CFrame=CFrame.lookAt(focus+offset,focus),FieldOfView=if side then 52 else 50})
    animation:Play()
end
local function restore()
    if animation then animation:Cancel() animation=nil end
    local old=saved
    if old and old.camera==workspace.CurrentCamera then
        old.camera.FieldOfView=old.fov
        old.camera.CFrame=old.frame
        old.camera.CameraType=old.kind
    end
    saved=nil
    side=false
end

local context=Instance.new("InputContext")
context.Name="SquatInput"
context.Enabled=false
context.Priority=3000
context.Sink=true
context.Parent=script
local focused=true
local held:{[string]:boolean}={}
local function release()
    for name in held do action:FireServer(name,false) end
    table.clear(held)
end
local function press(key:string)
    if key=="C" then side=not side show()
    elseif key=="R" then release() action:FireServer("R",true)
    elseif mode=="Setup" then
        if key=="Left" then choose(-5)
        elseif key=="Right" then choose(5)
        elseif key=="F" then action:FireServer("F",true) end
    elseif mode=="Lift" and (key=="S" or key=="W" or key=="A" or key=="D") and not held[key] then
        held[key]=true
        action:FireServer(key,true)
    end
end
for _,key in {Enum.KeyCode.F,Enum.KeyCode.R,Enum.KeyCode.C,Enum.KeyCode.Left,Enum.KeyCode.Right,
    Enum.KeyCode.S,Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.D} do
    local name=key.Name
    local control=Instance.new("InputAction")
    control.Name=name
    control.Type=Enum.InputActionType.Bool
    local binding=Instance.new("InputBinding")
    binding.KeyCode=key
    binding.Parent=control
    control.Parent=context
    control.Pressed:Connect(function()
        if context.Enabled and focused and not input:GetFocusedTextBox() and not guiService.MenuIsOpen then press(name) end
    end)
    control.Released:Connect(function()
        if held[name] then held[name]=nil action:FireServer(name,false) end
    end)
end
input.WindowFocusReleased:Connect(function() focused=false release() end)
input.WindowFocused:Connect(function() focused=true end)
input.TextBoxFocused:Connect(release)
guiService.MenuOpened:Connect(release)
local function close()
    release()
    mode="Exit"
    context.Enabled=false
    gui.Enabled=false
    restore()
end
player.CharacterRemoving:Connect(close)
script.Destroying:Connect(function() close() gui:Destroy() end)
local phases:{[string]:string}={Top="STANDING",Lower="DESCENT",Bottom="BOTTOM",Rise="DRIVE UP",Failed="FAILED"}
state.OnClientEvent:Connect(function(d)
    if d.mode=="Exit" then close() return end
    if mode=="Exit" then show() end
    if mode=="Lift" and d.mode~="Lift" then release() end
    mode=d.mode
    weight=d.weight
    gui.Enabled=true
    if not context.Enabled then context.Enabled=true end
    setup.Visible=mode=="Setup"
    stats.Visible=not setup.Visible
    metrics.Visible=not setup.Visible
    cue.Visible=not setup.Visible
    if setup.Visible then load.Text=weight.." kg" return end
    score.Text=string.format("%d kg    ×    %d %s",weight,d.reps,if d.reps==1 then "rep" else "reps")
    fatigue.Text=string.format("FATIGUE    %d%%",math.round(d.fatigue*100))
    fatigueBar.Size=UDim2.fromScale(math.clamp(d.fatigue,0,1),1)
    depth.Text=if d.qualified then "DEPTH    /    REACHED" else string.format("DEPTH    %d%%",math.round(d.depth*100))
    depth.TextColor3=rgb(if d.qualified then mint else soft)
    level.Size=UDim2.fromScale(math.clamp(d.depth,0,1),1)
    level.BackgroundColor3=rgb(if d.qualified then mint else "72B4FF")
    local tilt=math.clamp(d.tilt or 0,-1,1)
    needle.Position=UDim2.fromOffset(91+tilt*91,-4)
    needle.BackgroundColor3=rgb(if math.abs(tilt)>.35 then red else white)
    tip.TextColor3=rgb(if mode=="Fail" then red else mint)
    if mode=="Fail" then
        stage.Text="FAILED    /    SAFETY BARS"
        tip.Text=d.failure
        help.Text="The rack will reset automatically"
    elseif mode=="Rack" then
        stage.Text="SET FINISHED"
        tip.Text="Returning bar to rack"
        help.Text=""
    else
        stage.Text=phases[d.phase] or "BACK SQUAT"
        tip.Text=d.hint
        help.Text="S   Lower     W   Rise     A / D   Balance     C   View     R   Exit"
    end
end)
