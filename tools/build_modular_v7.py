"""Convert the approved layout to editable, local-origin furniture modules.
Blender source uses one collection per module; Godot assembles the exported parts.
Run with Blender --factory-startup -b -t 6 --python tools/build_modular_v7.py.
"""
import bpy, pathlib, math, re, json
from mathutils import Vector
R=pathlib.Path(__file__).resolve().parents[1]
exec((R/'tools/build_art.py').read_text(encoding='utf-8').split('\nclear()\n')[0])
bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/millennium_room.blend'))
OUT=R/'assets/modules'; OUT.mkdir(exist_ok=True)
groups={}; origins={}; aliases={}; layout=[]
def add(key,objects,origin=None):
    groups.setdefault(key,[]).extend(objects)
    if origin is not None:origins[key]=Vector(origin)
def center(o):
    return sum((o.matrix_world@Vector(v) for v in o.bound_box),Vector())/8
def nearest(p,points):return min(range(len(points)),key=lambda i:(p-Vector(points[i])).length_squared)
def family(o,key,points):
    i=nearest(center(o),points);add(key+'_'+str(i),[o],points[i])
original=list(bpy.context.scene.objects)
stools=[tuple(o.location.xy)+(0,) for o in original if o.name.startswith('Stool seat')]
tables=[(-11,0,0),(13.6,12,0),(-11,16,0)]
plants=[(-9,-8,0),(-17,-21,0),(17,-21,0)]
cartons=[(-17,-18.2,0),(-18.1,-18.4,1.05),(7.5,-2.8,0),(9.5,-2.8,0)]
roof=[(-18.5,16.6,7.35),(19,17.7,7.35),(-9.7,21.5,7.1),(9.7,21.5,7.1)]
for o in original:
    n=re.sub(r'\.\d+$','',o.name);p=center(o)
    if n.startswith(('Foundation','Tile floor','SideWall','EndWall','Ceiling','Skirting','Cornice')):
        bpy.data.objects.remove(o,do_unlink=True);continue
    if n.startswith(('Sofa','Seat cushion','Back cushion')):family(o,'sofa',[(-17,0,0),(9,12,0)])
    elif n.startswith(('Coffee','Tea','Cup','Dining plate')):family(o,'tea_table',tables)
    elif n.startswith(('Console','Cabinet front','CRT','Vase','Flower')):add('tv_console',[o],(18.35,12,0))
    elif n.startswith(('Shelf','Moon shelf','Parkour','Bracket wall','Book')):add('paper_shelf',[o],(18.7,-4,0))
    elif n.startswith(('Planter','Plant stem','Leaf')):family(o,'planter',plants)
    elif n.startswith(('Window','Curtain')):family(o,'window',[(-19.65,-13,0),(-19.65,10,0)])
    elif n.startswith('Divider'):family(o,'divider',[(-6,9,0),(6,-8,0)])
    elif n.startswith(('Stool','Chair back','Dining chair')):family(o,'stool',stools)
    elif n.startswith(('Writing','Desk ')):add('writing_desk',[o],(-16.7,-13,0))
    elif n.startswith(('Side cabinet','Drawer front','Drawer pull')):add('side_cabinet',[o],(-18,-16.1,0))
    elif n.startswith(('Moving carton','Packing tape','Carton')):family(o,'carton',cartons)
    elif n.startswith(('Storage bench','Bench drawer','Folded quilt')):add('storage_bench',[o],(-5.5,-2,0))
    elif n.startswith(('Linen chest','Chest cushion')):add('linen_chest',[o],(12.4,-2.8,0))
    elif n.startswith('Stereo'):add('stereo_cabinet',[o],(14.4,7.1,0))
    elif n.startswith('Speaker'):family(o,'speaker',[(16,8.1,0),(16.35,10.2,0)])
    elif n.startswith(('Shoe','Folded blanket')):add('shoe_cabinet',[o],(-5,-19,0))
    elif n.startswith('Laundry basket'):add('laundry_basket',[o],(3.4,-3.7,0))
    elif n.startswith(('Laundry','Hanging towel')):add('laundry_rack',[o],(4.5,-1,0))
    elif n.startswith(('Fridge','Freezer','Bottle','Fruit')):add('fridge_shell',[o],(18,-17,0))
    elif n.startswith(('West','East','Rear','TV upper')):
        stem=re.split(r'-col| foot| inset| pull| crown',n)[0]
        root=bpy.data.objects[stem+'-col']
        key=stem.lower().replace(' ','_').replace('.','p').replace('-','m')
        add(key,[o],(root.location.x,root.location.y,0))
        # East cabinet fronts used to face the wall. Mirror only their door details.
        if stem.startswith(('East','TV upper')) and (' inset' in n or ' pull' in n):o.location.x=2*root.location.x-o.location.x
    elif n.startswith('Center'):add('wall_landing',[o],(0,21,0))
    elif n.startswith('Roof'):family(o,'roof_chest',roof)
    elif n.startswith(('Pendant','Shade')):family(o,'pendant',[(0,y,0) for y in [-19,-7,7,20]])
    elif n.startswith('Rug'):family(o,'rug',[(-10,0,0),(12,12,0)])
    else:raise RuntimeError('Unassigned object '+o.name)

wood=mat('Walnut modular',(.28,.17,.085),.48)
plaster=mat('Plaster modular',(.7,.67,.59),.85)
tile=mat('Tile modular',(.69,.66,.57),.38)
brass=mat('Brass modular',(.38,.26,.13),.33,.65)
cream=mat('Ivory paint',(.76,.74,.65),.5)
ink=mat('Ink',(.055,.065,.06),.75)
fabric=mat('Fabric piping',(.3,.33,.27),.95)
def build(key,origin,fn):
    before=set(bpy.context.scene.objects);fn();add(key,list(set(bpy.context.scene.objects)-before),origin)

# Repeated architecture tiles. Positions are instances, geometry lives only once per type.
build('floor_tile',(0,0,0),lambda:cube('Tile floor-col',(0,0,-.20),(10,13,.4),tile,.01))
build('ceiling_tile',(0,0,0),lambda:cube('Ceiling-col',(0,0,10.5),(10,13,.2),plaster,.01))
def wall():
    cube('Wall-col',(0,0,5.2),(10,.4,10.4),plaster,.015)
    cube('Skirting',(0,-.26,.22),(10,.15,.44),wood,.02)
    cube('Picture rail',(0,-.24,3.05),(10,.10,.12),wood,.018)
    cube('Cornice',(0,-.29,10.08),(10,.22,.3),cream,.035)
    # Subtle framed lower wainscot panels, no gameplay collision changes.
    for x in [-3.75,-1.25,1.25,3.75]:
        cube('Lower panel',(x,-.211,1.6),(2.36,.028,2.5),cream,.014)
build('wall_panel',(0,0,0),wall)
for key in ['floor_tile','ceiling_tile','wall_panel']:aliases[key]=True
for x in [-15,-5,5,15]:
    for y in [-19.5,-6.5,6.5,19.5]:
        for key in ['floor_tile','ceiling_tile']:layout.append({'module':key,'name':f'{key}_{x}_{y}'.replace('.','p').replace('-','m'),'position':[x,0,-y],'rotation':0})
for y,angle in [(26,0),(-26,math.pi)]:
    for x in [-15,-5,5,15]:layout.append({'module':'wall_panel','name':f'wall_{x}_{y}'.replace('-','m'),'position':[x,0,-y],'rotation':angle})
for x,angle in [(-20,-math.pi/2),(20,math.pi/2)]:
    for y in [-19.5,-6.5,6.5,19.5]:layout.append({'module':'wall_panel','name':f'wall_{x}_{y}'.replace('.','p').replace('-','m'),'position':[x,0,-y],'rotation':angle,'scale':[1.3,1,1]})

# Detailed, separately reusable domestic dressing.
for k,obs in list(groups.items()):
    if k.startswith('pendant_'):
        x,y,_=origins[k]
        build(k,origins[k],lambda x=x,y=y:(cyl('Ceiling rose',(x,y,10.32),.42,.12,brass),cyl('Pendant stem',(x,y,10.02),.045,.55,brass)))
    if k.startswith(('west_','east_','rear_','tv_upper')):
        for o in obs:
            if 'inset' in o.name:o.data.materials.clear();o.data.materials.append(wood)
    if k.startswith('sofa_'):
        # Piping follows the existing cushion perimeter, without altering approved heights.
        for o in list(obs):
            if not o.name.startswith('Seat cushion'):continue
            p=o.location;dx=o.dimensions.x*.48;dy=o.dimensions.y*.48
            build(k,origins[k],lambda p=p.copy(),dx=dx,dy=dy:line('Cushion piping',[(p.x-dx,p.y-dy,p.z+.11),(p.x+dx,p.y-dy,p.z+.11),(p.x+dx,p.y+dy,p.z+.11),(p.x-dx,p.y+dy,p.z+.11),(p.x-dx,p.y-dy,p.z+.11)],.015,fabric))

def clock():
    o=cyl('Clock rim',(0,0,0),1.05,.16,wood);o.rotation_euler.x=math.pi/2
    o=cyl('Clock face',(0,-.10,0),.96,.018,cream);o.rotation_euler.x=math.pi/2
    for i in range(12):
        a=i*math.tau/12;o=cube('Hour index',(math.sin(a)*.79,-.13,math.cos(a)*.79),(.045,.022,.13),ink,.008);o.rotation_euler.y=a
    line('Minute hand',[(0,-.15,0),(.54,-.15,.34)],.018,ink)
    line('Hour hand',[(0,-.17,0),(-.28,-.17,.30)],.028,ink)
build('wall_clock',(0,0,0),clock);aliases['wall_clock']=True
layout.append({'module':'wall_clock','name':'WallClock','position':[7,6.8,25.64],'rotation':math.pi})
def doorway():
    cube('Door slab',(0,0,4.0),(4.9,.12,8),wood,.06)
    for x in [-2.55,2.55]:cube('Door trim',(x,-.06,4.1),(.18,.18,8.2),wood,.035)
    cube('Door trim',(0,-.06,8.2),(5.25,.18,.18),wood,.03)
    for z in [2.1,5.9]:cube('Door inset',(0,-.09,z),(4.1,.08,3.2),cream,.045)
    o=cyl('Door handle',(-1.7,-.23,3.8),.10,.16,brass);o.rotation_euler.x=math.pi/2
build('entry_door',(0,0,0),doorway);aliases['entry_door']=True
layout.append({'module':'entry_door','name':'EntryDoor','position':[0,0,25.65],'rotation':math.pi})
def aircon():
    cube('AC housing',(0,0,0),(4.2,.9,1.4),cream,.16)
    for i in range(7):cube('AC vent',(0,-.465,-.35+i*.08),(3.65,.018,.025),ink,.005)
    cube('AC indicator',(1.6,-.47,.38),(.15,.02,.06),brass,.01)
build('air_conditioner',(0,0,0),aircon);aliases['air_conditioner']=True
layout.append({'module':'air_conditioner','name':'AirConditioner','position':[19.5,8.9,15],'rotation':math.pi/2})

# Store editable collections in Blender at their layout locations. No runtime monolithic GLB.
for k,obs in groups.items():
    collection=bpy.data.collections.new(k);bpy.context.scene.collection.children.link(collection)
    for o in obs:
        for c in list(o.users_collection):c.objects.unlink(o)
        collection.objects.link(o)
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/xiaobai_modular.blend'))

# Godot uses shared external PBR materials, avoiding repeated embedded images in every part.
for m in bpy.data.materials:
    if m.use_nodes:
        for n in list(m.node_tree.nodes):
            if n.type=='TEX_IMAGE':m.node_tree.nodes.remove(n)

for k,obs in groups.items():
    origin=origins[k];bpy.ops.object.select_all(action='DESELECT')
    # Same-height rear units reuse one model; their placement remains independent.
    asset='rear_cabinet' if k.startswith('rear_display') else k
    if not (asset=='rear_cabinet' and (OUT/(asset+'.glb')).exists()):
        for o in obs:o.location-=origin;o.select_set(True)
        bpy.context.view_layer.objects.active=obs[0]
        bpy.ops.export_scene.gltf(filepath=str(OUT/(asset+'.glb')),export_format='GLB',use_selection=True,export_apply=True,export_cameras=False,export_lights=False)
        for o in obs:o.location+=origin
    if k not in aliases:layout.append({'module':asset,'name':k,'position':[round(origin.x,4),round(origin.z,4),round(-origin.y,4)],'rotation':0})
(R/'tools/modular_layout.json').write_text(json.dumps(layout,indent=2),encoding='utf-8')
print('MODULAR_V7_OK',len(groups),'module groups',len(layout),'placements')
