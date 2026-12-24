--!strict
-- Fixed server ticks. Depth 0 is standing, depth 1 is the bottom stop.
local Squat={minDepth=.88,lockSeconds=.18,lockTilt=.35}
type Phase="Top" | "Lower" | "Bottom" | "Rise" | "Failed"
type Keys={W:boolean?,S:boolean?,A:boolean?,D:boolean?}
export type State={
    phase:Phase,weight:number,depth:number,tilt:number,peakTilt:number,reps:number,
    fatigue:number,form:number,hint:string,failure:string,begun:boolean,
    strength:number,control:number,endurance:number,rom:number,
    deepest:number,clock:number,hold:number,stall:number,lockTime:number,partial:boolean,
}

function Squat.new(weight:number,modifiers:{[string]:number}?):State
    assert(weight>=20 and weight<=160 and weight*2%1==0,"Invalid squat weight")
    local function factor(key:string):number
        local v=if modifiers then modifiers[key] or 1 else 1
        assert(v>0 and v<math.huge,"Invalid squat modifier")
        return v
    end
    return {
        phase="Top",weight=weight,depth=0,tilt=0,peakTilt=0,reps=0,
        fatigue=0,form=1,hint="Hold S to squat",failure="",begun=false,
        strength=factor("strength"),control=factor("control"),
        endurance=factor("endurance"),rom=factor("rom"),
        deepest=0,clock=0,hold=0,stall=0,lockTime=0,partial=false,
    }
end

local function fail(s:State,reason:string)
    s.phase="Failed"
    s.failure=reason
    s.hint="R  Return to rack"
end

local function steer(s:State,k:Keys,load:number,dt:number)
    local input=(if k.D then 1 else 0)-(if k.A then 1 else 0)
    local side=if s.reps%2==0 then 1 else -1
    local sway=(.04+.60*load^3+.18*s.fatigue)*(.4+.6*s.depth)
    local drift=(sway*side+.06*math.sin(4*s.clock))/s.control
    s.tilt=math.clamp(s.tilt+(drift+input*1.7-s.tilt*.8)*dt,-1,1)
    s.peakTilt=math.max(s.peakTilt,math.abs(s.tilt))
    s.form=1-.75*s.peakTilt
end

function Squat.step(s:State,k:Keys,dt:number)
    if s.phase=="Failed" or dt<=0 then return end
    local down=k.S and not k.W
    local up=k.W and not k.S
    if s.phase=="Top" then
        if not down then
            if not s.partial then s.hint=if k.W then "Release W" else "Hold S to squat" end
            s.tilt*=math.max(0,1-3*dt)
            return
        end
        s.begun=true
        s.phase="Lower"
        s.deepest,s.hold,s.stall,s.lockTime=0,0,0,0
        s.partial=false
    end
    s.clock+=dt
    local load=s.weight/120
    steer(s,k,load,dt)
    if math.abs(s.tilt)>=1 then fail(s,"Lost balance") return end
    local cost=if up then .10 elseif down and s.depth<1 then .04 else .06
    s.fatigue=math.min(1,s.fatigue+cost*load*(1+.6*math.abs(s.tilt))*dt/s.endurance)
    if s.fatigue>=1 then fail(s,"Exhausted") return end

    if not up then
        s.lockTime=0
        if down and s.depth<1 then
            if s.depth==0 then s.deepest=0 end
            s.phase="Lower"
            s.depth=math.min(1,s.depth+.9*dt/s.rom)
            s.deepest=math.max(s.deepest,s.depth)
            s.hold=0
        else
            s.hold+=dt
            if s.hold>=4 then fail(s,"Hold timed out") return end
        end
        if s.depth==1 then s.phase="Bottom" end
        if s.depth>=Squat.minDepth then
            s.hint="W  Drive up"
        elseif s.phase=="Rise" then
            s.hint="Hold W to stand"
        else
            s.hint="S  Go deeper"
        end
    else
        s.phase="Rise"
        s.hold=0
        -- The hardest point is just above the bottom. A failed drive can sink back.
        local sticking=math.max(0,1-math.abs(s.depth-.73)/.38)
        local force=144*s.strength*(1-.55*s.fatigue)*(1-.18*sticking)*(1-.32*math.abs(s.tilt))
        local margin=force-s.weight
        if margin<=0 then
            s.stall+=dt
            s.depth=math.min(1,s.depth+.16*dt)
            s.lockTime=0
            s.hint="W  Keep driving"
            if s.stall>=.8 then fail(s,"Bar stalled") end
            return
        end
        -- A tiny rebound at the sticking point must not reset the stall timer.
        if margin>3 then s.stall=0 end
        local speed=math.min(1.15,.22+margin*.009)
        s.depth=math.max(0,s.depth-speed*dt/s.rom)
        s.hint="W  Stand tall"
        if s.depth==0 then
            if math.abs(s.tilt)<=Squat.lockTilt then s.lockTime+=dt else s.lockTime=0 end
            s.hint="Hold W to lock out"
            if s.lockTime>=Squat.lockSeconds then
                s.phase="Top"
                s.partial=s.deepest<Squat.minDepth
                if not s.partial then s.reps+=1 end
                s.hint=if s.partial then "Too shallow  /  S to retry" else "Release W"
                return
            end
        end
    end
    if math.abs(s.tilt)>Squat.lockTilt then
        s.hint=if s.tilt>0 then "A  Shift back" else "D  Shift forward"
    end
end
return table.freeze(Squat)
