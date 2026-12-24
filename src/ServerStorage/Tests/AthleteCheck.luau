--!strict
-- Run in Studio on the server: require(AthleteCheck)(Athlete)
return function(M:any)
    local report={passed=0,failed=0,errors={} :: {string}}
    local function check(name:string,f:()->())
        local ok,err=pcall(f)
        if ok then report.passed+=1 else
            report.failed+=1
            table.insert(report.errors,name.." / "..tostring(err))
        end
    end
    local function set(n:number,failed:boolean?,grip:number?)
        return {weight=60,grip=grip or 0,reps=n,form=.96,fatigue=.55,failed=failed==true,
            reason=if failed then "Bar stalled" else "",accuracy=.88,seconds=15}
    end
    check("fresh neutral profile",function()
        local p=M.new(100)
        assert(M.valid(p) and M.summary(p).readiness==100)
        for _,name in {"bottom","top","drive","control","endurance","rom","grip"} do
            assert(M.modifiers(p)[name]==1,name)
        end
    end)
    check("8 groups and 32 independent parts",function()
        local p=M.new(100)
        local groups=M.summary(p).groups
        assert(#groups==8)
        for i,n in {3,5,4,3,3,4,7,3} do assert(#groups[i].parts==n) end
        groups[1].parts[1].strength=800
        assert(M.valid(p))
    end)
    check("reject bad shapes and numbers",function()
        for _,v in {math.huge,0/0,-1,101,"20",false} do
            local p=M.new(100)
            p.muscles["Chest/Middle"].fatigue=v
            assert(not M.valid(p))
        end
        local p=M.new(100)
        p.muscles["Chest/Upper"]=nil
        assert(not M.valid(p))
        p=M.new(100)
        p.unknown=1
        assert(not M.valid(p) and not M.valid({}) and not M.valid(nil))
    end)
    check("body bounds and arm length",function()
        local p=M.new(100)
        p.body.arms=2
        assert(M.valid(p) and M.modifiers(p).rom>1)
        for _,v in {2.5,-3,1.5} do p.body.arms=v assert(not M.valid(p)) end
        p.body.arms=-2
        p.body.look=-1
        assert(not M.valid(p))
        p.body.look=2
        assert(M.valid(p) and M.modifiers(p).rom<1)
    end)
    check("zero reps give no credit",function()
        local p=M.new(100)
        for _,failed in {false,true} do
            assert(M.finish(p,set(0,failed),100).gain==0)
        end
        assert(p.sets==0 and p.reps==0 and M.summary(p).technique==0)
    end)
    check("first failure starts rest without awarding progress",function()
        local p=M.new(100)
        assert(not M.summary(p).hasAttempt)
        local result=M.finish(p,set(0,true),120)
        local atEnd=M.summary(p)
        assert(atEnd.hasAttempt and atEnd.rest==0 and result.gain==0)
        M.recover(p,129)
        assert(M.summary(p).rest==9 and p.sets==0 and p.reps==0 and M.valid(p))
    end)
    check("rest tracks the latest attempt independently of scored sets",function()
        local p=M.new(100)
        M.finish(p,set(3,false),105)
        local technique=p.skills.Bench
        M.finish(p,set(0,true),135)
        M.rest(p,138)
        assert(M.summary(p).rest==3 and p.sets==1 and p.reps==3)
        assert(p.skills.Bench==technique and M.valid(p))
        M.finish(p,set(0,false),145)
        assert(M.summary(p).rest==0 and p.sets==1 and p.reps==3)
    end)
    check("bench training targets upper body",function()
        local p=M.new(100)
        local r=M.finish(p,set(5),100)
        local s=M.summary(p)
        assert(s.reps==5 and s.sets==1 and s.technique>0 and s.fatigue>0 and s.readiness<100)
        assert(s.groups[1].strength>s.groups[7].strength and s.groups[1].pump>s.groups[7].pump)
        assert(s.mass>32 and s.weight>75 and r.rir+r.rpe==10 and r.gain>0 and M.valid(p))
    end)
    check("grip shifts local fatigue",function()
        local a,b=M.new(100),M.new(100)
        M.finish(a,set(6,false,-1),100)
        M.finish(b,set(6,false,1),100)
        local narrow,wide=M.summary(a).groups,M.summary(b).groups
        assert(narrow[5].fatigue>wide[5].fatigue and narrow[1].fatigue<wide[1].fatigue)
    end)
    check("squat credit is isolated and old profiles remain valid",function()
        local p=M.new(100)
        p.skills.Squat=nil
        p.squatReps=nil
        M.finish(p,set(2),105)
        assert(M.valid(p) and M.summary(p).squatReps==0)
        local before=p.skills.Bench
        local chest=p.muscles["Chest/Middle"].strength
        local legs=p.muscles["Legs/Quads"].strength
        local rep:any=set(3)
        rep.exercise="Squat"
        M.finish(p,rep,120)
        assert(M.valid(p) and p.reps==5 and p.squatReps==3)
        assert(p.skills.Squat>0 and p.skills.Bench==before)
        assert(p.muscles["Chest/Middle"].strength==chest and p.muscles["Legs/Quads"].strength>legs)
        p.squatReps=6
        assert(not M.valid(p))
    end)
    check("missed squat only fatigues the relevant groups",function()
        local p=M.new(100)
        local attempt:any=set(0,true)
        attempt.exercise="Squat"
        M.finish(p,attempt,110)
        assert(p.muscles["Legs/Quads"].fatigue>0 and p.muscles["Chest/Middle"].fatigue==0)
        assert(p.squatReps==0 and p.skills.Squat==0 and p.reps==0)
        assert(M.squatModifiers(p).strength<1)
    end)
    check("leg recruitment respects individual muscle weights",function()
        local p=M.new(100)
        M.train(p,{Legs={1,0,.5}},1,8)
        local muscles=p.muscles
        local quads,glutes=muscles["Legs/Quads"],muscles["Legs/Glutes"]
        assert(quads.fatigue>glutes.fatigue and glutes.fatigue>0)
        assert(quads.strength>glutes.strength and glutes.strength>25)
        assert(muscles["Legs/Hamstrings"].fatigue==0 and muscles["Legs/Calves"].fatigue==0)
        assert(muscles["Chest/Middle"].fatigue==0 and M.valid(p))
    end)
    check("tired legs do not block isolated biceps training",function()
        local p=M.new(100)
        M.train(p,{Legs={1}},0,90)
        local quad=p.muscles["Legs/Quads"]
        local before=quad.fatigue
        assert(before>80)
        M.train(p,{Biceps={1}},1,5)
        local arm=p.muscles["Biceps/Long head"]
        assert(arm.strength>25 and arm.fatigue>0)
        assert(quad.fatigue==before and quad.strength==25)
        assert(p.skills.Bench==0 and p.reps==0 and p.sets==0 and p.lastSet==0)
        assert(M.valid(p))
    end)
    check("phase specific training",function()
        local p=M.new(100)
        M.train(p,{Triceps={1,1,1}},1,0)
        local m=M.modifiers(p)
        assert(m.top>1 and m.bottom==1 and m.drive==1)
    end)
    check("failure costs more and yields less",function()
        local p=M.new(100)
        local won=M.finish(M.new(100),set(4),100)
        local lost=M.finish(p,set(4,true),100)
        assert(lost.rir==0 and lost.rpe==10 and lost.gain<won.gain and p.overload>0)
        assert(M.finish(p,set(4,true),100).gain<lost.gain)
    end)
    check("elapsed time and active rest",function()
        local p,q=M.new(100),M.new(100)
        M.finish(p,set(6,true),110)
        M.finish(q,set(6,true),110)
        local before=p.fatigue
        M.recover(p,90)
        assert(p.updated==110 and p.fatigue==before)
        M.rest(p,110)
        M.recover(q,135)
        assert(p.fatigue==q.fatigue and p.fatigue<before and p.updated==110)
        M.recover(p,3600)
        local s=M.summary(p)
        assert(s.readiness==100 and s.overload==0 and s.groups[1].pump==0 and s.technique>0)
    end)
    check("local recovery follows the slowest muscle",function()
        local p=M.new(100)
        assert(M.summary(p).recoverySeconds==0)
        local m=p.muscles["Chest/Upper"]
        m.fatigue=12
        m.endurance=0
        p.muscles["Chest/Middle"].fatigue=15
        local s=M.summary(p)
        assert(s.groups[1].recoverySeconds==60 and s.groups[2].recoverySeconds==0)
        M.rest(p,100)
        assert(M.summary(p).recoverySeconds==35)
        M.recover(p,135)
        assert(M.summary(p).recoverySeconds==0)
    end)
    check("global recovery includes overload and fatigue",function()
        local p=M.new(100)
        p.fatigue=12
        p.overload=12
        assert(M.summary(p).recoverySeconds==100)
        M.recover(p,160)
        assert(M.summary(p).recoverySeconds==40)
        M.recover(p,200)
        assert(M.summary(p).recoverySeconds==0)
    end)
    check("no finite estimate for a stalled muscle",function()
        local p=M.new(100)
        local m=p.muscles["Chest/Upper"]
        m.recovery,m.endurance,m.fatigue=0,0,5
        local s=M.summary(p)
        assert(s.recoverySeconds==-1 and s.groups[1].recoverySeconds==-1)
    end)
    check("RIR calibration",function()
        local p=M.new(100)
        assert(M.guess(p,1,2)==0 and M.guess(p,6,6)==0 and p.awareness==0)
        assert(M.guess(p,2,2)>0 and M.summary(p).awareness>0)
    end)
    check("profile remains bounded under repeated overload",function()
        local p=M.new(100)
        for _=1,30 do M.finish(p,set(8,true),100) end
        assert(M.valid(p) and p.overload<=100 and M.summary(p).readiness>=0)
    end)
    return report
end
