"""Recover the exact pre-union V18 forelegs, excluding the tail fused over the paws.
Transfer the official baked fur UVs/material, and keep the official bone rest chain.
"""
import bpy,math
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform
R=Path(__file__).resolve().parents[1]
exec((R/'tools/actors_v18.py').read_text(encoding='utf-8').split('def frog():')[0])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(R/'assets/models/maodie.glb'))
reference=next(o for o in bpy.context.scene.objects if o.name=='CatSculpt')
material=reference.data.materials[0]
reference.data.calc_loop_triangles();triangles=list(reference.data.loop_triangles)
vertices=[reference.matrix_world@v.co for v in reference.data.vertices]
tree=BVHTree.FromPolygons(vertices,[t.vertices[:] for t in triangles],all_triangles=True)
uv=reference.data.uv_layers[0].data
texture=next(n.image for n in material.node_tree.nodes if n.type=='TEX_IMAGE')
pixels=np.array(texture.pixels[:]).reshape(texture.size[1],texture.size[0],4)
def official_colour(p):
 hit,normal,index,dist=tree.find_nearest(p);tri=triangles[index]
 a,b,c=[vertices[i] for i in tri.vertices];ua,ub,uc=[Vector((*uv[i].uv,0)) for i in tri.loops]
 tex=barycentric_transform(hit,a,b,c,ua,ub,uc)
 x=min(texture.size[0]-1,max(0,int(tex.x*texture.size[0])));y=min(texture.size[1]-1,max(0,int(tex.y*texture.size[1])))
 return tuple(pixels[y,x])
# Imported glTF Blender coordinates are the original sculpt coordinates.
parts=[]
def mass(n,p,s):
 o=ball(n,p,s,material);parts.append(o);return o
chains={}
for s,side in [(-1,'L'),(1,'R')]:
 sh=(s*.245,-.09,1.025);el=(s*.25,-.29,.57);wr=(s*.247,-.385,.175);tip=(s*.247,-.52,.12);chains[side]=[sh,el,wr,tip]
 parts.append(tube('V18 original foreleg',[sh,(s*.245,-.23,.82),el,(s*.249,-.34,.36),wr],[.136,.128,.103,.086,.088],material))
 mass('V18 original front paw',(s*.248,-.421,.116),(.118,.16,.102))
 for i in range(4):mass('V18 original soft toe',(s*.248+(i-1.5)*.048,-.52,.098),(.039,.070,.062))
body=union(parts,'CatSculptArms',.007)
mod=body.modifiers.new('V18 game topology reduction','DECIMATE');mod.ratio=.45;active(body);bpy.ops.object.modifier_apply(modifier=mod.name)
colour=body.data.color_attributes.new(name='OfficialV18Fur',type='FLOAT_COLOR',domain='POINT')
for v in body.data.vertices:colour.data[v.index].color=official_colour(v.co)
arm_material=material.copy();arm_material.name='V18 official fur transferred from sculpt'
shader=next(n for n in arm_material.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
attr=arm_material.node_tree.nodes.new('ShaderNodeVertexColor');attr.layer_name='OfficialV18Fur';arm_material.node_tree.links.new(attr.outputs['Color'],shader.inputs['Base Color'])
body.data.materials.clear();body.data.materials.append(arm_material)
for o in list(bpy.context.scene.objects):
 if o!=body:bpy.data.objects.remove(o,do_unlink=True)
# Short surface fibres follow the same skin. Their roots are on the recovered
# foreleg, so no tail fibres or open-body scraps enter the camera view.
random.seed(2511);hair_vertices=[];hair_faces=[];hair_colours=[]
for i in range(2200):
 v=random.choice(body.data.vertices);p=v.co.copy();normal=v.normal.normalized();u=normal.cross(Vector((.02,.03,1))).normalized()*.00055
 start=len(hair_vertices);hair_vertices.extend([p-u,p+u,p+normal*random.uniform(.004,.010)])
 hair_faces.append((start,start+1,start+2));hair_colours.extend([tuple(colour.data[v.index].color)]*3)
hair_mesh=bpy.data.meshes.new('V18 short foreleg fibres');hair_mesh.from_pydata(hair_vertices,[],hair_faces);hair_mesh.update()
hair=bpy.data.objects.new('FineFur',hair_mesh);bpy.context.collection.objects.link(hair);hair_mesh.materials.append(arm_material)
hair_colour=hair_mesh.color_attributes.new(name='OfficialV18Fur',type='FLOAT_COLOR',domain='POINT')
for i,c in enumerate(hair_colours):hair_colour.data[i].color=c
# Exact V18 rest bone geometry, with complete arm-only weights and no torso pulls.
rig=rig_objects(body,chains,False)
for obj in [body,hair]:
 for v in obj.data.vertices:
  weights={}
  for g in v.groups:
   name=obj.vertex_groups[g.group].name
   if name.startswith(('Upper','Fore','Hand')):weights[name]=g.weight
  total=sum(weights.values())
  for g in obj.vertex_groups:g.remove([v.index])
  if total<.00001:weights={'Upper'+('R' if v.co.x>0 else 'L'):1};total=1
  for key,value in weights.items():obj.vertex_groups[key].add([v.index],value/total,'REPLACE')
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/maodie_viewarms_v25.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/maodie_viewarms_v25.glb'),export_format='GLB',export_apply=True)
print('CAT_ARMS_RECOVERED',len(body.data.vertices))
