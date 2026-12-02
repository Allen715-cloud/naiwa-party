"""Quick Blender contact sheet of V33 kit modules (palette colour x baked grime).
Run: blender -b --factory-startup --python tools/preview_mapkit_v33.py -- out.png key1 key2 ...
"""
import bpy, sys, math
from pathlib import Path
from mathutils import Vector
sys.path.insert(0, str(Path(__file__).resolve().parent))
R = Path(__file__).resolve().parents[1]
args = sys.argv[sys.argv.index('--') + 1:]
out, keys = args[0], args[1:]
src = (R / 'tools/mapkit_v33.py').read_text(encoding='utf-8')
ns = {}
start = src.index('palette = {'); end = src.index('}\n', start) + 1
exec(src[start:end], ns)
palette = ns['palette']
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 700, 560
sc.view_settings.view_transform = 'Standard'
world = bpy.data.worlds.new('w'); sc.world = world; world.use_nodes = True
world.node_tree.nodes['Background'].inputs['Color'].default_value = (.1, .1, .11, 1)
world.node_tree.nodes['Background'].inputs['Strength'].default_value = .6
for loc, e in (((-6, -8, 9), 1600), ((7, -4, 5), 500), ((2, 8, 6), 700)):
    ld = bpy.data.lights.new('l', 'AREA'); ld.energy = e; ld.size = 4
    lo = bpy.data.objects.new('l', ld); sc.collection.objects.link(lo); lo.location = loc
    lo.rotation_euler = (Vector((0, 0, 1)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
bpy.ops.mesh.primitive_plane_add(size=80)
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 50
shots = []
for key in keys:
    for o in list(sc.objects):
        if o.type == 'MESH' and o.name != 'Plane':
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.import_scene.gltf(filepath=str(R / 'assets/models/mapkit_v33' / (key + '.glb')))
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in sc.objects:
        if o.type != 'MESH' or o.name == 'Plane':
            continue
        for slot in o.material_slots:
            m = slot.material; name = m.name.replace('V33_', '').split('.')[0]
            c = palette.get(name, (.5, .5, .5))
            m.use_nodes = True; nt = m.node_tree; b = nt.nodes.get('Principled BSDF')
            vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = o.data.color_attributes[0].name if o.data.color_attributes else ''
            mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'; mix.inputs['Factor'].default_value = 1
            mix.inputs[6].default_value = (*c, 1)
            nt.links.new(vc.outputs['Color'], mix.inputs[7]); nt.links.new(mix.outputs[2], b.inputs['Base Color'])
            b.inputs['Roughness'].default_value = .6
        for v in o.bound_box:
            w = o.matrix_world @ Vector(v); lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    c = (lo + hi) / 2; size = max((hi - lo).length, 1.0)
    cam.location = c + Vector((size * .9, -size * 1.3, size * .7))
    cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
    p = str(Path(out).with_name(Path(out).stem + '_' + key + '.png'))
    sc.render.filepath = p; bpy.ops.render.render(write_still=True); shots.append(p)
import numpy as np
cols = 3; rows = (len(shots) + cols - 1) // cols; W, H = 700, 560
canvas = np.zeros((rows * H, cols * W, 4), np.float32); canvas[..., 3] = 1
for i, p in enumerate(shots):
    img = bpy.data.images.load(p); px = np.array(img.pixels[:], np.float32).reshape(H, W, 4)
    r, c = divmod(i, cols); canvas[(rows - 1 - r) * H:(rows - r) * H, c * W:(c + 1) * W] = px
o = bpy.data.images.new('sheet', cols * W, rows * H); o.pixels = canvas.ravel(); o.filepath_raw = out; o.file_format = 'PNG'; o.save()
print('SHEET', out)
