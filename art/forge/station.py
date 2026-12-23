"""IRON LEGACY B-01. Coordinates in Studio studs. The moving hooks live in Gym.Bench."""

def build_station():
    black, rubber, pad = '171C24', '0D1015', '21252D'
    steel, zinc, inset = '454E59', 'C6CFD7', '090C11'
    red, crimson, white = 'E62639', '9F1728', 'F2F4F6'
    soft = 'SmoothPlastic'

    # The top plane must stay at 1.60, centred on the athlete's spine.
    box('RearBridge', (0,.28,-39), (4.84,.30,.32), black)
    box('RearStand', (0,.76,-38.73), (.48,.91,.52), black)
    box('FrontFoot', (0,.25,-34.95), (2.11,.24,.43), black)
    box('FrontStand', (0,.70,-34.95), (.56,.96,.40), black)
    box('Spine', (0,.92,-36.70), (.36,.48,4.55), black)
    box('Frame', (0,1.20,-36.70), (1.39,.15,4.56), steel)
    box('Piping', (0,1.29,-36.70), (1.51,.055,4.59), red,soft,bevel=.019)
    box('Pad', (0,1.45,-36.70), (1.52,.30,4.60), pad,'Fabric',bevel=.095)
    box('HeadrestBand', (0,1.603,-38.64), (1.25,.014,.36), black,soft,bevel=.006)
    label('PadBrand', (0,1.612,-38.64), 1.08,.19,'Top','IRON LEGACY',white)
    box('Faceplate', (0,.77,-34.73), (.66,.46,.058), red)
    label('ModelNumber', (0,.78,-34.693), .55,.25,'Back','B-01',white)
    box('CrossTie', (0,.25,-34.95), (4.60,.20,.28), steel)

    for s in (-1,1):
        x = 2.36*s
        outside = 'Right' if s==1 else 'Left'
        # Double-sided vinyl seam, angled side reinforcement and hardware.
        box('Welt', (.704*s,1.598,-36.70), (.022,.014,4.38), crimson,soft,bevel=.005)
        box('PadRail', (.705*s,1.18,-36.70), (.055,.11,4.26), black)
        box('FrameBrace', (.192*s,.70,-35.36), (.12,.18,1.10), red,rot=(39,0,0))
        box('FrontShoe', (.994*s,.25,-34.95), (.27,.30,.51), rubber,soft)
        for y in (.62,.92):
            cyl('Rivet', (.26*s,y,-34.691), .038,.055,'Z',zinc)

        # Tread platform, including the original contact height and footprint.
        for z in (-35.25,-34.05):
            box('StepRiser', (s*1.34,.60,z), (.21,.94,.22), black)
            box('StepShoe', (s*1.34,.18,z), (.41,.16,.33), rubber,soft)
        box('StepFlange', (s*1.34,.97,-34.64), (.93,.15,1.77), crimson)
        box('Step', (s*1.34,1.11,-34.64), (1.04,.13,1.84), steel,'DiamondPlate')
        for i in range(-2,3):
            box('Traction', (s*1.34,1.181,-34.64+.30*i), (.86,.019,.075), rubber,soft,bevel=.006)

        # Ground cassette with flush tie-downs. Outer edges clear the plate stack.
        box('Runner', (x,.26,-37.03), (.47,.30,4.65), black)
        box('RunnerInlay', (x+s*.236,.29,-36.83), (.018,.054,3.82), red,bevel=.005)
        for z in (-34.78,-39.28):
            box('FloorBoot', (x,.27,z), (.55,.34,.43), rubber,soft)
            box('BootPlate', (x,.452,z), (.44,.045,.30), steel)
            cyl('Anchor', (x,.484,z), .047,.119,'Y',zinc)

        # Red powder-coated column, dark recesses, side identification panel.
        # BenchService retains the original Hook/HookLip/Stop at all three heights.
        box('Upright', (x,2.61,-38.25), (.37,4.63,.36), red)
        box('Socket', (x,.65,-38.25), (.49,.62,.52), black)
        box('SocketLip', (x,.96,-38.25), (.53,.092,.56), steel)
        box('PostBrace', (x,1.01,-38.73), (.19,.24,1.43), red,rot=(-55,0,0))
        for y in (.55,.79):
            cyl('SocketBolt', (x,y,-37.971), .069,.126,'Z',zinc)
        box('Plug', (x,4.956,-38.25), (.41,.11,.405), rubber,soft)
        box('Crown', (x,4.70,-38.25), (.39,.30,.38), black)
        label('PostNumber', (x,4.70,-38.05), .30,.18,'Back','01',white)
        box('HoleChannel', (x,2.764,-38.065), (.195,3.45,.029), crimson,bevel=.009)
        box('OuterWeb', (x+s*.188,2.76,-38.25), (.028,3.48,.21), black,bevel=.009)
        for i in range(12):
            y=1.22+.28*i
            cyl('PinHole', (x,y,-38.043), .025,.109,'Z',inset)
            if i in (0,4,8,11):
                box('IndexMark', (x+s*.137,y,-38.058), (.071,.022,.032), white,soft,bevel=.005)
        for y in (1.33,2.07,4.26):
            cyl('LockWasher', (x+s*.208,y,-38.25), .035,.152,'X',steel)
            cyl('LockBolt', (x+s*.24,y,-38.25), .055,.095,'X',zinc)

        # Competition spotter rail, rubber strike liner and pull pin.
        box('SafetyTower', (x,1.27,-35.25), (.30,1.88,.30), steel)
        box('SafetySocket', (x,.71,-35.25), (.42,.77,.44), black)
        box('SafetyBrace', (x,.68,-35.68), (.19,.18,1.08), crimson,rot=(-41,0,0))
        box('SafetySleeve', (x,1.93,-35.25), (.39,.51,.42), red)
        box('Catch', (x,2.24,-36.60), (.31,.19,3.00), black)
        box('Rubber', (x,2.36,-36.60), (.32,.05,2.95), rubber,soft,bevel=.014)
        box('SafetyNose', (x,2.235,-35.092), (.37,.24,.117), red)
        cyl('PinSeat', (x,1.92,-35.01), .092,.232,'Z',steel)
        cyl('PullPin', (x,1.92,-34.904), .15,.145,'Z',zinc)
        cyl('PullKnob', (x,1.92,-34.812), .087,.219,'Z',black)
        for y in (.53,.89):
            cyl('Bolt', (x,y,-35.012), .066,.116,'Z',zinc)
        box('SafetyFlash', (x+s*.158,2.236,-36.65), (.018,.142,2.08), crimson,bevel=.005)
        label('SafetyBrand', (x+s*.174,2.235,-36.65), 1.63,.127,outside,'IRON LEGACY',white)
        box('HandleBand', (x,.86,-35.253), (.424,.10,.45), red)

build_station()