--!strict
-- Run only in a Studio test: require(ControlCheck)(Exercise).
type Keys = {[string]: boolean | number}
type Module = {
    new: (number,number,boolean,{[string]:number}?,number?) -> any,
    step: (any,Keys,number) -> (),
    prepare: (any,Keys,number) -> (),
}
local dt = 1/60
-- Compare the same input timing with one factor changed at a time.
return function(M: Module)
    local metrics: {[string]: any} = {}
    local report = {passed=0, failed=0, errors={} :: {string}, metrics=metrics}
    local function check(name: string, ok: boolean)
        if ok then
            report.passed += 1
        else
            report.failed += 1
            table.insert(report.errors,name)
        end
    end
    local function setup()
        local s = M.new(60,0,false)
        s.back,s.core,s.form = 0,0,0
        return s
    end
    local function prep()
        local q,e,s = setup(),setup(),setup()
        for _=1,24 do
            M.prepare(q,{Q=true},dt)
            M.prepare(e,{E=true},dt)
            M.prepare(s,{W=true},dt)
        end
        check("Q and E charge independently",q.back>0 and q.core==0 and e.core>0 and e.back==0)
        check("W needs both bars",s.unrack==0)
        for _=1,60 do M.prepare(s,{Q=true,E=true},dt) end
        M.prepare(s,{},dt)
        M.prepare(s,{W=true},dt)
        local back,core,form = s.back,s.core,s.form
        check("W commits prepared form",s.unrack>0 and back>=.2 and core>=.2)
        local frozen = true
        for i=2,120 do
            if s.unrack>=1 then break end
            M.prepare(s,{W=true,Q=i%2==0,E=i%2==1},dt)
            frozen = frozen and s.back==back and s.core==core and s.form==form
        end
        check("Setup locked during unrack",frozen and s.unrack>=1)
        metrics.setup = {back=back,core=core,form=form,unrack=s.unrack}
    end
    local function trial(name: string, kg: number, form: number, mouse: boolean, compare: boolean, gain: number?)
        local s,twin = M.new(kg,0,false),M.new(kg,0,false)
        s.form,twin.form = form,form
        local r = {ticks=0,asc=0,peakTilt=0,peakForce=0,fatigue=0,reps=0,outcome="Timeout"}
        local identical,bottom = true,false
        for tick=1,600 do
            if s.phase=="Pause" then bottom=true end
            if s.phase=="Press" then r.asc+=1 end
            local x = if mouse then math.clamp(-s.tilt*4*(gain or 1),-1,1) else 0
            M.step(s,{S=not bottom,W=bottom,Shift=bottom,Mouse=x},dt)
            if compare then
                M.step(twin,{S=not bottom,W=bottom,Mouse=x,A=tick%2==0,D=tick%2==1,
                    Q=true,E=true,Space=true,Shift=bottom},dt)
                for _,key in {"phase","height","tilt","force","form","reps","fatigue"} do
                    if s[key]~=twin[key] then identical=false end
                end
            end
            r.ticks=tick
            r.peakTilt=math.max(r.peakTilt,math.abs(s.tilt))
            if bottom then r.peakForce=math.max(r.peakForce,s.force) end
            if s.phase=="Failed" or (s.phase=="Top" and bottom) then
                r.outcome=s.phase
                break
            end
        end
        r.fatigue,r.reps=s.fatigue,s.reps
        if compare then check("Legacy inputs ignored throughout lift",identical and s.form==form and r.asc>0) end
        metrics[name]=r
        return r
    end
    local function lift()
        for _,kg in {40,60,80} do
            local r=trial("mouse"..kg,kg,1,true,kg==60)
            check(tostring(kg).." kg controlled lockout",r.outcome=="Top" and r.reps==1 and r.asc>0)
        end
        -- Simulated proportional correction, before the server's input saturation.
        for _,kg in {60,80} do
            local baseline=metrics["mouse"..kg]
            local low=trial("gain75_"..kg,kg,1,true,false,.75)
            local high=trial("gain125_"..kg,kg,1,true,false,1.25)
            local idle=if kg==60 then trial("free60",60,1,false,false) else nil
            check(kg.." kg lockout at 75%",low.outcome=="Top" and low.reps==1)
            check(kg.." kg lockout at 125%",high.outcome=="Top" and high.reps==1)
            check(kg.." kg correction response",high.peakTilt<baseline.peakTilt and baseline.peakTilt<low.peakTilt)
            if idle then check("Mouse reduces 60 kg tilt",low.peakTilt<idle.peakTilt) end
        end
        local free=trial("free80",80,1,false,false)
        local poor=trial("poor60",60,.15,true,false)
        local function better(a: any,b: any): boolean
            return a.reps==1 and ((b.outcome=="Failed" and b.reps==0) or (b.reps==1 and a.ticks<b.ticks))
        end
        check("Mouse reduces peak tilt",metrics.mouse80.peakTilt<free.peakTilt)
        check("Mouse improves 80 kg result",better(metrics.mouse80,free))
        check("Good setup improves 60 kg result",better(metrics.mouse60,poor))
    end
    local function vertical()
        local s=M.new(60,0,false)
        for _=1,24 do M.step(s,{S=true},dt) end
        local y=s.height
        for _=1,30 do M.step(s,{},dt) end
        check("release S brakes",s.height>0 and y-s.height<.08 and math.abs(s.velocity)<.01)
        for _=1,60 do M.step(s,{W=true},dt) end
        check("partial ROM cannot score",s.reps==0 and s.phase=="Top")
        for _=1,90 do M.step(s,{W=true,S=true},dt) end
        check("opposing keys cannot cycle",s.height==1 and s.reps==0)
        local x=setup()
        for _=1,30 do M.prepare(x,{Q=true,E=true},dt) end
        local low=x.form
        for _=1,30 do M.prepare(x,{Q=true,E=true},dt) end
        check("precision changes quality",x.form>low and x.form>.99)
        for _=1,10 do M.prepare(x,{W=true},dt) end
        for _=1,35 do M.prepare(x,{},dt) end
        check("aborted unrack returns to hooks",x.unrack==0)
    end
    local function legs()
        local function chest(paused:boolean)
            local s=M.new(60,0,paused)
            for _=1,120 do
                M.step(s,{S=true},dt)
                if s.phase=="Pause" then break end
            end
            assert(s.phase=="Pause","chest contact")
            return s
        end
        local plain,boost=chest(false),chest(false)
        for _=1,10 do
            M.step(plain,{W=true},dt)
            M.step(boost,{W=true,Shift=true},dt)
        end
        check("W alone has no leg impulse",plain.phase=="Press" and plain.drive==0 and not plain.legs)
        check("Shift amplifies press",boost.legs and boost.force>plain.force)
        M.step(plain,{W=true,Shift=true},dt)
        check("Shift may arrive just after W",plain.legs)
        local remaining=plain.drive
        M.step(plain,{W=true},dt)
        M.step(plain,{W=true,Shift=true},dt)
        check("Repeated Shift cannot renew impulse",plain.drive<remaining and plain.driveWindow==0)
        local late=chest(false)
        for _=1,30 do M.step(late,{},dt) end
        M.step(late,{W=true,Shift=true},dt)
        check("Late start has no drive",late.phase=="Press" and late.drive==0)
        local paused=chest(true)
        for _=1,36 do M.step(paused,{W=true,Shift=true},dt) end
        check("Drive cannot skip pause",paused.phase=="Pause" and paused.drive==0)
        for _=1,12 do M.step(paused,{Shift=true},dt) end
        check("Shift alone cannot press",paused.phase=="Pause" and paused.drive==0)
        M.step(paused,{W=true,Shift=true},dt)
        check("Paused bench accepts Shift after wait",paused.legs and paused.phase=="Press")
        for _=1,180 do
            M.step(boost,{W=true,Shift=true,Mouse=math.clamp(-boost.tilt*4,-1,1)},dt)
            if boost.phase=="Top" then break end
        end
        assert(boost.reps==1,"expected lockout")
        for _=1,150 do
            M.step(boost,{S=true,Shift=true,Mouse=math.clamp(-boost.tilt*4,-1,1)},dt)
            if boost.phase=="Pause" then break end
        end
        for _=1,10 do M.step(boost,{W=true,Shift=true},dt) end
        check("Held Shift cannot auto-drive next rep",boost.phase=="Press" and not boost.legs)
        M.step(boost,{W=true},dt)
        M.step(boost,{W=true,Shift=true},dt)
        check("New press rearms drive",boost.legs)
    end
    local function stances()
        local function sway(feet:number?):number
            local s=M.new(80,0,false,nil,feet)
            for _=1,60 do M.step(s,{S=true},dt) end
            return s.peakTilt
        end
        local function push(feet:number,shift:boolean,drive:number):number
            local s=M.new(80,0,false,{rom=1,control=1,grip=1,endurance=1,bottom=1,top=1,drive=drive},feet)
            s.phase="Pause"
            s.elapsed=.1
            s.height=0
            s.effort=1
            M.step(s,{W=true,Shift=shift},dt)
            M.step(s,{W=true,Shift=shift},dt)
            return s.force
        end
        local f,n,t=sway(-1),sway(0),sway(1)
        metrics.stanceTilt80={forward=f,neutral=n,tucked=t}
        check("Default is neutral",sway(nil)==n)
        check("Foot position changes bar sway",f<n and n<t)
        local a,b,c=push(-1,true,1),push(0,true,1),push(1,true,1)
        local base=push(0,false,1)
        metrics.stanceForce80={forward=a,neutral=b,tucked=c,base=base}
        check("Drive by stance",math.abs(a/base-1.12)<.001 and math.abs(b/base-1.16)<.001 and math.abs(c/base-1.20)<.001)
        check("No extra force without Shift",math.abs(push(-1,false,1)-base)<.001 and math.abs(push(1,false,1)-base)<.001)
        check("Fatigued legs still help",push(-1,true,.55)>base and push(1,true,.55)<c)
        check("Reject unknown stance",not pcall(M.new,80,0,false,nil,2))
    end
    for _,run in {prep,lift,vertical,legs,stances} do
        local ok,err=pcall(run)
        if not ok then check(tostring(err),false) end
    end
    return report
end
