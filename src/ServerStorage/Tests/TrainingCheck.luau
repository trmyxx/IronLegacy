--!strict
-- Offline integration checks: no live store, clock or user records.
return function(A:any,E:any,Store:any)
    local report={passed=0,failed=0,errors={} :: {string},metrics={} :: {[string]:number}}
    local function check(name:string,fn:()->())
        local ok,why=pcall(fn)
        if ok then report.passed+=1 else
            report.failed+=1
            table.insert(report.errors,name.." / "..tostring(why))
        end
    end
    local function cycle(p:any,weight:number)
        local s=E.new(weight,0,false,A.modifiers(p))
        local bottom=false
        local ticks=0
        for i=1,480 do
            if s.phase=="Pause" then bottom=true end
            E.step(s,{W=bottom,S=not bottom,Mouse=math.clamp(-s.tilt*4,-1,1)},1/60)
            ticks=i
            if s.phase=="Failed" or s.reps>0 then break end
        end
        return s,ticks
    end
    local function force(p:any,y:number)
        local s=E.new(60,0,false,A.modifiers(p))
        s.phase="Press"
        s.height=y
        s.effort=1
        E.step(s,{W=true},1/60)
        return s.force
    end
    check("phase recruitment",function()
        local p=A.new(30)
        local before=force(p,.1)
        local lock=force(p,.85)
        -- Isolate strength. A complete training session also changes shared endurance.
        p.muscles["Chest/Middle"].strength+=9
        assert(force(p,.1)>before and math.abs(force(p,.85)-lock)<.0001)
        local low=force(p,.1)
        p.muscles["Triceps/Lateral head"].strength+=9
        assert(force(p,.85)>lock and math.abs(force(p,.1)-low)<.0001)
        report.metrics.lowGain=low-before
        report.metrics.highGain=force(p,.85)-lock
    end)
    check("body proportions change a full rep",function()
        local p=A.new(30)
        p.body.arms=-2
        local a,ta=cycle(p,60)
        p.body.arms=2
        local b,tb=cycle(p,60)
        assert(a.reps==1 and b.reps==1 and tb>ta)
        report.metrics.shortTicks=ta
        report.metrics.longTicks=tb
    end)
    check("fresh vs exhausted vs recovered",function()
        local p=A.new(30)
        local fresh=cycle(p,80)
        for j=1,7 do
            A.finish(p,{reps=6,failed=true,form=.95,accuracy=.9,grip=0,weight=80,fatigue=.9,seconds=24,reason="Bar stalled"},30+j)
        end
        local tired=cycle(p,80)
        A.recover(p,2400)
        local rested=cycle(p,80)
        assert(fresh.reps==1 and tired.reps==0 and rested.reps==1)
    end)
    check("legacy bench progress survives the first squat and reload",function()
        local memory:any={}
        function memory:UpdateAsync(key:string,fn:any)
            local v=fn(self[key])
            if v then self[key]=v end
            return v
        end
        local function open(id:string)
            return Store.new(memory,91,id,A.valid)
        end
        local original=A.new(200)
        original.skills.Squat=nil
        original.squatReps=nil
        original.skills.Bench=8
        original.reps,original.sets=15,4
        local old=open("old")
        local legacy=old:load(200,function() return original end)
        assert(old:save(201,legacy,true))
        local session=open("upgrade")
        local p=session:load(202,function() error("unexpected reset") end)
        local rep={exercise="Squat",weight=60,grip=0,reps=3,failed=false,form=1,
            accuracy=.9,fatigue=.2,seconds=10,reason=""}
        A.finish(p,rep,212)
        assert(session:save(213,p,true))
        local loaded=open("reload"):load(214,function() error("unexpected reset") end)
        assert(loaded.reps==18 and loaded.sets==5 and loaded.squatReps==3)
        assert(loaded.skills.Bench==8 and loaded.skills.Squat>0 and A.valid(loaded))
    end)
    check("save, session handoff and offline rest",function()
        local fake:any={}
        function fake:UpdateAsync(k:string,f:any)
            local nextValue=f(self[k])
            if nextValue then self[k]=nextValue end
            return nextValue
        end
        local function start(token:string)
            return Store.new(fake,73,token,A.valid)
        end
        local a=start("alpha")
        local p=a:load(30,function() return A.new(30) end)
        p.body.legs=-1
        local rep=cycle(p,60)
        A.finish(p,{reps=rep.reps,failed=false,form=1,accuracy=.9,grip=0,weight=60,fatigue=rep.fatigue,seconds=5,reason=""},35)
        assert(p.fatigue>0 and p.reps==1 and a:save(75,p,false))
        local b=start("beta")
        local locked,reason=b:load(76,function() error("no reset") end)
        assert(locked==nil and reason=="locked")
        assert(a:save(77,p,true))
        local loaded=b:load(3800,function() error("no reset") end)
        assert(loaded.body.legs==-1 and loaded.reps==1 and loaded.skills.Bench>0)
        A.recover(loaded,3800)
        assert(A.summary(loaded).readiness==100 and A.valid(loaded))
        assert(b:save(3801,loaded,true))
    end)
    return report
end