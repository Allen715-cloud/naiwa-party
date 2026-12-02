"""Blender preview renders for V30 character iteration (not used by the game)."""
import math
import bpy
from mathutils import Vector


def setup_scene(bg=(0.105, 0.11, 0.118)):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = 900
    sc.render.resolution_y = 900
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("preview") if sc.world is None else sc.world
    sc.world = world
    world.use_nodes = True
    bgn = world.node_tree.nodes["Background"]
    bgn.inputs["Color"].default_value = (*bg, 1)
    bgn.inputs["Strength"].default_value = 1.0
    for name, loc, energy, size in (
        ("Key", (-2.6, -3.4, 4.2), 330, 2.5),
        ("Fill", (3.2, -2.6, 2.2), 140, 3.0),
        ("Rim", (0.8, 3.6, 3.4), 300, 2.0),
    ):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy
        ld.size = size
        lo = bpy.data.objects.new(name, ld)
        sc.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (Vector((0, 0, 1.0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    # ground catching a soft shadow
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
    g = bpy.context.active_object
    g.name = "PreviewGround"
    m = bpy.data.materials.new("ground")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*bg, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    g.data.materials.append(m)


def montage(paths, out, cols, cell=450):
    """Tile images (any size) into one PNG using Blender's image API."""
    import numpy as np
    rows = (len(paths) + cols - 1) // cols
    canvas = np.zeros((rows * cell, cols * cell, 4), np.float32)
    canvas[..., 3] = 1
    for i, p in enumerate(paths):
        img = bpy.data.images.load(p, check_existing=False)
        w, h = img.size
        s = cell / max(w, h)
        img.scale(max(1, int(w * s)), max(1, int(h * s)))
        w, h = img.size
        px = np.array(img.pixels[:], np.float32).reshape(h, w, 4)
        r, c = divmod(i, cols)
        y0 = (rows - 1 - r) * cell + (cell - h) // 2
        x0 = c * cell + (cell - w) // 2
        canvas[y0:y0 + h, x0:x0 + w] = px
        bpy.data.images.remove(img)
    o = bpy.data.images.new("montage", cols * cell, rows * cell)
    o.pixels = canvas.ravel()
    o.filepath_raw = out
    o.file_format = "PNG"
    o.save()
    bpy.data.images.remove(o)


def render_views(prefix, target_z, height, views=(("front", 0), ("side", 90), ("three", 35), ("back", 180))):
    sc = bpy.context.scene
    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.lens = 85
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    sc.collection.objects.link(cam)
    sc.camera = cam
    dist = height * 3.4
    out = []
    for name, yaw in views:
        a = math.radians(yaw)
        # character faces -Y; yaw 90 shows its left side (from -X)
        pos = Vector((-math.sin(a) * dist, -math.cos(a) * dist, target_z + height * 0.08))
        cam.location = pos
        cam.rotation_euler = (Vector((0, 0, target_z)) - pos).to_track_quat("-Z", "Y").to_euler()
        path = f"{prefix}_{name}.png"
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        out.append(path)
    return out
