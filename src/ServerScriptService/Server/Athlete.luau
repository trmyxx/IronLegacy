--!strict
-- Gameplay units. Storage keys are independent of the displayed order.
local Athlete = {}
type Stats = {[string]:number}
type Muscles = {[string]:Stats}
export type Profile = {
    body:Stats, muscles:Muscles, skills:Stats, updated:number, lastSet:number,
    fatigue:number, overload:number, reps:number, sets:number, awareness:number,
    competition:number, reputation:number, squatReps:number?,
}
export type SetInfo = {
    weight:number, grip:number, reps:number, form:number, fatigue:number, exercise:string?,
    failed:boolean, reason:string, accuracy:number, seconds:number,
}
local groups = {
    {name="Chest", parts={"Upper","Middle","Lower"}},
    {name="Back", parts={"Lats","Upper back","Rhomboids","Traps","Spinal erectors"}},
    {name="Shoulders", parts={"Front delts","Side delts","Rear delts","Rotator cuff"}},
    {name="Biceps", parts={"Long head","Short head","Brachialis"}},
    {name="Triceps", parts={"Long head","Lateral head","Medial head"}},
    {name="Forearms", parts={"Flexors","Extensors","Brachioradialis","Grip"}},
    {name="Legs", parts={"Quads","Hamstrings","Glutes","Adductors","Abductors","Calves","Soleus"}},
    {name="Core", parts={"Rectus","Obliques","Deep stabilizers"}},
}
-- Each exercise supplies a recruitment vector in the group's display order.
local bench: {[string]:{number}} = {
    Chest={.74,1,.82}, Back={.22,.28,.26,.13,.08}, Shoulders={.68,.11,.15,.37},
    Biceps={.035,.03,.04}, Triceps={.64,.81,.76}, Forearms={.19,.14,.12,.32},
    Legs={.12,.06,.13,.03,.04,.055,.045}, Core={.16,.14,.22},
}
local squat:{[string]:{number}}={
    Legs={1,.53,.92,.5,.23,.17,.12}, Core={.46,.48,.8}, Back={.1,.26,.14,.22,.48},
}
local baseline:Stats = {strength=25,mass=20,endurance=25,recovery=25,
    activation=25,stability=25,fatigue=0,pump=0}
local keys = {} :: {[string]:boolean}
for _,g in groups do
    for _,part in g.parts do keys[g.name.."/"..part]=true end
end
local function percent(x:number):number return math.clamp(x,0,100) end
function Athlete.new(now:number):Profile
    local muscles:Muscles = {}
    for key in keys do muscles[key]=table.clone(baseline) end
    return {body={height=0,build=0,arms=0,legs=0,shoulders=0,look=0,hair=0,face=0},
        skills={Bench=0,Squat=0}, squatReps=0, muscles=muscles, updated=now,lastSet=0,
        fatigue=0,overload=0,reps=0,sets=0,awareness=0,competition=0,reputation=0}
end

-- Reject missing or extra fields, sparse arrays, non-finite values and wrong types.
local function matches(t:any,fields:any):boolean
    if type(t)~="table" or getmetatable(t)~=nil then return false end
    for k in fields do if t[k]==nil then return false end end
    for k in t do if fields[k]==nil then return false end end
    return true
end
local function bounded(x:any,lo:number,hi:number,integer:boolean?):boolean
    return type(x)=="number" and x>=lo and x<=hi and (not integer or x%1==0)
end
local shape = Athlete.new(0)
-- The original payload had a single skill and no split by exercise.
local original:any=table.clone(shape)
original.squatReps=nil
original.skills={Bench=0}
function Athlete.valid(p:any):boolean
    local legacy=matches(p,original)
    if not legacy and not matches(p,shape) then return false end
    if not matches(p.body,shape.body) or not matches(p.skills,if legacy then original.skills else shape.skills)
        or not matches(p.muscles,keys) or not bounded(p.skills.Bench,0,100) then return false end
    if not legacy and (not bounded(p.skills.Squat,0,100) or not bounded(p.squatReps,0,1e11,true)) then return false end
    for k,v in p.body do
        if k=="hair" or k=="face" then
            if not bounded(v,0,1,true) then return false end
        elseif not bounded(v,if k=="look" then 0 else -2,2,true) then return false end
    end
    for _,k in {"fatigue","overload","awareness"} do
        if not bounded(p[k],0,100) then return false end
    end
    for _,k in {"updated","lastSet","competition","reputation","sets","reps"} do
        if not bounded(p[k],0,1e11,true) then return false end
    end
    if p.lastSet>p.updated or p.sets>p.reps or (p.squatReps or 0)>p.reps then return false end
    for _,m in p.muscles do
        if not matches(m,baseline) then return false end
        for k,v in m do
            if not bounded(v,baseline[k],if baseline[k]==0 then 100 else 60) then return false end
        end
    end
    return true
end

local fatigueRate,overloadRate=.20,.12
local function muscleRate(m:Stats):number
    return .008*m.recovery+.004*m.endurance
end
local function secondsLeft(amount:number,rate:number):number
    if amount<=0 then return 0 end
    if rate<=0 then return math.huge end
    return math.ceil(amount/rate-1e-9)
end
local function recoverSeconds(p:Profile,dt:number)
    p.fatigue=math.max(0,p.fatigue-dt*fatigueRate)
    p.overload=math.max(0,p.overload-dt*overloadRate)
    for _,m in p.muscles do
        local rate=muscleRate(m)
        m.fatigue=math.max(0,m.fatigue-dt*rate)
        m.pump=math.max(0,m.pump-dt*.35)
    end
end
function Athlete.recover(p:Profile,now:number)
    if now<=p.updated then return end
    recoverSeconds(p,now-p.updated)
    p.updated=now
end
function Athlete.rest(p:Profile,now:number)
    if now<p.updated then return end
    Athlete.recover(p,now)
    recoverSeconds(p,25)
end

local function mean(p:Profile,group:string):Stats
    local values:Stats={}
    for _,g in groups do
        if g.name~=group then continue end
        for _,name in g.parts do
            for k,v in p.muscles[group.."/"..name] do values[k]=(values[k] or 0)+v end
        end
        for k,v in values do values[k]=v/#g.parts end
        return values
    end
    error("Unknown muscle group")
end
function Athlete.modifiers(p:Profile)
    local b=p.body
    local skill=p.skills.Bench*.0013
    local loss=.0017*p.fatigue+.0018*p.overload
    local function capacity(g:string):number
        local m=mean(p,g)
        return (m.strength-25)*.013+(m.activation-25)*.004+(m.mass-20)*.003-.0024*m.fatigue
    end
    local chest,tri,delt=capacity("Chest"),capacity("Triceps"),capacity("Shoulders")
    local back,core=mean(p,"Back"),mean(p,"Core")
    local grip=p.muscles["Forearms/Grip"]
    local endurance=(mean(p,"Chest").endurance+mean(p,"Triceps").endurance)/2
    local function scale(x:number):number return math.clamp(1+x,.55,1.65) end
    return {
        bottom=scale(.72*chest+.28*delt+skill-loss+.009*b.build),
        top=scale(.82*tri+.18*delt+skill-loss+.005*b.arms),
        drive=scale(.65*capacity("Legs")+.35*capacity("Core")+.009*b.legs-loss),
        control=scale((back.stability+core.stability-50)*.007+skill-loss
            -.001*(back.fatigue+core.fatigue)+.01*b.shoulders-.009*b.legs),
        endurance=scale((endurance-25)*.015-loss-.01*b.build),
        rom=scale(.043*b.arms+.012*b.height+.006*b.shoulders),
        grip=scale((grip.strength-25)*.011-.002*grip.fatigue-loss),
    }
end

function Athlete.squatModifiers(p:Profile)
    local legs,core=mean(p,"Legs"),mean(p,"Core")
    local loss=.0017*p.fatigue+.0018*p.overload
    local skill=(p.skills.Squat or 0)*.0013
    local function factor(v:number):number return math.clamp(1+v,.55,1.65) end
    return {
        strength=factor((legs.strength-25)*.013+(legs.mass-20)*.003+(legs.activation-25)*.004
            -.0024*legs.fatigue+skill-loss),
        control=factor((core.stability-25)*.012-.002*core.fatigue+skill-loss),
        endurance=factor((legs.endurance-25)*.015-loss),
        rom=factor(.04*p.body.legs+.012*p.body.height),
    }
end
function Athlete.summary(p:Profile):any
    local list = {} :: {any}
    local totals:Stats={}
    local peak=0
    local remaining=math.max(secondsLeft(p.fatigue,fatigueRate),secondsLeft(p.overload,overloadRate))
    for _,g in groups do
        local avg=mean(p,g.name)
        for k,v in avg do totals[k]=(totals[k] or 0)+v end
        local group:any=avg
        group.name=g.name
        group.parts={}
        local longest=0
        for _,name in g.parts do
            local part:any=table.clone(p.muscles[g.name.."/"..name])
            part.name=name
            peak=math.max(peak,part.fatigue)
            longest=math.max(longest,secondsLeft(part.fatigue,muscleRate(part)))
            table.insert(group.parts,part)
        end
        group.recoverySeconds=if longest==math.huge then -1 else longest
        remaining=math.max(remaining,longest)
        table.insert(list,group)
    end
    for k,v in totals do totals[k]=v/#groups end
    local b=p.body
    local mass=32+(totals.mass-20)*.85+b.build*1.5+b.height
    return {groups=list,body=table.clone(b),strength=totals.strength,mass=mass,
        weight=mass+43+b.build*2+b.height*1.7,endurance=totals.endurance,
        coordination=totals.activation+p.skills.Bench*.1,grip=p.muscles["Forearms/Grip"].strength,
        power=.68*totals.strength+.32*totals.activation,stability=totals.stability,fatigue=p.fatigue,
        readiness=percent(100-.48*p.fatigue-.36*peak-.34*p.overload),
        recoverySeconds=if remaining==math.huge then -1 else remaining,
        squatTechnique=p.skills.Squat or 0,squatReps=p.squatReps or 0,
        technique=p.skills.Bench,awareness=p.awareness,reps=p.reps,sets=p.sets,overload=p.overload,
        competition=p.competition,reputation=p.reputation,hasAttempt=p.lastSet>0,
        rest=if p.lastSet>0 then p.updated-p.lastSet else 0}
end

-- Reusable local training response. An absent group receives no stimulus.
function Athlete.train(p:Profile,loads:{[string]:{number}},gain:number,dose:number)
    for _,g in groups do
        local load=loads[g.name]
        if not load then continue end
        for i,name in g.parts do
            local share=load[i] or 0
            if share<=0 then continue end
            local m=p.muscles[g.name.."/"..name]
            local delta=gain*share*(1-.006*m.fatigue)
            for k,rate in {strength=1,mass=.65,endurance=.81,recovery=.25,activation=.55,stability=.64} do
                m[k]=math.min(60,m[k]+delta*rate*(60-m[k])/(60-baseline[k]))
            end
            m.fatigue=percent(m.fatigue+dose*share*25/m.endurance)
            m.pump=percent(m.pump+dose*share*1.45)
        end
    end
end
function Athlete.finish(p:Profile,info:SetInfo,now:number)
    Athlete.recover(p,now)
    local exercise=info.exercise or "Bench"
    assert(exercise=="Bench" or exercise=="Squat","Unsupported exercise")
    local isSquat=exercise=="Squat"
    local target=if isSquat then squat else bench
    local capacityBase
    if isSquat then capacityBase=120*Athlete.squatModifiers(p).strength
    else
        local mods=Athlete.modifiers(p)
        capacityBase=100*math.min(mods.bottom,mods.top)
    end
    local quality=.45*info.form+.55*info.accuracy
    local capacity=capacityBase*(1-.53*info.fatigue)*(.65+.35*quality)
    local rir=if info.failed then 0 else math.clamp(math.floor((capacity-info.weight)/5+.5),0,5)
    local reason=if info.failed then info.reason else "Completed"
    -- A recorded attempt starts rest even if the bar never reaches lockout.
    p.lastSet=p.updated
    if info.reps<1 then
        if info.failed then
            Athlete.train(p,target,0,4+info.fatigue*8)
            p.fatigue=percent(p.fatigue+3)
            p.overload=percent(p.overload+4)
        end
        return {rir=rir,rpe=10-rir,gain=0,reason=if info.failed then reason else "No reps"}
    end
    local load=math.clamp(info.weight/(if isSquat then 120 else 100),.2,1.4)
    local volume=math.min(12,info.reps)
    local stress=(3+volume*1.55+math.min(45,info.seconds)*.08)*load
    local gain=(.11+.055*volume)*load*(.35+.65*quality)*(1-.005*p.fatigue)
        *(1-.008*p.overload)*(if info.failed then .48 else 1)
    local loads=table.clone(target)
    if not isSquat and info.grip<0 then
        loads.Chest={.53,.7,.6}
        loads.Triceps={.88,1,.96}
    elseif not isSquat and info.grip>0 then
        loads.Chest={.85,1.1,.95}
        loads.Triceps={.44,.61,.55}
    end
    Athlete.train(p,loads,gain,stress+info.fatigue*8+(if info.failed then 9 else 0))
    p.fatigue=percent(p.fatigue+stress*.52+info.fatigue*3+(if info.failed then 6 else 0))
    p.overload=percent(p.overload+math.max(0,p.fatigue-55)*.18+(if info.failed then 12 else 0))
    local previous=p.skills[exercise] or 0
    p.skills[exercise]=percent(previous+gain*quality*2*(1-previous/100))
    if isSquat then p.squatReps=(p.squatReps or 0)+info.reps end
    p.reps+=info.reps
    p.sets+=1
    return {rir=rir,rpe=10-rir,gain=gain,reason=reason}
end
function Athlete.guess(p:Profile,actual:number,guessed:number):number
    if not bounded(actual,0,5,true) or not bounded(guessed,0,5,true) then return 0 end
    local gain=if actual==guessed then (100-p.awareness)*.02 else 0
    p.awareness=percent(p.awareness+gain)
    return gain
end
return table.freeze(Athlete)
