"""Forge side bays. Run build.py -- --wings in Blender. Coordinates in Studio studs."""
frame, steel, alloy, zinc = '171C24', '36404B', '687682', 'B9C7D3'
rubber, pad, red, darkred, white = '0D1015', '21252D', 'E62639', '9F1728', 'F2F4F6'
soft = 'SmoothPlastic'

def bay(side, title, code):
    x = 23 * side
    wall = 28.05 * side
    box('Subfloor',(x,.012,-38.5),(12,.05,21),'16191E',soft)
    for i in range(6):
        for j in range(10):
            box('RubberFloor',(side*(18+i*2),.068,-29-2*j),(1.971,.064,1.971),
                ('393D44','363A40')[(i+j)%2],'Rubber',bevel=.009)
    box('Ceiling',(x,12.65,-38.2),(12,.35,20.7),'16191E',soft)
    box('Rear',(x,6.25,-48.14),(12,12.5,.32),'343943','Concrete')
    box('Wainscot',(x,1.64,-47.90),(12,3.28,.24),'16191E',soft)
    box('Stripe',(x,3.24,-47.76),(12,.10,.04),'EF3038','Neon')
    for i in range(19):
        box('Baffle',(x+(i-9)*.54,7.90,-47.67),(.23,8.79,.44),'16191E',soft)
    box('RearColumn',(side*28.30,6.25,-47.3),(.94,12.5,.96),'16191E')
    box('Redline',(side*28.30,6.25,-46.81),(.14,11,.045),'EF3038','Neon')
    box('IndexPanel',(x,7.76,-47.27),(7.94,4.84,.36),frame)
    box('Inset',(x,7.76,-47.07),(7.72,4.6,.04),rubber,soft)
    label('Number',(x,8.29,-47.03),4.25,2.64,'Back',code,white)
    label('Legend',(x,6.19,-47.03),6.05,.54,'Back',title,white)
    for d in (-1,1):
        box('Tick',(x+d*3.26,8.3,-47.022),(.43,.085,.035),red,'Neon')
        for y in (5.7,9.8):
            cyl('PanelBolt',(x+d*3.63,y,-47.025),.064,.088,'Z',alloy)

    # The original entrance columns stay in place as the inside posts of both bays.
    box('PortalColumn',(wall,6.18,-28.42),(1.23,12.2,.82),frame)
    box('PortalGuard',(wall,1.57,-28.36),(1.32,2.94,1.02),steel,'DiamondPlate')
    box('PortalBand',(wall,3.10,-28.36),(1.37,.16,1.06),red)
    box('PortalReveal',(wall-.46*side,7.4,-27.99),(.12,8.43,.068),red,'Neon')
    for i in range(3):
        box('ColumnSlash',(wall,4.09+.38*i,-27.975),(.85,.16,.07),white,rot=(0,0,-side*24))
    for y in (.47,2.62):
        cyl('GuardBolt',(wall,y,-27.83),.07,.145,'Z',alloy)
    box('EntranceBeam',(side*22.05,11.98,-28.39),(10.78,1.18,.73),frame)
    box('EntranceReveal',(side*22.05,11.37,-28.39),(10.75,.067,.18),red,'Neon')
    label('EntranceWord',(side*22.05,11.98,-28),8.38,.8,'Back',title,white)
    for z in (-30,-34,-38,-42,-46):
        box('Joist',(side*22.9,12.02,z),(12,.82,.31),'343943')
    for z in (-33.5,-42.6):
        for dx in (-2.94,2.94):
            box('Luminaire',(x+dx,11.60,z),(.88,.24,7.04),'343943')
            box('Diffuser',(x+dx,11.45,z),(.61,.11,6.87),'F2F6FF','Neon')
    for z in (-30,-42):
        for y in (10.44,11.26):
            box('TrussChord',(x,y,z),(10.2,.15,.24),frame)
        for dx in (-5,0,5):
            box('TrussHanger',(x+dx,11.08,z),(.13,1.43,.17),steel)
        for i in range(4):
            box('TrussWeb',(x+(i-1.5)*2.5,10.85,z),(2.63,.105,.13),steel,rot=(0,0,(-1)**i*18.16))
        box('TaskStrip',(x,10.34,z),(7.1,.056,.14),'D5E4F1','Neon')
        for dx in (-4.43,4.43):
            box('TrussEnd',(x+dx,10.44,z+.13),(1.33,.14,.026),red)

    for d in (-1,1):
        box('Boundary',(x+d*4.4,.113,-36.5),(.086,.02,11.5),red,soft)
        for j in range(7):
            w=.46 if j%3==0 else .23
            box('Interval',(x+d*(4.5+w/2),.112,-31.5-j*1.5),(w,.02,.07),white if j%3==0 else alloy,soft)
        for i in range(3):
            box('StartSlash',(x+d*(3.08+i*.42),.114,-30.8),(.23,.02,.92),red,soft,rot=(0,-d*24,0))
    label('PlatformCode',(x-2.10,.139,-30.8),1.08,.92,'Top',code,white,red)
    label('PlatformName',(x+.65,.139,-30.8),4.15,.86,'Top',title,white)

def adjustable():
    x,z=-23,-36.18
    for dz,w in ((-3.15,2.58),(1.24,2.06)):
        box('Foot',(x,.29,z+dz),(w,.24,.40),frame)
        for d in (-1,1):
            box('Shoe',(x+d*(w/2-.09),.26,z+dz),(.32,.32,.49),rubber,soft)
            cyl('SteelBolt',(x+d*.7,.42,z+dz),.06,.11,'Y',zinc)
        box('Post',(x,.52,z+dz),(.39,.31,.32),steel)
    box('Spine',(x,.80,z-.99),(.38,.28,4.9),frame)
    box('SeatStand',(x,1.02,z+.74),(.55,.37,1.12),steel)
    box('Piping',(x,1.25,z+.83),(1.58,.07,1.51),red,soft)
    box('Seat',(x,1.444,z+.83),(1.60,.32,1.52),pad,'Fabric',bevel=.1)
    box('Plate',(x,.85,z+1.47),(.46,.38,.034),red)
    label('Model',(x,.85,z+1.5),.42,.23,'Back','U-03',white)
    cyl('Hinge',(x,1.19,z),1.83,.20,'X',steel)
    for d in (-1,1):
        cyl('EndCap',(x+d*.92,1.19,z),.065,.238,'X',red)
        cyl('Pin',(x+d*.955,1.19,z),.039,.104,'X',zinc)
        box('Cheek',(x+d*.255,1.01,z),(.102,.5,.49),steel)
        cyl('Wheel',(x+d*.73,.33,z-3.39),.26,.46,'X',rubber)
        cyl('Hub',(x+d*.87,.33,z-3.39),.045,.25,'X',alloy)
    # Moving pad and gas strut share the same hinge and mounting points in Studio.
    a=radians(30)
    def move(dx,dy,dz):
        return (x+dx,1.19+dy*math.cos(a)-dz*math.sin(a),z+dy*math.sin(a)+dz*math.cos(a))
    base=(x,.94,z-2.92)
    tip=move(0,-.035,-2.18)
    angle=math.degrees(math.atan2(tip[1]-base[1],base[2]-tip[2]))
    cyl('Anchor',base,.68,.23,'X',steel)
    box('Strut',tuple((a+b)*.5 for a,b in zip(tip,base)),(.24,.23,math.dist(tip,base)),red,rot=(angle,0,0))
    group('Backrest')
    cyl('Socket',tip,.69,.23,'X',alloy)
    for name,h,w,t,c,material in [('Cradle',.03,1.41,.14,steel,'Metal'),
                                    ('Piping',.117,1.52,.055,red,soft),('Pad',.292,1.56,.31,pad,'Fabric')]:
        box(name,move(0,h,-1.94),(w,t,3.74),c,material,rot=(30,0,0),bevel=.09)
    for d in (-1,1):
        box('Welt',move(.704*d,.447,-1.94),(.025,.02,3.51),darkred,soft,rot=(30,0,0))
    box('HeadBand',move(0,.448,-3.27),(1.37,.02,.45),frame,soft,rot=(30,0,0))

def sphere(name,pos,dia,c):
    rows.append(['S',name,pos,[dia]*3,c,'Rubber',[0,0,0]])
    bm=bmesh.new()
    bmesh.ops.create_uvsphere(bm,u_segments=32,v_segments=16,radius=dia*.5)
    for face in bm.faces:
        face.smooth=True
    part(name,bm,pos,Matrix.Identity(3),c,'Rubber',0)

def mobility():
    x=23
    for d in (-1,1):
        box('Skid',(x+3.15*d,.236,-44.87),(.44,.272,2.08),frame)
        box('Post',(x+3.15*d,1.88,-45.58),(.27,3.04,.26),steel)
        box('Brace',(x+3.15*d,1.32,-44.92),(.18,.18,2.38),steel,rot=(56,0,0))
    box('RackTop',(x,3.36,-45.58),(6.58,.37,.29),frame)
    label('RackType',(x,3.36,-45.414),5.95,.25,'Back','IRON LEGACY     /     MOBILITY',white)
    for j in range(2):
        y=.62+j*1.41
        z=-44.48-.23*j
        box('Deck',(x,y-.137,z),(6.53,.22,1.76),steel)
        box('DeckPad',(x,y-.022,z),(6.46,.044,1.72),rubber,soft)
        box('Lip',(x,y-.025,z+.86),(6.57,.22,.06),frame)
        box('Edge',(x,y+.058,z+.898),(6.55,.04,.022),red)
        for i in range(4):
            cx=x+(i-1.5)*1.46
            if j==0:
                # Two-tone medicine balls in recessed holders.
                cyl('Cradle',(cx,y+.029,z),.058,.85,'Y',alloy)
                sphere('Ball',(cx,y+.611,z),1.19,pad)
                cyl('Belt',(cx,y+.611,z),.23,1.20,'Y',darkred,'Rubber')
            else:
                dia=.68+.073*i
                cy=y+dia*.5
                sphere('Bell',(cx,cy,z),dia,frame)
                for n in range(8):
                    t1,t2=n*math.pi/8,(n+1)*math.pi/8
                    t=(t1+t2)*.5
                    dx,dy=-.36*math.sin(t),.52*math.cos(t)
                    box('Handle',(cx+.36*math.cos(t),cy+.17+.52*math.sin(t),z),
                        (math.hypot(dx,dy)*.39+.036,.126,.126),alloy,
                        rot=(0,0,math.degrees(math.atan2(dy,dx))))
                cyl('Band',(cx,cy,z+dia*.46),.08,dia*.64,'Z',red)
                cyl('Core',(cx,cy,z+dia*.51),.024,dia*.54,'Z',rubber)
                label('Mass',(cx,cy,z+dia*.54),dia*.43,dia*.26,'Back',str(8+i*4),white)
    for d in (-1,1):
        cx=x+d*2.08
        box('Mat',(cx,.169,-36.7),(3.48,.138,7.63),rubber,'Fabric',bevel=.06)
        box('Inset',(cx,.242,-36.7),(3.28,.026,7.41),pad,'Fabric')
        for dx in (-1.53,1.53):
            box('Stitch',(cx+dx,.261,-36.7),(.035,.02,7.24),darkred,soft)
        label('Brand',(cx,.273,-33.57),1.8,.27,'Top','IRON LEGACY',white)
        cyl('FoamRoller',(cx,.66,-39.36),2.66,.81,'X',frame,'Rubber')
        for n in range(-4,5):
            cyl('Rib',(cx+n*.25,.66,-39.36),.12,.84,'X',steel,'Rubber')
        for edge in (-1,1):
            cyl('RollerRing',(cx+edge*1.29,.66,-39.36),.13,.83,'X',red)
            cyl('RollerCore',(cx+edge*1.36,.66,-39.36),.03,.56,'X',rubber)

group('West')
bay(-1,'FREE WEIGHTS','03')
freeweight_rack('03',-23,5)
group('U03')
adjustable()
group('East')
bay(1,'ACTIVE REST','04')
mobility()

for x in (-23,23):
    data=bpy.data.lights.new('Bay light','AREA')
    data.energy=1650
    data.size=7
    data.color=(.88,.93,1)
    lamp=bpy.data.objects.new('Bay light',data)
    col.objects.link(lamp)
    lamp.location=xyz((x,9.7,-35.5))
    aim(lamp,(x,1,-38))
cam.location=xyz((-18.4,5.15,-22.8))
cam.data.lens=30
aim(cam,(-22.8,4.25,-38))
scene.render.resolution_x,scene.render.resolution_y=1200,760
scene.cycles.samples=8
