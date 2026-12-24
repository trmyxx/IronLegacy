--!strict
local Tween=game:GetService("TweenService")
local player=game:GetService("Players").LocalPlayer
local UI={}
local white,soft,panel,slate,night,red,mint,amber="F5F7FB","A7B4C7","191F2C","2B3546","10151F","EE344C","61DFB6","FFBE62"
local rgb=Color3.fromHex
local function place(t:GuiObject,parent:Instance,name:string,x:number,y:number,w:number,h:number,bg:string?)
    t.Name=name
    t.Size=UDim2.fromOffset(w,h)
    t.Position=UDim2.fromOffset(x,y)
    t.BorderSizePixel=0
    if bg then
        t.BackgroundColor3=rgb(bg)
        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,math.min(10,h/2))
        c.Parent=t
    else t.BackgroundTransparency=1 end
    t.Parent=parent
end
local function box(p:Instance,n:string,x:number,y:number,w:number,h:number,bg:string?)
    local f=Instance.new("Frame")
    place(f,p,n,x,y,w,h,bg)
    return f
end
local function label(p:Instance,v:string,x:number,y:number,w:number,h:number,size:number,col:string?,align:string?)
    local t=Instance.new("TextLabel")
    place(t,p,"Label",x,y,w,h,nil)
    t.Text=v
    t.Font=if size>=22 then Enum.Font.GothamBlack else Enum.Font.GothamBold
    t.TextSize=size
    t.TextColor3=rgb(col or white)
    t.TextXAlignment=if align=="R" then Enum.TextXAlignment.Right elseif align=="C" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
    return t
end
local function button(p:Instance,v:string,x:number,y:number,w:number,h:number,bg:string,fn:(()->())?)
    local t=Instance.new("TextButton")
    place(t,p,v,x,y,w,h,bg)
    t.Font=Enum.Font.GothamBold
    t.TextSize=14
    t.TextColor3=rgb(white)
    t.Text=v
    if fn then t.Activated:Connect(fn) end
    return t
end
local function bar(p:Instance,x:number,y:number,w:number,value:number,col:string)
    local t=box(p,"Track",x,y,w,6,slate)
    if value>0 then box(t,"Value",0,0,math.clamp(w*value/100,4,w),6,col) end
end
local function pct(v:number):string return string.format("%d%%",math.round(v)) end
local function n(v:number):string return string.format("%.2f",v) end
local function timeLabel(v:number):string return string.format("%02d:%02d",math.floor(v/60),v%60) end
local function recoveryLabel(seconds:number?):string
    if not seconds or seconds<0 then return "—" end
    return if seconds==0 then "Ready" else timeLabel(seconds)
end
local function overview(p:Frame,d:any,send:any)
    local hero=box(p,"Readiness",0,0,262,348,panel)
    label(hero,"TRAINING READINESS",20,18,224,20,12,soft)
    local col=if d.readiness>65 then mint else amber
    label(hero,pct(d.readiness),18,40,220,64,48,col)
    bar(hero,20,115,222,d.readiness,col)
    for i,row in {{"Fatigue",pct(d.fatigue)},{"Overload",pct(d.overload)},{"Rest since attempt",if d.hasAttempt then timeLabel(d.rest) else "—"}} do
        label(hero,row[1],20,112+36*i,148,24,14,soft)
        label(hero,row[2],160,112+36*i,82,24,15,white,"R")
    end
    label(hero,"Full recovery",20,256,142,24,14,soft)
    label(hero,recoveryLabel(d.recoverySeconds),156,256,86,24,15,mint,"R")
    local cool=d.nextRest>0
    button(hero,if cool then "Rest available in  "..d.nextRest.."s" else "Active rest    +25s",18,284,226,44,if cool then slate else red,function()
        if not cool then send("Rest") end
    end)
    for i,row in {{"BODY MASS",n(d.weight).." kg"},{"MUSCLE MASS",n(d.mass).." kg"},{"TOTAL REPS",tostring(d.reps)}} do
        local c=box(p,"Stat",278+(i-1)*174,0,162,93,panel)
        label(c,row[1],14,13,140,22,11,soft)
        label(c,row[2],14,38,140,38,23)
    end
    local metrics=box(p,"Metrics",278,108,510,240,panel)
    for i,row in {
        {"Strength",d.strength},{"Endurance",d.endurance},{"Coordination",d.coordination},{"Grip",d.grip},
        {"Power",d.power},{"Stability",d.stability},{"Bench technique",d.technique},{"Squat technique",d.squatTechnique},{"Body awareness",d.awareness}} do
        local x,y=18+((i-1)%2)*250,5+math.floor((i-1)/2)*46
        label(metrics,tostring(row[1]),x,y,165,28,14)
        local v=row[2] :: number
        label(metrics,n(v),x+158,y,64,28,14,soft,"R")
        bar(metrics,x,y+29,222,v,if i>=7 then mint else red)
    end
    label(metrics,string.format("Bench  %d    /    Squat  %d",d.reps-d.squatReps,d.squatReps),268,189,222,32,14,mint)
end
local function groups(p:Frame,d:any,selected:number,choose:any)
    for i,g in d.groups do
        local hot=i==selected
        local b=button(p,g.name,0,(i-1)*44,194,39,if hot then red else panel,function() choose(i) end)
        b.TextXAlignment=Enum.TextXAlignment.Left
        b.Text="    "..g.name
        label(b,pct(g.fatigue),105,0,74,39,13,if hot then white elseif g.fatigue>30 then amber else soft,"R")
    end
    local g=d.groups[selected]
    local board=box(p,"Detail",208,0,580,348,panel)
    label(board,string.upper(g.name),20,12,265,35,23)
    label(board,"PUMP   "..pct(g.pump).."     /     FATIGUE   "..pct(g.fatigue),260,12,300,35,12,mint,"R")
    local cols={{"STR","strength"},{"MASS","mass"},{"END","endurance"},{"FAT","fatigue"},{"REC","recovery"},{"ACT","activation"},{"STAB","stability"}}
    label(board,"MUSCLE",20,59,130,20,11,soft)
    for i,col in cols do
        label(board,col[1],137+(i-1)*61,59,59,20,11,soft,"R")
    end
    for j,m in g.parts do
        local y=84+(j-1)*32
        label(board,m.name,20,y,141,25,13)
        for i,col in cols do
            label(board,if i==4 then pct(m[col[2]]) else n(m[col[2]]),137+(i-1)*61,y,59,25,13,if i==4 then amber else white,"R")
        end
    end
    label(board,"Strength   /   Mass   /   Endurance   /   Fatigue   /   Recovery   /   Activation   /   Stability",20,308,546,30,11,soft)
end
local function avatar(p:Instance)
    local c=player.Character
    if not c or not c.PrimaryPart then return end
    local frame=Instance.new("ViewportFrame")
    place(frame,p,"Current avatar",0,0,254,286,nil)
    frame.Ambient=Color3.fromRGB(187,193,210)
    frame.LightColor=Color3.fromRGB(255,245,241)
    frame.LightDirection=Vector3.new(-1,-1,-1)
    local world=Instance.new("WorldModel")
    world.Parent=frame
    local old=c.Archivable
    c.Archivable=true
    local clone=c:Clone()
    c.Archivable=old
    if not clone then return end
    for _,v in clone:GetDescendants() do
        if v:IsA("LuaSourceContainer") or v:IsA("Tool") then v:Destroy()
        elseif v:IsA("BasePart") then v.LocalTransparencyModifier=0 end
    end
    clone:PivotTo(CFrame.Angles(0,math.rad(155),0))
    clone.Parent=world
    local cam=Instance.new("Camera")
    cam.FieldOfView=31
    cam.CFrame=CFrame.lookAt(Vector3.new(0,.65,11.7),Vector3.new(0,0,0))
    cam.Parent=frame
    frame.CurrentCamera=cam
end
local function build(p:Frame,d:any,send:any)
    local portrait=box(p,"Portrait",0,0,254,348,panel)
    avatar(portrait)
    label(portrait,"CURRENT BUILD",0,285,254,20,11,soft,"C")
    label(portrait,n(d.weight).." kg   /   "..pct(100*d.levers.rom).." travel",0,304,254,28,15,mint,"C")
    local draft=table.clone(d.body) :: {[string]:number}
    local fields={{"Height","height"},{"Frame","build"},{"Arm length","arms"},{"Leg length","legs"},{"Shoulders","shoulders"},{"Kit tint","look"},{"Hair","hair"},{"Face details","face"}}
    local text={{"Short","Low","Standard","Tall","Very tall"},{"Light","Slim","Standard","Solid","Heavy"},{"Shortest","Short","Standard","Long","Longest"},{"Shortest","Short","Standard","Long","Longest"},{"Narrow","Slim","Standard","Broad","Wide"},{"Avatar","Crimson","Ice blue"},{"Avatar","Hidden"},{"Avatar","Hidden"}}
    local refresh:{()->()}={}
    for i,row in fields do
        local x,y=270+((i-1)%2)*264,math.floor((i-1)/2)*72
        local key=row[2]
        local low=if i<=5 then -2 else 0
        local count=#text[i]
        label(p,row[1],x,y,245,18,12,soft)
        local value=label(p,"",x+40,y+22,174,36,15,white,"C")
        local function cycle(inc:number)
            draft[key]=(draft[key]-low+inc)%count+low
            value.Text=text[i][draft[key]-low+1]
        end
        button(p,"−",x,y+22,39,36,slate,function() cycle(-1) end)
        button(p,"+",x+215,y+22,39,36,slate,function() cycle(1) end)
        refresh[i]=function() cycle(0) end
        cycle(0)
    end
    button(p,"Reset",270,302,126,46,slate,function()
        for k in draft do draft[k]=0 end
        for _,fn in refresh do fn() end
    end)
    button(p,"Apply build",410,302,378,46,red,function() send("Build",draft) end)
end
function UI.start(send:any)
    local gui=Instance.new("ScreenGui")
    gui.Name="AthleteUI"
    gui.ResetOnSpawn=false
    gui.DisplayOrder=12
    gui.Parent=player:WaitForChild("PlayerGui")
    local chip=button(gui,"P    ATHLETE",0,0,218,46,night,nil)
    chip.Name="OpenAthlete"
    chip.Position=UDim2.new(1,-238,1,-65)
    local shade=box(gui,"Shade",0,0,1,1,"050811")
    shade.Size=UDim2.fromScale(1,1)
    shade.BackgroundTransparency=.37
    shade.Visible=false
    local main=box(shade,"Dashboard",0,0,836,526,night)
    main.AnchorPoint=Vector2.new(.5,.5)
    main.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale")
    scale.Parent=main
    local function resize()
        local a=shade.AbsoluteSize
        scale.Scale=math.min(1.08,(a.X-30)/836,(a.Y-22)/526)
    end
    shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    label(main,"ATHLETE",24,13,198,40,26)
    label(main,"IRON  /  LEGACY",171,14,195,40,13,red)
    local state=label(main,"",380,14,364,40,13,mint,"R")
    local body=box(main,"Content",24,128,788,348,nil)
    local footer=label(main,"",24,483,786,30,13,soft)
    local toast=box(gui,"SetReview",0,0,524,125,night)
    toast.AnchorPoint=Vector2.new(.5,1)
    toast.Position=UDim2.new(.5,0,1,-18)
    toast.Visible=false
    local page,sel=1,1
    local tabs:{TextButton}={}
    local data:any=nil
    local lastDraw=0
    local applied=false
    local function draw()
        if not shade.Visible then return end
        body:ClearAllChildren()
        for i,t in tabs do t.BackgroundColor3=rgb(if i==page then red else slate) end
        if not data then label(body,"Loading athlete…",0,90,788,72,22,white,"C") return end
        lastDraw=time()
        state.Text=string.upper(data.status).."    /    "..data.sets..(if data.sets==1 then " SET WITH REPS" else " SETS WITH REPS")
        state.TextColor3=rgb(if data.status=="Session only" or data.status=="Retrying save" then amber else mint)
        if page==1 then
            overview(body,data,send)
            local last=data.last
            footer.Text=if last then string.format("%s     %g kg   ×   %d     /     %s     /     %s",string.upper(last.exercise or "Bench"),last.weight,last.reps,last.reason,
                if last.pending then "Rate your reps in reserve after the set" elseif last.rir then "RIR "..last.rir.."    RPE "..last.rpe else "No credit")
                else "Complete a set to train strength and technique."
        elseif page==2 then
            groups(body,data,sel,function(i:number) sel=i draw() end)
            local group=data.groups[sel]
            footer.Text=group.name.." recovery    "..recoveryLabel(group.recoverySeconds).."     /     Based on the last muscle to recover at rest."
        else
            build(body,data,function(k:string,x:any) applied=true send(k,x) end)
            footer.Text="Longer arms add travel. A heavier frame trades endurance for strength. Apply to update your portrait."
        end
    end
    local review:any=nil
    local stamp=0
    local function showReview(d:any)
        stamp+=1
        local version=stamp
        toast:ClearAllChildren()
        toast.Visible=not shade.Visible and not player:GetAttribute("AtBench")
        label(toast,string.format("%s     /     %g kg  ×  %d",string.upper(d.exercise or "Bench"),d.weight,d.reps),18,7,313,29,16)
        label(toast,if d.gain>0 then "TRAINING  +"..n(d.gain) else "NO CREDIT",282,7,180,29,13,if d.gain>0 then mint else amber,"R")
        button(toast,"×",476,7,32,29,slate,function() review=nil toast.Visible=false end)
        if d.pending then
            label(toast,"How many more reps could you have done?",18,37,480,27,14,soft)
            for i=0,5 do
                button(toast,if i==5 then "5+" else tostring(i),18+83*i,74,74,36,slate,function()
                    send("Guess",d.id,i)
                end)
            end
        else
            local line=if d.rir then "RIR  "..d.rir.."     /     RPE  "..d.rpe else "Incomplete repetition"
            label(toast,line,18,40,472,32,20)
            label(toast,if d.guessed then "Your call   "..d.guessed.."      •      Body awareness   +"..n(d.award) else d.reason,18,77,470,28,14,soft)
            task.delay(7,function() if stamp==version then review=nil toast.Visible=false end end)
        end
    end
    local function visible(open:boolean)
        shade.Visible=open and not player:GetAttribute("AtBench")
        toast.Visible=review~=nil and not shade.Visible and not player:GetAttribute("AtBench")
        if shade.Visible then
            resize()
            main.Position=UDim2.fromScale(.5,.53)
            Tween:Create(main,TweenInfo.new(.17,Enum.EasingStyle.Quad),{Position=UDim2.fromScale(.5,.5)}):Play()
            draw()
            if page~=3 or not data then send("Read") end
        else
            body:ClearAllChildren()
        end
    end
    for i,v in {"Overview","Muscle groups","Build"} do
        tabs[i]=button(main,v,24+(i-1)*176,65,165,40,slate,function()
            if i~=page then page=i draw() if i~=3 then send("Read") end end
        end)
    end
    button(main,"×",770,15,42,38,slate,function() visible(false) end)
    local function toggle() visible(not shade.Visible) end
    chip.Activated:Connect(toggle)
    local function chipState()
        local busy=player:GetAttribute("AtBench")==true
        chip.Visible=not busy
        local value=player:GetAttribute("Readiness")
        local stateText=player:GetAttribute("AthleteStatus")
        chip.Text="P    ATHLETE    /    "..(if stateText=="Session only" then "OFFLINE" elseif value then value.."% READY" else "LOADING")
        if busy then review=nil visible(false) end
    end
    for _,attr in {"AtBench","Readiness","AthleteStatus"} do player:GetAttributeChangedSignal(attr):Connect(chipState) end
    chipState()
    task.spawn(function()
        while gui.Parent do
            task.wait(2.5)
            if shade.Visible and page~=3 and time()-lastDraw>=2 then send("Read") end
        end
    end)
    local function receive(key:string,payload:any)
        if key=="Profile" then
            local first=data==nil
            data=payload
            if shade.Visible then
                if page~=3 or first then draw()
                elseif applied then
                    task.delay(.48,function()
                        if page==3 and shade.Visible then draw() end
                    end)
                end
            end
            applied=false
        elseif key=="Set" then
            review=payload
            showReview(payload)
        end
    end
    return toggle,receive
end
return UI