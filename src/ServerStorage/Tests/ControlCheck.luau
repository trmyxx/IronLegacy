--!strict
-- Run only in a Studio test: require(ControlCheck)(Exercise).
type Keys = {[string]: boolean | number}
type Module = {
    new: (number,number,boolean) -> any,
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
    local function trial(name: string, kg: number, form: number, mouse: boolean, compare: boolean)
        local s,twin = M.new(kg,0,false),M.new(kg,0,false)
        s.form,twin.form = form,form
        local r = {ticks=0,asc=0,peakTilt=0,peakForce=0,fatigue=0,reps=0,outcome="Timeout"}
        local identical,bottom = true,false
        for tick=1,600 do
            if s.phase=="Pause" then bottom=true end
            if s.phase=="Press" then r.asc+=1 end
            local x = if mouse then math.clamp(-s.tilt*4,-1,1) else 0
            M.step(s,{S=not bottom,W=bottom,Mouse=x},dt)
            if compare then
                M.step(twin,{S=not bottom,W=bottom,Mouse=x,A=tick%2==0,D=tick%2==1,
                    Q=true,E=true,Space=true,LeftShift=true},dt)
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
    for _,run in {prep,lift,vertical} do
        local ok,err=pcall(run)
        if not ok then check(tostring(err),false) end
    end
    return report
end
