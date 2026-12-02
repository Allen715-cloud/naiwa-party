import bpy,math
from mathutils import Vector
from pathlib import Path
R=Path(__file__).resolve().parents[1]
def material(name,color,rough=.5,metal=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 nodes=m.node_tree.nodes;noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=95;noise.inputs['Detail'].default_value=2
 bump=nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.13;bump.inputs['Distance'].default_value=.018;m.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height']);m.node_tree.links.new(bump.outputs['Normal'],p.inputs['Normal']);return m
def point(p):return Vector((p[0],-p[2],p[1]))
def finish(o,name,mat,bevel=0):
 o.name=name;o.data.materials.append(mat)
 if bevel:
  b=o.modifiers.new('Manufactured edge radius','BEVEL');b.width=bevel;b.segments=3
  bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=b.name)
 for f in o.data.polygons:f.use_smooth=True
 n=o.modifiers.new('Weighted surface normals','WEIGHTED_NORMAL');n.keep_sharp=True
 return o
def box(name,p,size,mat,r=.015):
 bpy.ops.mesh.primitive_cube_add(size=1,location=point(p));o=bpy.context.object;o.dimensions=(size[0],size[2],size[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return finish(o,name,mat,r)
def tube(name,a,b,r,mat):
 a=point(a);b=point(b);bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=r,depth=(b-a).length,location=(a+b)/2);o=bpy.context.object;o.rotation_mode='QUATERNION';o.rotation_quaternion=(b-a).to_track_quat('Z','Y');return finish(o,name,mat,.008)
def cyl(name,p,r,h,mat):
 bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=r,depth=h,location=point(p));return finish(bpy.context.object,name,mat,.012)
def torus(name,p,r,minor,mat):
 bpy.ops.mesh.primitive_torus_add(major_segments=48,minor_segments=10,location=point(p),major_radius=r,minor_radius=minor);return finish(bpy.context.object,name,mat)
for kind in ['plastic_table','stool','bath_bench','market_umbrella_v15']:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 cream=material('Warm laminate',(.62,.57,.42),.53);red=material('Moulded oxblood polypropylene',(.29,.045,.025),.53);steel=material('Brushed stainless steel',(.35,.39,.42),.3,.82);black=material('Rubber foot',(.014,.018,.018),.82);ceramic=material('Glazed porcelain',(.82,.81,.70),.26);wood=material('Oiled teak',(.23,.12,.055),.62)
 if kind=='plastic_table':
  box('Bevelled laminated tabletop',(0,1.22,0),(2.4,.15,2.0),cream,.035)
  for z in [-.93,.93]:box('Bound edge',(0,1.205,z),(2.36,.065,.032),black,.009)
  for x in [-.93,.93]:
   for s in [-1,1]:
    tube('Folding steel leg',(x,1.15,s*.62),(x,.05,s*.75),.036,steel);cyl('Non marking foot',(x,.055,s*.75),.049,.1,black)
   tube('Lower crossbrace',(x,.30,-.69),(x,.30,.69),.022,steel)
   for s in [-1,1]:tube('Diagonal lock',(x,.33,s*.69),(x,.94,0),.016,steel)
  tube('Longitudinal brace',(-.93,.95,0),(.93,.95,0),.025,steel)
  cyl('Dish bottom',(.48,1.313,.25),.22,.025,ceramic);torus('Raised dish rim',(.48,1.338,.25),.215,.022,ceramic)
  cyl('Tea glass',(-.55,1.415,-.2),.089,.22,cream);torus('Glass rim',(-.55,1.525,-.2),.086,.008,ceramic)
  for x in [-.12,-.06]:tube('Wood chopsticks',(x,1.317,-.1),(x+.18,1.317,.43),.009,wood)
 elif kind=='stool':
  seat=cyl('Rounded moulded seat',(0,.72,0),.48,.13,red)
  cyl('Inset seat surface',(0,.782,0),.40,.009,red)
  for x in [-.29,.29]:
   for z in [-.29,.29]:
    leg=box('Tapered leg',(x,.355,z),(.12,.65,.12),red,.018)
    box('Floor cap',(x,.042,z),(.13,.06,.13),black,.013)
  for v in [-.29,.29]:
   box('Moulded brace',(0,.23,v),(.65,.07,.07),red,.018);box('Moulded brace',(v,.23,0),(.07,.07,.65),red,.018)
  cyl('Centre grip inset',(0,.789,0),.065,.008,black)
 elif kind=='bath_bench':
  for z in [-.45,-.225,0,.225,.45]:box('Rounded timber slat',(0,.66,z),(3.1,.22,.19),wood,.028)
  for x in [-1.22,1.22]:
   for z in [-.43,.43]:tube('Stainless bench leg',(x,.05,z),(x,.57,z),.045,steel);cyl('Rubber pad',(x,.035,z),.075,.04,black)
   tube('Bench frame',(x,.57,-.52),(x,.57,.52),.05,steel)
  tube('Tension brace',(-1.22,.25,0),(1.22,.25,0),.025,steel)
 else:
  cloth=material('Woven weathered canopy',(.28,.066,.032),.94)
  tube('Umbrella pole',(0,.16,0),(0,3.75,0),.045,steel);cyl('Weighted base',(0,.10,0),.38,.20,black)
  verts=[(0,0,3.77)];faces=[];N=64
  for j in range(1,9):
   r=2.2*j/8
   for i in range(N):
    a=i*2*math.pi/N;h=3.77-.23*r-.025*r*abs(math.sin(a*4));verts.append((r*math.cos(a),r*math.sin(a),h))
  for i in range(N):faces.append((0,1+i,1+(i+1)%N))
  for j in range(7):
   for i in range(N):a=1+j*N+i;b=1+j*N+(i+1)%N;faces.append((a,a+N,b+N,b))
  me=bpy.data.meshes.new('Sewn curved panels');me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new('Tensioned canopy',me);bpy.context.collection.objects.link(o);finish(o,'Tensioned canopy',cloth)
  for i in range(8):
   a=i*math.pi/4
   tube('Canopy rib',(0,3.72,0),(math.cos(a)*2.18,3.24,math.sin(a)*2.18),.013,steel)
   tube('Stitched panel seam',(0,3.778,0),(math.cos(a)*2.19,3.274,math.sin(a)*2.19),.005,cream)
 bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source'/f'{kind}_v16.blend'))
 bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{kind}_v16.glb'),export_format='GLB',export_apply=True)
 print('FURNITURE_V16',kind)
