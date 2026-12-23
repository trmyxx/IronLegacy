--!strict
-- Pure contract tests. Pass the exercise module from a server-side Studio test.
type Keys = {[string]: boolean | number}
type Module = {
    new: (number,number,boolean) -> any,
    step: (any,Keys,number) -> (),
}
return function(M: Module)
    local report={passed=0, failed=0, errors={} :: {string}, loadReps={} :: {[string]:number}}
    local function test(name: string, run: ()->())
        local ok,msg=pcall(run)
        if ok then
            report.passed+=1
        else
            report.failed+=1
            table.insert(report.errors,name.." / "..tostring(msg))
        end
    end
    local function ticks(s: any,n: number,keys: Keys)
        for _=1,n do
            M.step(s,keys,1/60)
            assert(s.height>=0 and s.height<=1 and s.fatigue>=0 and s.fatigue<=1,"range")
        end
    end
    local function lower(s: any)
        ticks(s,1,{})
        ticks(s,1,{S=true})
        for _=1,150 do
            if s.phase~="Lower" then return end
            ticks(s,1,{S=true})
        end
        error("timeout on descent")
    end
    local function press(s: any)
        for i=1,300 do
            ticks(s,1,{W=true,Shift=true,Mouse=math.clamp(-s.tilt*4,-1,1)})
            if s.phase=="Top" or s.phase=="Failed" then return i end
        end
        error("timeout on press")
    end
    for _,w in {40,60} do
        test(tostring(w).." kg repeatable",function()
            local s=M.new(w,0,false)
            for rep=1,3 do
                local old=s.fatigue
                lower(s)
                assert(s.height==0 and s.phase=="Pause","no bottom")
                press(s)
                report.loadReps[tostring(w)]=s.reps
                assert(s.phase=="Top" and s.reps==rep and s.height==1,"missed lockout")
                assert(s.fatigue>old,"fatigue did not rise")
            end
        end)
    end
    test("no automatic reps",function()
        local s=M.new(40,0,false)
        ticks(s,100,{W=true})
        assert(s.reps==0 and s.phase=="Top")
        lower(s)
        press(s)
        ticks(s,180,{W=true,S=true})
        assert(s.reps==1 and s.phase=="Top")
    end)
    test("overload fails despite leg drive",function()
        local s=M.new(140,0,false)
        lower(s)
        press(s)
        ticks(s,120,{W=true})
        assert(s.phase=="Failed" and s.failure~="" and s.reps==0)
    end)
    test("pause enforced before lockout",function()
        local s=M.new(40,-1,true)
        lower(s)
        ticks(s,30,{W=true})
        assert(s.phase=="Pause" and s.height==0 and s.reps==0)
        press(s)
        assert(s.reps==1)
    end)
    test("descent brake",function()
        local a,b=M.new(40,0,false),M.new(40,0,false)
        ticks(a,1,{S=true})
        ticks(a,35,{})
        ticks(b,36,{S=true})
        assert(a.height>b.height and b.height<1)
    end)
    test("mouse correction under load",function()
        local s=M.new(60,1,false)
        lower(s)
        s.tilt=.5
        s.drift=.5
        ticks(s,5,{Mouse=-1,W=true})
        assert(s.tilt<.5 and s.drift<.5)
    end)
    test("no press times out",function()
        local s=M.new(40,0,false)
        lower(s)
        ticks(s,250,{})
        assert(s.phase=="Failed" and s.reps==0)
    end)
    test("more fatigue slows press",function()
        local a,b=M.new(60,0,false),M.new(60,0,false)
        lower(a)
        lower(b)
        b.fatigue=.24
        local first,second=press(a),press(b)
        assert(second>first or b.phase=="Failed")
    end)
    return report
end
