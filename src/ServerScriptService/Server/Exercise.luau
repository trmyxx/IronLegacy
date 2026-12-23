--!strict
-- Deterministic bench simulation. Server ticks at 60 Hz, height 0 = chest, 1 = lockout.
local Exercise = {}
type Phase = "Top" | "Lower" | "Pause" | "Press" | "Failed"
type Keys = {Q:boolean?,E:boolean?,W:boolean?,S:boolean?,Shift:boolean?,Mouse:number?}
export type State = {
    athlete: { [string]: number }?, peakTilt:number, peakDrift:number, slowest:number, begun:boolean,
    phase: Phase, weight: number, grip: number, paused: boolean, feet:number,
    height: number, tilt: number, drift: number, fatigue: number, reps: number,
    effort: number, legs: boolean, hint: string, failure: string,
    back:number, core:number, form:number, unrack:number, rollSpeed:number, force:number,
    velocity: number, elapsed: number, clock: number, stall: number,
    lockTime: number, released: boolean, drive: number, driveWindow:number, shiftSpent:boolean, backDir:number, coreDir:number,
}
local function unit(x: number): number
    return math.clamp(x, 0, 1)
end

function Exercise.new(weight: number, grip: number, paused: boolean, athlete: { [string]: number }?, feet:number?): State
    assert(weight >= 20 and weight <= 500 and math.abs(grip) <= 1, "Invalid bench setup")
    local stance=feet or 0
    assert(stance==-1 or stance==0 or stance==1,"Invalid foot position")
    return {
        feet=stance,athlete=athlete,peakTilt=0,peakDrift=0,slowest=0,begun=false,
        weight=weight, grip=grip, paused=paused, phase="Top",
        back=.7,core=.8,form=1,unrack=0,rollSpeed=0,force=0,
        height=1, tilt=0, drift=0, fatigue=0, reps=0, effort=0,
        legs=false, hint="S  Lower bar", failure="", velocity=0, elapsed=0,
        clock=0, stall=0, lockTime=0, released=true, drive=0, driveWindow=0, shiftSpent=false, backDir=1,coreDir=1,
    }
end

local function fail(s: State, reason: string)
    s.phase="Failed"
    s.hint="R  Return to rack"
    s.failure=reason
    s.legs=false
    s.effort=0
    s.velocity=0
end

-- The two markers move only while held. Release to set a position.
local function quality(x:number,target:number):number
    return 1-unit(math.abs(x-target)/.49)^1.25
end
function Exercise.prepared(s:State):boolean
    return s.back>=.20 and s.core>=.20
end
local function marker(x:number,dir:number,rate:number,dt:number,held:boolean?):(number,number)
    if not held then return x,dir end
    x+=dir*rate*dt
    if x>=1 then return 1,-1 end
    if x<=0 then return 0,1 end
    return x,dir
end
local function posture(s:State,keys:Keys,dt:number)
    s.back,s.backDir=marker(s.back,s.backDir,.7,dt,keys.Q)
    s.core,s.coreDir=marker(s.core,s.coreDir,.8,dt,keys.E)
    s.form=.54*quality(s.back,.70)+.46*quality(s.core,.80)
end
local function steer(s: State, keys: Keys, dt: number, load: number)
    local hard=unit((load-.47)/.54+s.fatigue*.36)
    local tiltInput=math.clamp(keys.Mouse or 0,-1,1)
    local bias=if s.reps%2==0 then 1 else -1
    local active=if s.phase=="Top" then .48 else 1
    local instability=1-s.form
    local torque=(.04+.43*hard^1.5)*bias*(1+.65*instability)
    local roll=torque*active+math.sin(s.clock*3.55)*(.034+.058*hard)
    roll+=s.tilt*(.28*hard+.38*instability+.45*math.abs(s.tilt)*hard)
    roll+=math.sin(s.clock*23)*s.fatigue^2*.89
    local damping=1.55*(1-hard)^2+.18
    local profile=s.athlete
    local control=if profile then profile.control*profile.grip else 1
    -- Change the disturbance, not the player's mouse sensitivity.
    local accel=roll*(1+.15*s.feet)/math.max(.65,control)+tiltInput*2.35-s.tilt*damping
    s.rollSpeed+=(accel-s.rollSpeed)*math.min(dt*19,1)
    s.tilt=math.clamp(s.tilt+dt*s.rollSpeed,-1,1)
    -- Follow the inclined path. Abrupt reversals, poor setup and roll waste force.
    local errorTarget=(1-s.height)*(.025+.23*instability+.21*math.abs(s.tilt))
        +s.grip*.042+.04*s.velocity+math.sin(s.clock*4)*.017
    s.drift+=(errorTarget-s.drift)*math.min(dt*6,1)
end

function Exercise.prepare(s:State,keys:Keys,dt:number)
    if s.unrack>=1 then return end
    local load=s.weight/100
    s.clock+=dt
    if s.unrack==0 then posture(s,keys,dt) end
    local ready=Exercise.prepared(s)
    local pulling=keys.W and not keys.S and ready
    if s.unrack>0 then steer(s,keys,dt,load) end
    if pulling and math.abs(s.tilt)<.46 then
        s.unrack=unit(s.unrack+dt/((.58+.69*load)*(1.28-.28*s.form)))
    else
        s.unrack=unit(s.unrack-dt*(if pulling then .25 else 1.38))
    end
    if s.unrack==0 then s.tilt=0 s.drift=0 s.rollSpeed=0 end
    s.effort=if pulling then s.unrack else 0
    s.hint=if not ready then "Hold Q + E to set up"
        elseif math.abs(s.tilt)>=.46 then (if s.tilt>0 then "Move mouse left" else "Move mouse right")
        elseif s.unrack>0 or s.form>=.95 then "Hold W to unrack"
        else "Fine-tune or hold W"
    if s.unrack>=1 then s.released=false s.hint="Release W" end
end

-- One impulse per rep. The deadline stays tied to chest contact, not key order.
local function startDrive(s:State,keys:Keys)
    if s.driveWindow>0 and keys.Shift and keys.W and not keys.S and not s.shiftSpent then
        s.driveWindow=0
        s.shiftSpent=true
        s.drive=.95
    end
end

function Exercise.step(s: State, keys: Keys, dt: number)
    if s.phase=="Failed" then return end
    local load=s.weight/100
    s.clock+=dt
    s.elapsed+=dt
    local up=keys.W and not keys.S
    local down=keys.S and not keys.W
    steer(s,keys,dt,load)
    local profile=s.athlete
    local travel=if profile then profile.rom else 1
    s.peakTilt=math.max(s.peakTilt,math.abs(s.tilt))
    s.peakDrift=math.max(s.peakDrift,math.abs(s.drift))
    if math.abs(s.tilt)>=1 or math.abs(s.drift)>=1 then
        fail(s,if math.abs(s.tilt)>=1 then "Lost balance" else "Off path")
        return
    end
    if not keys.Shift then s.shiftSpent=false end
    if s.phase=="Top" then
        s.legs=false
        s.effort=0
        s.force=0
        s.fatigue=unit(s.fatigue-.008*dt)
        if not keys.W then s.released=true end
        s.hint=if s.released then "Hold S to lower" else "Release W"
        if down and s.released then
            s.begun=true
            s.phase="Lower"
            s.elapsed=0
            s.stall=0
            s.lockTime=0
            s.drive=0
            s.driveWindow=0
            s.hint="Hold S to lower"
        end
        return
    end
    s.legs=false
    local effort=if up and (s.phase=="Press" or s.phase=="Pause") then 1 else 0
    s.effort+=(effort-s.effort)*math.min(1,dt*10)
    local cost=if s.phase=="Press" then .065+s.effort*.05 else .034
    local wasted=.72*math.abs(s.tilt)+.95*math.abs(s.drift)+1-s.form
    if profile then cost/=profile.endurance end
    s.fatigue=unit(s.fatigue+cost*load^1.45*(1+wasted)*dt)
    if s.fatigue>=1 then
        fail(s,"Exhausted")
        return
    end
    if s.phase=="Lower" then
        local speed=(if down then -.84*(.9+.2*load) elseif up then .65 else 0)/travel
        s.velocity+=(speed-s.velocity)*math.min(dt*15,1)
        s.height=unit(s.height+s.velocity*dt)
        s.hint=if down then "Lowering   /   S" elseif up then "Resetting bar" else "Hold S to lower"
        if s.height==0 then
            s.phase="Pause"
            s.velocity=0
            s.elapsed=0
            s.hint=if s.paused then "Hold at chest" else "W   Press"
        elseif s.height==1 and up then
            s.phase="Top"
            s.velocity=0
            s.released=false
        end
    elseif s.phase=="Pause" then
        local waitTime=if s.paused then .75 else .1
        local ready=s.elapsed>=waitTime
        s.hint=if down then "Release S and press W" elseif ready then "Hold W to press" else "Hold at chest"
        if ready and up then
            s.phase="Press"
            s.driveWindow=math.max(0,waitTime+.33-s.elapsed)
            startDrive(s,keys)
            s.legs=s.drive>0
            s.hint="Keep pressing W"
            s.elapsed=0
        elseif s.elapsed>4 then
            fail(s,"Hold timed out")
        end
    elseif s.phase=="Press" then
        s.driveWindow=math.max(0,s.driveWindow-dt)
        startDrive(s,keys)
        s.legs=up==true and s.drive>0
        s.drive=math.max(0,s.drive-dt)
        -- The weak region near one-third travel reduces the available force.
        local sticking=math.exp(-((s.height-.33)/.19)^2)
        local level=1-.55*unit((math.abs(s.tilt)-.105)/.795)^1.2
        local line=1-.64*unit((math.abs(s.drift)-.105)/.71)^1.12
        local stability=level*line*(.39+.61*s.form)
        local grip=1-.046*math.abs(s.grip)+s.grip*.019
        local precision=1+.065*unit(1-math.max(math.abs(s.drift),math.abs(s.tilt))/.31)
        local force=111*grip*precision*(1-.53*s.fatigue)*stability*(1-.17*sticking)
        -- Strength and fatigue scale the extra impulse only, never the base press.
        local bonus=if s.legs then .16+.04*s.feet else 0
        if profile then
            -- Different muscles limit the first push and the lockout.
            local mix=unit((s.height-.18)/.62)
            force*=profile.bottom+(profile.top-profile.bottom)*mix
            bonus*=profile.drive
        end
        s.force=force*s.effort*(1+bonus)
        local reserve=s.force-s.weight
        local target=(if down then -.86 else math.clamp(reserve/39,-.64,1.33))/travel
        s.slowest=math.max(s.slowest,s.elapsed)
        s.velocity+=(target-s.velocity)*dt*8
        s.height=unit(s.height+s.velocity*dt)
        s.stall=if s.velocity<=.02 then s.stall+dt else 0
        if s.stall>.95 or (s.height==0 and s.elapsed>.48 and s.velocity<-.05) then
            fail(s,"Bar stalled")
            return
        end
        s.hint=if down then "Lowering bar" elseif up then "Keep pressing W" else "Hold W to press"
        if s.height==1 and up and reserve>0 and math.abs(s.tilt)<.46 and math.abs(s.drift)<.46 then
            s.hint="Hold lockout"
            s.lockTime+=dt
            if s.lockTime>=.15 then
                s.reps+=1
                s.phase="Top"
                s.velocity=0
                s.elapsed=0
                s.legs=false
                s.released=false
                s.hint="Release W"
                return
            end
        else
            s.lockTime=0
        end
    end
    if math.abs(s.tilt)>.29 and s.phase~="Failed" then
        s.hint=if s.tilt>0 then "Mouse left" else "Mouse right"
    end
end

return table.freeze(Exercise)
