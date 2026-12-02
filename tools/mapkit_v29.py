"""Modular environment kit. Authoring coordinates are Godot Y-up.
One real metre = 4 game units; characters represent approximately 40–55 cm.
Export each furniture piece separately, with intentionally open collision space.
"""
import bpy,math,random,json
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1];OUT=R/'assets/models/mapkit_v29';SRC=R/'art_source/mapkit_v29'
random.seed(29012);catalog={};collisions=[];asset=''
palette={'wood':(.24,.115,.050,.63,0),'oak':(.40,.24,.11,.68,0),'steel':(.40,.44,.43,.30,.92),'iron':(.042,.050,.053,.54,.75),'plastic':(.30,.065,.035,.46,0),'cream':(.72,.67,.52,.53,0),'yellow':(.68,.44,.065,.46,0),'teal':(.045,.24,.22,.5,0),'cloth':(.18,.23,.18,.93,0),'tile':(.58,.67,.61,.31,0),'black':(.018,.023,.025,.56,.2),'screen':(.07,.16,.19,.26,0),'glass':(.11,.22,.20,.18,.1),'foam':(.065,.30,.30,.75,0),'orange':(.57,.17,.045,.68,0),'ceramic':(.75,.73,.66,.25,0),'meat':(.36,.11,.035,.44,0),'char':(.026,.017,.009,.89,0),'corn':(.80,.48,.07,.51,0),'leaf':(.14,.28,.065,.68,0),'fish':(.26,.29,.25,.40,0),'broth':(.20,.055,.018,.23,0),'mushroom':(.61,.42,.23,.73,0),'purple':(.10,.028,.045,.43,0),'rubber':(.025,.029,.030,.95,0)}
mats={}
def mat(key):
    if key in mats:return mats[key]
    r,g,b,rough,metal=palette[key];m=bpy.data.materials.new('V29_'+key);m.diffuse_color=(r,g,b,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(r,g,b,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
    mats[key]=m;return m
def point(p):return (p[0],-p[2],p[1])
def start(name):
    global collisions,asset
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False);collisions=[];asset=name
def finish(o,name,key):
    o.name=name;o.data.materials.append(mat(key));return o
def box(name,p,s,key='wood',bevel=.04,solid=False):
    bpy.ops.mesh.primitive_cube_add(size=1,location=point(p));o=bpy.context.object;o.dimensions=(s[0],s[2],s[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel:
        m=o.modifiers.new('Manufactured edge radius','BEVEL');m.width=min(bevel,min(s)*.23);m.segments=3
        bpy.ops.object.modifier_apply(modifier=m.name)
        m=o.modifiers.new('Face weighted normals','WEIGHTED_NORMAL');m.keep_sharp=True;bpy.ops.object.modifier_apply(modifier=m.name)
    finish(o,name,key)
    if solid:collisions.append({'shape':'box','pos':p,'size':s,'surface':'wood' if key in ['wood','oak'] else 'tile'})
    return o
def cyl(name,p,r,h,key='steel',solid=False):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=r,depth=h,location=point(p));o=bpy.context.object
    m=o.modifiers.new('Rounded cylinder rims','BEVEL');m.width=min(.035,h*.12);m.segments=3;bpy.ops.object.modifier_apply(modifier=m.name)
    for f in o.data.polygons:f.use_smooth=len(f.vertices)==4
    finish(o,name,key)
    if solid:collisions.append({'shape':'cylinder','pos':p,'radius':r,'height':h,'surface':'tile'})
    return o
def ell(name,p,s,key='cream',rough=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=16,location=point(p));o=bpy.context.object;o.scale=(s[0],s[2],s[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if rough:
        normals=[v.normal.copy() for v in o.data.vertices]
        for v in o.data.vertices:v.co+=normals[v.index]*(math.sin(v.co.x*81+v.co.y*113)*math.sin(v.co.z*97)*.009)
    for f in o.data.polygons:f.use_smooth=True
    return finish(o,name,key)
def rod(name,a,b,r,key='steel'):
    a,b=Vector(point(a)),Vector(point(b));mid=(a+b)*.5
    bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=r,depth=(b-a).length,location=mid);o=bpy.context.object;o.rotation_mode='QUATERNION';o.rotation_quaternion=Vector((0,0,1)).rotation_difference(b-a)
    for f in o.data.polygons:f.use_smooth=len(f.vertices)==4
    return finish(o,name,key)
def ring(name,p,r,thick,key='steel'):
    bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=thick,major_segments=40,minor_segments=10,location=point(p));return finish(bpy.context.object,name,key)
def collision(p,s):collisions.append({'shape':'box','pos':p,'size':s,'surface':'tile'})
def save(top=None,footprint=None):
    # Join by material, but retain screen names for the existing runtime shaders.
    groups={}
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH':continue
        if o.name.startswith(('ScreenGlass','CRTGlass')):continue
        groups.setdefault(o.data.materials[0].name,[]).append(o)
    for key,objects in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in objects:o.select_set(True)
        bpy.context.view_layer.objects.active=objects[0]
        if len(objects)>1:bpy.ops.object.join()
        bpy.context.object.name=key
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.context.scene.objects:
        if o.type=='MESH':
            bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);o.select_set(False)
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC/(asset+'.blend')))
    bpy.ops.export_scene.gltf(filepath=str(OUT/(asset+'.glb')),export_format='GLB',export_apply=True)
    catalog[asset]={'collisions':collisions,'top':top,'footprint':footprint}
    print('V29_MODULE',asset,len(collisions),flush=True)
def legs(w,d,h,key='steel',th=.16):
    for x in [-w/2+th,w/2-th]:
        for z in [-d/2+th,d/2-th]:box('Leg',(x,h/2,z),(th,h,th),key,solid=True)
def table(w=5.4,d=3.2,h=3,key='wood'):
    box('Worktop',(0,h-.10,0),(w,.20,d),key,.08,True);legs(w-.25,d-.25,h-.20)
    for z in [-d*.38,d*.38]:rod('Cross brace',(-w*.44,.65,z),(w*.44,.65,z),.05)
def tray(p=(0,0,0),w=1.45,d=.9):
    x,y,z=p;box('Tray bottom',(x,y+.027,z),(w,.054,d),'steel',.025)
    for dz in [-d/2,d/2]:box('Tray lip',(x,y+.075,z+dz),(w,.09,.04),'steel',.018)
    for dx in [-w/2,w/2]:box('Tray lip',(x+dx,y+.075,z),(.04,.09,d),'steel',.018)
def plate(p=(0,0,0),r=.53):
    cyl('Plate',(p[0],p[1]+.027,p[2]),r,.054,'ceramic');ring('Glazed rim',(p[0],p[1]+.056,p[2]),r*.92,.025,'ceramic')

bpy.ops.wm.read_factory_settings(use_empty=True)
start('dining_table');table();save(3,[5.4,3.2])
start('prep_counter');table(5.4,2.7,3.5,'steel');box('Bottom shelf',(0,.55,0),(4.95,.10,2.1),'steel',solid=True);box('Raised backsplash',(0,3.68,-1.30),(5.4,.36,.10),'steel');save(3.5,[5.4,2.7])
start('serving_counter');table(4.8,2.5,3.25,'wood');box('Front fascia',(0,2.25,-1.10),(4.4,1.7,.12),'wood',solid=True);save(3.25,[4.8,2.5])
start('grill');legs(5.5,2.5,2.8);box('Fire box',(0,2.95,0),(5.7,.68,2.65),'iron',.08,True)
collision((0,3.43,0),(5.45,.05,2.34))
for z in [-1.22,1.22]:box('Rolled lip',(0,3.40,z),(5.8,.13,.12),'steel')
for i in range(32):rod('Grill bar',(-2.7+i*.174,3.43,-1.17),(-2.7+i*.174,3.43,1.17),.025,'iron')
for x in [-2.3,-1.2,0,1.2,2.3]:ell('Charcoal',(x,3.28,0),(.25,.10,.34),'char',True)
for x in [-2.1,2.1]:cyl('Control knob',(x,2.96,1.37),.15,.09,'black').rotation_euler.x=math.pi/2
box('Grease tray',(0,2.25,0),(3.3,.12,1.6),'steel');save(3.455,[5.8,2.8])
for key,h in [('stool',1.8),('step_stool',.95)]:
    start(key);box('Moulded seat',(0,h-.10,0),(1.65,.20,1.5),'plastic',.12,True);legs(1.42,1.26,h-.20,'plastic',.15)
    for z in [-.48,.48]:rod('Stretcher',(-.57,.44,z),(.57,.44,z),.065,'plastic')
    save(h,[1.65,1.5])
start('chair');box('Seat',(0,1.69,0),(1.9,.22,1.8),'wood',.10,True);legs(1.75,1.65,1.6,'wood',.15)
for x in [-.78,.78]:box('Backpost',(x,2.30,-.73),(.14,2.8,.15),'wood',solid=True)
for y in [2.25,2.68,3.11,3.50]:box('Back slat',(0,y,-.74),(1.70,.24,.13),'oak',.035,True)
save(1.8,[1.9,1.8])
start('bench');box('Seat',(0,1.3,0),(5.3,.20,1.6),'oak',.06,True);legs(4.8,1.25,1.2,'iron',.18);save(1.4,[5.3,1.6])
for key,h in [('crate',.95),('crate_double',1.90),('crate_triple',2.85)]:
    start(key)
    for j in range(round(h/.95)):
        box('Case',(0,.475+j*.95,0),(1.95,.95,1.85),'oak',.045,True)
        for x in [-.78,.78]:box('Vertical slat',(x,.475+j*.95,.937),(.12,.87,.035),'wood',.01)
        for y in [.19,.72]:box('Vent gap',(0,j*.95+y,.957),(1.35,.09,.012),'black',.001)
    save(h,[1.95,1.85])
start('booth_canopy')
for x in [-5.7,5.7]:
    for z in [-2.0,2.0]:box('Frame',(x,3.2,z),(.13,6.4,.13),'iron',solid=True)
for z in [-2.05,2.05]:box('Rafter',(0,6.38,z),(11.7,.18,.16),'iron')
box('Canvas roof',(0,6.5,0),(12,.10,4.7),'cloth',.025)
for i in range(12):box('Canvas valance',(-5.5+i,6.26,2.36),(.99,.43,.05),'plastic' if i%2 else 'cream',.01)
save(None,[12,4.7])
start('waste_bin');cyl('Container',(0,1.3,0),.83,2.6,'teal',True);ring('Upper rim',(0,2.58,0),.83,.075,'black');cyl('Lid',(0,2.70,0),.9,.18,'black');save(2.79,[1.8,1.8])
start('umbrella');cyl('Heavy base',(0,.16,0),1.0,.32,'iron',True);cyl('Pole',(0,3.6,0),.065,7.1,'steel',True)
bpy.ops.mesh.primitive_cone_add(vertices=48,radius1=4.1,radius2=.2,depth=.68,location=point((0,6.9,0)));finish(bpy.context.object,'Canvas canopy','cloth')
for i in range(8):a=i*math.tau/8;rod('Canopy rib',(0,7.2,0),(math.cos(a)*4.0,6.56,math.sin(a)*4.0),.025,'steel')
save(None,[8.2,8.2])
start('computer_desk');table(5.2,2.9,3.0,'wood')
box('Monitor foot',(0,3.065,-.7),(1.1,.13,.62),'black');box('Monitor neck',(0,3.61,-.87),(.19,1.0,.20),'iron')
box('Monitor casing',(0,4.47,-.80),(2.85,1.82,.24),'black',.09,True);box('ScreenGlass',(0,4.47,-.667),(2.57,1.55,.015),'screen',.01)
box('Keyboard',(0,3.07,.64),(2.50,.14,.70),'black',.07)
for row in range(4):
    for k in range(14):box('Keycap',(-1.14+k*.175,3.158,.41+row*.145),(.15,.04,.12),'iron',.009)
box('Mouse mat',(1.82,3.012,.65),(.70,.014,.85),'rubber',.015);ell('Mouse',(1.82,3.115,.61),(.18,.10,.30),'black')
box('Computer tower',(1.80,.98,-.35),(.82,1.96,1.70),'black',.07,True)
for y in [.3,.46,.62,.78]:box('Tower vent',(1.80,y,.51),(.65,.055,.013),'iron',.006)
save(3,[5.2,2.9])
start('office_chair');cyl('Seat post',(0,.82,0),.13,1.5,'steel',True);box('Cushion',(0,1.71,0),(2.05,.28,1.9),'black',.12,True);box('Backrest',(0,2.91,-.8),(2.0,2.32,.30),'black',.15,True)
for i in range(5):
    a=i*math.tau/5;rod('Star base',(0,.24,0),(math.cos(a)*1.13,.15,math.sin(a)*1.13),.09);ell('Castor',(math.cos(a)*1.13,.13,math.sin(a)*1.13),(.16,.13,.16),'rubber')
save(1.85,[2.5,2.5])
start('divider');box('Acoustic screen',(0,2.5,0),(6.3,5,.22),'cloth',.07,True)
for x in [-2.9,2.9]:box('Foot',(x,.08,0),(.30,.16,1.4),'iron',solid=True)
for x in [-3.08,3.08]:box('Upright',(x,2.5,0),(.10,5.1,.26),'wood')
save(5,[6.3,1.4])
start('locker')
box('Cabinet',(0,3.7,0),(3.6,7.4,2.3),'teal',.08,True)
for x in [-1.18,0,1.18]:
    box('Inset door',(x,3.71,1.16),(1.11,7.14,.055),'cream',.02)
    box('Recess handle',(x+.37,3.6,1.205),(.08,.72,.08),'steel',.02)
    for y in [6.50,6.68,6.86]:box('Vent',(x,y,1.192),(.77,.045,.01),'black',.005)
save(7.4,[3.6,2.3])
start('linen_rack')
for x in [-2.4,2.4]:box('Side',(x,2.95,0),(.15,5.9,2.35),'wood',solid=True)
box('Back',(0,2.95,-1.13),(4.8,5.9,.14),'wood',solid=True)
for y in [.12,1.22,2.32,3.42,4.52,5.62]:box('Shelf',(0,y,0),(4.85,.14,2.3),'oak',solid=True)
for row in range(4):
    for x in [-1.50,0,1.50]:
        for k in range(2):box('Towel',(x,.33+row*1.1+k*.22,-.18),(1.2,.20,1.48),'cream',.08)
save(5.69,[4.95,2.35])
start('low_cabinet');box('Body',(0,1.75,0),(5.5,3.5,2.7),'wood',.07,True)
for x in [-1.35,1.35]:
    box('Panel',(x,1.77,1.36),(2.55,3.10,.08),'oak',.05);rod('Handle',(x-.3,2.40,1.47),(x+.3,2.4,1.47),.045)
save(3.5,[5.5,2.7])
start('coffee_table');table(5.7,3.0,1.55);save(1.55,[5.7,3.0])
start('sofa');box('Base',(0,.74,0),(9,1.48,3.8),'wood',.15,True)
for x in [-2.65,0,2.65]:box('Seat cushion',(x,1.74,.25),(2.58,.52,3.15),'cloth',.23,True)
box('Back cushion',(0,2.98,-1.68),(9,3.04,.75),'cloth',.25,True)
for x in [-4.2,4.2]:box('Armrest',(x,2.0,0),(.74,2.1,3.8),'cloth',.20,True)
for x in [-3.5,3.5]:box('Pillow',(x,2.27,-.7),(1.3,1.1,.48),'cream',.22)
save(2.0,[9,3.8])
start('tv');box('Television cabinet',(0,1.58,0),(7,3.16,2.7),'wood',.12,True)
for x in [-2.4,2.4]:box('Cabinet panel',(x,1.5,1.38),(1.90,2.68,.07),'oak',.03)
box('Television',(0,5.30,-.25),(6.2,4.1,1.6),'black',.24,True);box('CRTGlass',(0,5.37,.568),(5.6,3.42,.025),'screen',.018)
save(7.35,[7,2.7])
start('bookcase')
for x in [-3.1,3.1]:box('Upright',(x,5.50,0),(.18,11.0,3.0),'wood',solid=True)
box('Back',(0,5.50,-1.48),(6.3,11.0,.12),'wood',solid=True)
for i in range(8):
    x=-1.70 if i%2==0 else 1.70;y=.60+i*1.18
    box('Staggered shelf',(x,y-.08,0),(2.35,.16,2.8),'oak',.04,True)
    if i<6:
        for b in range(3):box('Book',(x-1.0+b*.26,y+.36,-.92),(.20,.72,.62),['cream','teal','plastic'][b],.018)
box('Top cap',(0,10.95,0),(6.6,.18,3.14),'wood',solid=True);save(8.86,[6.6,3.14])
start('book_stack')
for i in range(5):box('Book',(0,.12+i*.20,0),(1.8,.20,1.30),'cream' if i%2 else 'teal',.02,True)
save(1.02,[1.8,1.3])
start('planter');box('Timber planter',(0,1.15,0),(5,2.3,2.7),'wood',.06,True);box('Soil',(0,2.31,0),(4.7,.10,2.4),'char')
for i in range(13):
    x=random.uniform(-2.1,2.1);z=random.uniform(-1,1);rod('Stem',(x,2.35,z),(x,3.3,z),.022,'leaf');ell('Leaf',(x,3.3,z),(.31,.50,.20),'leaf')
save(2.36,[5,2.7])
start('ticket_booth');box('Kiosk body',(0,2.4,0),(4.5,4.8,3.5),'yellow',.09,True);box('Recessed window',(0,3.5,1.77),(3.6,1.7,.04),'black',.08);box('Serving sill',(0,2.60,1.95),(4.2,.16,.7),'steel',solid=True);box('Roof',(0,5.02,0),(5.1,.30,4.0),'cream',.1,True);save(5.17,[5.1,4.0])
start('padded_deck');box('Padding',(0,-.16,0),(2.08,.32,2.08),'foam',.10,True)
for z in [-.96,.96]:box('Stitched seam',(0,.002,z),(1.88,.016,.018),'cream',.006)
save(0,[2.08,2.08])
start('foam_drum');cyl('Padded drum',(0,.42,0),1.0,.84,'yellow',True);ring('Seam',(0,.80,0),.96,.018,'cream');save(.84,[2,2])
start('pipe');cyl('Duct',(0,3.9,0),.4,7.8,'steel',True)
for y in [.3,2.5,5.4,7.5]:ring('Pipe collar',(0,y,0),.405,.05)
save(7.8,[.9,.9])

# Food trays: support is at y=0; all ingredients rest in a tray or plate.
for variant in range(6):
    start('food_'+str(variant));tray(w=2.1,d=1.38)
    if variant==0:
        for row in range(4):
            z=-.45+row*.30;rod('Bamboo skewer',(-.90,.14,z),(1.24,.14,z),.018,'oak')
            for k in range(5):
                x=-.65+k*.30
                o=box('Roasted meat',(x,.19,z),(.24,.21,.24),'meat',.07);o.rotation_euler.z=random.uniform(-.16,.16)
                ell('Caramelized patch',(x-.025,.296,z+.01),(.065,.008,.081),'char',True)
                ell('Rendered fat',(x+.055,.297,z-.035),(.029,.008,.05),'mushroom',True)
    elif variant==1:
        for z in [-.35,.35]:
            cyl('Corn cob',(0,.23,z),.20,1.38,'corn').rotation_euler.y=math.pi/2
            for row in range(14):
                for k in range(10):
                    a=k*math.tau/10;ell('Kernel',(-.64+row*.095,.23+math.sin(a)*.205,z+math.cos(a)*.205),(.044,.041,.043),'corn' if (row+k)%11 else 'char')
    elif variant==2:
        ell('Whole grilled fish',(0,.22,0),(.78,.14,.31),'fish',True)
        for x in [-.42,-.15,.12,.39]:ell('Scored fish skin',(x,.351,0),(.018,.008,.21),'char')
        ell('Fish tail',(-.79,.18,0),(.23,.08,.37),'fish');ell('Eye',(.59,.33,.07),(.035,.025,.035),'black')
        for x in [-.35,.05,.44]:ell('Herb',(x,.38,0),(.08,.024,.06),'leaf')
    elif variant==3:
        for x in [-.58,0,.58]:
            ell('Grilled aubergine',(x,.21,0),(.21,.14,.52),'purple',True);ell('Cut flesh',(x,.32,0),(.17,.07,.47),'cream',True)
            for z in [-.3,-.1,.1,.3]:ell('Griddle mark',(x,.388,z),(.12,.006,.015),'char')
    elif variant==4:
        for x in [-.60,0,.60]:
            for z in [-.34,.34]:
                ell('Shell',(x,.13,z),(.26,.075,.25),'cream');ell('Scallop',(x,.21,z),(.17,.09,.16),'mushroom',True)
                for j in range(3):ell('Garlic',(x-.08+j*.07,.30,z),(.024,.018,.022),'corn')
    else:
        for z in [-.38,0,.38]:
            ell('Sausage',(0,.22,z),(.79,.15,.14),'meat',True)
            for x in [-.55,-.26,.04,.35,.63]:ell('Sausage cut',(x,.361,z),(.015,.006,.07),'char')
    save(None,[2.15,1.43])
start('prep_board');box('Chopping board',(0,.055,0),(2.5,.11,1.45),'oak',.07)
for x in [-.6,-.28,.04]:ell('Pepper',(x,.18,-.2),(.14,.13,.25),'leaf',True)
box('Knife blade',(.72,.125,.24),(.75,.025,.18),'steel',.006);box('Knife grip',(1.19,.14,.24),(.30,.065,.15),'black',.03)
save(None,[2.5,1.45])
start('pot');cyl('Sauce pot',(0,.46,0),.61,.86,'steel');cyl('Broth',(0,.80,0),.56,.02,'broth');ring('Pot rim',(0,.91,0),.61,.045)
for x in [-.79,.79]:box('Handle',(x,.7,0),(.31,.12,.14),'black',.05)
for i in range(10):a=i*math.tau/10;ell('Vegetable',(math.cos(a)*.32,.84,math.sin(a)*.32),(.10,.04,.12),'leaf' if i%2 else 'mushroom')
save(None,[1.9,1.3])
start('table_setting')
for x in [-1.50,1.50]:
    plate((x,0,0),.49);cyl('Cup',(x,.29,-.68),.15,.58,'plastic');rod('Chopstick',(x-.42,.08,.32),(x+.32,.08,.32),.013,'oak');rod('Chopstick',(x-.42,.08,.38),(x+.32,.08,.38),.013,'oak')
save(None,[4,1.6])

# Additional architectural and playground details share the same scale and materials.
start('shower_column')
cyl('Water pipe',(0,3.25,0),.065,6.5,'steel');rod('Shower neck',(0,6.4,0),(0,6.4,.70),.065)
cyl('Shower head',(0,6.35,.7),.30,.12,'steel')
for y in [3.1,3.4]:rod('Tap stem',(0,y,0),(0,y,.22),.035);rod('Tap handle',(-.16,y,.25),(.16,y,.25),.025)
box('Soap shelf',(0,3.9,.22),(.68,.09,.40),'steel',.03);ell('Soap',(.04,4,.22),(.20,.055,.10),'cream')
save(None,[.7,.9])
start('wheel_cabin')
box('Cabin deck',(0,0,0),(1.7,.14,1.8),'steel',.06)
box('Seat pad',(0,.39,-.38),(1.5,.19,.6),'yellow',.09);box('Seat base',(0,.16,-.38),(1.4,.24,.55),'iron',.04)
box('Seat back',(0,.77,-.65),(1.55,.8,.16),'yellow',.08)
for x in [-.78,.78]:
    for z in [-.78,.72]:rod('Safety upright',(x,.1,z),(x,.85,z),.035,'steel')
    rod('Safety handrail',(x,.85,-.78),(x,.85,.72),.04,'steel')
rod('Front safety bar',(-.78,.76,.72),(.78,.76,.72),.04,'steel')
for x in [-.78,.78]:rod('Hanger',(x,.7,-.65),(x,1.75,-.65),.035,'iron')
save(None,[1.7,1.8])
start('drain')
box('Drain frame',(0,.015,0),(2.4,.03,.38),'steel',.012)
for x in range(19):box('Drain slit',(-1.08+x*.12,.033,0),(.05,.008,.27),'black',.008)
save(None,[2.4,.38])
start('cushion')
ell('Soft cushion',(0,.32,0),(1.05,.32,.90),'cloth');save(.64,[2.1,1.8])
start('wheel_base')
box('Motor housing',(0,.65,0),(1.5,1.3,1.2),'teal',.15,True)
for i in range(8):box('Vent',(-.49+i*.14,.8,.611),(.06,.44,.017),'black',.005)
box('Foundation',(0,.12,0),(2.0,.24,1.75),'cream',.06,True)
save(1.3,[2,1.75])
(R/'tools/mapkit_v29_catalog.json').write_text(json.dumps(catalog,indent=2),encoding='utf-8')
print('MAPKIT_V29_COMPLETE',len(catalog))
