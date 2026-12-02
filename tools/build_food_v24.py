import bpy,math,random
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[1]
exec((R/'tools/build_art.py').read_text(encoding='utf-8').split('\nclear()\n')[0])
def mat(name,color,rough=.5,metal=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
 p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 return m
def export(name):
 # Keep editable pieces in Blender; batch static display geometry by material in GLB.
 bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source'/f'{name}.blend'))
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.convert(target='MESH')
 groups={}
 for o in list(bpy.context.scene.objects):
  if o.type=='MESH':groups.setdefault(o.data.materials[0].name,[]).append(o)
 for key,objects in groups.items():
  bpy.ops.object.select_all(action='DESELECT')
  for o in objects:o.select_set(True)
  bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();objects[0].name=key
 bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{name}.glb'),export_format='GLB',export_apply=True)
random.seed(24)
clear()
meat=mat('Caramelized meat',(.20,.053,.018),.66)
fat=mat('Grilled fat',(.42,.215,.07),.58)
char=mat('Charred grill marks',(.024,.011,.006),.85)
wood=mat('Bamboo skewer',(.58,.35,.13),.8)
corn=mat('Roasted corn',(.69,.40,.045),.44)
sausage=mat('Brown sausage skin',(.26,.060,.021),.54)
for row in range(5):
 y=-.33+row*.155
 stick=cyl('Bamboo skewer',(.0,y,.075),.009,1.47,wood);stick.rotation_euler.y=math.pi/2
 for k in range(4):
  x=-.47+k*.22
  o=cube('Uneven roasted meat',(x,y,.08),(.18+random.uniform(-.02,.02),.12,.13),meat if k%3 else fat,.04)
  o.rotation_euler=(random.uniform(-.14,.14),random.uniform(-.18,.18),random.uniform(-.12,.12))
  for v in o.data.vertices:v.co+=Vector((random.uniform(-.012,.012),random.uniform(-.012,.012),random.uniform(-.008,.008)))
  for j in range(2):line('Grill scorch',[(x-.07+j*.07,y-.05,.15),(x-.06+j*.07,y+.045,.15)],.007,char)
  for j in range(5):ball('Cumin fleck',(x+random.uniform(-.07,.07),y+random.uniform(-.05,.05),.152),(.005,.008,.003),fat)
for i in range(2):
 y=.53+i*.21
 line('Grilled sausage',[(-.43,y,.075),(-.15,y+.035,.08),(.18,y+.02,.077),(.43,y,.07)],.065,sausage)
 for x in [-.43,.43]:ball('Rounded sausage end',(x,y,.072),(.045,.065,.065),sausage)
 for x in [-.28,-.08,.12,.31]:line('Sausage crosscut',[(x-.03,y-.027,.129),(x+.025,y+.035,.129)],.009,char)
for row in range(10):
 for k in range(8):
  a=k*math.tau/8;ball('Corn kernel',(.60+math.cos(a)*.080,-.18+row*.042,.09+math.sin(a)*.065),(.024,.023,.024),corn if (row+k)%7 else fat)
export('grill_food_v24')
clear()
tea=mat('Amber tea PET',(.30,.095,.015),.31)
label=mat('Warm tea label',(.68,.20,.018),.66)
cap=mat('Red cap',(.50,.012,.01),.42)
ridge=mat('Bottle highlight ridge',(.42,.20,.045),.34)
cyl('PET bottle',(0,0,.19),.105,.36,tea)
ball('Bottle shoulder',(0,0,.365),(.105,.105,.07),tea)
cyl('Neck',(0,0,.424),.043,.08,tea)
cyl('Red screw cap',(0,0,.465),.051,.048,cap)
cyl('Paper label',(0,0,.22),.107,.15,label)
for z in [.055,.080,.115,.305]:ring('PET molded ridge',(0,0,z),.104,.003,ridge)
for a in range(24):
 theta=a*math.tau/24;cube('Cap grip',(math.cos(theta)*.05,math.sin(theta)*.05,.465),(.003,.003,.036),cap,.001)
export('iced_tea_v24')
print('FOOD_V24_READY')
