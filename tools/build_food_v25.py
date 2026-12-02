"""Eight distinct, counter-sized food displays. Blender Z-up; origin is counter top.
Editable utensils/ingredients remain separate in .blend; glTF batches by material.
"""
import bpy,math,random
from pathlib import Path
from mathutils import Vector
from mathutils.noise import noise
R=Path(__file__).resolve().parents[1]
exec((R/'tools/build_art.py').read_text(encoding='utf-8').split('\nclear()\n')[0])
random.seed(25011)
def mat(name,color,rough=.5,metal=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
 p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 return m
def sphere(name,loc,scale,m):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=loc);o=bpy.context.object;o.scale=scale
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);finish(o,name,m)
 for f in o.data.polygons:f.use_smooth=True
 return o
def roast(o):
 # Baked vertex colour survives GLB, unlike unbaked procedural shader nodes.
 a=o.data.color_attributes.new(name='RoastMottle',type='FLOAT_COLOR',domain='POINT')
 m=o.data.materials[0]
 for v in o.data.vertices:
  p=o.matrix_world@v.co;v.co*=1+noise(p*33)*.035
  f=max(.22,min(1,.66+noise(p*24)*.55+noise(p*81)*.13));a.data[v.index].color=(m.diffuse_color[0]*f,m.diffuse_color[1]*f*.91,m.diffuse_color[2]*f*.78,1)
 if not m.node_tree.nodes.get('RoastMottle'):
  n=m.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='RoastMottle';n.name='RoastMottle'
  m.node_tree.links.new(n.outputs['Color'],next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs['Base Color'])
 p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED');out=next(n for n in m.node_tree.nodes if n.type=='OUTPUT_MATERIAL');m.node_tree.links.new(p.outputs[0],out.inputs[0])
 return o
def lathe(name,xy,profile,m):
 vs=[];fs=[];segments=64
 for r,z in profile:
  for j in range(segments):a=j*math.tau/segments;vs.append((xy[0]+r*math.cos(a),xy[1]+r*math.sin(a),z))
 for i in range(len(profile)-1):
  for j in range(segments):a=i*segments+j;b=i*segments+(j+1)%segments;fs.append((a,b,b+segments,a+segments))
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(m)
 for f in me.polygons:f.use_smooth=True
 return o
def plate(x,y,r=.46):
 return lathe('Glazed serving plate',(x,y),[(0,.008),(r*.67,.008),(r,.058),(r,.08),(r*.83,.066),(r*.57,.038),(0,.038)],ceramic)
def tray(x,y,w=1.3,d=.83):
 cube('Brushed steel tray',(x,y,.018),(w,d,.036),steel,.024)
 for dx in [-w/2,w/2]:cube('Tray lip',(x+dx,y,.043),(.024,d,.06),steel,.01)
 for dy in [-d/2,d/2]:cube('Tray lip',(x,y+dy,.043),(w,.024,.06),steel,.01)
def grill():
 cube('Charcoal firebox',(-.70,0,.16),(1.74,1.12,.30),iron,.06)
 for x in [-1.47,.07]:cube('Steel rim',(x,0,.319),(.04,1.08,.045),steel,.008)
 for i in range(15):
  x=-1.46+i*.11;line('Cooking grate',[(x,-.50,.32),(x,.50,.32)],.009,steel)
 for i in range(12):sphere('Coals',(-1.36+(i%6)*.25,-.29+(i//6)*.5,.285),(.105,.15,.045),char)
def garnish(x,y,z,n=12):
 for i in range(n):
  a=i*2.4;cube('Chopped scallion',(x+math.cos(a)*random.uniform(.03,.23),y+math.sin(a)*random.uniform(.03,.2),z),(.034,.018,.012),leaf,.004)
def tongs(x,y):
 for dx in [-.055,.055]:line('Steel tongs',[(x+dx,y-.3,.035),(x+dx*.2,y+.23,.035)],.014,steel)
def pot(x,y):
 lathe('Stockpot',(x,y),[(0,.01),(.36,.01),(.46,.13),(.46,.58),(.43,.59),(.42,.10),(0,.09)],steel)
 for dx in [-.51,.51]:line('Pot handle',[(x+dx*.84,y-.12,.44),(x+dx*1.1,y-.12,.44),(x+dx*1.1,y+.12,.44),(x+dx*.84,y+.12,.44)],.023,iron)
 cyl('Broth',(x,y,.46),.416,.012,broth)
def bowl(x,y):
 lathe('Ceramic noodle bowl',(x,y),[(0,.012),(.21,.012),(.36,.20),(.38,.27),(.354,.277),(.32,.205),(.18,.07),(0,.07)],ceramic)
 cyl('Soup in bowl',(x,y,.205),.317,.015,broth)
def dumpling(x,y,z):
 o=sphere('Pleated dumpling',(x,y,z+.065),(.14,.075,.063),dough)
 for i in range(6):
  a=(i+1)*math.pi/7;line('Pleat',[(x+math.cos(a)*.115,y-.023,z+.068),(x+math.cos(a)*.09,y+.005,z+.112),(x+math.cos(a)*.06,y+.025,z+.082)],.009,dough)
def cucumber(x,y,z):
 o=cyl('Cucumber skin',(x,y,z+.025),.073,.05,green);o.rotation_euler.z=random.random()*6
 cyl('Pale cucumber flesh',(x,y,z+.052),.062,.007,flesh)
 for i in range(3):a=i*math.tau/3;sphere('Seed',(x+math.cos(a)*.025,y+math.sin(a)*.025,z+.058),(.012,.006,.002),cream)
def save(index):
 name='market_food_%d_v25'%index
 bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source'/f'{name}.blend'))
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.convert(target='MESH')
 groups={}
 for o in list(bpy.context.scene.objects):
  if o.type=='MESH':
   m=o.data.materials[0]
   if m.node_tree.nodes.get('RoastMottle') and not o.data.color_attributes.get('RoastMottle'):
    a=o.data.color_attributes.new(name='RoastMottle',type='FLOAT_COLOR',domain='POINT')
    for v in o.data.vertices:a.data[v.index].color=m.diffuse_color
   groups.setdefault(m.name,[]).append(o)
 for key,objects in groups.items():
  bpy.ops.object.select_all(action='DESELECT')
  for o in objects:o.select_set(True)
  bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();objects[0].name=key
 bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{name}.glb'),export_format='GLB',export_apply=True)
 print('DISTINCT_STALL',index)
for index in range(8):
 clear()
 steel=mat('Brushed stainless',(.38,.40,.39),.36,.8);iron=mat('Heat darkened steel',(.042,.036,.029),.62,.5)
 ceramic=mat('Warm porcelain',(.75,.73,.66),.3);wood=mat('Bamboo',(.40,.235,.105),.78)
 char=mat('Charcoal',(.012,.011,.009),.93);meat=mat('Caramelized lamb',(.40,.17,.065),.48)
 chicken=mat('Glazed chicken',(.58,.275,.08),.39);skin=mat('Roasted fish skin',(.22,.24,.15),.42)
 cream=mat('Ivory garnish',(.76,.66,.43),.60);dough=mat('Steamed dough',(.68,.61,.45),.72)
 broth=mat('Rich broth',(.20,.097,.025),.20);leaf=mat('Fresh scallion',(.10,.22,.045),.58)
 green=mat('Cucumber peel',(.04,.14,.025),.38);flesh=mat('Cucumber flesh',(.44,.54,.20),.53)
 red=mat('Chilli and watermelon',(.52,.048,.022),.35);corn=mat('Sweetcorn',(.73,.46,.065),.5)
 if index in [0,3,6]:
  grill();tray(1.03,.08,1.10,.84);tongs(1.06,.17)
  if index==0:
   for row in range(4):
    x=-1.26+row*.34;line('Bamboo skewer',[(x,-.63,.385),(x,.44,.385)],.008,wood)
    for k in range(4):
     y=-.24+k*.16;o=cube('Roast lamb',(x+random.uniform(-.014,.014),y,.392),(.20,.135,.12),meat,.032);o.rotation_euler.z=random.uniform(-.24,.24);roast(o)
     for dx in [-.03,.04]:line('Grill char',[(x+dx,y-.05,.453),(x+dx+.012,y+.045,.455)],.003,char)
     for j in range(3):sphere('Toasted cumin',(x+random.uniform(-.07,.07),y+random.uniform(-.05,.05),.471),(.007,.012,.003),cream)
  elif index==3:
   for x,y in [(-1.1,-.25),(-.47,-.2),(-1.01,.22),(-.44,.25)]:
    roast(sphere('Chicken wing drumette',(x-.10,y,.43),(.19,.105,.10),chicken))
    roast(sphere('Chicken wing flat',(x+.105,y+.025,.40),(.14,.12,.071),chicken))
    for k in [-.07,.07]:line('Grill sear',[(x+k,y-.083,.484),(x+k+.014,y+.055,.49)],.004,char)
  else:
   roast(sphere('Whole grilled fish',(-.70,0,.43),(.63,.225,.098),skin))
   sphere('Fish head',(-1.25,0,.428),(.16,.18,.09),skin);sphere('Fish eye',(-1.30,-.09,.49),(.019,.016,.009),char)
   for side in [-1,1]:
    o=sphere('Tail fin',(-.045,side*.09,.38),(.11,.10,.025),skin);o.rotation_euler.z=side*.5
   for x in [-1.0,-.79,-.58,-.37]:line('Fish scoring',[(x,-.16,.477),(x+.05,0,.526),(x+.02,.14,.484)],.005,cream)
   garnish(-.65,0,.539,16)
 elif index==1:
  pot(-1.21,-.13);bowl(.04,-.12);bowl(1.10,.28)
  for x,y in [(.04,-.12),(1.10,.28)]:
   for j in range(8):
    a=j*.54;line('Noodle strand',[(x+math.cos(a+t)*(.10+t*.03),y+math.sin(a+t)*(.13+t*.018),.221+j*.001) for t in [0,.7,1.4,2.1,2.8]],.009,dough)
   garnish(x,y,.239)
   for dx in [-.04,.02]:line('Bamboo chopsticks',[(x+dx-.25,y-.28,.25),(x+dx+.25,y-.20,.3)],.009,wood)
 elif index==4:
  tray(-.73,-.04,1.78,1.17)
  for r in range(3):
   for k in range(4):dumpling(-1.37+k*.38,-.36+r*.32,.045)
  pot(1.18,.10);garnish(1.18,.1,.478,8)
 elif index==2:
  for x in [-1.22,0,1.22]:plate(x,0,.46)
  for i in range(11):
   a=i*2.4;rad=.08+.021*i;cucumber(-1.22+math.cos(a)*rad,math.sin(a)*rad,.051+(i//7)*.045)
  for i in range(32):
   a=i*2.4;rad=.055+.008*i;sphere('Roasted peanuts',(math.cos(a)*rad,math.sin(a)*rad,.074+(i%3)*.012),(.052,.027,.026),meat)
  for i in range(12):
   a=i*2.4;rad=.22;c=sphere('Cold tofu',(1.22+math.cos(a)*rad,math.sin(a)*rad,.079),(.095,.064,.037),cream)
  garnish(1.22,0,.122)
 elif index==5:
  cube('Fruit cutting board',(-.65,0,.026),(1.75,1.04,.052),wood,.04);plate(1.08,.13,.49)
  for x,y in [(-1.12,-.24),(-.63,-.24),(-.18,.19),(1.04,.14)]:
   # Wedges stand on their flat rind, with red triangular flesh and visible seeds.
   vs=[(x-.19,y-.095,.075),(x+.19,y-.095,.075),(x,y-.095,.36),(x-.19,y+.095,.075),(x+.19,y+.095,.075),(x,y+.095,.36)]
   me=bpy.data.meshes.new('Watermelon wedge');me.from_pydata(vs,[],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)]);o=bpy.data.objects.new('Watermelon wedge',me);bpy.context.collection.objects.link(o);me.materials.append(red)
   cube('Melon rind',(x,y,.065),(.39,.20,.022),green,.005)
   for dx,dz in [(-.07,.16),(.07,.16),(0,.25)]:sphere('Melon seed',(x+dx,y-.097,dz),(.009,.003,.015),char)
 elif index==7:
  tray(-.92,0,1.49,.95);plate(.80,.03,.60)
  for i in range(6):
   x=-1.44+(i%3)*.52;y=-.21+(i//3)*.42;roast(cube('Marinated tofu',(x,y,.12),(.41,.30,.16),meat,.035));garnish(x,y,.204,4)
  for i in range(3):
   y=-.29+i*.29
   for r in range(10):
    for k in range(8):
     a=k*math.tau/8;roast(sphere('Corn kernel',(.50+r*.052,y+math.cos(a)*.065,.119+math.sin(a)*.06),(.028,.025,.023),corn))
 save(index)
print('FOOD_V25_READY')
