import bpy,math,random,pathlib
from mathutils import Vector
R=pathlib.Path(__file__).resolve().parents[1]
exec((R/'tools/build_art.py').read_text(encoding='utf-8').split('\nclear()\n')[0])
clear();random.seed(92)
bark=mat('Plane tree bark',(.24,.19,.13),.96)
leafmats=[mat('Broadleaf '+str(i),c,.92) for i,c in enumerate([(.12,.23,.075),(.19,.29,.095),(.28,.36,.13)])]
line('Trunk-col',[(0,0,0),(.08,.03,1.6),(-.07,.03,3.2),(.13,0,5.0)],.22,bark)
vs=[];fs=[];colors=[]
for branch in range(15):
 a=branch*2.399;z=3.1+branch*.18;end=Vector((math.cos(a)*random.uniform(1.25,2.25),math.sin(a)*random.uniform(1.25,2.25),z+random.uniform(.8,1.6)))
 line('Branch',[(.05,0,z*.75),tuple(end*.75),tuple(end)],.07,bark)
 for j in range(72):
  centre=end+Vector((random.gauss(0,.65),random.gauss(0,.65),random.gauss(0,.48)))
  angle=random.random()*math.tau;length=random.uniform(.18,.32);width=length*.43
  along=Vector((math.cos(angle),math.sin(angle),random.uniform(-.5,.5)))*length
  across=Vector((-math.sin(angle),math.cos(angle),random.uniform(-.3,.3)))*width
  k=len(vs);vs.extend([centre-along,centre+across,centre+Vector((0,0,.055)),centre+along,centre-across])
  fs.extend([(k,k+1,k+2),(k+1,k+3,k+2),(k+3,k+4,k+2),(k+4,k,k+2)]);colors.extend([random.randrange(3)]*4)
mesh=bpy.data.meshes.new('Broadleaf canopy');mesh.from_pydata(vs,[],fs);mesh.update();o=bpy.data.objects.new('Canopy',mesh);bpy.context.collection.objects.link(o)
for m in leafmats:mesh.materials.append(m)
for p,c in zip(mesh.polygons,colors):p.material_index=c;p.use_smooth=True
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/park_tree_v9.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/modules/park_tree_v9.glb'),export_format='GLB',export_apply=True)
print('TREE_OK')
