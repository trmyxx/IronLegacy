--!strict
-- Run on the Studio server with require(SquatCheck)(Squat).
return function(M:any)
    local report={passed=0,failed=0,errors={} :: {string}}
    local function test(name:string,fn:()->())
        local ok,msg=pcall(fn)
        if ok then
            report.passed+=1
        else
            report.failed+=1
            table.insert(report.errors,name.." / "..tostring(msg))
        end
    end
    local function tick(s:any,k:any)
        M.step(s,k,1/60)
        assert(s.depth>=0 and s.depth<=1 and math.abs(s.tilt)<=1)
        assert(s.fatigue>=0 and s.fatigue<=1 and s.form>=0 and s.form<=1)
    end
    local function ticks(s:any,n:number,k:any)
        for _=1,n do tick(s,k) end
    end
    local function lower(s:any)
        for i=1,180 do
            tick(s,{S=true})
            if s.phase=="Bottom" then
                assert(s.depth==1 and s.begun)
                return i
            end
        end
        error("failed to reach bottom")
    end
    local function rise(s:any)
        for i=1,300 do
            tick(s,{W=true})
            if s.phase=="Top" or s.phase=="Failed" then return i end
        end
        error("failed to resolve ascent")
    end
    for _,weight in {40,60} do
        test(tostring(weight).." kg full reps",function()
            local s=M.new(weight)
            for i=1,3 do
                local old=s.fatigue
                lower(s)
                rise(s)
                assert(s.phase=="Top" and s.depth==0 and s.reps==i)
                assert(s.fatigue>old)
            end
            ticks(s,180,{W=true})
            assert(s.reps==3 and s.phase=="Top")
        end)
    end
    test("idle and opposing keys do not start a set",function()
        local s=M.new(40)
        ticks(s,120,{W=true,S=true})
        ticks(s,120,{W=true})
        assert(not s.begun and s.phase=="Top" and s.reps==0 and s.fatigue==0)
    end)
    test("stopping descent holds depth",function()
        local s=M.new(60)
        ticks(s,30,{S=true})
        local depth=s.depth
        ticks(s,24,{})
        assert(depth>0 and depth<1 and depth==s.depth)
    end)
    test("one tick either side of depth cutoff",function()
        for _,n in {58,59} do
            local s=M.new(40)
            ticks(s,n,{S=true})
            rise(s)
            assert(s.phase=="Top" and s.reps==(if n==58 then 0 else 1))
        end
    end)
    test("lockout needs uninterrupted upward effort",function()
        local s=M.new(40)
        lower(s)
        for _=1,180 do
            tick(s,{W=true})
            if s.depth==0 then break end
        end
        assert(s.depth==0 and s.reps==0)
        ticks(s,5,{W=true})
        ticks(s,2,{})
        ticks(s,6,{W=true})
        assert(s.reps==0)
        rise(s)
        assert(s.reps==1)
    end)
    test("a shallow repeat cannot reuse the previous depth",function()
        local s=M.new(40)
        lower(s)
        rise(s)
        ticks(s,12,{S=true})
        rise(s)
        assert(s.reps==1 and s.partial)
        lower(s)
        rise(s)
        assert(s.reps==2 and not s.partial)
    end)
    test("bottom hold times out",function()
        local s=M.new(40)
        lower(s)
        ticks(s,250,{})
        assert(s.failure=="Hold timed out" and s.reps==0)
    end)
    test("correction reduces wobble",function()
        local a,b=M.new(80),M.new(80)
        for _=1,60 do
            tick(a,{S=true})
            tick(b,{S=true,A=b.tilt>.04,D=b.tilt<-.04})
        end
        assert(b.peakTilt<a.peakTilt and b.form>a.form)
    end)
    test("loss of balance ends the lift",function()
        local s=M.new(60)
        ticks(s,120,{S=true,D=true})
        assert(s.phase=="Failed" and s.failure=="Lost balance" and s.reps==0)
    end)
    test("overload stalls and failure is final",function()
        local s=M.new(160)
        lower(s)
        for _=1,120 do tick(s,{W=true,A=s.tilt>.04,D=s.tilt<-.04}) end
        assert(s.phase=="Failed" and s.failure=="Bar stalled" and s.reps==0)
        local depth=s.depth
        ticks(s,180,{S=true})
        assert(s.depth==depth and s.phase=="Failed" and s.reps==0)
    end)
    test("fatigue slows the ascent",function()
        local a,b=M.new(60),M.new(60)
        b.fatigue=.25
        lower(a)
        lower(b)
        assert(rise(b)>rise(a) and a.reps==1 and b.reps==1)
    end)
    test("profile factors affect motion and fatigue",function()
        local a,b=M.new(60),M.new(60,{rom=1.1,endurance=1.5,control=1.5})
        assert(lower(b)>lower(a))
        assert(b.fatigue<a.fatigue and b.peakTilt<a.peakTilt)
        local c=M.new(60,{strength=1.2})
        lower(c)
        assert(rise(c)<rise(a))
    end)
    test("reject invalid settings",function()
        assert(not pcall(M.new,19) and not pcall(M.new,40.25))
        assert(not pcall(M.new,60,{rom=0}))
    end)
    return report
end
