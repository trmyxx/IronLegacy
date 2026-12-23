--!strict
local P=game:GetService("Players").LocalPlayer
local config=require(game.ReplicatedStorage.Shared.BenchConfig)
local UI={}
local rgb=Color3.fromHex
local dark,gray,white,red,muted,mint="10141C","262D39","F2F4F7","EF3246","AEB9CA","59E1B2"
local function box(parent:Instance,n:string,x:number,y:number,w:number,h:number,color:string,r:number)
    local f=Instance.new("Frame")
    f.Name=n
    f.Position=UDim2.fromOffset(x,y)
    f.Size=UDim2.fromOffset(w,h)
    f.BackgroundColor3=rgb(color)
    f.BorderSizePixel=0
    if r>0 then Instance.new("UICorner",f).CornerRadius=UDim.new(0,r) end
    f.Parent=parent
    return f
end
local function label(p:Instance,msg:string,x:number,y:number,w:number,h:number,s:number,col:string?,center:boolean?)
    local t=Instance.new("TextLabel")
    t.Name="Caption"
    t.Size=UDim2.fromOffset(w,h)
    t.Position=UDim2.fromOffset(x,y)
    t.BackgroundTransparency=1
    t.Text=msg
    t.TextColor3=rgb(col or white)
    t.TextSize=s
    t.TextXAlignment=if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
    t.Font=if s>=23 then Enum.Font.GothamBlack else Enum.Font.GothamBold
    t.Parent=p
    return t
end
local function button(p:Instance,msg:string,x:number,y:number,w:number,h:number,accent:boolean,fn:()->())
    local t=Instance.new("TextButton")
    t.Name="Action"
    t.Position=UDim2.fromOffset(x,y)
    t.Size=UDim2.fromOffset(w,h)
    t.BackgroundColor3=rgb(if accent then red else gray)
    t.TextColor3=rgb(white)
    t.Font=Enum.Font.GothamBold
    t.TextSize=16
    t.Text=msg
    Instance.new("UICorner",t).CornerRadius=UDim.new(0,8)
    t.Activated:Connect(fn)
    t.Parent=p
    return t
end
function UI.build(send:(string,any?)->())
    local gui=Instance.new("ScreenGui")
    gui.Name="WorkoutUI"
    gui.ResetOnSpawn=false
    gui.Enabled=false
    gui.Parent=P:WaitForChild("PlayerGui")
    local setup=box(gui,"Loadout",0,0,320,578,dark,15)
    setup.AnchorPoint=Vector2.new(0,.5)
    setup.Position=UDim2.new(0,22,.5,0)
    box(setup,"Stripe",20,20,5,20,red,2)
    label(setup,"IRON LEGACY     /     01",35,15,260,28,14,muted)
    label(setup,"Bench press",19,47,280,38,30)
    local rest=label(setup,"",20,90,290,20,13,muted)
    local weight=label(setup,"",61,125,198,46,33,white,true)
    weight.Name="Weight"
    button(setup,"−",20,126,43,43,false,function() send("Minus",nil) end)
    button(setup,"+",257,126,43,43,false,function() send("Plus",nil) end)
    local step=button(setup,"",20,183,130,32,false,function() send("Step",nil) end)
    local pause=button(setup,"",159,183,141,32,false,function() send("Pause",nil) end)
    local stack=label(setup,"",18,225,284,24,14,muted,true)
    local function selector(name:string,title:string,y:number)
        label(setup,title,20,y,145,36,15,muted)
        return button(setup,"",151,y,149,36,false,function() send(name,nil) end)
    end
    local grip=selector("Grip","Grip width",260)
    local rack=selector("Rack","Rack height",305)
    local feet=selector("Feet","Foot position",350)
    feet.Name="FootPosition"
    local footTip=label(setup,"",18,388,284,25,14,mint,true)
    footTip.Name="FootTradeoff"
    local sensitivity=selector("Sensitivity","Mouse sensitivity",422)
    sensitivity.Name="Sensitivity"
    button(setup,"F    Lie down",20,479,280,48,true,function() send("F",nil) end)
    button(setup,"R    Leave bench",20,534,280,32,false,function() send("R",nil) end)
    local stats=box(gui,"Set",18,14,280,102,dark,12)
    local headline=label(stats,"",16,9,254,24,14,muted)
    local score=label(stats,"",15,36,258,45,26)
    score.Name="Score"
    box(stats,"Line",15,86,248,3,red,1)
    local meters=box(gui,"Metrics",0,0,231,310,dark,12)
    meters.AnchorPoint=Vector2.new(1,0)
    meters.Position=UDim2.new(1,-18,0,14)
    local function meter(name:string,y:number,color:string,bipolar:boolean)
        local info=label(meters,name,15,y,204,20,13,muted)
        local bar=box(meters,name,15,y+24,201,7,gray,3)
        if bipolar then box(bar,"Target",86,-2,29,11,"336C62",2) end
        local fill=box(bar,"Level",0,0,0,7,color,3)
        return function(value:number,title:string?)
            if bipolar then
                fill.BackgroundColor3=rgb(if math.abs(value)>.5 then red else white)
                fill.Size=UDim2.fromOffset(7,13)
                fill.Position=UDim2.fromOffset(97+math.clamp(value,-1,1)*97,-3)
            else
                fill.Size=UDim2.fromScale(math.clamp(value,0,1),1)
                info.Text=string.format("%s   %d%%",title or name,math.round(100*value))
            end
        end
    end
    local power=meter("EFFORT",12,mint,false)
    local fatigue=meter("FATIGUE",60,red,false)
    local tilt=meter("MOUSE   /   BALANCE",108,white,true)
    local height=meter("HEIGHT",156,"72B4FF",false)
    local function formMeter(n:string,key:string,y:number,goal:number)
        local caption=label(meters,key.."   "..n,15,y,202,20,13,muted)
        local track=box(meters,n,15,y+23,201,8,gray,4)
        box(track,"Good",math.round(195*goal)-18,0,42,8,"23956F",3)
        box(track,"Ideal",math.round(195*goal)+2,-3,2,14,mint,1)
        local dot=box(track,"Needle",0,-3,6,14,white,3)
        return function(value:number,visible:boolean)
            caption.Visible=visible
            track.Visible=visible
            dot.Position=UDim2.fromOffset(math.round(value*195),-3)
            caption.Text=key.."   "..n..(if math.abs(value-goal)<.1 then "   /   SET" else "")
            caption.TextColor3=rgb(if math.abs(value-goal)<.1 then mint else muted)
        end
    end
    local back=formMeter("SHOULDERS","Q",205,.70)
    local core=formMeter("CORE","E",254,.80)
    local rating=label(meters,"",15,202,204,26,15,mint)
    rating.Name="SetupQuality"
    local coach=box(gui,"Coach",0,0,506,111,dark,13)
    coach.AnchorPoint=Vector2.new(.5,1)
    coach.Position=UDim2.new(.5,0,1,-22)
    local stage=label(coach,"",8,7,490,21,13,mint,true)
    local tip=label(coach,"",8,29,490,40,24,white,true)
    tip.Name="Hint"
    local help=label(coach,"",8,74,490,24,14,muted,true)
    local scales={}
    for _,panel in {setup,stats,meters,coach} do
        table.insert(scales,Instance.new("UIScale",panel))
    end
    local function resize()
        for _,scale in scales do
            scale.Scale=math.clamp(math.min(gui.AbsoluteSize.X/1140,gui.AbsoluteSize.Y/635),.56,1.18)
        end
    end
    resize()
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    local function update(v:{any},increment:number,hints:boolean,gain:number)
        local mode,w=v[1],v[2]
        gui.Enabled=mode~="Exit"
        if not gui.Enabled then return end
        setup.Visible=mode=="Setup"
        stats.Visible=not setup.Visible
        coach.Visible=stats.Visible
        meters.Visible=mode=="Lift" or mode=="Brace" or mode=="Fail"
        if setup.Visible then
            sensitivity.Text=string.format("%d%%   ›",math.round(gain*100))
            weight.Text=tostring(w).." kg"
            rest.Text=if v[20]>=0 then string.format("Last  %g kg × %d    /    Rest  %ds",v[22],v[21],v[20]) else "SET 01    /    BAR INCLUDED"
            grip.Text=({"Narrow","Standard","Wide"})[v[4]+2].."   ›"
            rack.Text=({"Low","Medium","High"})[v[3]+2].."   ›"
            feet.Text=({"Forward","Neutral","Tucked"})[v[5]+2].."   ›"
            footTip.Text=({"Steadier bar  /  Less leg drive","Balanced stability and leg drive","More sway  /  Stronger leg drive"})[v[5]+2]
            step.Text="Step  "..increment.." kg"
            pause.Text=if v[6] then "Pause  ON" else "Pause  OFF"
            local list={}
            for _,item in config.loadout(w) do table.insert(list,tostring(item[1])) end
            stack.Text=if #list>0 then "Per side    "..table.concat(list," + ") else "Empty bar   /   20 kg"
            return
        end
        headline.Text=string.format("BENCH PRESS    /    SET %02d",v[19])
        score.Text=string.format("%g kg    ×    %d %s",w,v[10],if v[10]==1 then "rep" else "reps")
        local adjusting=mode=="Brace" and v[23]==0
        if mode=="Brace" then power(v[23],"UNRACK") else power(v[14],nil) end
        fatigue(v[15],nil) tilt(v[12],nil)
        height(if mode=="Brace" then v[24] else v[11],if mode=="Brace" then "SETUP" else "HEIGHT")
        back(v[7],adjusting) core(v[8],adjusting)
        rating.Visible=not adjusting and mode~="Brace"
        rating.Text=string.format("SETUP    %d%%",math.round(v[24]*100))
        rating.TextColor3=rgb(if v[24]>=.90 then mint else "F6C869")
        meters.Size=UDim2.fromOffset(231,if adjusting then 310 elseif mode=="Brace" then 205 else 244)
        help.Text="C   View      H   Tips      R   Rack & exit"
        tip.TextColor3=rgb(white)
        stage.TextColor3=rgb(mint)
        if mode=="Brace" then
            stage.Text=if adjusting then "SETUP    /    "..math.round(v[24]*100).."%" else "UNRACK    /    "..math.round(v[23]*100).."%"
            tip.Text=v[17]
            help.Text=if adjusting then "Release Q / E at the green marks    •    R   Exit"
                else "Hold W    •    Move mouse to level the bar"
        elseif mode=="Lift" then
            local phase=({Top="LOCKOUT",Lower="LOWERING",Pause="CHEST",Press="PRESS"})[v[9]] or "PRESS"
            stage.Text=phase..(if v[16] then "    /    LEG DRIVE" elseif v[6] then "    /    PAUSED BENCH" else "    /    STANDARD")
            tip.Text=if hints then v[17] else "R   Return to rack"
            if hints and v[9]=="Top" then
                local ready=v[25]==true
                stage.Text=if v[10]==0 then "UNRACKED    /    AT THE TOP" else "LOCKOUT    /    REP COUNTED"
                tip.Text=if ready then "Hold S to lower" else "Release W"
                tip.TextColor3=rgb(if ready then mint else "F6C869")
                local cue=if math.abs(v[12])>.19 then
                    (if v[12]>0 then "Mouse left" else "Mouse right") else "Keep the bar level"
                help.Text=cue..(if ready then "    •    R   Rack" else "    •    Next: S to lower")
            elseif hints and (v[9]=="Lower" or v[9]=="Pause" or v[26]) then
                local cue=if math.abs(v[12])>.19 then
                    (if v[12]>0 then "Mouse left" else "Mouse right") else "Balance with mouse"
                local legs=if v[27] then "Release SHIFT to rearm"
                    elseif v[26] then "SHIFT now for leg drive" else "W + SHIFT at chest for leg drive"
                help.Text=legs.."    •    "..cue
            elseif hints then
                help.Text=if math.abs(v[12])>.19 then
                    (if v[12]>0 then "Mouse left    •    Center the marker" else "Mouse right    •    Center the marker")
                    else "S   Lower      W   Press      Mouse   Balance      R   Rack"
            end
        elseif mode=="Fail" then
            stage.Text="FAILED    /    "..string.upper(v[18])
            stage.TextColor3=rgb(red)
            tip.Text="Safeties engaged"
        elseif mode=="Rack" then
            stage.Text="SET OVER"
            tip.Text="Returning bar to rack"
        else
            stage.Text="READY"
            tip.Text="Unracking"
        end
    end
    return update
end
return UI