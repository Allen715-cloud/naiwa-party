import bpy,pathlib
R=pathlib.Path(__file__).resolve().parents[1]
for actor in ['maodie','naifrog']:
 if actor=='maodie' and (R/'art_source/maodie_fragments_v15.done').exists():continue
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(R/'assets/models'/f'{actor}_fragments.glb'))
 meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
 for o in meshes:
  bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
  bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
  if len(o.data.polygons)>20:
   mod=o.modifiers.new('Fracture thickness','SOLIDIFY');mod.thickness=.018;mod.offset=0
   bpy.ops.object.modifier_apply(modifier=mod.name)
 bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{actor}_fragments.glb'),export_format='GLB',export_apply=True)
 print('CENTERED_FRAGMENTS',actor,len(meshes))
 if actor=='maodie':(R/'art_source/maodie_fragments_v15.done').write_text('Centered with .018 shell thickness',encoding='utf-8')
