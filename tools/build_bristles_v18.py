import bpy, pathlib, random, math
from mathutils import Vector
R=pathlib.Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/maodie_v18.blend'))
body=bpy.data.objects['CatSculpt']; random.seed(2914)
verts=[]; faces=[]
eligible=[v for v in body.data.vertices if .3<v.co.z<1.45 and not(v.co.y<-.17 and v.co.z>1.10)]
for i in range(2000):
    v=random.choice(eligible); p=body.matrix_world@v.co; n=(body.matrix_world.to_3x3()@v.normal).normalized()
    tangent=n.cross(Vector((0,1,.13))).normalized()
    length=random.uniform(.045,.11)*(1.2 if p.z>1 else 1)
    direction=(n*.8+Vector((0,.12,.6))).normalized()
    width=random.uniform(.003,.008)
    k=len(verts); verts.extend([p-tangent*width,p+tangent*width,p+direction*length])
    faces.append((k,k+1,k+2))
for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
mesh=bpy.data.meshes.new('Raised fur strands'); mesh.from_pydata(verts,[],faces); mesh.update()
o=bpy.data.objects.new('RaisedFur',mesh); bpy.context.collection.objects.link(o)
for name,color in [('Golden hair',(.48,.29,.13,1)),('Light hair',(.63,.43,.22,1)),('Deep hair',(.32,.19,.085,1))]:
    mat=bpy.data.materials.new(name); mat.diffuse_color=color; mat.use_nodes=True
    bs=mat.node_tree.nodes.get('Principled BSDF'); bs.inputs['Base Color'].default_value=color; bs.inputs['Roughness'].default_value=.94
    mat.use_backface_culling=False; mesh.materials.append(mat)
for p in mesh.polygons:p.material_index=random.choices([0,1,2],[.5,.35,.15])[0]
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/maodie_bristles.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/maodie_bristles.glb'),export_format='GLB',export_materials='EXPORT',export_yup=True)
print('BRISTLES_V18_OK',len(faces))
