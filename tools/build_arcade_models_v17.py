from pathlib import Path
import bpy, math
from mathutils import Vector
R=Path(__file__).resolve().parents[1]
# Reuse the verified Godot-coordinate mesh helpers, without rebuilding old assets.
exec((R/'tools/furniture_v16.py').read_text(encoding='utf-8').split("for kind in ['plastic_table'")[0])
def ball(name,p,size,mat):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=point(p));o=bpy.context.object;o.scale=size;return finish(o,name,mat)
for kind in ['arcade_cabinet','claw_machine','air_hockey','dance_machine','prize_rack']:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 dark=material('Powder coated graphite',(.023,.032,.042),.43);steel=material('Brushed alloy',(.39,.43,.48),.27,.8);white=material('Warm ABS',(.69,.71,.65),.42);red=material('Burgundy lacquer',(.24,.024,.045),.35);blue=material('Petrol blue lacquer',(.025,.17,.20),.36);wood=material('Prize shelf melamine',(.35,.24,.11),.6)
 rubber=material('Rubber edge',(.012,.013,.014),.8);screen=material('Display glass',(.015,.035,.042),.13);yellow=material('Golden plush',(.65,.37,.04),.87)
 if kind=='arcade_cabinet':
  box('Pedestal',(0,.28,0),(5.1,.56,4.9),rubber,.13)
  box('Lower cabinet',(0,2.6,0),(4.8,4.6,4.5),dark,.14)
  for x in [-2.4,2.4]:box('Lacquer sidewall',(x,5.0,-.4),(.25,9.3,3.65),red,.12)
  box('Back enclosure',(0,6.3,-1.95),(4.75,6.3,.30),dark,.10)
  box('Control desk',(0,4.8,1.55),(5.0,.50,2.25),steel,.10)
  box('Screen surround',(0,7.0,-.1),(4.85,3.55,.5),rubber,.14)
  box('Display',(0,7.0,.18),(4.3,2.95,.06),screen,.04)
  box('Illuminated marquee',(0,9.3,-.1),(5.15,.8,3.9),red,.13)
  for x in [-1.35,1.15]:
   cyl('Joystick mount',(x,5.09,1.6),.22,.09,steel);tube('Joystick',(x,5.1,1.6),(x,5.62,1.6),.065,steel);ball('Grip',(x,5.67,1.6),(.18,.18,.18),red)
   for i in range(3):cyl('Arcade button',(x+.44+i*.30,5.095,1.85),.12,.075,blue if i%2 else white)
  for y in [1.1,1.26,1.42,1.58]:box('Vent',(0,y,2.265),(2,.05,.03),steel,.012)
  box('Coin door',(0,2.7,2.29),(1.35,1.25,.10),steel,.07);box('Coin slot',(0,3,2.355),(.42,.05,.02),rubber,.01)
 elif kind=='claw_machine':
  glass=material('Tempered glass',(.45,.68,.72),.11);bs=glass.node_tree.nodes.get('Principled BSDF');bs.inputs['Alpha'].default_value=.15;glass.diffuse_color=(.45,.68,.72,.15);glass.surface_render_method='DITHERED'
  box('Machine plinth',(0,1.6,0),(5.8,3.2,5.8),blue,.12)
  box('Prize lip',(0,3.2,0),(6,.2,6),steel,.055)
  for x in [-2.8,2.8]:
   for z in [-2.8,2.8]:box('Aluminium upright',(x,6.0,z),(.20,5.6,.20),steel,.045)
  for x in [-2.78,2.78]:box('Side glazing',(x,5.7,0),(.04,4.8,5.5),glass,.015)
  box('Rear glazing',(0,5.7,-2.78),(5.5,4.8,.04),glass,.015)
  box('Prize bed',(0,3.3,0),(5.5,.20,5.5),white,.04)
  for i in range(9):
   p=(-1.7+(i%3)*1.6,3.8+(i%2)*.2,-1.65+(i//3)*1.6)
   ball('Plush prize',p,(.57,.54,.49),yellow if i%2 else red)
   for side in [-1,1]:ball('Plush ear',(p[0]+side*.34,p[1]+.43,p[2]),(.16,.2,.15),white)
  box('Top crown',(0,8.8,0),(6.1,.65,6.1),blue,.12)
  for x in [-1.5,1.5]:tube('Gantry rail',(x,8.22,-2.5),(x,8.22,2.5),.055,steel)
  tube('Gantry bridge',(-1.7,8.14,0),(1.7,8.14,0),.08,steel);tube('Claw cable',(0,8.1,0),(0,6.25,0),.032,rubber)
  ball('Claw motor',(0,6.15,0),(.26,.36,.26),steel)
  for i in range(3):
   a=i*math.tau/3;tube('Claw finger',(0,6,0),(math.cos(a)*.5,5.7,math.sin(a)*.5),.07,steel);tube('Claw tip',(math.cos(a)*.5,5.7,math.sin(a)*.5),(math.cos(a)*.27,5.35,math.sin(a)*.27),.065,steel)
  box('Prize chute surround',(0,1.3,2.98),(2.2,1.7,.16),steel,.08);box('Prize chute opening',(0,1.3,3.08),(1.8,1.35,.08),rubber,.04)
 elif kind=='air_hockey':
  for x in [-4,4]:
   for z in [-1.8,1.8]:box('Table leg',(x,1.65,z),(.6,3.3,.6),steel,.10);box('Adjustable foot',(x,.12,z),(.8,.24,.8),rubber,.09)
  box('Table carcass',(0,3.1,0),(10.5,.70,5.6),blue,.20);box('Playing laminate',(0,3.48,0),(10,.12,5.1),white,.08)
  for z in [-2.6,2.6]:box('Raised cushion',(0,3.65,z),(10.6,.30,.20),steel,.07)
  for x in [-5.15,5.15]:
   for z in [-1.82,1.82]:box('Goal end cushion',(x,3.65,z),(.20,.30,1.56),red,.07)
  ring=torus('Centre circle',(0,3.55,0),.95,.025,red)
  for z in [-1.55,1.55]:box('Centre line',(0,3.547,z),(.045,.012,1.1),red,.008)
  for x in range(-4,5):
   for z in [-1.6,-.8,0,.8,1.6]:cyl('Air hole',(x,3.545,z),.018,.009,rubber)
  for side in [-1,1]:cyl('Striker base',(side*3,3.65,0),.40,.20,red);cyl('Striker grip',(side*3,3.88,0),.18,.38,red)
 elif kind=='dance_machine':
  box('Dance platform',(0,.42,1.8),(8,.84,6.0),steel,.14)
  for x in [-2.0,2.0]:
   for z in [.1,1.8,3.5]:box('Pressure tile',(x,.86,z),(3.5,.08,1.45),blue if z==1.8 else red,.08)
  for x in [-3.5,3.5]:tube('Safety handrail',(x,.8,4.4),(x,4.6,4.4),.08,steel)
  tube('Back handrail',(-3.5,4.6,4.4),(3.5,4.6,4.4),.08,steel)
  box('Screen tower',(0,4,-2.2),(7,8,2.0),dark,.14);box('Monitor frame',(0,6,-1.14),(4.8,3.5,.18),steel,.10);box('Monitor',(0,6,-1.025),(4.4,3.05,.04),screen,.03)
  for x in [-2.9,2.9]:
   for y in [2,4,6]:ball('Speaker grille',(x,y,-1.14),(.45,.45,.10),rubber)
  box('Dance marquee',(0,8.25,-2),(7.3,.7,2.3),red,.10)
 elif kind=='prize_rack':
  for x in [-2.2,2.2]:box('Upright',(x,4.1,0),(.16,8.2,1.7),steel,.035)
  box('Back',(0,4,-.82),(4.5,8,.1),wood,.03)
  for i in range(9):
   y=.9*i+.1;box('Shelf',(0,y,0),(4.55,.14,1.8),wood,.035)
   if i%2==0:
    for x in [-1.6,0,1.6]:ball('Prize box toy',(x,y+.32,-.28),(.3,.3,.25),yellow)
 bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source'/f'{kind}_v17.blend'))
 bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{kind}_v17.glb'),export_format='GLB',export_apply=True)
 print('ARCADE_MODEL_V17',kind)
