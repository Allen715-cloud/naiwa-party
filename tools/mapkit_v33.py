"""V33 modular environment kit — "giant everyday objects, small creatures".

Authoring coordinates are Godot Y-up. 4 game units = 1 real metre:
  cat 1.76 u (44 cm), frog 2.24 u (56 cm), jump apex 1.39 u (35 cm),
  dining table 3.0 u (75 cm), chair seat 1.8 u (45 cm), grill top 3.45 u (86 cm),
  plate 0.96 u (24 cm), skewer 1.1 u (27 cm), stall canopy 9.2 u (2.3 m).
Every piece is exported on its own (assets/models/mapkit_v33/<key>.glb) with simple
box/cylinder collisions in tools/mapkit_v33_catalog.json. Pieces are hand-made looking:
planked tops, slight lean, worn edges, and baked contact grime / ambient occlusion in
the vertex colours (multiplied over the shared material textures in Godot).
Run: blender -b --factory-startup --python tools/mapkit_v33.py [-- key1 key2 ...]
"""
import bpy, bmesh, math, random, json, sys, re
from pathlib import Path
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

R = Path(__file__).resolve().parents[1]
OUT = R / 'assets/models/mapkit_v33'
SRC = R / 'art_source/mapkit_v33'
OUT.mkdir(parents=True, exist_ok=True)
SRC.mkdir(parents=True, exist_ok=True)
ONLY = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
CAT_PATH = R / 'tools/mapkit_v33_catalog.json'
catalog = json.loads(CAT_PATH.read_text(encoding='utf-8')) if (ONLY and CAT_PATH.exists()) else {}
collisions = []
extra_nodes = []
module_meta = {}
asset = ''
rng = random.Random(33)

# Viewport colours only; Godot replaces every material by key (tools/build_maps_v33.gd).
palette = {
    'wood': (.24, .115, .05), 'oak': (.40, .24, .11), 'steel': (.40, .44, .43), 'iron': (.042, .05, .053),
    'rust': (.30, .12, .05), 'chrome': (.6, .6, .6), 'plastic': (.30, .065, .035), 'blueplastic': (.05, .13, .25),
    'cream': (.72, .67, .52), 'yellow': (.68, .44, .065), 'teal': (.045, .24, .22), 'cloth': (.18, .23, .18),
    'tarp': (.06, .14, .2), 'sack': (.42, .35, .22), 'cardboard': (.45, .30, .16), 'paper': (.80, .76, .66),
    'tile': (.58, .67, .61), 'black': (.018, .023, .025), 'screen': (.07, .16, .19), 'glass': (.11, .22, .20),
    'bottle': (.10, .22, .12), 'foam': (.065, .30, .30), 'orange': (.57, .17, .045), 'ceramic': (.75, .73, .66),
    'enamel': (.70, .72, .70), 'meat': (.36, .11, .035), 'char': (.026, .017, .009), 'corn': (.80, .48, .07),
    'leaf': (.14, .28, .065), 'fish': (.26, .29, .25), 'broth': (.20, .055, .018), 'mushroom': (.61, .42, .23),
    'purple': (.10, .028, .045), 'rubber': (.025, .029, .03), 'lantern': (.85, .25, .12), 'soy': (.08, .03, .01),
    'ember': (.9, .3, .05), 'noodle': (.85, .72, .45), 'egg': (.92, .86, .70), 'chili': (.6, .05, .02), 'ice': (.75, .85, .9), 'rosewood': (.33, .11, .06), 'sisal': (.62, .52, .36), 'linen': (.78, .74, .66), 'leather': (.30, .17, .10), 'velvet': (.20, .30, .26), 'mustard': (.62, .38, .10), 'paint_red': (.55, .10, .06), 'paint_blue': (.08, .22, .45), 'paint_pink': (.80, .45, .52), 'paint_white': (.85, .83, .78), 'grass': (.18, .35, .10), 'sand': (.70, .60, .40), 'gold': (.75, .55, .15), 'pine': (.75, .55, .30), 'marble': (.85, .84, .80), 'jade': (.25, .50, .40), 'lacquer': (.45, .06, .04), 'towel': (.92, .92, .90), 'concrete': (.35, .34, .31), 'lamp': (1.0, .9, .7), 'water': (.35, .55, .55), 'neon_pink': (1.0, .2, .7), 'neon_cyan': (.1, .9, 1.0), 'neon_yellow': (1.0, .85, .2), 'neon_green': (.3, 1.0, .5), 'neon_purple': (.6, .3, 1.0), 'carpet': (.12, .10, .20), 'plush': (.85, .55, .65), 'sandstone': (.78, .62, .38), 'stone_grey': (.55, .55, .52), 'brick': (.55, .35, .28), 'sea': (.12, .7, .77), 'snow': (.92, .95, 1.0), 'mirror': (.78, .84, .86),
    # V69 supermarket goods: painted strips (tools/mart_facings_v69.gd), textured in Godot.
    'facing_bag': (.8, .4, .2), 'facing_box': (.3, .5, .8), 'facing_can': (.8, .7, .2), 'facing_bottle': (.4, .6, .5),
    'facing_jar': (.8, .7, .6), 'facing_cup': (.9, .9, .85), 'facing_roll': (.95, .95, .95), 'facing_rice': (.85, .8, .7),
    # V75: produce crates, deli trays, bulk bins (4 x 2 atlases) and frozen bags (strip) - tools/mart_goods_v75.gd.
    'pf': (.8, .8, .8), 'pf_metal': (.7, .7, .7),   # V106: Polyfork models, coloured per vertex
    'facing_produce': (.6, .3, .2), 'facing_deli': (.6, .35, .25), 'facing_bulk': (.7, .6, .4), 'facing_frozen': (.4, .6, .9),
}
mats = {}


def mat(key):
    if key not in mats:
        r, g, b = palette[key]
        m = bpy.data.materials.new('V33_' + key)
        m.diffuse_color = (r, g, b, 1)
        mats[key] = m
    return mats[key]


def point(p):
    return (p[0], -p[2], p[1])


auto_ground = True   # V83: y = 0 is the floor this module stands on (a part modelled round its hub sets it False)


def start(name):
    global collisions, asset, auto_ground
    auto_ground = True
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    global extra_nodes, module_meta
    collisions = []
    extra_nodes = []
    module_meta = {}
    asset = name


def finish(o, name, key, lean=0.0):
    o.name = name
    o.data.materials.clear()
    o.data.materials.append(mat(key))
    if lean:
        o.rotation_euler = (o.rotation_euler.x + rng.uniform(-lean, lean), o.rotation_euler.y + rng.uniform(-lean, lean),
                            o.rotation_euler.z + rng.uniform(-lean, lean))
    return o


def _subdivide(o, step=.45):
    """Even out large faces so the baked grime has enough vertices to live on."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for _ in range(4):
        long = [e for e in bm.edges if e.calc_length() > step]
        if not long:
            break
        bmesh.ops.subdivide_edges(bm, edges=long, cuts=1, use_grid_fill=True)
    bm.to_mesh(o.data)
    bm.free()


def _bevel(o, width, segments=2):
    m = o.modifiers.new('Worn edge', 'BEVEL')
    m.width = width
    m.segments = segments
    m.limit_method = 'ANGLE'
    m.angle_limit = math.radians(40)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)


def box(name, p, s, key='wood', bevel=.04, solid=False, lean=0.0, rot=0.0, chip=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=point(p))
    o = bpy.context.object
    o.dimensions = (s[0], s[2], s[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    _subdivide(o)
    if bevel:
        _bevel(o, min(bevel, min(s) * .23))
    if chip:
        # Uneven, hand-cut surface: small random dents along the faces.
        for v in o.data.vertices:
            v.co += Vector((rng.uniform(-chip, chip), rng.uniform(-chip, chip), rng.uniform(-chip, chip) * .5))
    if rot:
        o.rotation_euler.z = math.radians(rot)
    finish(o, name, key, lean)
    for f in o.data.polygons:
        f.use_smooth = False
    if solid:
        collisions.append({'shape': 'box', 'pos': list(p), 'size': list(s), 'surface': 'wood' if key in ['wood', 'oak', 'cardboard'] else 'tile'})
    return o


def cyl(name, p, r, h, key='steel', solid=False, verts=28, lean=0.0, r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r if r2 is None else r2, depth=h, location=point(p))
    o = bpy.context.object
    _subdivide(o, .6)
    _bevel(o, min(.03, h * .12, r * .3))
    for f in o.data.polygons:
        f.use_smooth = True
    finish(o, name, key, lean)
    if solid:
        collisions.append({'shape': 'cylinder', 'pos': list(p), 'radius': r, 'height': h, 'surface': 'tile'})
    return o


def ell(name, p, s, key='cream', lumpy=0.0, seg=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(8, seg // 2), location=point(p))
    o = bpy.context.object
    o.scale = (s[0], s[2], s[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if lumpy:
        for v in o.data.vertices:
            n = v.normal.copy()
            v.co += n * (math.sin(v.co.x * 41 + v.co.y * 57) * math.sin(v.co.z * 49 + v.co.x * 13)) * lumpy
    for f in o.data.polygons:
        f.use_smooth = True
    return finish(o, name, key)


def rod(name, a, b, r, key='steel', verts=12):
    a, b = Vector(point(a)), Vector(point(b))
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=(b - a).length, location=(a + b) * .5)
    o = bpy.context.object
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(b - a)
    for f in o.data.polygons:
        f.use_smooth = len(f.vertices) == 4
    return finish(o, name, key)


def ring(name, p, r, thick, key='steel'):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=thick, major_segments=36, minor_segments=8, location=point(p))
    return finish(bpy.context.object, name, key)


def collision(p, s, surface='tile'):
    collisions.append({'shape': 'box', 'pos': list(p), 'size': list(s), 'surface': surface})


PF_DIR = Path(__file__).resolve().parents[1] / 'art_source/polyfork_v106'


def pf(model, p=(0, 0, 0), scale=1.0, yaw=0.0, center=False, clear=None):
    """V106: a Polyfork model (art_source/polyfork_v106/<id>.glb, metres, colours per vertex) as a part of this module:
    p is where its base goes, scale a number or (x, y, z) in game axes, yaw in degrees. center=True centres it on p
    across the ground. clear=height drops loose pieces lying round the foot, all below that height (metres, before scaling). Named
    so auto_collide skips it (the module's own collision() boxes are simpler and don't snag); material pf, or pf_metal
    for the model's metal parts; bake_grime multiplies the colours by its shading."""
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(PF_DIR / (model + '.glb')))
    new = [o for o in bpy.context.scene.objects if o not in before]
    meshes = [o for o in new if o.type == 'MESH']
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    for o in new:
        if o.type != 'MESH':
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    if clear:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        # whole loose pieces only: going by face cut the bottom of the bamboo canes into spikes (V107)
        left = set(bm.verts); drop = []
        while left:
            part = {left.pop()}; todo = list(part)
            while todo:
                for e in todo.pop().link_edges:
                    for w in e.verts:
                        if w in left:
                            left.discard(w); part.add(w); todo.append(w)
            if max(v.co.z for v in part) < clear:
                drop += list(part)
        bmesh.ops.delete(bm, geom=drop, context='VERTS')
        bm.to_mesh(o.data)
        bm.free()
    co = [v.co for v in o.data.vertices]
    lo = Vector((min(c.x for c in co), min(c.y for c in co), min(c.z for c in co)))
    hi = Vector((max(c.x for c in co), max(c.y for c in co), max(c.z for c in co)))
    sx, sy, sz = scale if isinstance(scale, (tuple, list)) else (scale, scale, scale)
    shift = Vector((-(lo.x + hi.x) / 2 if center else 0, -(lo.y + hi.y) / 2 if center else 0, -lo.z))
    o.matrix_world = (Matrix.Translation(Vector(point(p))) @ Matrix.Rotation(math.radians(yaw), 4, 'Z')
                      @ Matrix.Diagonal((sx, sz, sy, 1)) @ Matrix.Translation(shift))
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    keys = ['pf_metal' if (m and m.node_tree and m.node_tree.nodes.get('Principled BSDF') and m.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value > .5) else 'pf' for m in o.data.materials]
    parts = [o]
    if len(set(keys)) > 1:
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.separate(type='MATERIAL')
        bpy.ops.object.mode_set(mode='OBJECT')
        parts = list(bpy.context.selected_objects)
    for q in parts:
        used = {f.material_index for f in q.data.polygons}
        k = 'pf_metal' if keys and q.data.materials and any(
            q.data.materials[i] and q.data.materials[i].node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value > .5 for i in used) else 'pf'
        finish(q, 'Leaf model', k)
    return parts


# --------------------------------------------------------------- grime bake
_DIRS = []
for i in range(48):
    z = 1 - (i + .5) / 48 * 2
    r = math.sqrt(max(0, 1 - z * z))
    a = i * 2.39996
    _DIRS.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))


def bake_grime():
    """Per-vertex ambient occlusion (within the piece and against the floor), contact
    darkening near the ground and blotchy wear, written to the 'Col' colour attribute."""
    objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    verts, polys, off = [], [], 0
    for o in objs:
        mw = o.matrix_world
        verts += [mw @ v.co for v in o.data.vertices]
        polys += [[i + off for i in p.vertices] for p in o.data.polygons]
        off += len(o.data.vertices)
    g = 60.0
    verts += [Vector((-g, -g, 0)), Vector((g, -g, 0)), Vector((g, g, 0)), Vector((-g, g, 0))]
    polys.append([off, off + 1, off + 2, off + 3])
    bvh = BVHTree.FromPolygons(verts, polys)
    for o in objs:
        me = o.data
        mw = o.matrix_world
        nm = mw.to_3x3().inverted().transposed()
        if 'Col' in me.color_attributes:
            me.color_attributes.remove(me.color_attributes['Col'])
        src = me.color_attributes.get('Color')   # V106: a Polyfork model's own colours (see pf())
        attr = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        cols = []
        for v in me.vertices:
            p = mw @ v.co
            n = (nm @ v.normal).normalized()
            hits, tot = 0.0, 0
            for d in _DIRS:
                if d.dot(n) < .15:
                    continue
                tot += 1
                loc, _, _, dist = bvh.ray_cast(p + n * .006, d, 1.6)
                if loc is not None:
                    hits += 1.0 - .6 * dist / 1.6
            ao = 1.0 - .72 * (hits / max(tot, 1))
            ground = 1.0 - .18 * max(0.0, 1.0 - p.z / .6)
            blotch = .92 + .08 * math.sin(p.x * 3.1 + math.sin(p.y * 2.3)) * math.sin(p.y * 2.7 + p.z * 1.9)
            c = max(.25, ao * ground * blotch)
            cols += [c, c * .97, c * .92, 1.0]
        if src:
            # the model's colour under a lighter version of the same shading, so it sits in the game's light
            own = [0.0] * (len(src.data) * 4)
            src.data.foreach_get('color', own)
            shade = [.5 + .5 * x for x in cols]
            if src.domain == 'POINT':
                cols = [own[i] * shade[i] for i in range(len(own))]
            else:
                # (Polyfork's vertices aren't shared between faces, so per vertex loses nothing; the exporter puts a
                # blank COLOR_0 in front of a per-corner layer, and Godot reads COLOR_0)
                for k, lp in enumerate(me.loops):
                    v = lp.vertex_index * 4
                    for c3 in range(3):
                        cols[v + c3] = own[k * 4 + c3] * shade[v + c3]
        attr.data.foreach_set('color', cols)
        if src:
            me.color_attributes.remove(src)   # (else it exports as COLOR_0 and Godot reads that one, all white)
            attr = me.color_attributes['Col']
        me.color_attributes.active_color = attr
        me.attributes.active_color = attr
        me.color_attributes.render_color_index = me.color_attributes.active_color_index   # (none left after the removal: the exporter then adds a blank COLOR_0)


def stair_ramp(W, H, L, rise, surface='tile', landing=.3):
    """V82 shared stair collision (stairs rise toward -z, foot at +L/2): a .4 slab whose top runs .45 rise above
    the line through the step edges (so you walk up instead of hopping each step, and can walk underneath open
    stairs), then a flat landing at H from just past where the slab tops out to `landing` beyond the top step. The
    landing starts 4 cm past the crest - overlapping the slope it stood proud of it, and on a 35 degree slope even
    a 2 cm lip reads as a wall (V81)."""
    th = math.atan2(H, L)
    shift = .45 * rise * L / H
    n = (math.cos(th), math.sin(th))
    collisions.append({'shape': 'box', 'pos': [0, H / 2 - n[0] * .2, shift - n[1] * .2], 'size': [W, .4, math.hypot(H, L)],
                       'rot': [math.degrees(th), 0, 0], 'surface': surface})
    z0, z1 = -L / 2 - landing, -L / 2 + shift - .04
    collision((0, H - .15, (z0 + z1) / 2), (W, .3, z1 - z0), surface)


def stair_rail(x, H, L, rise, height=3.6, toe=1.0):
    """V82 railing collision beside a stair (as stair_ramp): a prism following the walking slope from `toe` in from
    the foot to the top, `height` tall, with vertical ends (a tilted box leans out past the foot at head height)."""
    shift = .45 * rise * L / H
    yz = lambda z: min(H, max(0.0, H * (L / 2 + shift - z) / L))
    za, zb = L / 2 - toe, -L / 2
    pts = [[x + dx, yz(z) + dy, z] for z in (za, zb) for dy in (0.0, height) for dx in (-.1, .1)]
    collisions.append({'shape': 'convex', 'points': pts, 'surface': 'tile'})


# --------------------------------------------------------------- V82 automatic collisions
# Hand-placed collisions covered the main bodies only, so railings, stringers, ride frames, column bases, shelves
# and the like could be walked through (user). Before the parts are merged, every part that no collision already
# covers gets its own: a convex hull, or for hollow parts (cups, rings, A-frames) the exact triangle mesh. Left
# visual-only on purpose: small props (< AUTO_MIN), low pieces lying on something (rugs, mats, nosings, kerbs - a
# lip you would have to hop), soft or passable things (foliage, curtains, ropes, plush, water, light strips), stair
# treads (stairs walk on their smooth ramp collision) and ladder rungs (climbed through the ladder zone).
AUTO_MIN = .9
AUTO_SKIP = {'tread', 'treads', 'nosing', 'runner', 'rung', 'grip', 'strip', 'curtain', 'plush', 'toy', 'leaf', 'leaves', 'frond',
             'blossom', 'flower', 'flowers', 'grass', 'moss', 'greens', 'glow', 'neon', 'led', 'laser', 'bulb', 'steam',
             'shadow', 'string', 'cord', 'cable', 'chain', 'rope', 'tassel', 'shide', 'shimenawa', 'flag', 'pennant',
             'stencil', 'crack', 'seam', 'stripe', 'mark', 'label', 'sticker', 'logo', 'icon', 'text', 'balloon', 'sail',
             'hanging', 'light', 'lining', 'scallop', 'valance', 'awning', 'canopy', 'umbrella', 'parasol', 'drift',
             'kerb', 'curb', 'mat', 'rug', 'blanket', 'throw', 'towel', 'laundry', 'food', 'kebab', 'skewer', 'mist',
             'band', 'hazard', 'edge', 'trim'}  # painted bands, hazard stripes, edge trims (the ladder's band blocked
                                                # the climb; the dock edge's stripes and steel angle made a lip at the
                                                # top of the dock stairs - the dock they lie on is a layout box)
AUTO_KEEP = {'post', 'pole', 'base', 'leg', 'strut', 'pillar', 'frame', 'stand', 'rail', 'box', 'cabinet'}
# driven bodies (their scripts sweep their own boxes) and hand-tuned ramps (V68 dock ramp: its rail colliders start
# 1.0 up with a pointed nose so you never snag stepping on near the edge - its posts would)
# ... and the living room's 博古架 egg shelf, whose spiral cubby route the user asked to keep exactly (its ornaments
# would block the jumps and the paper on the top shelf)
NO_AUTO_MODULES = {'bumper_car', 'push_cart', 'dock_ramp', 'moon_shelf'}


def _rot_basis(rot):
    """Godot rotation_degrees (YXZ order) as a row-major 3x3."""
    x, y, z = (math.radians(a) for a in rot)
    Rx = Matrix(((1, 0, 0), (0, math.cos(x), -math.sin(x)), (0, math.sin(x), math.cos(x))))
    Ry = Matrix(((math.cos(y), 0, math.sin(y)), (0, 1, 0), (-math.sin(y), 0, math.cos(y))))
    Rz = Matrix(((math.cos(z), -math.sin(z), 0), (math.sin(z), math.cos(z), 0), (0, 0, 1)))
    return Ry @ Rx @ Rz


def _hull(points):
    """Convex hull of Godot-space points: (vertices, planes [(normal, d)] with n.p <= d inside)."""
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    res = bmesh.ops.convex_hull(bm, input=bm.verts)
    faces = [g for g in res['geom'] if isinstance(g, bmesh.types.BMFace)]
    hv = {v for f in faces for v in f.verts}
    centre = sum((v.co for v in hv), Vector()) / max(1, len(hv))
    planes = []
    for f in faces:
        n = f.normal.copy()
        if n.length < 1e-9:
            continue
        d = n.dot(f.verts[0].co)
        if n.dot(centre) > d:
            n, d = -n, -d
        planes.append((n, d))
    verts = [tuple(v.co) for v in hv]
    bm.free()
    return verts, planes


def _shape_tests(shapes):
    tests = []
    for s in shapes:
        if s['shape'] == 'box':
            c, h = Vector(s['pos']), Vector(s['size']) * .5
            bt = _rot_basis(s.get('rot', [0, 0, 0])).transposed()
            tests.append(lambda p, m, c=c, h=h, bt=bt: all(abs(q) <= hh + m for q, hh in zip(bt @ (Vector(p) - c), h)))
        elif s['shape'] == 'cylinder':
            c, r, hh = Vector(s['pos']), s['radius'], s['height'] / 2
            tests.append(lambda p, m, c=c, r=r, hh=hh: abs(p[1] - c.y) <= hh + m and math.hypot(p[0] - c.x, p[2] - c.z) <= r + m)
        elif s['shape'] == 'convex':
            planes = _hull([Vector(q) for q in s['points']])[1]
            tests.append(lambda p, m, planes=planes: all(n.dot(Vector(p)) <= d + m for n, d in planes))
    return tests


def auto_collide():
    if asset in NO_AUTO_MODULES:
        return
    # matrix_world is stale for parts turned after they were made (rod(), tilt(), box_r()) until the scene updates -
    # without this a diagonal rail's hull stood upright at its midpoint, an invisible post
    bpy.context.view_layer.update()
    tests = _shape_tests(collisions)
    inside = lambda p, m: any(t(p, m) for t in tests)
    added = 0
    for o in list(bpy.context.scene.objects):
        if o.type != 'MESH' or o.name.startswith(('ScreenGlass', 'CRTGlass')):
            continue
        words = [w for w in re.split(r'[\s_.]+', o.name.lower()) if w and not w.isdigit()]
        if (any(w in AUTO_SKIP for w in words) and not any(w in AUTO_KEEP for w in words)) or o.name.lower().split('.')[0].endswith('water'):
            continue
        mw = o.matrix_world
        pts = [Vector(((mw @ v.co).x, (mw @ v.co).z, -(mw @ v.co).y)) for v in o.data.vertices]
        if len(pts) < 4:
            continue
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        ext = hi - lo
        if max(ext) < AUTO_MIN:
            continue
        # V83: wire-thin rods (both cross sizes 10 cm or less in the part's own axes: braces, wires, cords) stay
        # passable - a rack's diagonal braces walled off the hop across its frame and a table's cross braces the
        # crouch under it; rails (12 cm+) and posts are thicker
        dims = sorted(o.dimensions)
        if dims[1] < .105:
            continue
        mid = (lo + hi) / 2
        # a low piece on the ground or lying on something solid (a mat, nosing, kerb, keystone on a bridge): a lip
        # you'd have to hop, not a wall
        if ext.y < .45 and ((auto_ground and lo.y < .35) or inside((mid.x, lo.y - .2, mid.z), .05)):
            continue
        # a flat plate (thin, wide both ways) lies on some floor - often the map's, not this module's (the dock
        # leveler plate at the truck doors became a 5 cm lip that stopped bots delivering); rails are narrow
        if ext.y < .15 and min(ext.x, ext.z) > .5:
            continue
        step = max(1, len(pts) // 24)
        # V83: sample the surface by area, not the vertices - a rod's vertices are all at its two ends, so a frame leg
        # from its footing up into the bearing box (or a rail between two solid posts) counted as covered
        tris = []
        for f in o.data.polygons:
            vs = [pts[i] for i in f.vertices]
            for k in range(1, len(vs) - 1):
                tris.append((vs[0], vs[k], vs[k + 1], ((vs[k] - vs[0]).cross(vs[k + 1] - vs[0])).length / 2))
        total = sum(t[3] for t in tris) or 1.0
        samples, acc, ti = [mid], 0.0, 0
        for k in range(32):
            target = (k + .5) / 32 * total
            while ti < len(tris) - 1 and acc + tris[ti][3] < target:
                acc += tris[ti][3]
                ti += 1
            if tris:
                a, b, c, _ = tris[ti]
                samples.append((a + b + c) / 3)
        if sum(1 for p in samples if inside(p, .14)) >= len(samples) * .5:
            continue
        hv, planes = _hull(pts[::max(1, len(pts) // 400)])
        deep = sum(1 for p in pts[::step] if min(d - n.dot(p) for n, d in planes) > .06)
        surface = 'wood' if o.data.materials and o.data.materials[0].name[4:] in ('wood', 'oak', 'pine', 'rosewood', 'cardboard') else 'tile'
        if deep > len(pts[::step]) * .15:
            bm = bmesh.new()
            bm.from_mesh(o.data)
            bmesh.ops.triangulate(bm, faces=bm.faces)
            if len(bm.faces) > 3000:
                bm.free()
                continue
            faces = []
            for f in bm.faces:
                for v in f.verts:
                    w = mw @ v.co
                    faces.append([round(w.x, 4), round(w.z, 4), round(-w.y, 4)])
            bm.free()
            collisions.append({'shape': 'trimesh', 'faces': faces, 'surface': surface, 'auto': o.name})
        else:
            if len(hv) > 64:
                hv = _hull(pts[::max(1, len(pts) // 64)])[0]
            collisions.append({'shape': 'convex', 'points': [[round(c, 4) for c in q] for q in hv], 'surface': surface, 'auto': o.name})
            tests.append(lambda p, m, planes=planes: all(n.dot(Vector(p)) <= d + m for n, d in planes))
        added += 1
    if added:
        print('V82_AUTO', asset, added, flush=True)


def save(top=None, footprint=None):
    auto_collide()
    bake_grime()
    groups = {}
    for o in list(bpy.context.scene.objects):
        if o.type != 'MESH' or o.name.startswith(('ScreenGlass', 'CRTGlass')):
            continue
        groups.setdefault(o.data.materials[0].name, []).append(o)
    for key, objects in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in objects:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        bpy.context.object.name = key
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            o.select_set(False)
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC / (asset + '.blend')), compress=True)
    kw = dict(filepath=str(OUT / (asset + '.glb')), export_format='GLB', export_apply=True)
    try:
        bpy.ops.export_scene.gltf(export_vertex_color='ACTIVE', **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(export_colors=True, **kw)
    catalog[asset] = {'collisions': collisions, 'top': top, 'footprint': footprint}
    if extra_nodes:
        catalog[asset]['nodes'] = extra_nodes
    if module_meta:
        catalog[asset]['meta'] = module_meta
    print('V33_MODULE', asset, len(collisions), flush=True)


def want(key):
    return not ONLY or key in ONLY


# ------------------------------------------------------------ shared parts
def legs(w, d, h, key='steel', th=.16, splay=0.0):
    for x in [-w / 2 + th, w / 2 - th]:
        for z in [-d / 2 + th, d / 2 - th]:
            box('Leg', (x, h / 2, z), (th, h, th), key, .03, solid=True, lean=splay)


def plank_top(w, d, y, th, key='wood', n=None, along='x', gap=.025):
    """A worktop assembled from planks with gaps and tiny height differences."""
    n = n or max(3, int((d if along == 'x' else w) / .7))
    span = d if along == 'x' else w
    pw = span / n
    for i in range(n):
        c = -span / 2 + pw * (i + .5)
        dy = rng.uniform(-.006, .006)
        if along == 'x':
            box('Plank', (0, y + dy, c), (w + rng.uniform(-.05, .05), th, pw - gap), key, .03, chip=.004, lean=.004)
        else:
            box('Plank', (c, y + dy, 0), (pw - gap, th, d + rng.uniform(-.05, .05)), key, .03, chip=.004, lean=.004)
    collision((0, y, 0), (w, th, d), 'wood' if key in ('wood', 'oak') else 'tile')


def table(w=5.4, d=3.2, h=3.0, key='wood', leg_key='steel'):
    plank_top(w, d, h - .10, .20, key)
    # Aprons are solid: a 63 cm gap under a 75 cm table, low enough that players must crouch.
    box('Apron', (0, h - .32, d / 2 - .25), (w - .5, .26, .08), key, .02, True)
    box('Apron', (0, h - .32, -d / 2 + .25), (w - .5, .26, .08), key, .02, True)
    legs(w - .25, d - .25, h - .20, leg_key, .16, .006)
    for z in [-d * .38, d * .38]:
        rod('Cross brace', (-w * .44, .65, z), (w * .44, .65, z), .05, leg_key)


def tray(p=(0, 0, 0), w=1.6, d=1.0):
    x, y, z = p
    box('Tray bottom', (x, y + .02, z), (w, .04, d), 'steel', .015)
    for dz in [-d / 2, d / 2]:
        box('Tray lip', (x, y + .06, z + dz), (w, .08, .03), 'steel', .012)
    for dx in [-w / 2, w / 2]:
        box('Tray lip', (x + dx, y + .06, z), (.03, .08, d), 'steel', .012)


def plate(p=(0, 0, 0), r=.48, key='ceramic'):
    cyl('Plate', (p[0], p[1] + .025, p[2]), r, .05, key, verts=32)
    ring('Glazed rim', (p[0], p[1] + .052, p[2]), r * .92, .022, key)


def skewer(x, y, z, n=4, meat='meat', rot=0.0):
    """27 cm bamboo skewer with 3 cm pieces."""
    a = math.radians(rot)
    dx, dz = math.cos(a), math.sin(a)
    rod('Bamboo skewer', (x - .55 * dx, y, z - .55 * dz), (x + .55 * dx, y, z + .55 * dz), .012, 'oak', 6)
    for k in range(n):
        t = -.30 + k * .17
        o = box('Skewered meat', (x + t * dx, y, z + t * dz), (.13, .12, .13), meat, .035, chip=.006)
        o.rotation_euler.z += rng.uniform(-.3, .3)
        for s in (-.03, .03):  # grill stripes across the piece
            ell('Grill stripe', (x + t * dx - s * dz, y + .062, z + t * dz + s * dx), (.012, .005, .05), 'char', seg=8)


# ===================================================================== MODULES
bpy.ops.wm.read_factory_settings(use_empty=True)

if want('dining_table'):
    start('dining_table'); table(); save(3, [5.4, 3.2])

if want('prep_counter'):
    start('prep_counter')
    box('Steel worktop', (0, 3.42, 0), (5.4, .16, 2.7), 'steel', .05, True)
    box('Raised backsplash', (0, 3.72, -1.30), (5.4, .46, .08), 'steel', .02)
    legs(5.15, 2.45, 3.34, 'steel', .14)
    box('Bottom shelf', (0, .55, 0), (4.95, .08, 2.1), 'steel', .02, True)
    # Prep stock lives on the shelf under the counter, never floating.
    for x in [-1.6, 0, 1.4]:
        box('Stock box', (x, .91, .1), (1.1, .64, 1.2), 'cardboard', .03, chip=.01, lean=.03)
    cyl('Oil tin', (2.2, .97, -.4), .25, .76, 'rust')
    save(3.5, [5.4, 2.7])

if want('serving_counter'):
    start('serving_counter')
    plank_top(4.8, 2.5, 3.15, .20, 'oak')
    box('Front fascia', (0, 1.6, -1.10), (4.5, 3.0, .12), 'wood', .02, True, chip=.01)
    for x in [-1.5, 0, 1.5]:
        box('Fascia board', (x, 1.6, -1.18), (1.4, 2.9, .05), 'wood', .015, lean=.01, chip=.008)
    legs(4.5, 2.2, 3.05, 'iron', .14)
    save(3.25, [4.8, 2.5])

if want('grill'):
    start('grill')
    legs(5.5, 2.5, 2.8, 'iron', .16)
    box('Fire box', (0, 2.95, 0), (5.7, .68, 2.65), 'rust', .08, True, chip=.012)
    collision((0, 3.43, 0), (5.45, .05, 2.34))
    for z in [-1.22, 1.22]:
        box('Rolled lip', (0, 3.40, z), (5.8, .13, .12), 'steel')
    for i in range(30):
        rod('Grill bar', (-2.66 + i * .184, 3.43, -1.17), (-2.66 + i * .184, 3.43, 1.17), .022, 'iron', 6)
    for i in range(14):
        ell('Coal', (rng.uniform(-2.4, 2.4), 3.28, rng.uniform(-.9, .9)), (.16, .07, .14), 'ember' if i % 3 else 'char', .02, 10)
    box('Ash bed', (0, 3.24, 0), (5.2, .04, 2.2), 'char', .01)
    for x in [-2.1, 2.1]:
        cyl('Control knob', (x, 2.96, 1.37), .15, .09, 'black').rotation_euler.x = math.pi / 2
    box('Grease tray', (0, 2.25, 0), (3.3, .12, 1.6), 'steel')
    box('Side shelf', (3.25, 3.30, 0), (.7, .08, 2.0), 'steel', .02)
    for z in [-.5, .1, .6]:
        rod('Hanging tongs', (3.45, 3.25, z), (3.45, 2.55, z + .12), .022, 'chrome', 6)
    save(3.455, [5.8, 2.8])

for key, h in [('stool', 1.8), ('step_stool', .95)]:
    if want(key):
        start(key)
        box('Moulded seat', (0, h - .10, 0), (1.65, .20, 1.5), 'plastic', .12, True)
        box('Seat hole', (0, h - .001, 0), (.42, .02, .15), 'black', .01)
        legs(1.42, 1.26, h - .20, 'plastic', .15, .02)
        for z in [-.48, .48]:
            rod('Stretcher', (-.57, .44 if h > 1 else .3, z), (.57, .44 if h > 1 else .3, z), .06, 'plastic')
        save(h, [1.65, 1.5])

if want('chair'):
    start('chair')
    plank_top(1.9, 1.8, 1.69, .22, 'wood', 3)
    legs(1.75, 1.65, 1.6, 'wood', .15, .01)
    for x in [-.78, .78]:
        box('Backpost', (x, 2.70, -.73), (.14, 2.0, .15), 'wood', .03, True, lean=.01)
    for y in [2.35, 2.85, 3.35]:
        box('Back slat', (0, y, -.74), (1.70, .26, .12), 'oak', .035, True, lean=.012, chip=.006)
    save(1.8, [1.9, 1.8])

if want('bench'):
    start('bench'); plank_top(5.3, 1.6, 1.3, .20, 'oak', 3, 'x'); legs(4.8, 1.25, 1.2, 'iron', .18); save(1.4, [5.3, 1.6])

for key, h in [('crate', .95), ('crate_double', 1.90), ('crate_triple', 2.85)]:
    if want(key):
        start(key)
        for j in range(round(h / .95)):
            y = .475 + j * .95
            box('Case', (0, y, 0), (1.95, .95, 1.85), 'oak', .045, True, lean=.008, chip=.01)
            for x in [-.78, .78]:
                box('Vertical slat', (x, y, .937), (.12, .87, .035), 'wood', .01)
            for yy in [.19, .72]:
                box('Vent gap', (0, j * .95 + yy, .957), (1.35, .09, .012), 'black', .001)
            box('Stencil', (0, y, -.94), (.9, .3, .01), 'cream', .002)
        save(h, [1.95, 1.85])

if want('booth_canopy'):
    start('booth_canopy')
    # A real 2.3 m stall: rusted frame, sagging tarp, hand-sewn valance, hooks.
    # Posts stand clear of the 5.4 / 5.8 unit counters placed inside the frame.
    for x in [-6.35, 6.35]:
        for z in [-2.0, 2.0]:
            box('Frame', (x, 4.6, z), (.14, 9.2, .14), 'rust', .02, solid=True)
    for z in [-2.05, 2.05]:
        box('Rafter', (0, 9.18, z), (12.9, .18, .16), 'rust')
    for i in range(6):
        x = -5.4 + i * 2.16
        box('Canvas panel', (x, 9.32 - abs(math.sin(i)) * .06, 0), (2.18, .08, 4.7), 'tarp', .02, lean=.01)
    for i in range(13):
        box('Canvas valance', (-6.0 + i, 8.95, 2.36), (.99, .55, .04), 'plastic' if i % 2 else 'cream', .01, lean=.02)
    for x in [-3.5, -1, 1.5, 4]:
        rod('Hook', (x, 9.1, 1.6), (x, 8.6, 1.6), .02, 'chrome', 6)
    save(None, [13.2, 4.7])

if want('waste_bin'):
    start('waste_bin')
    cyl('Container', (0, 1.3, 0), .83, 2.6, 'teal', True, r2=.88)
    ring('Upper rim', (0, 2.58, 0), .86, .07, 'black')
    o = cyl('Lid', (0, 2.72, .1), .92, .16, 'black'); o.rotation_euler.x = .12
    box('Bag edge', (0, 2.62, -.86), (1.1, .25, .05), 'black', .02, lean=.1)
    save(2.79, [1.8, 1.8])

if want('umbrella'):
    start('umbrella')
    cyl('Heavy base', (0, .16, 0), 1.0, .32, 'iron', True)
    cyl('Pole', (0, 4.5, 0), .065, 9.0, 'steel', True)
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=4.4, radius2=.2, depth=.9, location=point((0, 8.7, 0)))
    finish(bpy.context.object, 'Canvas canopy', 'tarp')
    for i in range(8):
        a = i * math.tau / 8
        rod('Canopy rib', (0, 9.1, 0), (math.cos(a) * 4.3, 8.26, math.sin(a) * 4.3), .025, 'steel')
    save(None, [8.8, 8.8])

if want('computer_desk'):
    start('computer_desk')
    table(5.2, 2.9, 3.0, 'wood', 'iron')
    box('Monitor foot', (0, 3.065, -.7), (1.1, .13, .62), 'black')
    box('Monitor neck', (0, 3.61, -.87), (.19, 1.0, .20), 'iron')
    box('Monitor casing', (0, 4.47, -.80), (2.85, 1.82, .34), 'cream', .12, True)
    box('ScreenGlass', (0, 4.47, -.62), (2.47, 1.48, .015), 'screen', .01)
    box('Keyboard', (0, 3.07, .64), (2.50, .14, .70), 'cream', .07)
    for row in range(4):
        for k in range(14):
            box('Keycap', (-1.14 + k * .175, 3.158, .41 + row * .145), (.15, .04, .12), 'paper', .009)
    box('Mouse mat', (1.82, 3.012, .65), (.70, .014, .85), 'rubber', .015)
    ell('Mouse', (1.82, 3.115, .61), (.18, .10, .30), 'cream')
    box('Computer tower', (1.80, .98, -.35), (.82, 1.96, 1.70), 'cream', .07, True)
    cyl('Instant noodle cup', (-1.9, 3.3, .3), .22, .5, 'paper', r2=.26)
    for i in range(3):
        o = cyl('Crushed can', (-1.3 + i * .3, 3.12, -.4 + i * .1), .085, .24, 'lantern'); o.rotation_euler.x = 1.5 if i == 1 else 0
    rod('Cable', (0, 3.0, -1.0), (1.6, .1, -1.2), .03, 'black')
    save(3, [5.2, 2.9])

if want('office_chair'):
    start('office_chair')
    cyl('Seat post', (0, .82, 0), .13, 1.5, 'steel', True)
    box('Cushion', (0, 1.71, 0), (2.05, .28, 1.9), 'black', .12, True, chip=.01)
    box('Backrest', (0, 2.91, -.8), (2.0, 2.32, .30), 'black', .15, True, lean=.02)
    box('Torn patch', (.4, 3.2, -.64), (.5, .4, .02), 'cream', .01)
    for i in range(5):
        a = i * math.tau / 5
        rod('Star base', (0, .24, 0), (math.cos(a) * 1.13, .15, math.sin(a) * 1.13), .09)
        ell('Castor', (math.cos(a) * 1.13, .13, math.sin(a) * 1.13), (.16, .13, .16), 'rubber')
    save(1.85, [2.5, 2.5])

if want('divider'):
    start('divider')
    box('Acoustic screen', (0, 2.5, 0), (6.3, 5, .22), 'cloth', .07, True, chip=.008)
    for x in [-2.9, 2.9]:
        box('Foot', (x, .08, 0), (.30, .16, 1.4), 'iron', solid=True)
    for x in [-3.08, 3.08]:
        box('Upright', (x, 2.5, 0), (.10, 5.1, .26), 'wood')
    for i in range(4):
        box('Pinned note', (rng.uniform(-2.4, 2.4), rng.uniform(2.6, 4.2), .12), (.55, .7, .01), 'paper', .002, lean=.15)
    save(5, [6.3, 1.4])

if want('locker'):
    start('locker')
    box('Cabinet', (0, 3.7, 0), (3.6, 7.4, 2.3), 'teal', .08, True, chip=.01)
    for x in [-1.18, 0, 1.18]:
        box('Inset door', (x, 3.71, 1.16), (1.11, 7.14, .055), 'cream', .02, lean=.006)
        box('Recess handle', (x + .37, 3.6, 1.205), (.08, .72, .08), 'chrome', .02)
        for y in [6.50, 6.68, 6.86]:
            box('Vent', (x, y, 1.192), (.77, .045, .01), 'black', .005)
    box('Rust streak', (-1.18, 1.0, 1.2), (.6, 1.6, .01), 'rust', .002)
    save(7.4, [3.6, 2.3])

if want('linen_rack'):
    start('linen_rack')
    for x in [-2.4, 2.4]:
        box('Side', (x, 2.95, 0), (.15, 5.9, 2.35), 'wood', solid=True)
    box('Back', (0, 2.95, -1.13), (4.8, 5.9, .14), 'wood', solid=True)
    for y in [.12, 1.22, 2.32, 3.42, 4.52, 5.62]:
        box('Shelf', (0, y, 0), (4.85, .14, 2.3), 'oak', solid=True)
    for row in range(4):
        for x in [-1.50, 0, 1.50]:
            for k in range(2):
                box('Towel', (x + rng.uniform(-.1, .1), .33 + row * 1.1 + k * .22, -.18), (1.2, .20, 1.48), 'cream', .08, lean=.03)
    save(5.69, [4.95, 2.35])

if want('low_cabinet'):
    start('low_cabinet')
    box('Body', (0, 1.75, 0), (5.5, 3.5, 2.7), 'wood', .07, True, chip=.01)
    for x in [-1.35, 1.35]:
        box('Panel', (x, 1.77, 1.36), (2.55, 3.10, .08), 'oak', .05, lean=.004)
        rod('Handle', (x - .3, 2.40, 1.47), (x + .3, 2.4, 1.47), .045, 'chrome')
    save(3.5, [5.5, 2.7])

if want('coffee_table'):
    start('coffee_table'); table(5.7, 3.0, 1.55); save(1.55, [5.7, 3.0])

if want('sofa'):
    start('sofa')
    box('Base', (0, .74, 0), (9, 1.48, 3.8), 'wood', .15, True)
    for x in [-2.65, 0, 2.65]:
        box('Seat cushion', (x, 1.74, .25), (2.58, .52, 3.15), 'cloth', .23, True, lean=.02, chip=.02)
    box('Back cushion', (0, 2.98, -1.68), (9, 3.04, .75), 'cloth', .25, True, chip=.02)
    for x in [-4.2, 4.2]:
        box('Armrest', (x, 2.0, 0), (.74, 2.1, 3.8), 'cloth', .20, True)
    for x in [-3.5, 3.5]:
        box('Pillow', (x, 2.27, -.7), (1.3, 1.1, .48), 'cream', .22, lean=.2)
    box('Blanket', (1.5, 2.05, .9), (3.0, .1, 2.0), 'tarp', .04, lean=.04, chip=.03)
    save(2.0, [9, 3.8])

if want('tv'):
    start('tv')
    box('Television cabinet', (0, 1.58, 0), (7, 3.16, 2.7), 'wood', .12, True)
    for x in [-2.4, 2.4]:
        box('Cabinet panel', (x, 1.5, 1.38), (1.90, 2.68, .07), 'oak', .03)
    box('Television', (0, 5.30, -.25), (6.2, 4.1, 1.6), 'cream', .24, True)
    box('Tube back', (0, 5.1, -1.4), (4.4, 3.2, 1.6), 'cream', .4)
    box('CRTGlass', (0, 5.37, .568), (5.6, 3.42, .025), 'screen', .018)
    for x in [-1.0, 1.0]:
        rod('Antenna', (x * .3, 7.35, -.5), (x * 1.7, 9.3, -.7), .03, 'chrome')
    save(7.35, [7, 2.7])

if want('bookcase'):
    start('bookcase')
    # V34: shelves spiral through four positions (front/back x left/right), so the
    # same spot only repeats every fourth step (4.7 units) and a 66 cm cat fits.
    for x in [-3.1, 3.1]:
        box('Upright', (x, 5.60, 0), (.18, 11.2, 3.0), 'wood', solid=True, chip=.008)
    box('Back', (0, 5.60, -1.48), (6.3, 11.2, .12), 'wood', solid=True)
    spots = [(-1.70, .75), (1.70, .75), (1.70, -.75), (-1.70, -.75)]
    for i in range(7):
        x, z = spots[i % 4]
        y = .60 + i * 1.18
        box('Staggered shelf', (x, y - .08, z), (2.35, .16, 1.42), 'oak', .04, True)
        # Two books lean against the upright at the outer end; the walkable area stays clear.
        for b in range(2):
            bx = x + (1.0 - b * .22) * (1 if x > 0 else -1)
            box('Book', (bx, y + .32, z), (.18, .64, .9), ['teal', 'plastic'][b], .018, lean=.06)
    box('Top cap', (0, 11.15, 0), (6.6, .18, 3.14), 'wood', solid=True)
    save(11.24, [6.6, 3.14])
if want('book_stack'):
    start('book_stack')
    for i in range(5):
        box('Book', (rng.uniform(-.08, .08), .12 + i * .20, rng.uniform(-.06, .06)), (1.8, .20, 1.30), 'cream' if i % 2 else 'teal', .02, i == 4, rot=rng.uniform(-8, 8))
    collision((0, .51, 0), (1.8, 1.02, 1.3))
    save(1.02, [1.8, 1.3])

if want('planter'):
    start('planter')
    box('Timber planter', (0, 1.15, 0), (5, 2.3, 2.7), 'wood', .06, True, chip=.012)
    box('Soil', (0, 2.31, 0), (4.7, .10, 2.4), 'char')
    pf('tropical-fern-bush-c70147', (-1.25, 2.3, 0), 1.7, 20, center=True); pf('tropical-fern-bush-c70147', (1.25, 2.3, .1), 1.5, 140, center=True)
    save(2.36, [5, 2.7])

if want('ticket_booth'):
    start('ticket_booth')
    # 2.1 m kiosk; the counter sill is a climbable 0.95 m ledge.
    box('Kiosk body', (0, 4.2, 0), (4.5, 8.4, 3.5), 'yellow', .09, True, chip=.012)
    box('Recessed window', (0, 5.6, 1.77), (3.6, 2.4, .04), 'black', .08)
    box('Serving sill', (0, 3.8, 1.95), (4.2, .16, .8), 'steel', solid=True)
    box('Roof', (0, 8.62, 0), (5.1, .30, 4.0), 'cream', .1, True)
    box('Peeling poster', (-1.4, 2.0, 1.77), (1.0, 1.4, .02), 'paper', .005, lean=.03)
    save(8.77, [5.1, 4.0])

if want('padded_deck'):
    start('padded_deck')
    box('Padding', (0, -.16, 0), (2.08, .32, 2.08), 'foam', .10, True)
    for z in [-.96, .96]:
        box('Stitched seam', (0, .002, z), (1.88, .016, .018), 'cream', .006)
    box('Tape patch', (.4, .003, -.2), (.5, .01, .25), 'tarp', .003)
    save(0, [2.08, 2.08])

if want('foam_drum'):
    start('foam_drum'); cyl('Padded drum', (0, .42, 0), 1.0, .84, 'yellow', True); ring('Seam', (0, .80, 0), .96, .018, 'cream'); save(.84, [2, 2])

if want('pipe'):
    start('pipe'); cyl('Duct', (0, 3.9, 0), .4, 7.8, 'rust', True)
    for y in [.3, 2.5, 5.4, 7.5]:
        ring('Pipe collar', (0, y, 0), .405, .05, 'iron')
    save(7.8, [.9, .9])

# Food trays: all food rests in a tray on its support (y = 0). Real sizes.
food_names = ['skewers', 'corn', 'fish', 'aubergine', 'scallops', 'sausages']
for variant in range(6):
    key = 'food_' + str(variant)
    if not want(key):
        continue
    start(key)
    tray(w=1.6, d=1.0)
    if variant == 0:
        for row in range(5):
            skewer(0, .14, -.36 + row * .18, 4, 'meat')
    elif variant == 1:
        for z in [-.24, .24]:
            # 18 cm cob: kernel rows as a bumpy surface, blackened where it touched the grill.
            ell('Corn cob', (0, .19, z), (.39, .15, .15), 'corn', .012, 28)
            for x in [-.24, -.08, .08, .24]:
                ell('Grill char', (x + rng.uniform(-.03, .03), .325, z), (.05, .012, .1), 'char', .003, 10)
            ell('Stalk end', (-.42, .19, z), (.05, .07, .07), 'leaf')
    elif variant == 2:
        ell('Whole grilled fish', (0, .15, 0), (.56, .10, .2), 'fish', .006)
        for x in [-.25, -.05, .15, .32]:
            ell('Scored skin', (x, .245, 0), (.016, .007, .15), 'char')
        ell('Fish tail', (-.58, .13, 0), (.15, .05, .23), 'fish')
        ell('Eye', (.42, .21, .07), (.03, .022, .03), 'black')
        for x in [-.2, .1, .3]:
            o = ell('Scallion', (x, .252, rng.uniform(-.05, .05)), (.06, .008, .015), 'leaf', seg=8); o.rotation_euler.z = rng.uniform(-1, 1)
        for x in [-.1, .2]:
            ell('Chili ring', (x, .254, .03), (.018, .006, .018), 'chili', seg=8)
    elif variant == 3:
        for x in [-.45, 0, .45]:
            ell('Grilled aubergine', (x, .15, 0), (.17, .1, .4), 'purple', .006)
            ell('Cut flesh', (x, .23, 0), (.14, .05, .36), 'cream', .004)
            for z in [-.22, -.07, .08, .23]:
                ell('Griddle mark', (x, .275, z), (.07, .004, .01), 'char', seg=8)
    elif variant == 4:
        for x in [-.5, 0, .5]:
            for z in [-.24, .24]:
                ell('Shell', (x, .09, z), (.2, .055, .19), 'cream')
                ell('Scallop', (x, .15, z), (.13, .065, .12), 'mushroom', .004)
                for j in range(3):
                    ell('Garlic', (x - .06 + j * .06, .22, z), (.02, .015, .018), 'corn', seg=8)
    else:
        for z in [-.3, 0, .3]:
            ell('Sausage', (0, .15, z), (.55, .1, .1), 'meat', .004)
            for x in [-.35, -.15, .05, .25]:
                ell('Sausage cut', (x, .243, z), (.01, .004, .03), 'char', seg=8)
    save(None, [1.65, 1.05])

if want('prep_board'):
    start('prep_board')
    box('Chopping board', (0, .055, 0), (2.2, .11, 1.3), 'oak', .07, chip=.004)
    for x in [-.6, -.36, -.12]:
        ell('Pepper', (x, .17, -.2), (.11, .1, .2), 'leaf', .006)
    for i in range(6):
        cyl('Onion ring', (.2 + i * .08, .125, .25), .08, .03, 'cream', verts=12)
    box('Knife blade', (.65, .125, -.24), (.6, .02, .14), 'chrome', .006)
    box('Knife grip', (1.05, .14, -.24), (.26, .06, .12), 'black', .03)
    save(None, [2.2, 1.3])

if want('pot'):
    start('pot')
    cyl('Sauce pot', (0, .46, 0), .61, .86, 'steel')
    cyl('Broth', (0, .80, 0), .56, .02, 'broth')
    ring('Pot rim', (0, .91, 0), .61, .045)
    for x in [-.79, .79]:
        box('Handle', (x, .7, 0), (.31, .12, .14), 'black', .05)
    for i in range(10):
        a = i * math.tau / 10
        ell('Vegetable', (math.cos(a) * .32, .84, math.sin(a) * .32), (.10, .04, .12), 'leaf' if i % 2 else 'mushroom')
    rod('Ladle', (.2, .82, .1), (.9, 1.6, .3), .03, 'chrome')
    save(None, [1.9, 1.3])

if want('table_setting'):
    start('table_setting')
    for x in [-1.50, 1.50]:
        plate((x, 0, 0), .48)
        cyl('Cup', (x, .25, -.68), .15, .5, 'plastic')
        rod('Chopstick', (x - .42, .07, .32), (x + .32, .07, .32), .012, 'oak')
        rod('Chopstick', (x - .42, .07, .38), (x + .32, .07, .38), .012, 'oak')
    plate((0, 0, -.2), .3, 'enamel')
    skewer(0, .1, -.2, 3, 'meat', 20)
    cyl('Chili oil jar', (0, .2, .5), .12, .4, 'glass')
    save(None, [4, 1.6])

if want('shower_column'):
    start('shower_column')
    cyl('Water pipe', (0, 3.25, 0), .065, 6.5, 'steel')
    rod('Shower neck', (0, 6.4, 0), (0, 6.4, .70), .065)
    cyl('Shower head', (0, 6.35, .7), .30, .12, 'chrome')
    for y in [3.1, 3.4]:
        rod('Tap stem', (0, y, 0), (0, y, .22), .035); rod('Tap handle', (-.16, y, .25), (.16, y, .25), .025, 'chrome')
    box('Soap shelf', (0, 3.9, .22), (.68, .09, .40), 'steel', .03)
    ell('Soap', (.04, 4, .22), (.20, .055, .10), 'cream')
    box('Limescale', (0, 1.0, .07), (.2, 2.0, .01), 'cream', .002)
    save(None, [.7, .9])

if want('wheel_cabin'):
    start('wheel_cabin')
    box('Cabin deck', (0, 0, 0), (1.7, .14, 1.8), 'steel', .06)
    box('Seat pad', (0, .39, -.38), (1.5, .19, .6), 'yellow', .09)
    box('Seat base', (0, .16, -.38), (1.4, .24, .55), 'rust', .04)
    box('Seat back', (0, .77, -.65), (1.55, .8, .16), 'yellow', .08, chip=.01)
    for x in [-.78, .78]:
        for z in [-.78, .72]:
            rod('Safety upright', (x, .1, z), (x, .85, z), .035, 'steel')
        rod('Safety handrail', (x, .85, -.78), (x, .85, .72), .04, 'steel')
    rod('Front safety bar', (-.78, .76, .72), (.78, .76, .72), .04, 'steel')
    for x in [-.78, .78]:
        rod('Hanger', (x, .7, -.65), (x, 1.75, -.65), .035, 'rust')
    save(None, [1.7, 1.8])

if want('drain'):
    start('drain')
    box('Drain frame', (0, .015, 0), (2.4, .03, .38), 'rust', .012)
    for x in range(19):
        box('Drain slit', (-1.08 + x * .12, .033, 0), (.05, .008, .27), 'black', .008)
    save(None, [2.4, .38])

if want('cushion'):
    start('cushion'); ell('Soft cushion', (0, .32, 0), (1.05, .32, .90), 'cloth', .02); save(.64, [2.1, 1.8])

if want('wheel_base'):
    start('wheel_base')
    box('Motor housing', (0, .65, 0), (1.5, 1.3, 1.2), 'teal', .15, True, chip=.01)
    for i in range(8):
        box('Vent', (-.49 + i * .14, .8, .611), (.06, .44, .017), 'black', .005)
    box('Foundation', (0, .12, 0), (2.0, .24, 1.75), 'cream', .06, True)
    save(1.3, [2, 1.75])

# ------------------------------------------------- V33 chase and dressing props
if want('cardboard_box'):
    start('cardboard_box')
    box('Box', (0, .6, 0), (1.6, 1.2, 1.3), 'cardboard', .03, True, chip=.015, lean=.02)
    box('Flap', (-.4, 1.25, 0), (.8, .04, 1.3), 'cardboard', .01, lean=.25)
    box('Tape', (0, 1.205, 0), (.25, .01, 1.32), 'paper', .002)
    save(1.2, [1.6, 1.3])

if want('box_stack'):
    start('box_stack')
    # A climbable 3-step stack (rises 0.95 / 1.9 / 2.85).
    for (x, z, n) in [(-1.0, .3, 1), (.6, .3, 2), (.6, -1.4, 3)]:
        for j in range(n):
            box('Carton', (x + rng.uniform(-.05, .05), .475 + j * .95, z), (1.55, .95, 1.6), 'cardboard', .03, True, lean=.01, chip=.012)
    save(2.85, [3.3, 3.3])

if want('sack_pile'):
    start('sack_pile')
    for (x, y, z) in [(-.7, .35, 0), (.7, .35, .1), (0, .95, 0), (0, .35, -1.0)]:
        o = ell('Sack', (x, y, z), (.85, .38, .55), 'sack', .03)
        o.rotation_euler.z = rng.uniform(-.3, .3)
    collision((0, .55, -.3), (2.6, 1.1, 1.8), 'fabric')
    save(1.33, [2.6, 2.0])

if want('gas_tank'):
    start('gas_tank')
    cyl('Cylinder', (0, 1.3, 0), .45, 2.3, 'blueplastic', True)
    ell('Shoulder', (0, 2.45, 0), (.45, .25, .45), 'blueplastic')
    cyl('Valve', (0, 2.75, 0), .08, .25, 'chrome')
    rod('Hose', (0, 2.8, 0), (.9, .3, .6), .03, 'black')
    ring('Foot ring', (0, .1, 0), .42, .05, 'rust')
    save(2.88, [1, 1])

if want('bucket'):
    start('bucket')
    cyl('Bucket', (0, .55, 0), .48, 1.1, 'blueplastic', True, r2=.58)
    rod('Handle', (-.56, 1.1, 0), (.56, 1.1, 0), .025, 'chrome')
    cyl('Water', (0, .95, 0), .53, .02, 'broth')
    save(1.1, [1.2, 1.2])

if want('plate_stack'):
    start('plate_stack')
    for i in range(9):
        plate((rng.uniform(-.02, .02), i * .055, rng.uniform(-.02, .02)), .48)
    for i in range(6):
        cyl('Bowl', (1.2, .15 + i * .1, 0), .3, .16, 'enamel', r2=.36)
    save(None, [2.0, 1.0])

if want('condiment_rack'):
    start('condiment_rack')
    box('Rack', (0, .05, 0), (1.5, .1, .6), 'steel', .02)
    for i, key in enumerate(['soy', 'chili', 'soy', 'bottle', 'chili']):
        x = -.6 + i * .3
        cyl('Bottle', (x, .45, 0), .11, .7, key)
        cyl('Cap', (x, .85, 0), .06, .1, 'plastic')
    save(None, [1.5, .6])

if want('ice_chest'):
    start('ice_chest')
    box('Cooler body', (0, .85, 0), (3.2, 1.7, 1.9), 'blueplastic', .14, True, chip=.01)
    box('Cooler lid', (0, 1.78, 0), (3.3, .2, 2.0), 'cream', .1, True)
    for x in [-1.7, 1.7]:
        box('Handle', (x, 1.35, 0), (.12, .3, .9), 'black', .04)
    save(1.88, [3.3, 2.0])

if want('stool_stack'):
    start('stool_stack')
    for j in range(5):
        y = .95 + j * .32
        box('Stacked seat', (rng.uniform(-.04, .04), y, rng.uniform(-.04, .04)), (1.65, .2, 1.5), 'plastic' if j % 2 else 'blueplastic', .12, lean=.02)
    legs(1.42, 1.26, .9, 'plastic', .15)
    collision((0, 1.32, 0), (1.65, 2.64, 1.5))
    save(2.36, [1.65, 1.5])

if want('tarp_screen'):
    start('tarp_screen')
    # Line-of-sight blocker that players can slip around but not see through.
    for x in [-2.6, 2.6]:
        box('Pole', (x, 3.4, 0), (.14, 6.8, .14), 'rust', .02, True)
        box('Foot', (x, .1, 0), (.8, .2, .8), 'iron', .03, True)
    for i in range(5):
        box('Tarp fold', (-2.1 + i * 1.05, 3.6 - (i % 2) * .05, (i % 2) * .08), (1.07, 5.4, .05), 'tarp', .01, lean=.01, chip=.02)
    rod('Rope', (-2.6, 6.5, 0), (2.6, 6.5, 0), .03, 'sack')
    collision((0, 3.6, 0), (5.2, 5.4, .2))
    save(None, [5.4, .8])

if want('hanging_lantern'):
    start('hanging_lantern')
    ell('Paper lantern', (0, 0, 0), (.7, .85, .7), 'lantern', .01, 16)
    for y in [-.5, 0, .5]:
        ring('Rib', (0, y, 0), .62 if y else .7, .02, 'black')
    cyl('Cap', (0, .9, 0), .25, .12, 'black')
    cyl('Tassel', (0, -1.1, 0), .05, .4, 'yellow')
    save(None, [1.4, 1.4])

if want('jar_shelf'):
    start('jar_shelf')
    for x in [-2.2, 2.2]:
        box('Side', (x, 3.5, 0), (.14, 7.0, 1.6), 'wood', solid=True, chip=.01)
    for y in [.15, 2.2, 4.25, 6.3]:
        box('Shelf', (0, y, 0), (4.5, .14, 1.6), 'oak', solid=True, chip=.008)
        if y < 6:
            for k in range(6):
                cyl('Jar', (-1.8 + k * .7, y + .5, rng.uniform(-.3, .3)), .26, .8, 'glass' if k % 2 else 'bottle')
    save(6.37, [4.6, 1.6])

if want('paper_pile'):
    start('paper_pile')
    for i in range(8):
        box('Paper', (rng.uniform(-.6, .6), .02 + i * .025, rng.uniform(-.4, .4)), (1.0, .02, .75), 'paper', .004, rot=rng.uniform(-40, 40))
    save(None, [1.8, 1.4])

if want('toy_pile'):
    start('toy_pile')
    box('Toy box', (0, .7, 0), (2.4, 1.4, 1.6), 'yellow', .1, True, chip=.015)
    ell('Ball', (1.6, .45, .3), (.45, .45, .45), 'lantern')
    box('Block', (-1.6, .3, .5), (.6, .6, .6), 'teal', .06, rot=20)
    box('Block', (-1.5, .9, .5), (.5, .5, .5), 'plastic', .06, rot=-12)
    ell('Plush head', (0, 1.6, 0), (.55, .5, .5), 'cream', .02)
    save(1.4, [3.6, 1.8])

if want('laundry_basket'):
    start('laundry_basket')
    cyl('Basket', (0, .75, 0), .9, 1.5, 'blueplastic', True, r2=1.0, verts=16)
    for i in range(4):
        ell('Towel', (rng.uniform(-.4, .4), 1.55 + i * .08, rng.uniform(-.4, .4)), (.7, .2, .5), 'cream', .03)
    save(1.5, [2, 2])

if want('mop_bucket'):
    start('mop_bucket')
    box('Wringer bucket', (0, .7, 0), (1.6, 1.3, 1.1), 'yellow', .12, True)
    box('Wringer', (.4, 1.45, 0), (.6, .3, .9), 'black', .05)
    rod('Mop handle', (-.3, .9, 0), (-.6, 6.0, -.3), .045, 'oak')
    save(1.35, [1.6, 1.1])

if want('cable_spool'):
    start('cable_spool')
    for z in [-.75, .75]:
        o = cyl('Spool flange', (0, 1.4, z), 1.4, .14, 'oak', verts=24); o.rotation_euler.x = math.pi / 2
    o = cyl('Drum', (0, 1.4, 0), .8, 1.4, 'black', verts=24); o.rotation_euler.x = math.pi / 2
    collision((0, 1.4, 0), (2.8, 2.8, 1.6))
    save(2.8, [2.8, 1.6])

# ------------------------------------------------- V35 modules for the replanned maps
if want('kitchen_counter'):
    start('kitchen_counter')
    # 87 cm counter: closed cabinet body (solid), sink, two-ring stove, tiled backsplash.
    box('Cabinet body', (0, 1.68, 0), (5.6, 3.36, 2.4), 'cream', .05, True, chip=.008)
    box('Worktop', (0, 3.43, 0), (5.7, .14, 2.5), 'steel', .03, True)
    box('Kick plate', (0, .2, 1.13), (5.5, .4, .06), 'black', .01)
    for x in [-1.9, -.65, .65, 1.9]:
        box('Door', (x, 1.85, 1.22), (1.18, 2.7, .05), 'cream', .02, lean=.004)
        rod('Handle', (x + .4, 2.9, 1.28), (x + .4, 2.4, 1.28), .03, 'chrome')
    box('Sink basin', (-1.5, 3.42, .1), (1.6, .2, 1.3), 'chrome', .04)
    rod('Tap', (-1.5, 3.5, -.9), (-1.5, 4.3, -.9), .05, 'chrome'); rod('Spout', (-1.5, 4.3, -.9), (-1.5, 4.2, -.4), .04, 'chrome')
    for x in [1.0, 2.0]:
        ring('Burner', (x, 3.52, .1), .3, .04, 'iron')
    box('Backsplash', (0, 4.2, -1.18), (5.7, 1.4, .06), 'tile', .01)
    cyl('Kettle', (2.0, 3.85, -.4), .32, .6, 'enamel')
    save(3.5, [5.7, 2.5])

if want('armchair'):
    start('armchair')
    box('Base', (0, .9, 0), (3.6, 1.8, 3.2), 'cloth', .2, True, chip=.02)
    box('Seat cushion', (0, 1.95, .2), (2.5, .4, 2.6), 'cloth', .2, True, chip=.02)
    box('Back', (0, 3.2, -1.3), (3.6, 2.6, .7), 'cloth', .25, True, chip=.02)
    for x in [-1.55, 1.55]:
        box('Arm', (x, 2.4, 0), (.6, 1.4, 3.2), 'cloth', .2, True)
    box('Throw', (0, 2.2, .7), (2.2, .08, 1.4), 'tarp', .03, lean=.05)
    save(2.15, [3.6, 3.2])

if want('floor_lamp'):
    start('floor_lamp')
    cyl('Base', (0, .1, 0), .7, .2, 'iron', True)
    cyl('Pole', (0, 3.8, 0), .07, 7.4, 'chrome', True)
    cyl('Shade', (0, 7.6, 0), .9, 1.2, 'cream', r2=.55)
    ell('Bulb', (0, 7.2, 0), (.22, .22, .22), 'lantern')
    save(None, [1.8, 1.8])

if want('vending_machine'):
    start('vending_machine')
    box('Cabinet', (0, 3.6, 0), (3.6, 7.2, 2.8), 'plastic', .1, True, chip=.01)
    box('ScreenGlass', (-.35, 4.3, 1.42), (2.4, 4.6, .04), 'screen', .02)
    for row in range(5):
        for k in range(4):
            cyl('Can', (-1.25 + k * .6, 2.6 + row * .9, 1.0), .14, .45, ['lantern', 'teal', 'yellow', 'bottle'][(row + k) % 4])
    box('Coin panel', (1.35, 4.2, 1.43), (.6, 2.2, .06), 'black', .02)
    box('Delivery flap', (-.35, 1.2, 1.43), (2.0, .6, .06), 'black', .02)
    save(7.2, [3.6, 2.8])

if want('hedge'):
    start('hedge')
    box('Planter box', (0, .5, 0), (6.0, 1.0, 1.7), 'wood', .04, True, chip=.01)
    pf('clipped-boundary-hedge-run-c9027b', (0, .98, 0), (1.48, 1.45, 1.8), center=True)
    collision((0, 2.0, 0), (6.0, 2.4, 1.5), 'fabric')
    save(None, [6.0, 1.7])

if want('fence'):
    start('fence')
    for x in [-2.9, 2.9]:
        box('Post', (x, 1.3, 0), (.2, 2.6, .2), 'wood', .03, True)
    for y in [.7, 1.9]:
        box('Rail', (0, y, 0), (6.0, .16, .1), 'wood', .02, True)
    for i in range(12):
        box('Picket', (-2.6 + i * .47, 1.2, .08), (.26, 2.3, .06), 'cream', .02, lean=.01, chip=.006)
    save(None, [6.0, .3])

if want('popcorn_cart'):
    start('popcorn_cart')
    box('Cart body', (0, 1.6, 0), (3.2, 1.6, 2.0), 'lantern', .08, True, chip=.01)
    box('Glass case', (0, 3.2, 0), (2.8, 1.6, 1.8), 'glass', .04, True)
    for i in range(30):
        ell('Popcorn', (rng.uniform(-1.2, 1.2), 2.55 + rng.uniform(0, .25), rng.uniform(-.7, .7)), (.08, .07, .08), 'egg', seg=6)
    box('Roof', (0, 4.15, 0), (3.6, .2, 2.4), 'cream', .06, True)
    for x in [-1.3, 1.3]:
        o = cyl('Wheel', (x, .55, 1.05), .55, .16, 'black'); o.rotation_euler.x = math.pi / 2
    save(4.25, [3.6, 2.4])

if want('wash_basin'):
    start('wash_basin')
    box('Vanity', (0, 1.7, 0), (5.0, 3.4, 2.0), 'tile', .04, True)
    for x in [-1.3, 1.3]:
        cyl('Basin', (x, 3.42, .1), .65, .3, 'ceramic', r2=.5)
        rod('Tap', (x, 3.5, -.7), (x, 4.1, -.7), .04, 'chrome')
    box('Mirror', (0, 5.6, -.95), (4.6, 2.6, .06), 'glass', .02)
    box('Mirror frame', (0, 5.6, -.99), (4.8, 2.8, .04), 'steel', .02)
    cyl('Soap bottle', (.0, 3.75, -.5), .12, .5, 'teal')
    save(3.4, [5.0, 2.0])

for key, mat_key, extra in [('grate_deck', 'iron', 'grate'), ('plank_deck', 'oak', 'plank')]:
    if want(key):
        start(key)
        if extra == 'grate':
            box('Frame', (0, -.12, 0), (2.08, .24, 2.08), 'rust', .03, True)
            for i in range(9):
                box('Grate bar', (-.9 + i * .225, .005, 0), (.06, .02, 1.9), 'iron', .005)
        else:
            for i in range(4):
                box('Plank', (-.78 + i * .52, -.1 + rng.uniform(-.01, .01), 0), (.48, .2, 2.08), 'oak', .03, chip=.006, lean=.004)
            collision((0, -.1, 0), (2.08, .2, 2.08), 'wood')
        save(0, [2.08, 2.08])

if want('beam'):
    start('beam')
    # Narrow 28 cm balance beam, 55 cm long, padded ends.
    box('Beam', (0, -.12, 0), (1.12, .24, 2.2), 'oak', .04, True, chip=.006)
    for z in [-1.0, 1.0]:
        box('Pad', (0, -.1, z), (1.16, .26, .2), 'foam', .04)
    save(0, [1.12, 2.2])

# ===================================================================== V36 home set
# Models used only in 小白客厅. Front of every piece faces local +z.
def vring(name, p, r, thick, key):
    """Vertical ring facing +z (a moon-gate frame)."""
    o = ring(name, p, r, thick, key)
    o.rotation_euler.x = math.pi / 2
    return o


def drum(name, p, ro, ri, depth, key, seg=56):
    """Moon-gate frame: a flat annulus with depth (facing +z), centred at p."""
    me = bpy.data.meshes.new(name)
    verts, faces = [], []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        for r in (ro, ri):
            for zz in (-depth / 2, depth / 2):
                verts.append(point((p[0] + r * math.cos(t), p[1] + r * math.sin(t), p[2] + zz)))
    for i in range(seg):
        a, b = 4 * i, 4 * ((i + 1) % seg)
        faces += [(a, b, b + 1, a + 1), (a + 2, a + 3, b + 3, b + 2), (a + 1, b + 1, b + 3, a + 3), (a, a + 2, b + 2, b)]
    me.from_pydata(verts, [], faces)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    _bevel(o, .05)
    return finish(o, name, key)


if want('moon_shelf'):
    start('moon_shelf')
    # 博古架 (after the concept): a deep moon-gate frame standing on a drawer cabinet, staggered
    # cubbies filling the circle, and low stepped side cabinets. It is double-sided (a room
    # divider). The 手纸 parkour cubbies spiral front-left -> front-right -> back-right ->
    # back-left, so a spot repeats only every 6.0 units and the 66 cm cat can jump from each.
    box('Base cabinet', (0, 1.1, 0), (13.6, 2.2, 5.2), 'rosewood', .05, True, chip=.006)
    for zf in (2.61, -2.61):
        for x in [-5.1, -1.7, 1.7, 5.1]:
            box('Drawer', (x, 1.35, zf), (3.0, 1.1, .06), 'rosewood', .03)
            cyl('Drawer pull', (x, 1.35, zf + (.07 if zf > 0 else -.07)), .09, .08, 'chrome').rotation_euler.x = math.pi / 2
        box('Carved apron', (0, .25, zf + (.02 if zf > 0 else -.02)), (13.2, .3, .05), 'rosewood', .02)
    for x in [-6.6, 6.6]:
        box('Foot', (x, .15, 0), (.4, .3, 5.2), 'rosewood', .04)
    drum('Moon gate', (0, 8.6, 0), 6.8, 6.3, 5.2, 'rosewood')
    # Stepped side cabinets outside the circle (the concept's lower tiers).
    for s in (-1, 1):
        box('Side tier', (s * 7.4, 1.5, 0), (1.2, 3.0, 5.2), 'rosewood', .04, True, chip=.005)
        box('Side tier cap', (s * 7.4, 3.06, 0), (1.32, .12, 5.32), 'rosewood', .02)
        for zf in (1.6, -1.6):
            box('Tier niche', (s * 7.4, 2.0, zf + (.95 if zf > 0 else -.95)), (.9, .9, .05), 'rosewood', .01)
        cyl('Tier vase', (s * 7.4, 3.62, 1.2), .3, 1.0, 'ceramic', r2=.16)
        cyl('Tier jar', (s * 7.4, 3.42, -1.4), .36, .6, 'enamel', r2=.3)
    spots = {'FL': (-2.2, 1.3), 'FR': (2.2, 1.3), 'BR': (2.2, -1.3), 'BL': (-2.2, -1.3)}
    order = [('FL', 3.7), ('FR', 5.2), ('BR', 6.7), ('BL', 8.2), ('FL', 9.7), ('FR', 11.2)]
    prev = {}
    for key, y in order:
        x, z = spots[key]
        box('Compartment shelf', (x, y - .09, z), (2.9, .18, 2.45), 'rosewood', .04, True, chip=.005)
        lo = prev.get(key, 2.2)
        sx = x + (1.45 if x > 0 else -1.45)
        box('Compartment side', (sx, (lo + y) / 2, z), (.14, y - lo, 2.45), 'rosewood', .02, True)
        box('Fret', (x + (.7 if x > 0 else -.7), y - .45, z + (1.18 if z > 0 else -1.18)), (1.3, .5, .05), 'rosewood', .01)
        prev[key] = y
    # Outer crescents of the circle: staggered decorative cubbies (solid, so they are climbable).
    inner = lambda y: math.sqrt(max(0.0, 6.3 ** 2 - (y - 8.6) ** 2))
    deco = ['ceramic', 'enamel', 'bottle', 'brass']
    for s, levels in ((-1, [4.6, 7.0, 9.4, 11.8, 13.6]), (1, [3.9, 6.2, 8.4, 10.6, 12.8])):
        prev_y = 2.2
        for n, y in enumerate(levels):
            w = min(inner(y), inner(prev_y)) - 3.72
            if w > .3:
                cx = s * (3.72 + w / 2)
                box('Crescent panel', (cx, (prev_y + y) / 2, 0), (w, y - prev_y, .1), 'rosewood', .01)
            wy = inner(y) - 3.72
            if wy > .5:
                box('Crescent shelf', (s * (3.72 + wy / 2), y - .08, 0), (wy, .16, 5.0), 'rosewood', .03, True)
                if wy > 1.9:
                    box('Crescent divider', (s * (3.72 + wy * .55), y + 1.0, 1.25 * (1 if n % 2 else -1)), (.12, 2.0, 2.5), 'rosewood', .01)
                for zf in (1.5, -1.5):
                    k = deco[(n + (zf > 0)) % 4]
                    if k == 'brass':
                        ell('Lucky cat', (s * (3.72 + wy * .3), y + .4, zf), (.3, .4, .26), 'enamel'); ell('Lucky cat head', (s * (3.72 + wy * .3), y + .9, zf), (.26, .24, .22), 'enamel')
                    else:
                        cyl('Vase', (s * (3.72 + wy * .3), y + .4, zf), .22, .8, k, r2=.13)
            prev_y = y
    box('Spine', (0, 2.6, 0), (12.0, .8, .12), 'rosewood', .02)
    for x, y, z, key in [(-3.15, 3.7, 1.8, 'enamel'), (3.15, 5.2, 1.8, 'bottle'), (3.15, 6.7, -1.8, 'ceramic'), (-3.15, 8.2, -1.8, 'enamel'), (-3.15, 9.7, 1.8, 'bottle')]:
        cyl('Vase', (x, y + .45, z), .22, .9, key, r2=.14)
    cyl('Teapot', (-4.5, 2.55, 1.5), .4, .6, 'rosewood'); ell('Lid knob', (-4.5, 2.9, 1.5), (.08, .06, .08), 'rosewood')
    for x in [-3.6, -3.2]:
        cyl('Tea cup', (x, 2.32, 1.8), .14, .24, 'enamel')
    save(11.2, [16.0, 5.2])
if want('cat_tree'):
    start('cat_tree')
    # 猫爬架: three sisal posts, platforms stepping up 1.6 at a time, a cat house
    # at the base that a crouching player can hide in, a dangling toy.
    box('Base board', (0, .12, 0), (7.6, .24, 2.6), 'velvet', .06, True)
    for x, y in [(-2.4, 1.6), (0, 3.2), (2.4, 4.8)]:
        box('Platform', (x, y - .1, 0), (2.3, .2, 2.3), 'velvet', .08, True)
        box('Platform rim', (x, y - .2, 0), (2.36, .1, 2.36), 'oak', .03)
        cyl('Sisal post', (x, (y - .2) / 2 + .12, -.75), .26, y - .44, 'sisal', True)
    # House under the middle platform: open front, roof at 2.4, interior 2.0 wide.
    box('House back', (0, 1.32, -1.05), (2.3, 2.4, .2), 'velvet', .04, True)
    for x in [-1.08, 1.08]:
        box('House side', (x, 1.32, 0), (.16, 2.4, 2.3), 'velvet', .04, True)
    box('House roof', (0, 2.45, 0), (2.3, .16, 2.3), 'velvet', .04, True)
    ell('Doorway shadow', (0, 1.2, 1.08), (.8, .9, .05), 'black')
    rod('Toy string', (2.4, 4.6, .9), (2.4, 3.4, .9), .015, 'cream', 6); ell('Toy ball', (2.4, 3.3, .9), (.18, .18, .18), 'mustard', seg=10)
    ell('Top bed', (2.4, 5.0, 0), (.9, .22, .9), 'linen', .02)
    save(4.8, [7.6, 2.6])

if want('home_sofa'):
    start('home_sofa')
    # L-shaped fabric sofa: 3-seat run plus a chaise on the right; seat 45 cm (1.8).
    box('Seat base', (0, .95, 0), (9.0, 1.3, 3.6), 'velvet', .2, True, chip=.015)
    box('Chaise base', (3.65, .95, 3.4), (1.7, 1.3, 3.2), 'velvet', .2, True, chip=.015)
    for x in [-2.9, 0, 2.9]:
        box('Seat cushion', (x, 1.72, .25), (2.85, .32, 3.0), 'velvet', .22, True, lean=.01, chip=.02)
    box('Chaise cushion', (3.65, 1.72, 3.4), (1.6, .32, 3.0), 'velvet', .22, True, chip=.02)
    box('Back', (0, 2.6, -1.5), (9.0, 2.0, .7), 'velvet', .25, True, chip=.02)
    box('Arm', (-4.35, 2.15, 0), (.6, 1.1, 3.6), 'velvet', .22, True)
    for x, z in [(-4.2, -1.6), (4.2, -1.6), (-4.2, 1.6), (4.3, 4.8)]:
        cyl('Leg', (x, .15, z), .14, .3, 'oak')
    for x, key in [(-3.4, 'linen'), (-2.3, 'mustard'), (2.2, 'linen')]:
        box('Throw pillow', (x, 2.45, -.95), (1.1, 1.0, .35), key, .2, lean=.15)
    box('Knit blanket', (3.65, 1.92, 3.9), (1.5, .08, 1.6), 'linen', .04, lean=.03, chip=.02)
    save(1.88, [9.0, 6.6])

if want('home_coffee_table'):
    start('home_coffee_table')
    plank_top(5.6, 3.0, 1.6, .16, 'oak', 4)
    box('Lower shelf', (0, .5, 0), (5.2, .1, 2.6), 'oak', .02, True)
    legs(5.4, 2.8, 1.52, 'oak', .18)
    for i in range(3):
        box('Magazine', (-1.8 + i * .25, .6 + i * .03, .2), (1.0, .03, 1.3), ['mustard', 'teal', 'cream'][i], .01, rot=i * 9)
    for x in [-1.0, -.5]:
        cyl('Tea cup', (x, 1.81, -.4), .16, .26, 'enamel')
    cyl('Fruit plate', (1.3, 1.71, .2), .55, .08, 'ceramic')
    for i in range(4):
        ell('Orange', (1.1 + (i % 2) * .35, 1.86, .05 + (i // 2) * .3), (.16, .15, .16), 'orange', seg=10)
    box('Remote', (.2, 1.72, .7), (.8, .06, .25), 'black', .03, rot=15)
    cyl('Remote power button', (.45, 1.76, .63), .06, .03, 'paint_red')
    save(1.68, [5.6, 3.0])

if want('home_armchair'):
    start('home_armchair')
    box('Seat base', (0, .95, 0), (3.2, 1.3, 3.0), 'leather', .18, True)
    box('Seat cushion', (0, 1.7, .2), (2.3, .3, 2.5), 'leather', .2, True)
    box('Wing back', (0, 3.2, -1.25), (3.2, 3.0, .6), 'leather', .25, True, chip=.01)
    for x in [-1.45, 1.45]:
        box('Arm', (x, 2.2, .1), (.5, 1.2, 2.8), 'leather', .2, True)
        box('Wing', (x, 3.6, -.85), (.4, 1.6, .9), 'leather', .2)
    for x, z in [(-1.3, -1.2), (1.3, -1.2), (-1.3, 1.2), (1.3, 1.2)]:
        cyl('Leg', (x, .15, z), .12, .3, 'rosewood')
    save(1.85, [3.2, 3.0])

for key, r, h, mat_key in [('home_pouf', .95, 1.3, 'linen'), ('tea_stool', .75, 1.2, 'rosewood')]:
    if want(key):
        start(key)
        if key == 'home_pouf':
            cyl('Knitted pouf', (0, h / 2, 0), r, h, mat_key, True, verts=24)
            for i in range(8):
                a = i * math.tau / 8
                rod('Knit cable', (math.cos(a) * r * .99, .1, math.sin(a) * r * .99), (math.cos(a) * r * .99, h - .1, math.sin(a) * r * .99), .06, 'cream', 6)
        else:
            cyl('Stool top', (0, h - .08, 0), r, .16, mat_key, True)
            for i in range(4):
                a = i * math.tau / 4 + .78
                rod('Stool leg', (math.cos(a) * .5, 0, math.sin(a) * .5), (math.cos(a) * .45, h - .16, math.sin(a) * .45), .07, mat_key, 8)
            collision((0, h / 2, 0), (1.0, h, 1.0), 'wood')
        save(h, [2 * r, 2 * r])

if want('home_side_table'):
    start('home_side_table')
    cyl('Table top', (0, 2.3, 0), .9, .1, 'oak', True); cyl('Stem', (0, 1.15, 0), .1, 2.2, 'rosewood', True); cyl('Foot', (0, .06, 0), .6, .12, 'rosewood')
    cyl('Lamp base', (0, 2.6, 0), .25, .5, 'ceramic'); cyl('Lamp shade', (0, 3.25, 0), .55, .7, 'linen', r2=.35)
    save(2.35, [1.8, 1.8])

if want('home_dining_table'):
    start('home_dining_table')
    plank_top(4.8, 4.8, 2.9, .2, 'oak', 5)
    for x, z in [(0, 2.15), (0, -2.15), (2.15, 0), (-2.15, 0)]:
        sz = (4.3, .26, .08) if x == 0 else (.08, .26, 4.3)
        box('Apron', (x, 2.68, z), sz, 'oak', .02, True)
    legs(4.5, 4.5, 2.8, 'oak', .2)
    save(3.0, [4.8, 4.8])

if want('home_dining_chair'):
    start('home_dining_chair')
    plank_top(1.8, 1.8, 1.7, .16, 'oak', 3)
    box('Seat pad', (0, 1.83, .05), (1.6, .1, 1.6), 'linen', .04)
    legs(1.7, 1.7, 1.62, 'oak', .14)
    for x in [-.75, .75]:
        box('Back post', (x, 2.8, -.78), (.13, 2.2, .14), 'oak', .03, True)
    for y in [2.7, 3.5]:
        box('Back rail', (0, y, -.8), (1.6, .3, .1), 'oak', .03, True)
    save(1.88, [1.8, 1.8])

if want('home_tableware'):
    start('home_tableware')
    for x, z in [(-1.3, -1.3), (1.3, 1.3), (-1.3, 1.3), (1.3, -1.3)]:
        cyl('Rice bowl', (x, .16, z), .26, .32, 'ceramic', r2=.34)
        ell('Rice', (x, .3, z), (.22, .07, .22), 'egg', seg=10)
        rod('Chopstick', (x + .45, .05, z - .3), (x + .45, .05, z + .45), .012, 'rosewood', 6)
    cyl('Dish', (0, .05, 0), .7, .1, 'ceramic')
    for i in range(7):
        ell('Greens', (rng.uniform(-.4, .4), .15, rng.uniform(-.4, .4)), (.16, .05, .1), 'leaf', seg=8)
    cyl('Soup bowl', (.0, .22, -1.4), .45, .44, 'enamel', r2=.5); cyl('Soup', (0, .4, -1.4), .42, .02, 'broth')
    o = cyl('Teapot', (1.6, .3, 0), .32, .5, 'ceramic'); rod('Spout', (1.85, .35, 0), (2.15, .55, 0), .05, 'ceramic', 8)
    save(None, [4.0, 3.6])

if want('sideboard'):
    start('sideboard')
    # 餐边柜 90 cm: doors below, a hutch shelf on the back half of the top.
    box('Cabinet', (0, 1.75, 0), (7.0, 3.5, 2.2), 'oak', .05, True, chip=.006)
    for x in [-2.6, -.9, .9, 2.6]:
        box('Door', (x, 1.8, 1.11), (1.6, 3.0, .05), 'oak', .02, lean=.003)
        rod('Knob', (x + .6, 2.0, 1.15), (x + .6, 2.0, 1.25), .06, 'chrome', 8)
    box('Worktop', (0, 3.56, 0), (7.1, .12, 2.3), 'rosewood', .03, True)
    cyl('Thermos', (-2.8, 4.2, -.5), .28, 1.2, 'mustard'); cyl('Kettle', (-1.8, 3.95, -.4), .35, .7, 'enamel')
    box('Photo frame', (2.4, 4.2, -.7), (1.0, 1.2, .08), 'rosewood', .02, lean=.08)
    cyl('Pot plant', (1.0, 3.95, -.5), .3, .6, 'ceramic'); ell('Succulent', (1.0, 4.35, -.5), (.4, .3, .4), 'leaf', .03, 10)
    save(3.62, [7.1, 2.3])

if want('shoe_cabinet'):
    start('shoe_cabinet')
    box('Cabinet', (0, 2.0, 0), (6.0, 4.0, 1.6), 'cream', .05, True)
    for x in [-2.0, 0, 2.0]:
        box('Flip door', (x, 2.0, .81), (1.9, 3.7, .05), 'cream', .02)
        box('Handle', (x, 3.6, .87), (.8, .06, .06), 'chrome', .01)
    box('Top', (0, 4.05, 0), (6.1, .1, 1.7), 'oak', .02, True)
    cyl('Key bowl', (1.8, 4.18, 0), .35, .16, 'ceramic', r2=.25)
    for i, x in enumerate([-2.2, -1.4, .6, 1.6]):
        for s in (-.18, .18):
            box('Shoe', (x + s, .14, 1.35 + (i % 2) * .2), (.3, .28, .9), ['black', 'cream', 'mustard', 'blueplastic'][i], .1, rot=rng.uniform(-10, 10))
    save(4.1, [6.1, 1.7])

if want('coat_rack'):
    start('coat_rack')
    cyl('Base', (0, .1, 0), .8, .2, 'rosewood', True); cyl('Pole', (0, 3.8, 0), .1, 7.4, 'rosewood', True)
    for i, key in enumerate(['velvet', 'cream', 'leather', 'teal']):
        a = i * math.tau / 4
        rod('Hook', (0, 7.2, 0), (math.cos(a) * .5, 7.4, math.sin(a) * .5), .04, 'rosewood', 6)
        ell('Hanging coat', (math.cos(a) * .55, 5.6, math.sin(a) * .55), (.55, 1.6, .35), key, .03, 12)
    save(None, [1.6, 1.6])

if want('clothes_rack'):
    start('clothes_rack')
    # Standing drying rack hung with shirts and towels: walk-around cover.
    for x in [-2.4, 2.4]:
        box('Upright', (x, 3.4, 0), (.12, 6.8, .12), 'chrome', .02, True)
        box('Foot', (x, .08, 0), (.16, .16, 1.6), 'chrome', .02, True)
    rod('Top bar', (-2.4, 6.6, 0), (2.4, 6.6, 0), .05, 'chrome', 10)
    for i in range(7):
        x = -2.0 + i * .66
        key = ['cream', 'teal', 'linen', 'mustard', 'cream', 'velvet', 'linen'][i]
        box('Hanging laundry', (x, 5.1, rng.uniform(-.06, .06)), (.6, 2.8 + rng.uniform(-.4, .4), .06), key, .02, lean=.03, chip=.01)
    collision((0, 4.6, 0), (4.8, 3.8, .3), 'fabric')
    save(None, [5.0, 1.6])

if want('curtain'):
    start('curtain')
    # Floor-length pleated curtain, hung clear of the wall so players can hide behind it.
    for i in range(9):
        cyl('Pleat', (-1.5 + i * .375, 6.2, (i % 2) * .12), .22, 12.4, 'linen', verts=10)
    rod('Curtain rod', (-2.0, 12.5, .05), (2.0, 12.5, .05), .07, 'chrome', 10)
    collision((0, 6.2, .05), (3.4, 12.4, .3), 'fabric')
    save(None, [3.4, .5])

if want('home_plant'):
    start('home_plant')
    pf('floor-houseplant-8fad17', (0, 0, 0), 4.2, center=True)
    collision((0, .9, 0), (1.9, 1.8, 1.9))
    collision((0, 3.6, 0), (2.4, 3.6, 2.4), 'fabric')
    save(None, [2.6, 2.6])

if want('divider_shelf'):
    start('divider_shelf')
    # Open divider shelf between dining and living rooms: books and vases on four shelves.
    for x in [-3.0, 3.0]:
        box('Side', (x, 4.0, 0), (.16, 8.0, 1.6), 'oak', .03, True)
    for y in [.1, 2.1, 4.1, 6.1, 7.95]:
        box('Shelf', (0, y, 0), (6.1, .16, 1.6), 'oak', .03, True)
    for y in [2.2, 4.2, 6.2]:
        for b in range(9):
            box('Book', (-2.6 + b * .3, y + .55, rng.uniform(-.2, .1)), (.24, 1.1 + rng.uniform(-.2, .15), 1.0), ['teal', 'cream', 'mustard', 'velvet', 'leather'][b % 5], .02, lean=.04)
        cyl('Vase', (2.3, y + .6, 0), .3, 1.1, 'ceramic', r2=.18)
    box('Back lattice', (0, 4.0, -.05), (5.9, 7.8, .04), 'oak', .01, True)
    save(8.03, [6.2, 1.6])

if want('cat_corner'):
    start('cat_corner')
    # Covered litter box, food and water bowls, a bag of litter.
    box('Litter tray', (0, .3, 0), (2.4, .6, 1.7), 'blueplastic', .1, True)
    box('Hood', (0, 1.05, -.1), (2.4, .9, 1.5), 'cream', .3, True)
    ell('Hood door', (0, .95, .66), (.55, .5, .05), 'black')
    cyl('Food bowl', (2.0, .12, .5), .32, .24, 'enamel', r2=.38); ell('Kibble', (2.0, .22, .5), (.26, .05, .26), 'leather', seg=10)
    cyl('Water bowl', (2.0, .12, -.4), .32, .24, 'teal', r2=.38)
    box('Litter bag', (-2.0, .7, -.3), (1.0, 1.4, .7), 'sisal', .2, True, lean=.08)
    save(1.5, [5.0, 1.8])

if want('cat_bed'):
    start('cat_bed')
    ring('Bolster', (0, .35, 0), 1.0, .32, 'velvet'); cyl('Cushion', (0, .15, 0), 1.0, .3, 'linen')
    collision((0, .3, 0), (2.4, .6, 2.4), 'fabric')
    save(.6, [2.6, 2.6])

if want('home_parcel'):
    start('home_parcel')
    # Delivered parcels: two-high stack plus one on the floor; taped, labelled.
    for (x, y, z, w, h, d) in [(0, .55, 0, 1.9, 1.1, 1.6), (.1, 1.55, -.05, 1.6, .9, 1.4), (1.9, .45, .2, 1.4, .9, 1.2)]:
        box('Parcel', (x, y, z), (w, h, d), 'cardboard', .03, True, lean=.01, chip=.01)
        box('Tape', (x, y + h / 2 + .005, z), (.28, .01, d + .02), 'paper', .002)
        box('Label', (x - w / 4, y, z + d / 2 + .01), (.6, .4, .01), 'paper', .002)
    save(2.0, [3.4, 1.7])

if want('wall_art'):
    start('wall_art')
    for x, y, w, h, key in [(-1.6, 1.0, 2.0, 2.6, 'teal'), (.9, 1.6, 1.6, 1.3, 'mustard'), (.9, .1, 1.6, 1.2, 'leaf')]:
        box('Frame', (x, y, 0), (w + .16, h + .16, .08), 'rosewood', .02)
        box('Print', (x, y, .05), (w, h, .02), key, .005)
    save(None, [3.6, .2])

if want('home_window'):
    start('home_window')
    box('Frame', (0, 0, 0), (7.0, 5.6, .2), 'cream', .04)
    box('Glass', (0, 0, -.05), (6.6, 5.2, .04), 'glass', .01)
    for x in [-1.1, 1.1]:
        box('Mullion', (x, 0, .06), (.12, 5.4, .1), 'cream', .02)
    box('Sill', (0, -2.9, .35), (7.4, .16, .7), 'oak', .02)
    save(None, [7.4, .8])

if want('home_door'):
    start('home_door')
    box('Door leaf', (0, 4.4, 0), (4.0, 8.8, .25), 'leather', .04)
    box('Frame', (0, 4.5, .02), (4.6, 9.0, .18), 'oak', .03)
    for y in [2.4, 6.4]:
        box('Panel', (0, y, .14), (3.0, 3.0, .04), 'leather', .02)
    cyl('Handle', (1.5, 4.2, .25), .08, .5, 'chrome').rotation_euler.z = math.pi / 2
    box('Door mat', (0, .02, 1.4), (4.0, .04, 2.0), 'sisal', .01)
    save(None, [4.6, 2.4])

if want('ceiling_lamp'):
    start('ceiling_lamp')
    rod('Cord', (0, 0, 0), (0, -2.2, 0), .03, 'black', 6)
    cyl('Shade', (0, -2.6, 0), 1.0, .8, 'linen', r2=.4); ell('Bulb', (0, -2.9, 0), (.25, .25, .25), 'lantern')
    save(None, [2, 2])

# V82: the kits run in this namespace and some use R as a local name (stair rise); keep the tools folder apart.
KIT_TOOLS = Path(__file__).resolve().parent
for extra in ('mapkit_park_v37.py', 'mapkit_bath_v37.py', 'mapkit_netcafe_v38.py', 'mapkit_arcade_v38.py', 'mapkit_island_v39.py', 'mapkit_peak_v40.py', 'mapkit_store_v55.py', 'mapkit_winter_v55.py', 'mapkit_depot_v57.py', 'mapkit_yomi_v58.py', 'mapkit_spa_v60.py', 'mapkit_park_v61.py', 'mapkit_mart_v62.py', 'mapkit_home_v63.py', 'mapkit_arcade_v65.py', 'mapkit_bbq_v66.py', 'mapkit_cafe_v67.py'):
    if (KIT_TOOLS / extra).exists():
        exec((KIT_TOOLS / extra).read_text(encoding='utf-8'))
CAT_PATH.write_text(json.dumps(catalog, indent=2), encoding='utf-8')
print('MAPKIT_V33_COMPLETE', len(catalog))
