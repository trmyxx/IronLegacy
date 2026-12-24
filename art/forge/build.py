"""Run Blender in background with --python build.py. Axes: X,Y,Z (Roblox) -> X,-Z,Y."""
import bpy, bmesh, json, math, sys
wings = "--wings" in sys.argv
from pathlib import Path
from mathutils import Matrix, Vector
from math import radians, pi
here=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=14
scene.cycles.use_denoising=True
scene.render.resolution_x,scene.render.resolution_y=1400,900
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.view_settings.view_transform='AgX'
scene.world=bpy.data.worlds.new('Northlight')
scene.world.color=(.19,.22,.28)
bpy.context.preferences.filepaths.save_version=0
basis=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def xyz(pos):return basis@Vector(pos)
def color(h):
    return tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))
def material(h,kind):
    key=kind+' '+h
    if key in bpy.data.materials:return bpy.data.materials[key]
    m=bpy.data.materials.new(key)
    m.use_nodes=True
    c=(*color(h),1)
    m.diffuse_color=c
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=c
    p.inputs['Metallic'].default_value=.62 if kind=='Metal' else .02
    p.inputs['Roughness'].default_value={'Metal':.28,'Fabric':.76,'DiamondPlate':.46}.get(kind,.44)
    if kind=='Neon':
        p.inputs['Emission Color'].default_value=c
        p.inputs['Emission Strength'].default_value=3.7
    return m
records={}
def group(name):
    global col,rows
    col=bpy.data.collections.new(name)
    scene.collection.children.link(col)
    rows=records.setdefault(name,[])
def attach(n,data,pos,rot,c,kind):
    ob=bpy.data.objects.new(n,data)
    col.objects.link(ob)
    ob.location=xyz(pos)
    ob.rotation_euler=rot.to_euler()
    ob.data.materials.append(material(c,kind))
    return ob
def part(n,bm,pos,rotation,c,mat,bevel):
    mesh=bpy.data.meshes.new(n)
    bm.to_mesh(mesh)
    bm.free()
    ob=attach(n,mesh,pos,rotation,c,mat)
    if bevel>0:
        b=ob.modifiers.new('Soft edges','BEVEL')
        b.width=bevel
        b.segments=3
        b.harden_normals=True
        ob.modifiers.new('Face normals','WEIGHTED_NORMAL')
def box(name,position_xyz,size_xyz,color_hex,mat='Metal',rot=(0,0,0),bevel=.025):
    rows.append(['B',name,position_xyz,size_xyz,color_hex,mat,rot])
    bm=bmesh.new()
    x,y,z=size_xyz
    bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Diagonal((x,z,y,1)))
    a,b,c=map(radians,rot)
    R=Matrix.Rotation(a,3,'X')@Matrix.Rotation(b,3,'Y')@Matrix.Rotation(c,3,'Z')
    part(name,bm,position_xyz,basis@R@basis.transposed(),color_hex,mat,min(bevel,min(size_xyz)*.35))
def cyl(name,position_xyz,length,diameter,axis,color_hex,mat='Metal'):
    rows.append(['C',name,position_xyz,[length,diameter,diameter],color_hex,mat,axis])
    bm=bmesh.new()
    bmesh.ops.create_cone(bm,cap_ends=True,segments=64 if diameter>.6 else 28,radius1=diameter/2,radius2=diameter/2,depth=length)
    for face in bm.faces:face.smooth=len(face.verts)==4
    R={'X':Matrix.Rotation(pi/2,3,'Y'),'Y':Matrix.Identity(3),'Z':Matrix.Rotation(pi/2,3,'X')}[axis]
    part(name,bm,position_xyz,R,color_hex,mat,min(.018,length*.17,diameter*.08))
def label(name,position_xyz,width,height,face,text,color_hex,bg_hex_or_None=None):
    rows.append(['L',name,position_xyz,[width,height],color_hex,face,text,bg_hex_or_None or ''])
    norm=xyz({'Front':(0,0,-1),'Back':(0,0,1),'Left':(-1,0,0),'Right':(1,0,0),'Top':(0,1,0)}[face])
    up=Vector((0,1,0)) if face=='Top' else Vector((0,0,1))
    R=Matrix((up.cross(norm),up,norm)).transposed()
    if bg_hex_or_None:
        bm=bmesh.new()
        bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Diagonal((width,height,.01,1)))
        part(name+' base',bm,position_xyz,R,bg_hex_or_None,'SmoothPlastic',0)
    data=bpy.data.curves.new(name,'FONT')
    data.body=str(text)
    data.align_x='CENTER'
    data.align_y='CENTER'
    data.size=min(height*1.24,width/(.67*len(data.body)))
    data.offset=data.size*.012
    data.extrude=.001
    ob=attach(name,data,position_xyz,R,color_hex,'SmoothPlastic')
    ob.location+=norm*.007
for key in ['station','hall','freeweights','bar','plates']:
    group(key)
    exec(compile((here/(key+'.py')).read_text(encoding='utf-8-sig'),key+'.py','exec'),globals())
def rounded(v):
    if isinstance(v,float):return round(v,5)
    if isinstance(v,(list,tuple)):return [rounded(i) for i in v]
    return v
if not wings:
    (here/'forge.json').write_text(json.dumps({k:rounded(v) for k,v in records.items()},separators=(',',':')),encoding='utf-8')
print('Export',[(key,len(val)) for key,val in records.items()])
# Context for Blender only: the original Roblox room, support hooks and lights.
group('Studio context')
# In Studio the server mirrors the same face onto the inside of each stack.
for row in records['plates']:
    k,n,(x,y,z),sz,h,mat,opt,*rest=row
    if n in ('Core','Collar','Lock','Washer','Lever'):continue
    pos=((6.15 if x>0 else -6.15)-x,y,z)
    if k=='C':cyl(n+' inside',pos,sz[0],sz[1],'X',h,mat)
    if k=='L':label(n+' inside',pos,*sz,'Left' if x>0 else 'Right',opt,h)
box('Deck',(0,.05,-38),(34,.10,21),'252931','SmoothPlastic')
box('Rear wall',(0,6.2,-48),(34,12.4,.3),'20252D')
for s in (-1,1):
    box('Side',((28.85 if wings else 16.85)*s,6.2,-38),(.25,12.4,20),'1C2029')
    box('Hook',(s*2.36,3.53,-37.91),(.41,.20,.74),'444C54')
    box('Lip',(s*2.36,3.66,-37.58),(.41,.19,.09),'252933')
    box('Line',(5.45*s,.105,-36),(.09,.01,11.92),'E62639')
label('Wordmark',(0,7.8,-47.6),14,2,'Back','IRON LEGACY','FFFFFF')
box('Wall LED',(0,3.2,-47.7),(33,.08,.06),'E62639','Neon')
def aim(ob,target):
    ob.rotation_euler=(xyz(target)-ob.location).to_track_quat('-Z','Y').to_euler()
for index,(loc,power,sz,tint) in enumerate([((3,9,-34),1450,5,(.93,.96,1)),((-6,6,-38),940,4,(.7,.82,1)),((0,8,-43),1650,5,(1,.7,.62)),((8,4,-41),610,3,(1,.18,.12))]):
    data=bpy.data.lights.new('Softbox','AREA')
    data.energy=power
    data.size=sz
    data.color=tint
    ob=bpy.data.objects.new('Softbox',data)
    col.objects.link(ob)
    ob.location=xyz(loc)
    aim(ob,(0,2,-37))
cam=bpy.data.objects.new('Bench portrait',bpy.data.cameras.new('IL'))
col.objects.link(cam)
cam.location=xyz((8.4,5.9,-29))
cam.data.lens=43
aim(cam,(0,2.15,-37.05))
scene.camera=cam
if wings:
    # Only the new collections are exported. Keep the original scene and export intact.
    for obj in bpy.data.collections['hall'].objects:
        if obj.name.startswith('Zone'):
            obj.location.x += math.copysign(12, obj.location.x)
    original = set(records)
    exec(compile((here/'wings.py').read_text(encoding='utf-8-sig'),'wings.py','exec'),globals())
    payload = {k:rounded(v) for k,v in records.items() if k not in original}
    (here/'wings.json').write_text(json.dumps(payload,separators=(',',':')),encoding='utf-8')
    print('Wings', [(k,len(v)) for k,v in payload.items()])
bpy.context.view_layer.update()
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.shading.color_type='MATERIAL'
scene.render.filepath='//wings.png' if wings else '//forge.png'
destination = 'TrainingHall.blend' if wings else 'IronLegacy.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(here/destination),compress=True)
