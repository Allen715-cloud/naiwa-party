import bpy
from pathlib import Path
R=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/maodie_v28.blend'))
hair=bpy.data.objects['FineFur'];buff=hair.copy();buff.data=hair.data.copy();buff.name='BuffFur';bpy.context.collection.objects.link(buff)
# Short, dense raised tufts, not long radial needles. Preserve skin weights.
for i in range(0,len(buff.data.vertices),3):
    a,b,c=[buff.data.vertices[i+j].co.copy() for j in range(3)];root=(a+b)*.5
    offsets=[(a-root)*1.3,(b-root)*1.3,(c-root)*2.3]
    for j in range(3):
        buff.data.vertices[i+j].co+=offsets[j]
        if buff.data.shape_keys:
            for key in buff.data.shape_keys.key_blocks:key.data[i+j].co+=offsets[j]
for o in bpy.context.scene.objects:
    if o.type=='MESH' and not o.data.uv_layers:
        uv=o.data.uv_layers.new(name='SurfaceUV')
        for p in o.data.polygons:
            for j,li in enumerate(p.loop_indices):uv.data[li].uv=((0,0),(1,0),(.5,1))[j%3]
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/maodie_v28.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/maodie.glb'),export_format='GLB',export_apply=False)
print('CAT_V28_RAISED_FUR_SAVED')
