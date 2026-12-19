"""Blender 4.3 asset builder. blender -b -t 4 --python this.py -- OUTPUT_DIR"""
import bpy, math, pathlib, sys
from mathutils import Vector

OUT = pathlib.Path(sys.argv[sys.argv.index('--')+1])
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
src = bpy.data.collections.new('R01 • editable console modules')
bpy.context.scene.collection.children.link(src)

def place(o, name, mat=None):
    o.name = name
    if mat: o.data.materials.append(mat)
    if src not in o.users_collection:
        for c in list(o.users_collection): c.objects.unlink(o)
        src.objects.link(o)
    return o

def material(name, rgb, metal=.38, rough=.42, glow=0):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF')
    for key,v in {'Base Color':(*rgb,1),'Metallic':metal,'Roughness':rough,'Emission Color':(*rgb,1),'Emission Strength':glow}.items(): b.inputs[key].default_value=v
    return m

alloy=material('Slate ceramic-coated aluminium',(.105,.155,.189),.56,.35)
edge=material('Blue brushed titanium',(.235,.38,.44),.72,.29)
black=material('Carbon-polymer seals',(.026,.038,.046),.12,.62)
dark=material('Antireflective panel',(.012,.036,.040),.15,.46)
copper=material('Copper safety anodization',(.64,.252,.064),.43,.39)
diode=material('Cyan diagnostics',(.035,.53,.67),.13,.33,2)
warning=material('Amber diagnostics',(.95,.24,.045),.16,.43,1.35)
silver=material('Zinc plated hardware',(.53,.59,.59),.77,.25)

def bevel(o, width, segs=2):
    b=o.modifiers.new('Machined roundovers','BEVEL')
    b.width=width
    b.segments=segs
    n=o.modifiers.new('Weighted corner normals','WEIGHTED_NORMAL')
    n.keep_sharp=True
    return o

def point(x,z,y):
    return (x,-z,y) # Godot X/front Z/height Y -> Blender X/-Y/Z

def box(name, x,z,y, w,d,h, mat, radius=.007, segs=2):
    bpy.ops.mesh.primitive_cube_add(size=1,location=point(x,z,y))
    o=place(bpy.context.object,name,mat)
    o.dimensions=(w,d,h)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return bevel(o,radius,segs) if radius else o

def bolt(name,x,z,y,rad=.016):
    bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=rad,depth=.011,location=point(x,z,y),rotation=(math.pi/2,0,0))
    o=place(bpy.context.object,name,silver)
    bevel(o,.002)
    slot=box(name+' recessed drive',x,z+.007,y,rad*1.14,.0028,.0032,black,.0004)
    slot.rotation_euler.y=.61

def hose(name, coords, material, width):
    c=bpy.data.curves.new(name,'CURVE')
    c.dimensions='3D'
    c.resolution_u=4
    c.bevel_depth=width
    c.bevel_resolution=2
    s=c.splines.new('BEZIER')
    s.bezier_points.add(len(coords)-1)
    for bp,p in zip(s.bezier_points,coords):
        bp.co=point(*p)
        bp.handle_left_type=bp.handle_right_type='AUTO'
    place(bpy.data.objects.new(name,c),name,material)

box('Wall saddle • structural backplate',0,.050,0,1.687,.098,.800,black,.031,3)
box('Cast central housing',0,.120,0,1.573,.165,.748,alloy,.047,4)
box('Panel inside tray',0,.192,.047,1.322,.030,.523,black,.035,3)
box('Inset diagnostics screen',0,.206,.047,1.270,.017,.482,dark,.020,3)
box('Top folded lip',0,.192,.334,1.47,.065,.066,edge,.015,3)
box('Lower service chassis',0,.190,-.283,1.455,.070,.102,alloy,.017,3)
box('Top alignment stripe',-.42,.226,.339,.340,.008,.008,copper,.002)
for side in (-1,1):
    boss=side*.735
    box('Armored side rail',boss,.195,.015,.113,.086,.576,edge,.027,3)
    box('Safety ear inset',boss,.237,.015,.066,.019,.355,copper,.015,3)
    for i in range(6):
        box('Vent recess',side*(.424+i*.035),.229,-.279,.014,.011,.042,black,.004)
    for y in (-.319,.329):
        bolt('Captive fastener',side*.681,.238,y)
    for y in (-.165,.242):
        bolt('Display frame micro-fastener',side*.63,.231,y,.009)
    for i in range(4):
        box('Stamped key',side*.76,.251,-.105+i*.038,.027,.012,.021,black,.004)
    for j in range(2):
        x=side*(.486+j*.065)
        box('Cable gland',x,.150,-.369,.039,.052,.042,edge,.009)
        hose('External braided pigtail',[(x,.152,-.385),(x,.155,-.430),(x+side*.027,.097,-.465),(x+side*.036,.043,-.428)],black,.010)
for i in range(7):
    box('Meter LED %02d'%i,-.172+i*.057,.231,-.290,.026,.012,.016,warning if i==6 else diode,.003)
for i in range(3):
    box('Link diode',.334+.024*i,.228,.333,.013,.005,.012,diode,.002)

asset = list(src.objects)
render_coll=bpy.data.collections.new('Presentation • not exported')
bpy.context.scene.collection.children.link(render_coll)

def on_stage(o):
    for c in list(o.users_collection): c.objects.unlink(o)
    render_coll.objects.link(o)
    return o

def aim(o,target): o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def lamp(name,loc,power,colour,size):
    data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=colour;data.shape='DISK';data.size=size
    o=bpy.data.objects.new(name,data);render_coll.objects.link(o);o.location=loc;aim(o,(0,-.12,0))
lamp('Softbox',(-2,-3,3),340,(.78,.92,1),3)
lamp('Warm shoulder',(2,-1.1,1.2),175,(1,.62,.36),2)
lamp('Cyan fill',(0,-2,-1.2),105,(.36,.77,1),1.6)
bpy.ops.object.text_add(location=(-.335,-.222,.132),rotation=(math.pi/2,0,0))
t=on_stage(bpy.context.object);t.name='Mock status artwork • Blender preview only';t.data.body='RELAY 01 / LINK CONTROL\nSYSTEM ONLINE';t.data.size=.079;t.data.space_line=1.19;t.data.align_x='LEFT';t.data.materials.append(diode)
bpy.ops.object.camera_add(location=(1.50,-2.60,1.13))
cam=on_stage(bpy.context.object);cam.data.type='ORTHO';cam.data.ortho_scale=2.13;aim(cam,(0,-.15,-.051))
sc=bpy.context.scene
sc.camera=cam
sc.world.color=(.12,.12,.12)
sc.world.use_nodes=True
sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.085,.113,.155,1)
sc.world.node_tree.nodes['Background'].inputs[1].default_value=.40
sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False
sc.render.resolution_x=1050;sc.render.resolution_y=760;sc.render.resolution_percentage=100
sc.render.image_settings.file_format='JPEG'
sc.render.filepath=str(OUT/'Relay_Console_Studio.jpg')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Relay_Console_Master.blend'))

# Compress the Godot export to one visual surface per material. The editable
# .blend is saved before baking; function/status text are still owned by Godot.
bpy.ops.object.select_all(action='DESELECT')
deps=bpy.context.evaluated_depsgraph_get()
baked={}
for o in asset:
    evaluated=o.evaluated_get(deps)
    mesh=bpy.data.meshes.new_from_object(evaluated)
    if not mesh.materials: continue
    material_key=mesh.materials[0].name
    copy=bpy.data.objects.new(o.name,mesh)
    bpy.context.scene.collection.objects.link(copy)
    copy.matrix_world=o.matrix_world.copy()
    baked.setdefault(material_key,[]).append(copy)
for mat, objects in baked.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    objects[0].name='RelayShell_'+mat
bpy.ops.object.select_all(action='DESELECT')
tri=0
for objects in baked.values():
    o=objects[0];o.select_set(True);o.data.calc_loop_triangles();tri+=len(o.data.loop_triangles)
print(f'RELAY CONSOLE {len(asset)} editable parts; {len(baked)} batches; {tri} triangles')
bpy.ops.export_scene.gltf(filepath=str(OUT/'relay_console_shell.glb'),export_format='GLB',use_selection=True)
bpy.ops.wm.open_mainfile(filepath=str(OUT/'Relay_Console_Master.blend'))
bpy.ops.render.render(write_still=True)
