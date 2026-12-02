"""Bound transient fragment draw/geometry cost; preserve UVs and major silhouettes."""
import bpy,bmesh
from pathlib import Path
R=Path(__file__).resolve().parents[1]
for actor in ['maodie','naifrog']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(R/'assets/models'/f'{actor}_fragments.glb'))
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    meshes.sort(key=lambda o:o.dimensions.length_squared,reverse=True)
    keep=meshes[:64]
    for o in keep:
        bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
        bm=bmesh.new();bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.0001)
        bm.to_mesh(o.data);bm.free();o.data.update()
        if len(o.data.polygons)>500:
            mod=o.modifiers.new('Transient fragment budget','DECIMATE');mod.ratio=500/len(o.data.polygons)
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action='DESELECT')
    for o in keep:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{actor}_fragments.glb'),export_format='GLB',use_selection=True,export_apply=True)
    print('OPTIMIZED_FRAGMENTS',actor,len(keep),sum(len(o.data.polygons) for o in keep))
