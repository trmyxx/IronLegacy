--!strict
local Config = {
    minWeight=20, maxWeight=160, defaultWeight=40,
    restRate=.03, timeout=120, gripWidth={1.02,1.28,1.53},
    rackZ=-37.85, rackY=3.71, centerZ=-36,
    steps={10,5,2.5,1,.5},
    plates={
        {25,"E43D48",1.95,.24},{20,"297CF7",1.95,.22},{15,"FFC631",1.95,.18},
        {10,"1CAD70",1.95,.15},{5,"F1F3F7",1.6,.13},{2.5,"202733",1.3,.10},
        {1.25,"BABEC5",1,.08},{1,"51AA67",.9,.07},{.5,"F2F3F6",.81,.06},{.25,"98A3B5",.72,.055},
    },
}
function Config.loadout(weight:number)
    local result={}
    local remaining=(weight-20)/2
    for _,plate in Config.plates do
        local mass=plate[1] :: number
        while remaining>=mass do
            table.insert(result,plate)
            remaining-=mass
        end
    end
    return result
end
function Config.rack(height:number)
    return CFrame.new(0,Config.rackY+height*.16,Config.rackZ)
end
return Config