"""Derive transient shards from the rebuilt skin; retain UVs and vertex colors."""
import bpy, bmesh, math
from pathlib import Path
R = Path(__file__).resolve().parents[1]
for actor in ['maodie', 'naifrog']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(R/'assets/models'/f'{actor}.glb'))
    source = next(o for o in bpy.context.scene.objects if o.type == 'MESH' and o.name in ['Body','CatSculpt'])
    bpy.ops.object.select_all(action='DESELECT'); source.select_set(True); bpy.context.view_layer.objects.active=source
    bpy.ops.object.convert(target='MESH')
    world=source.matrix_world.copy();source.parent=None;source.matrix_world=world
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # Partition surface into cells, then give every shard thickness and a local pivot.
    buckets={}
    for face in source.data.polygons:
        key=tuple(math.floor(c/.30) for c in face.center)
        buckets.setdefault(key, []).append(face.index)
    pieces=[]
    for index, indices in enumerate(sorted(buckets.values(), key=len, reverse=True)[:64]):
        bm=bmesh.new();bm.from_mesh(source.data);bm.faces.ensure_lookup_table();keep=set(indices)
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.index not in keep],context='FACES')
        me=bpy.data.meshes.new('Reference skin shard');bm.to_mesh(me);bm.free()
        if not me.polygons:continue
        for mat in source.data.materials:me.materials.append(mat)
        obj=bpy.data.objects.new(f'Shard_{index:02}',me);bpy.context.collection.objects.link(obj)
        bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
        if len(me.polygons)>220:
            mod=obj.modifiers.new('Shard geometry budget','DECIMATE');mod.ratio=220/len(me.polygons);bpy.ops.object.modifier_apply(modifier=mod.name)
        mod=obj.modifiers.new('Solid fracture edge','SOLIDIFY');mod.thickness=.024;mod.offset=-1;bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS');pieces.append(obj)
    bpy.ops.object.select_all(action='DESELECT')
    for o in pieces:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{actor}_fragments.glb'),export_format='GLB',use_selection=True,export_apply=True)
    print('V18_SHARDS',actor,len(pieces),sum(len(o.data.polygons) for o in pieces))
