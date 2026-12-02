# V124 candidate: the Meshy "humanoid" 奶蛙 (mixamo skeleton, T-pose bind) made ready for the game.
#   blender -b --factory-startup -P tools/frog_human_v124.py -- <src.glb> <out_dir> [check_dir]
# Starts from the bind pose: Meshy's own clips are dropped. What it changes and why:
#   * weights: the auto-rig bound the belly to the thigh bones (35-68 %) and the flanks to the upper arms, so any leg or
#     arm motion pulled the belly in "like a flat balloon". Skin that is not leg / arm gives that weight back to the
#     hips / chest. The mesh itself (shape, texture) is untouched.
#   * bones renamed to the names the game's pose code drives (game side "R" = +X = the frog's own left, as on the V30
#     rig), hand bones re-aimed so y = wrist -> knuckles, z = thumb side (right hand) and x = back of the hand.
#   * scaled to the V30 frog's model-space height with the feet on the floor.
# Writes naifrog.glb (body) and naifrog_viewarm.glb (the frog's own right arm, turned to reach along -z for the
# first-person rig, bones named ...R).
import bpy, sys, math, bmesh
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index('--') + 1:]
src, out_dir = args[0], args[1]
check_dir = args[2] if len(args) > 2 else ''
HEIGHT = 3.04 / 1.370

SIDES = {'Left': 'R', 'Right': 'L'}
NAMES = {'Hips': 'Hips', 'Spine': 'Spine', 'Spine1': 'Spine1', 'Spine2': 'Spine2', 'Neck': 'Neck', 'Head': 'Head'}
LIMB = {'Shoulder': 'Clav', 'Arm': 'Upper', 'ForeArm': 'Fore', 'Hand': 'Hand', 'UpLeg': 'Leg', 'Leg': 'Shin', 'Foot': 'Foot', 'ToeBase': 'Toe'}
FINGERS = ['Thumb', 'Index', 'Middle', 'Ring', 'Pinky']


def game_name(n):
    n = n.replace('mixamorig:', '')
    if n in NAMES:
        return NAMES[n]
    for side, s in SIDES.items():
        if n.startswith(side):
            rest = n[len(side):]
            if rest in LIMB:
                return LIMB[rest] + s
            for f in FINGERS:
                if rest.startswith('Hand' + f):
                    return f + s + rest[-1]
            return rest + s
    return n


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def seg_dist(p, a, b):
    ab = b - a
    t = min(1.0, max(0.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def give(mesh, v, frm, to, keep):
    """Vertex v keeps `keep` of its weight in group frm; the rest goes to group `to`."""
    w = 0.0
    for g in v.groups:
        if g.group == frm.index:
            w = g.weight
    if w <= 0 or keep >= .999:
        return 0.0
    moved = w * (1 - keep)
    frm.add([v.index], w - moved, 'REPLACE')
    to.add([v.index], moved, 'ADD')
    return moved


def fix_weights(mesh, arm):
    me = mesh.data
    vg = mesh.vertex_groups
    bones = arm.data.bones
    total = {'leg': 0.0, 'arm': 0.0}
    for side in ('L', 'R'):
        hip = bones['Leg' + side].head_local; knee = bones['Shin' + side].head_local
        axis_top = hip + (hip - knee) * .6
        sh = bones['Upper' + side].head_local; wrist = bones['Hand' + side].head_local
        for v in me.vertices:
            p = v.co
            # thigh: only the leg stub below the belly follows it - by height and by distance from the thigh's axis
            r = seg_dist(p, axis_top, knee)
            keep = (1 - smooth(.40, .52, p.z)) * (1 - smooth(.19, .27, r))
            if p.z < .34:
                keep = 1.0
            total['leg'] += give(mesh, v, vg['Leg' + side], vg['Hips'], keep)
            # upper arm: the flank under the armpit stays with the chest
            d = seg_dist(p, sh, wrist)
            out = (p.x - sh.x) * (1 if side == 'R' else -1)          # how far out past the shoulder joint
            keep = (1 - smooth(.13, .21, d)) if out < .02 else 1.0
            total['arm'] += give(mesh, v, vg['Upper' + side], vg['Clav' + side], keep)
        # the arm itself: Meshy left the upper arm's skin only half on its own bone (the collar bone kept 20-50 % of
        # it right down to the elbow), so with the arm lowered the skin stayed behind and the arm caved in by the
        # armpit. Along the arm, from just inside the shoulder joint, the collar bone's share goes to the upper arm.
        elbow = bones['Fore' + side].head_local
        axis = (elbow - sh).normalized(); length = (elbow - sh).length
        ci = vg['Clav' + side].index; ui = vg['Upper' + side].index
        for v in me.vertices:
            rel = v.co - sh; t = rel.dot(axis); r = (rel - axis * t).length
            m = smooth(-.30 * length, .50 * length, t) * (1 - smooth(.80 * length, 1.10 * length, r))
            if m <= 0:
                continue
            wc = sum(g.weight for g in v.groups if g.group == ci); wu = sum(g.weight for g in v.groups if g.group == ui)
            want = (wc + wu) * m
            if want > wu + 1e-4:
                vg['Upper' + side].add([v.index], want, 'REPLACE'); vg['Clav' + side].add([v.index], wc + wu - want, 'REPLACE')
                total['shoulder'] = total.get('shoulder', 0.0) + want - wu
    print('WEIGHTS moved off the thighs %.1f, flank off the upper arms %.1f, collar bone -> upper arm %.1f (summed vertex weight)' % (total['leg'], total['arm'], total.get('shoulder', 0.0)))


def aim_hands(arm):
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.data.edit_bones
    for side in ('L', 'R'):
        hand = eb['Hand' + side]
        knuckle = eb['Middle' + side + '1'].head
        thumb = eb['Thumb' + side + '1'].head - eb['Pinky' + side + '1'].head
        y = (knuckle - hand.head).normalized()
        thumb = (thumb - y * thumb.dot(y)).normalized()
        hand.tail = hand.head + y * (knuckle - hand.head).length
        # the frog's right hand (game L): z = thumb side; its left hand: z = little-finger side. Either way x = y cross z
        # is the back of the hand and a positive turn about z curls the fingers into the palm.
        hand.align_roll(thumb if side == 'L' else -thumb)
        print('HAND', side, 'y', tuple(round(c, 2) for c in hand.y_axis), 'z', tuple(round(c, 2) for c in hand.z_axis), 'x', tuple(round(c, 2) for c in hand.x_axis))
    bpy.ops.object.mode_set(mode='OBJECT')


def pad_texture(steps=24):
    """The atlas is black between its UV islands, and the black bled in along the seams (dark flecks on the forearms).
    Grow each island's own edge colour out into the black; the islands themselves are untouched."""
    import numpy as np
    for img in bpy.data.images:
        if img.size[0] == 0:
            continue
        w, h = img.size
        px = np.empty(w * h * 4, dtype=np.float32); img.pixels.foreach_get(px); px = px.reshape(h, w, 4)
        rgb = px[:, :, :3].copy(); known = rgb.sum(axis=2) > 1e-4
        before = int((~known).sum())
        for _ in range(steps):
            acc = np.zeros_like(rgb); cnt = np.zeros((h, w), dtype=np.float32)
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                acc += np.roll(rgb * known[:, :, None], (dy, dx), axis=(0, 1)); cnt += np.roll(known, (dy, dx), axis=(0, 1))
            grow = (~known) & (cnt > 0)
            rgb[grow] = acc[grow] / cnt[grow][:, None]; known = known | grow
        # the texture under the re-made patches (repair): each triangle becomes a smooth blend of its corners' skin
        for tri_uv in REPAINT:
            pts = [(float(u.x % 1.0) * (w - 1), float(u.y % 1.0) * (h - 1)) for u in tri_uv]
            cols = []
            for (x, y) in pts:
                x0, y0 = int(round(x)), int(round(y))
                cols.append(np.median(rgb[max(0, y0 - 2):y0 + 3, max(0, x0 - 2):x0 + 3].reshape(-1, 3), axis=0))
            (x1, y1), (x2, y2), (x3, y3) = pts
            det = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3)
            if abs(det) < 1e-6:
                continue
            xa, xb = int(min(x1, x2, x3)) - 2, int(max(x1, x2, x3)) + 3; ya, yb = int(min(y1, y2, y3)) - 2, int(max(y1, y2, y3)) + 3
            xa, ya = max(xa, 0), max(ya, 0); xb, yb = min(xb, w), min(yb, h)
            yy, xx = np.mgrid[ya:yb, xa:xb].astype(np.float32)
            l1 = ((y2 - y3) * (xx - x3) + (x3 - x2) * (yy - y3)) / det; l2 = ((y3 - y1) * (xx - x3) + (x1 - x3) * (yy - y3)) / det; l3 = 1 - l1 - l2
            pad = 2.5 / max(1.0, abs(det) ** .5)
            inside = (l1 > -pad) & (l2 > -pad) & (l3 > -pad)
            l1c, l2c, l3c = np.clip(l1, 0, 1), np.clip(l2, 0, 1), np.clip(l3, 0, 1); s = l1c + l2c + l3c + 1e-9
            col = (l1c[..., None] * cols[0] + l2c[..., None] * cols[1] + l3c[..., None] * cols[2]) / s[..., None]
            region = rgb[ya:yb, xa:xb]; region[inside] = col[inside]
        # the hands: Meshy baked a pale highlight onto the back of each hand, so a fist seen from behind (first
        # person) looked tan while the palm side (third person) looked brown. Pull every hand texel most of the way
        # to the hands' own median brown: one colour from every side, the shading left to the game's lights.
        if HANDS:
            mask = np.zeros((h, w), dtype=np.float32)
            for tri_uv, share in HANDS:
                (x1, y1), (x2, y2), (x3, y3) = [(float(u.x % 1.0) * (w - 1), float(u.y % 1.0) * (h - 1)) for u in tri_uv]
                det = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3)
                if abs(det) < 1e-6:
                    continue
                xa, xb = max(int(min(x1, x2, x3)) - 2, 0), min(int(max(x1, x2, x3)) + 3, w); ya, yb = max(int(min(y1, y2, y3)) - 2, 0), min(int(max(y1, y2, y3)) + 3, h)
                yy, xx = np.mgrid[ya:yb, xa:xb].astype(np.float32)
                l1 = ((y2 - y3) * (xx - x3) + (x3 - x2) * (yy - y3)) / det; l2 = ((y3 - y1) * (xx - x3) + (x1 - x3) * (yy - y3)) / det; l3 = 1 - l1 - l2
                pad = 2.0 / max(1.0, abs(det) ** .5)
                inside = (l1 > -pad) & (l2 > -pad) & (l3 > -pad)
                region = mask[ya:yb, xa:xb]; region[inside] = np.maximum(region[inside], share)
            sel = mask > .9
            if sel.any():
                brown = np.median(rgb[sel], axis=0)
                if FEET:      # half-way to the feet's darker brown: hands and feet read as one colour, and the fist stands out from the yellow arm in full sun
                    foot = np.median(np.array([rgb[int(float(u.y % 1.0) * (h - 1)), int(float(u.x % 1.0) * (w - 1))] for u in FEET]), axis=0)
                    print('FEET brown', tuple(round(float(c), 3) for c in foot), 'hands were', tuple(round(float(c), 3) for c in brown))
                    brown = (brown + foot) * .5
                rgb += (brown[None, None, :] - rgb) * (mask * .8)[:, :, None]
                print('HANDS', len(HANDS), 'triangles evened to', tuple(round(float(c), 3) for c in brown))
        px[:, :, :3] = rgb; px[:, :, 3] = 1.0
        img.pixels.foreach_set(px.ravel()); img.update(); img.pack()
        print('PAD', img.name, 'black texels', before, '->', int((~known).sum()))

def islands_of(bm):
    left = set(bm.verts); out = []
    while left:
        seed = left.pop(); isl = {seed}; todo = [seed]
        while todo:
            for e in todo.pop().link_edges:
                for w in e.verts:
                    if w not in isl:
                        isl.add(w); todo.append(w)
        left -= isl; out.append(isl)
    out.sort(key=len, reverse=True)
    return out


def repair(mesh, limit=40):
    """Meshy's skin is split along every UV seam and carries a few torn flaps and pin-holes (the small brown / pale
    flecks by the wrists, a finger, an eye, a toe). Weld it into one closed skin, take off the flaps and loose scraps,
    close the pin-holes with the colour beside them, and let the normals be smooth across the old seams."""
    me = mesh.data
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    flaps = 0
    for _ in range(6):
        fins = [f for f in bm.faces if sum(1 for e in f.edges if e.is_boundary or len(e.link_faces) > 2) >= 2]
        if not fins:
            break
        flaps += len(fins); bmesh.ops.delete(bm, geom=fins, context='FACES')
    isl = islands_of(bm)
    bmesh.ops.delete(bm, geom=[v for i in isl if len(i) < limit for v in i], context='VERTS')
    uv = bm.loops.layers.uv.active
    rim = [e for e in bm.edges if e.is_boundary]
    old = set(bm.faces)
    bmesh.ops.holes_fill(bm, edges=rim, sides=0)
    made = [f for f in bm.faces if f not in old]
    for f in made:
        ref = None
        for l in f.loops:
            for other in l.vert.link_loops:
                if other.face in old:
                    ref = other[uv].uv.copy()
        for l in f.loops:
            if ref is not None:
                l[uv].uv = ref
    bmesh.ops.triangulate(bm, faces=[f for f in made if len(f.verts) > 3])
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f not in old])
    # crumpled patches: a few triangles folded back on themselves in the open skin of the chest and a forearm (dark
    # baked flecks, a nick in the outline). Cut each patch out, close the hole with plain new faces that keep the
    # texture coordinates of the skin round it, and (pad_texture) paint the texture under them as a smooth blend of
    # that surrounding skin. Fingers, toes and the face keep their real creases.
    bm.normal_update()
    folds = [e for e in bm.edges if len(e.link_faces) == 2 and e.link_faces[0].normal.angle(e.link_faces[1].normal, 0) > math.radians(105)
             and all(.12 < v.co.z < 1.42 and abs(v.co.x) < .80 for v in e.verts)]
    core = {v for e in folds for v in e.verts}
    core |= {e.other_vert(v) for v in list(core) for e in v.link_edges}
    before = set(bm.faces)
    bmesh.ops.delete(bm, geom=list(core), context='VERTS')
    kept = set(bm.faces)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    patch = [f for f in bm.faces if f not in kept]
    tri = bmesh.ops.triangulate(bm, faces=patch)['faces']
    patch = [f for f in bm.faces if f not in kept]
    for f in patch:
        first = None
        for l in f.loops:
            cands = [o[uv].uv.copy() for o in l.vert.link_loops if o.face in kept]
            if not cands:
                continue
            pick = cands[0] if first is None else min(cands, key=lambda c: (c - first).length_squared)
            if first is None:
                first = pick
            l[uv].uv = pick
        uvs = [l[uv].uv.copy() for l in f.loops]
        if max((uvs[i] - uvs[i - 1]).length for i in range(len(uvs))) > .02:
            for l in f.loops:           # corners on different UV islands: one plain colour, nothing repainted
                l[uv].uv = first
        else:
            REPAINT.append(uvs)
    bmesh.ops.recalc_face_normals(bm, faces=patch)
    bm.normal_update()
    print('FOLDS', len(folds), 'folded edges: cut', len(core), 'verts, closed with', len(patch), 'faces')
    for f in bm.faces:
        f.smooth = True
    left = sum(1 for e in bm.edges if e.is_boundary)
    bm.to_mesh(me); bm.free(); me.update()
    for name in ('custom_normal', 'sharp_edge', 'sharp_face'):
        a = me.attributes.get(name)
        if a:
            me.attributes.remove(a)
    print('REPAIR pieces', [len(i) for i in isl[:6]], 'flap faces removed', flaps, 'pin-holes closed with', len(made), 'faces, open edges left', left, 'verts', len(me.vertices))

def tris(me):
    return sum(len(p.vertices) - 2 for p in me.polygons)


REPAINT = []
HANDS = []
FEET = []


def note_hands(mesh):
    """The texture triangles of both hands, with how much each belongs to the hand (pad_texture evens their colour)."""
    me = mesh.data
    idx = {g.index for g in mesh.vertex_groups if g.name.startswith('Hand') or any(g.name.startswith(f) for f in FINGERS)}
    w = [sum(g.weight for g in v.groups if g.group in idx) for v in me.vertices]
    uv = me.uv_layers.active.data
    for p in me.polygons:
        share = sum(w[i] for i in p.vertices) / len(p.vertices)
        if share > .35:
            HANDS.append(([uv[l].uv.copy() for l in list(p.loop_indices)[:3]], smooth(.35, .8, share)))
    # the feet's texels, as the reference brown
    fidx = {g.index for g in mesh.vertex_groups if g.name.startswith('Foot') or g.name.startswith('Toe')}
    fw = [sum(g.weight for g in v.groups if g.group in fidx) for v in me.vertices]
    FEET.clear()
    for p in me.polygons:
        if min(fw[i] for i in p.vertices) > .9:
            FEET.extend(uv[l].uv.copy() for l in p.loop_indices)


def load():
    REPAINT.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src, merge_vertices=True)
    for o in list(bpy.data.objects):
        if o.name.startswith('Icosphere'):
            bpy.data.objects.remove(o)
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    mesh = next(o for o in bpy.data.objects if o.type == 'MESH')
    arm.animation_data_clear()
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0); pb.rotation_quaternion = (1, 0, 0, 0); pb.rotation_euler = (0, 0, 0); pb.scale = (1, 1, 1)
    for b in list(arm.data.bones):
        b.name = game_name(b.name)
    for o in (arm, mesh):
        assert max(abs(c) for row in (o.matrix_world - Matrix.Identity(4)) for c in row) < 1e-5, o.name
    repair(mesh)
    HANDS.clear(); note_hands(mesh)
    pad_texture()
    for mat in mesh.data.materials:      # the skin is opaque: Meshy's alpha channel made it render stippled
        for link in list(mat.node_tree.links):
            if link.to_socket.name == 'Alpha':
                mat.node_tree.links.remove(link)
        mat.blend_method = 'OPAQUE'
        mat.use_backface_culling = True    # single-sided: double-sided skin shadowed itself in a speckle
    return arm, mesh


def fit(arm, mesh):
    bpy.context.view_layer.update()
    zs = [v.co.z for v in mesh.data.vertices]
    k = HEIGHT / (max(zs) - min(zs))
    m = Matrix.Scale(k, 4) @ Matrix.Translation((0, 0, -min(zs)))
    return k, m


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_animations=False, export_skins=True,
                              export_yup=True, export_apply=False, export_image_format='AUTO')


def flat_mat(name, rgb, rough=.6):
    mat = bpy.data.materials.new(name); mat.use_nodes = True
    b = mat.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value = (rgb[0], rgb[1], rgb[2], 1); b.inputs['Roughness'].default_value = rough
    return mat


def face_part(name, arm, verts, faces, mats, face_mat, rest, keys, uvs=None, groups=None, vweights=None):
    """A small extra mesh on the head bone. At rest its vertices sit at `rest` (tucked out of sight); each shape key in
    `keys` (name -> positions) moves them - so a mouth opens out of the lip line, a lid comes down, a pupil turns,
    with nothing popping in or out."""
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in rest], [], faces); me.update()
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        p.material_index = face_mat[p.index]; p.use_smooth = True
    if uvs is not None:
        layer = me.uv_layers.new(name='UVMap')
        for l in me.loops:
            layer.data[l.index].uv = uvs[l.vertex_index] if isinstance(uvs, list) else uvs
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    ob.parent = arm; mod = ob.modifiers.new('Armature', 'ARMATURE'); mod.object = arm
    if vweights is not None:              # (per vertex: {bone: weight} - a part that must follow skin it is joined to)
        for i, d in enumerate(vweights):
            for gname, w in d.items():
                (ob.vertex_groups.get(gname) or ob.vertex_groups.new(name=gname)).add([i], w, 'REPLACE')
    else:
        for gname, members in (groups or {'Head': list(range(len(verts)))}).items():      # (each vertex wholly on one bone)
            ob.vertex_groups.new(name=gname).add(list(members), 1.0, 'REPLACE')
    if keys:
        ob.shape_key_add(name='Basis')
    for kn, pos in keys.items():
        key = ob.shape_key_add(name=kn)
        for i, v in enumerate(pos):
            key.data[i].co = v
    return ob


def ellipsoid(centre, radii, seg=12, rings=6):
    verts = []; faces = []
    for r in range(rings + 1):
        th = math.pi * r / rings
        for s in range(seg):
            ph = 2 * math.pi * s / seg
            verts.append(Vector((centre[0] + math.sin(th) * math.cos(ph) * radii[0], centre[1] + math.sin(th) * math.sin(ph) * radii[1], centre[2] + math.cos(th) * radii[2])))
    for r in range(rings):
        for s in range(seg):
            a = r * seg + s; b = r * seg + (s + 1) % seg; c = (r + 1) * seg + (s + 1) % seg; d = (r + 1) * seg + s
            faces.append((a, b, c, d))
    return verts, faces


def paint_tris(rgb, tris, colour, strength=1.0):
    """Texture triangles (lists of three UVs) filled with one colour."""
    import numpy as np
    h, w = rgb.shape[:2]
    for tri_uv in tris:
        (x1, y1), (x2, y2), (x3, y3) = [(float(u.x % 1.0) * (w - 1), float(u.y % 1.0) * (h - 1)) for u in tri_uv]
        det = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3)
        if abs(det) < 1e-6:
            continue
        xa, xb = max(int(min(x1, x2, x3)) - 2, 0), min(int(max(x1, x2, x3)) + 3, w); ya, yb = max(int(min(y1, y2, y3)) - 2, 0), min(int(max(y1, y2, y3)) + 3, h)
        yy, xx = np.mgrid[ya:yb, xa:xb].astype(np.float32)
        l1 = ((y2 - y3) * (xx - x3) + (x3 - x2) * (yy - y3)) / det; l2 = ((y3 - y1) * (xx - x3) + (x1 - x3) * (yy - y3)) / det; l3 = 1 - l1 - l2
        pad = 2.0 / max(1.0, abs(det) ** .5)
        inside = (l1 > -pad) & (l2 > -pad) & (l3 > -pad)
        region = rgb[ya:yb, xa:xb]; region[inside] += (colour - region[inside]) * strength


def build_face(arm, mesh, k):
    """The face, made on this model (numbers in Meshy's own units, scaled by k).
      * Mouth: Meshy modelled it as a slot between two lips, on a mesh far too coarse to open. The skin round it is
        rebuilt as clean rings about that same slot (same place, same surface, the same texture re-baked onto it), so
        the lips are the face's own skin. Body key 'Laugh' drops the lower lip with the jaw and lifts the upper one;
        HMouth (inside of the mouth, tongue, teeth) is joined to the lips' inner edge and opens with the same key.
      * Eyes: a clean eyeball on each of Meshy's eye bumps; the pupil turns on bone Eye<side> about the eyeball's
        centre, so it stays on the ball; the lids are shells on bones LidUp<side> / LidLo<side>, hinged through the
        eye's corners, so they slide over the ball as real lids do."""
    import numpy as np
    from mathutils.bvhtree import BVHTree
    from mathutils.geometry import barycentric_transform
    me = mesh.data
    me.calc_loop_triangles()
    raw = [v.co / k for v in me.vertices]
    tl = [(tuple(t.vertices), tuple(t.loops)) for t in me.loop_triangles]
    bvh = BVHTree.FromPolygons(raw, [t[0] for t in tl])
    uv0 = [d.uv.copy() for d in me.uv_layers.active.data]
    img = next(i for i in bpy.data.images if i.size[0] > 0); iw, ih = img.size
    PX = np.array(img.pixels[:], dtype=np.float32).reshape(ih, iw, 4)
    wts = [{g.group: g.weight for g in v.groups} for v in me.vertices]
    E1 = Vector((1, 0, 0)); E2 = Vector((0, 1, 0)); E3 = Vector((0, 0, 1))

    def hit(x, z):
        loc, nor, idx, dist = bvh.ray_cast(Vector((x, -1.0, z)), Vector((0, 1, 0)))
        if loc is None:
            return None
        vi, li = tl[idx]
        b = barycentric_transform(loc, raw[vi[0]], raw[vi[1]], raw[vi[2]], E1, E2, E3)
        return loc, uv0[li[0]] * b.x + uv0[li[1]] * b.y + uv0[li[2]] * b.z, vi, b

    def texel(uv):
        return PX[int(uv.y % 1.0 * (ih - 1)), int(uv.x % 1.0 * (iw - 1)), :3]
    # ---- the slot as Meshy made it: where the dark of the mouth shows from the front
    ZG = 1.4865; cols = {}
    for xi in range(-36, 37):
        x = xi * .004; zs = []
        for zi in range(80):
            z = 1.445 + zi * .001; h = hit(x, z)
            if h is not None and float(texel(h[1]).sum()) < 1.0:
                zs.append(z)
        if zs:
            cols[x] = (min(zs), max(zs))
    W = max(abs(x) for x in cols) + .008 if cols else .09
    mid = [c for x, c in cols.items() if abs(x) < .03]
    zc = sum((a + b) / 2 for a, b in mid) / len(mid) if mid else ZG
    hu = max(b for a, b in mid) - zc + .001 if mid else .0075; hl = zc - min(a for a, b in mid) + .001 if mid else .0075
    W = min(max(W, .07), .12); hu = min(max(hu, .005), .012); hl = min(max(hl, .005), .012)
    print('MOUTH slot half width %.4f centre z %.4f up %.4f down %.4f' % (W, zc, hu, hl))
    # ---- rings about the slot: 0 = the lips' edge, J = where the new skin joins the old; -1 = the lips' inner edge
    N = 48; J = 5
    RA = [0, .007, .016, .028, .042, .056]; RU = [0, .016, .022, .027, .031, .034]; RL = [0, .009, .020, .034, .050, .066]
    RW = [1, .82, .58, .32, .12, 0]

    def curve(j, th, grow=0.0):
        s = math.sin(th); t = j / J
        pu = .75 + (1.35 - .75) * t; pl = .75 + (.60 - .75) * t
        x = (W + RA[j] + grow) * math.cos(th)
        z = zc + ((hu + RU[j] + grow) * abs(s) ** (2 * pu) if s >= 0 else -(hl + RL[j] + grow) * abs(s) ** (2 * pl))
        return x, z

    def in_curve(x, z, grow):
        wc = W + RA[J] + grow
        if abs(x) >= wc:
            return False
        q = 1 - (x / wc) ** 2
        return zc - (hl + RL[J] + grow) * q ** .60 < z < zc + (hu + RU[J] + grow) * q ** 1.35
    # ---- the texture gets a strip above the old atlas: this part of the face, seen from the front, re-baked from
    #      the old surface, with clean skin carried in over the slot's baked shadow
    S = 2000.0; XB = 0.0; Z0 = 9.0; Z1 = 0.0
    for p in me.polygons:                         # (everything the new skin and its join can cover)
        vs = [raw[i] for i in p.vertices]
        if any(v.y < -.02 and in_curve(v.x, v.z, .010) for v in vs):
            XB = max([XB] + [abs(v.x) + .012 for v in vs]); Z0 = min([Z0] + [v.z - .012 for v in vs]); Z1 = max([Z1] + [v.z + .012 for v in vs])
    pw = int(2 * XB * S); ph = int((Z1 - Z0) * S); EXTRA = ph + 10; ihn = ih + EXTRA
    assert pw + 10 <= iw
    # a smooth copy of the surface to set the new skin on (the old one is so coarse its facets would show as creases)
    tmp = bpy.data.objects.new('tmp', me.copy()); bpy.context.scene.collection.objects.link(tmp)
    sub = tmp.modifiers.new('s', 'SUBSURF'); sub.levels = 2
    ev = tmp.evaluated_get(bpy.context.evaluated_depsgraph_get()); em = ev.to_mesh()
    sbvh = BVHTree.FromPolygons([v.co / k for v in em.vertices], [tuple(p.vertices) for p in em.polygons])
    ev.to_mesh_clear(); bpy.data.objects.remove(tmp)

    def soft(x, z, fallback):
        loc, nor, idx, dist = sbvh.ray_cast(Vector((x, -1.0, z)), Vector((0, 1, 0)))
        return Vector((x, loc.y if loc is not None else fallback, z))
    base = np.zeros((ph, pw, 3), np.float32); samples = []
    for r in range(ph):
        z = Z0 + (r + .5) / S
        for c in range(pw):
            h = hit(-XB + (c + .5) / S, z)
            if h is not None:
                base[r, c] = texel(h[1])
    skin_med = np.median(base[(base[:, :, 0] > base[:, :, 1] * 1.08) & (base.sum(2) > 1.2)], axis=0)
    base[base.sum(2) == 0] = skin_med
    GX = .014; GU = .022; GL = .014
    baked = base.copy()
    for r in range(int((zc - hl - GL - Z0) * S) - 1, int((zc + hu + GU - Z0) * S) + 2):
        z = Z0 + (r + .5) / S; dz = z - zc; hh = (hu + GU) if dz > 0 else (hl + GL)
        for c in range(int((XB - W - GX) * S) - 1, int((XB + W + GX) * S) + 2):
            x = -XB + (c + .5) / S
            e = math.sqrt((x / (W + GX)) ** 2 + (dz / hh) ** 2)
            if e < 1.0:
                sx_, sz_ = (0.0, hh * 1.05) if e < 1e-3 else (x / e * 1.05, dz / e * 1.05)
                baked[r, c] = base[min(ph - 1, max(0, int((zc + sz_ - Z0) * S))), min(pw - 1, max(0, int((sx_ + XB) * S)))]
    for _ in range(2):          # (soften the carried-in skin a little; the rest of the bake is untouched)
        b2 = baked.copy()
        r0, r1 = int((zc - hl - GL - Z0) * S) - 3, int((zc + hu + GU - Z0) * S) + 4; c0, c1 = int((XB - W - GX) * S) - 3, int((XB + W + GX) * S) + 4
        acc = np.zeros_like(baked[r0:r1, c0:c1])
        for a in (-2, 0, 2):
            for b in (-2, 0, 2):
                acc += b2[r0 + a:r1 + a, c0 + b:c1 + b]
        baked[r0:r1, c0:c1] = acc / 9.0
    NEW = np.zeros((ihn, iw, 4), np.float32); NEW[:ih] = PX; NEW[ih:, :, :3] = skin_med; NEW[ih:, :, 3] = 1.0
    NEW[ih + 5:ih + 5 + ph, 5:5 + pw, :3] = baked
    img.scale(iw, ihn); img.pixels.foreach_set(NEW.ravel()); img.update(); img.pack()
    for d in me.uv_layers.active.data:
        d.uv.y *= ih / ihn

    def planar(p):
        return ((5 + (p.x + XB) * S) / iw, (ih + 5 + (p.z - Z0) * S) / ihn)
    # ---- cut the old skin out and lay the rings in
    bm = bmesh.new(); bm.from_mesh(me)
    uvl = bm.loops.layers.uv.active; dl = bm.verts.layers.deform.verify(); tag = bm.verts.layers.int.new('ring')
    dead = [f for f in bm.faces if any(v.co.y / k < -.02 and in_curve(v.co.x / k, v.co.z / k, .010) for v in f.verts)]
    bmesh.ops.delete(bm, geom=dead, context='FACES')
    hole = [e for e in bm.edges if e.is_boundary and all(abs(v.co.x / k) < .32 and 1.25 < v.co.z / k < 1.68 and v.co.y < 0 for v in e.verts)]
    grid = {}; rest = {}; ringw = {}
    for i in range(N):
        th = 2 * math.pi * i / N
        col = {}
        for j in range(1, J + 1):
            x, z = curve(j, th); h = hit(x, z); col[j] = (soft(x, z, h[0].y) if j < J else h[0].copy(), h[2], h[3])
        p1 = col[1][0]; x, z = curve(0, th)
        p0 = Vector((x, p1.y + .004, z)); pm = Vector((x * .97, p0.y + .010, zc + (z - zc) * .55))
        for j, p, src in [(-1, pm, col[1]), (0, p0, col[1])] + [(j, col[j][0], col[j]) for j in range(1, J + 1)]:
            v = bm.verts.new(p * k); v[tag] = 1 + (j + 1) * N + i
            acc = {}
            for n3 in range(3):
                for g, w in wts[src[1][n3]].items():
                    acc[g] = acc.get(g, 0.0) + w * src[2][n3]
            for g, w in acc.items():
                if w > 1e-4:
                    v[dl][g] = w
            grid[(j, i)] = v; rest[(j, i)] = p
            tot = sum(w for w in acc.values() if w > 1e-4) or 1.0
            ringw[(j, i)] = {mesh.vertex_groups[g].name: w / tot for g, w in acc.items() if w > 1e-4}
    made = []
    for j in range(-1, J):
        for i in range(N):
            i2 = (i + 1) % N
            made.append(bm.faces.new((grid[(j, i)], grid[(j + 1, i)], grid[(j + 1, i2)], grid[(j, i2)])))
    # the join between the rings and the old skin: the hole's edge is coarse and far off in places, so the gap gets
    # points of its own on the smooth surface and is triangulated properly (no long flat fans)
    from mathutils.geometry import delaunay_2d_cdt
    nxt = {}
    for e in hole:
        for a_, b_ in ((e.verts[0], e.verts[1]), (e.verts[1], e.verts[0])):
            nxt.setdefault(a_, []).append(b_)
    hv = [hole[0].verts[0]]; prev = None
    while True:
        cand = [v for v in nxt[hv[-1]] if v is not prev]
        prev = hv[-1]
        if not cand or cand[0] is hv[0]:
            break
        hv.append(cand[0])
    assert len(hv) == len(hole), (len(hv), len(hole))
    rj = [grid[(J, i)] for i in range(N)]
    ph_ = [(v.co.x / k, v.co.z / k) for v in hv]; pj_ = [(v.co.x / k, v.co.z / k) for v in rj]

    def pip(x, z, poly):
        ins = False
        for n_ in range(len(poly)):
            (x1, z1), (x2, z2) = poly[n_], poly[(n_ + 1) % len(poly)]
            if (z1 > z) != (z2 > z) and x < x1 + (z - z1) * (x2 - x1) / (z2 - z1):
                ins = not ins
        return ins

    def edge_dist(x, z, poly):
        best = 9.0
        for n_ in range(len(poly)):
            (x1, z1), (x2, z2) = poly[n_], poly[(n_ + 1) % len(poly)]
            dx, dz = x2 - x1, z2 - z1; t = max(0.0, min(1.0, ((x - x1) * dx + (z - z1) * dz) / (dx * dx + dz * dz + 1e-12)))
            best = min(best, math.hypot(x - x1 - dx * t, z - z1 - dz * t))
        return best
    extra = []; STEP = .013
    zmin = min(z for x, z in ph_); zmax = max(z for x, z in ph_); xmax = max(abs(x) for x, z in ph_)
    for a_ in range(int((zmax - zmin) / (STEP * .866)) + 1):
        z = zmin + a_ * STEP * .866
        for b_ in range(-int(xmax / STEP) - 1, int(xmax / STEP) + 2):
            x = (b_ + (.5 if a_ % 2 else 0.0)) * STEP
            if pip(x, z, ph_) and not pip(x, z, pj_) and edge_dist(x, z, ph_) > STEP * .55 and edge_dist(x, z, pj_) > STEP * .55:
                h = hit(x, z)
                if h is None:
                    continue
                v = bm.verts.new(soft(x, z, h[0].y) * k)
                acc = {}
                for n3 in range(3):
                    for g, w in wts[h[2][n3]].items():
                        acc[g] = acc.get(g, 0.0) + w * h[3][n3]
                for g, w in acc.items():
                    if w > 1e-4:
                        v[dl][g] = w
                extra.append(v)
    allv = hv + rj + extra
    cons = [(i, (i + 1) % len(hv)) for i in range(len(hv))] + [(len(hv) + i, len(hv) + (i + 1) % N) for i in range(N)]
    res = delaunay_2d_cdt([Vector((v.co.x / k, v.co.z / k)) for v in allv], cons, [], 0, 1e-7)
    back = [o[0] if o else None for o in res[3]]
    filled = []; skipped = 0
    for tri in res[2]:
        ids = [back[t] for t in tri]
        if None in ids or len(set(ids)) < 3:
            skipped += 1; continue
        cx = sum(allv[i].co.x for i in ids) / 3 / k; cz = sum(allv[i].co.z for i in ids) / 3 / k
        if not pip(cx, cz, ph_) or pip(cx, cz, pj_):
            continue
        vs3 = [allv[i] for i in ids]
        if bm.faces.get(vs3) is None:
            filled.append(bm.faces.new(vs3))
    print('MOUTH join: hole loop', len(hv), 'extra points', len(extra), 'triangles', len(filled), 'skipped', skipped)
    for f in made + filled:
        f.normal_update()
        if f.normal.y > 0:
            f.normal_flip()
        f.smooth = True; f.material_index = 0
        for l in f.loops:
            l[uvl].uv = planar(l.vert.co / k)
    bm.normal_update()
    open_left = sum(1 for e in bm.edges if e.is_boundary) - N
    print('MOUTH skin: cut', len(dead), 'old faces, hole edge', len(hole), ', rings', len(made), 'faces, join', len(filled), 'faces, open edges besides the mouth', open_left)
    bm.to_mesh(me); bm.free(); me.update()
    ring_of = {}
    att = me.attributes['ring']
    for i in range(len(me.vertices)):
        t = att.data[i].value
        if t > 0:
            ring_of[i] = ((t - 1) // N - 1, (t - 1) % N)
    me.attributes.remove(att)
    raw = [v.co / k for v in me.vertices]
    vuv = {}
    for p in me.polygons:
        for li in p.loop_indices:
            vuv.setdefault(me.loops[li].vertex_index, me.uv_layers.active.data[li].uv)

    def colour(i):
        u = vuv[i]; return NEW[min(ihn - 1, int(u.y * (ihn - 1))), min(iw - 1, int(u.x * (iw - 1))), :3]
    # ---- eyes: measure each eye bump, tuck Meshy's eye under a clean ball
    eyes = []; iris_cols = []
    for side, sx in (('R', 1), ('L', -1)):
        eye = []
        for i, q in enumerate(raw):
            if not (.04 < q.x * sx < .19 and 1.49 < q.z < 1.66 and q.y < -.06) or i not in vuv or i in ring_of:
                continue
            r, g, b = colour(i)
            if g > r or r < .30 or b > .55 * r:
                eye.append(i)
                if g > r * 1.15 and r > .2:
                    iris_cols.append(colour(i).copy())
        P = np.array([raw[i] for i in eye]); A = np.c_[2 * P, np.ones(len(P))]
        sol = np.linalg.lstsq(A, (P ** 2).sum(1), rcond=None)[0]
        c = Vector(sol[:3]); R = math.sqrt(sol[3] + c.dot(c))
        out = (Vector(P.mean(0)) - c).normalized()
        up = Vector((0, 0, 1)); lat = up.cross(out).normalized(); up = out.cross(lat).normalized()
        cap = max(math.degrees(out.angle(Vector(p) - c)) for p in P)
        skin_ring = [i for i, q in enumerate(raw) if i in vuv and R * 1.02 < (q - c).length < R * 1.5 and q.y < -.03 and colour(i)[0] > colour(i)[1] * 1.10]
        ring_med = np.median(np.array([colour(i) for i in skin_ring]), axis=0)
        lid_uv = vuv[min(skin_ring, key=lambda j: float(((colour(j) - ring_med) ** 2).sum()))].copy()
        moved = 0
        for i, q in enumerate(raw):
            d = q - c; r = d.length
            if R - .004 < r < R + .005 and out.angle(d) < math.radians(cap + 6):
                raw[i] = c + d * ((R - .004) / r); me.vertices[i].co = raw[i] * k; moved += 1
        eyes.append((side, sx, c, R, out, up, lat, lid_uv))
        print('EYE', side, 'centre', tuple(round(a, 4) for a in c), 'R %.4f' % R, 'cap %.1f deg' % cap, 'old eye verts tucked under', moved)
    iris = np.median(np.array(iris_cols), axis=0) if iris_cols else np.array([.3, .7, .25])
    print('IRIS colour', tuple(round(float(a), 3) for a in iris))
    # ---- the laugh on the body
    mesh.shape_key_add(name='Basis'); key = mesh.shape_key_add(name='Laugh')
    WP = W * 1.03; ZP = zc + .003; BU = .024; BD = .082

    def far(p):
        """The jaw: everything under the mouth eases down and a little back, what is above lifts a little."""
        if p.y > -.02 or p.z < 1.10 or p.z > 1.62 or abs(p.x) > .34:
            return Vector((0, 0, 0))
        f = math.exp(-(p.x / .15) ** 2) * smooth(.02, .09, -p.y)
        down = Vector((0, .018, -.066)) * smooth(1.12, 1.46, p.z); upv = Vector((0, -.003, .010)) * (1 - smooth(1.50, 1.58, p.z))
        s = smooth(zc - .06, zc + .03, p.z)
        return (down * (1 - s) + upv * s) * f
    lip = {}; lip_in = {}
    for i in range(N):
        th = 2 * math.pi * i / N; s = math.sin(th); p0 = rest[(0, i)]
        if s >= 0:
            q = Vector((WP * math.cos(th), p0.y - .003 * s, ZP + BU * s ** 1.3))
        else:
            q = Vector((WP * math.cos(th), p0.y + .028 * abs(s) ** 1.5, ZP - BD * abs(s)))
        lip[i] = q
        inward = Vector((-q.x, 0, (ZP - .028) - q.z)); inward = inward.normalized() if inward.length > 1e-6 else Vector((0, 0, 0))
        # the lip's inner edge turns back and down INTO the mouth, to the roots of the teeth. (It used to stand up past
        # the lip's edge like a fin: the skin is single-sided, so from below one saw straight through it.)
        lip_in[i] = q - inward * .004 + Vector((0, .012, 0))
    laugh = []
    for i, p in enumerate(raw):
        if i in ring_of:
            j, n = ring_of[i]
            if j == -1:
                q = lip_in[n]
            elif j == 0:
                q = lip[n]
            else:
                q = p + far(p) + (lip[n] - rest[(0, n)] - far(rest[(0, n)])) * RW[j]
        else:
            q = p + far(p)
        laugh.append(q)
        if (q - p).length > 1e-6:
            key.data[i].co = q * k
    # ---- inside the mouth: joined to the lips' inner edge; shut, it is the slot Meshy drew
    # Every part in here carries the bone weights of the lip it sits against. (They were all on the head bone, while
    # the lower lip's skin is partly on the neck: with the head bent the lip came away from the mouth and one saw in.)
    V = []; RST = []; F = []; M = []; VW = []

    def add(vs, rs, fs, mat, ws):
        o = len(V); V.extend(vs); RST.extend(rs); F.extend(tuple(i + o for i in f) for f in fs); M.extend([mat] * len(fs)); VW.extend(ws)
    RB = 7; vs = []; rs = []; fs = []
    for r in range(RB + 1):
        t = r / RB; s = .30 + .70 * math.cos(t * math.pi / 2) ** .6; dep = math.sin(t * math.pi / 2)
        for i in range(N):
            a = rest[(-1, i)]; b = lip_in[i]
            rs.append(Vector((a.x * s, a.y + .045 * dep, zc + (a.z - zc) * s)))
            vs.append(Vector((b.x * s, b.y + .105 * dep, (ZP - .028) + (b.z - (ZP - .028)) * s)))
    for r in range(RB):
        for i in range(N):
            fs.append((r * N + i, (r + 1) * N + i, (r + 1) * N + (i + 1) % N, r * N + (i + 1) % N))
    vs.append(sum(vs[RB * N:], Vector()) / N); rs.append(sum(rs[RB * N:], Vector()) / N)
    fs.extend((RB * N + i, len(vs) - 1, RB * N + (i + 1) % N) for i in range(N))
    mean_w = {}
    for i in range(N):
        for g, w in ringw[(-1, i)].items():
            mean_w[g] = mean_w.get(g, 0.0) + w / N
    add(vs, rs, fs, 0, [ringw[(-1, i % N)] for i in range((RB + 1) * N)] + [mean_w])
    back_y = sum(lip_in[i].y for i in range(N)) / N
    tv, tf = ellipsoid((0, back_y + .050, ZP - BD * .72), (.050, .055, .017), 14, 7)
    tc = Vector((0, back_y + .050, ZP - BD * .72)); trest = Vector((0, -.150, zc - hl - .035))
    add(tv, [trest + (v - tc) * .5 for v in tv], tf, 1, [ringw[(0, 3 * N // 4)]] * len(tv))

    def tooth_row(a0, a1, n, upper):
        span = math.radians(abs(a1 - a0)) * WP * .93 / (n - 1)
        size = (span * .485, .0060, .0125 if upper else .0095)
        for t_i in range(n):
            th = math.radians(a0 + (a1 - a0) * t_i / (n - 1)); s = math.sin(th)
            near = int(round(th / (2 * math.pi) * N)) % N
            x = WP * .93 * math.cos(th)
            if upper:
                z = ZP + BU * .93 * s ** 1.3 - .0105; tz = BU * 1.3 * s ** .3 * math.cos(th)
                zr = zc + hu + .018
            else:
                z = ZP - BD * .93 * abs(s) + .0040; tz = BD * math.cos(th)
                zr = zc - hl - .017
            y = lip[near].y + .0165
            ang = math.atan2(tz, -WP * math.sin(th)); ca, sa = math.cos(ang), math.sin(ang)
            ev, ef = ellipsoid((0, 0, 0), (1, 1, 1), 10, 6)
            ev = [Vector((v.x * size[0], v.y * size[1], v.z * size[2])) / ((abs(v.x) ** 3.4 + abs(v.y) ** 3.4 + abs(v.z) ** 3.4) ** (1 / 3.4) or 1.0) for v in ev]
            opened = [Vector((x + v.x * ca - v.z * sa, y + v.y, z + v.x * sa + v.z * ca)) for v in ev]
            shut = [Vector((x * W / WP * .9 + v.x * .8, rest[(0, near)].y + .030 + v.y, zr + v.z * .8)) for v in ev]
            add(opened, shut, ef, 2, [ringw[(0, near)]] * len(ev))
    tooth_row(90 - 64, 90 + 64, 11, True)
    tooth_row(270 - 52, 270 + 52, 9, False)
    dark = flat_mat('MouthDark', (.085, .012, .016), .9); dark.use_backface_culling = False
    pink = flat_mat('Tongue', (.66, .20, .21), .5); white = flat_mat('Teeth', (.95, .93, .87), .3)
    face_part('HMouth', arm, V, F, [dark, pink, white], M, [v * k for v in RST], {'Laugh': [v * k for v in V]}, vweights=VW)
    print('MOUTH weights: lower lip middle', {g: round(w, 2) for g, w in ringw[(0, 3 * N // 4)].items()}, 'upper lip middle', {g: round(w, 2) for g, w in ringw[(0, N // 4)].items()})
    # ---- eyeballs, pupils, lids
    # (the eyeball is deeper than the texture's green: a flat colour reads paler in the game's light)
    green = flat_mat('EyeGreen', (float(iris[0]) * .50, float(iris[1]) * .82, float(iris[2]) * .42), .22); black = flat_mat('Pupil', (.012, .012, .012), .12)
    shine = flat_mat('EyeShine', (1, 1, 1), .2); line = flat_mat('LidLine', (.022, .014, .009), .7)
    skin = me.materials[0]; LID_YAW = math.radians(25.0)
    bpy.context.view_layer.objects.active = arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
    for side, sx, c, R, out, up, lat, lid_uv in eyes:
        fwd = lat if lat.y < 0 else -lat
        for bn in ('Eye', 'LidUp', 'LidLo'):
            aim = out if bn == 'Eye' else (out * math.cos(LID_YAW) + fwd * math.sin(LID_YAW)).normalized()
            eb = arm.data.edit_bones.new(bn + side); eb.head = c * k; eb.tail = (c + aim * .06) * k; eb.align_roll(up)
            eb.parent = arm.data.edit_bones['Head']; eb.use_connect = False
    bpy.ops.object.mode_set(mode='OBJECT')
    EV = []; EF = []; EM = []; EG = {}; LV = []; LF = []; LM = []; LG = {}; LUV = []
    PUPIL = 33.0; OPEN = 84.0; BOW = 30.0
    for side, sx, c, R, out, up, lat, lid_uv in eyes:
        RE = R + .002
        fwd = lat if lat.y < 0 else -lat                     # along the eye's surface, toward the front of the face
        # the lids' own frame is turned a little toward the front of the face, so that the line the closed lids meet on
        # is an upward arc seen from in front as well as from the eye's own side
        out_l = (out * math.cos(LID_YAW) + fwd * math.sin(LID_YAW)).normalized(); up_l = up; lat_l = up.cross(out_l).normalized()

        def at(axis_a, axis_b, a_deg, b_deg, rad):            # a_deg from `out`, b_deg round it
            a = math.radians(a_deg); b = math.radians(b_deg)
            return c + (out * math.cos(a) + (axis_a * math.cos(b) + axis_b * math.sin(b)) * math.sin(a)) * rad

        def cap(a_max, rings, seg, rad, mat, about=None, group=None):
            o = len(EV); axis = out if about is None else about
            u1 = up if about is None else (up - axis * up.dot(axis)).normalized(); u2 = axis.cross(u1)
            EV.append(c + axis * rad)
            for r in range(1, rings + 1):
                a = math.radians(a_max * r / rings)
                for s in range(seg):
                    b = 2 * math.pi * s / seg
                    EV.append(c + (axis * math.cos(a) + (u1 * math.cos(b) + u2 * math.sin(b)) * math.sin(a)) * rad)
            for s in range(seg):
                EF.append((o, o + 1 + s, o + 1 + (s + 1) % seg)); EM.append(mat)
            for r in range(1, rings):
                for s in range(seg):
                    a0 = o + 1 + (r - 1) * seg + s; a1 = o + 1 + (r - 1) * seg + (s + 1) % seg
                    EF.append((a0, a0 + seg, a1 + seg, a1)); EM.append(mat)
            EG.setdefault(group or 'Head', []).extend(range(o, len(EV)))
        cap(112, 16, 32, RE, 0)
        cap(PUPIL, 5, 28, RE + .0012, 1, group='Eye' + side)
        gl = (out + up * .20 + fwd * .16).normalized()
        cap(6.5, 3, 12, RE + .0022, 2, about=gl, group='Eye' + side)
        # lids: lunes between the eye's two corners (the hinge runs along `lat`); built open, tucked past the rim
        for name, lo, hi, rad, edge in (('LidUp', OPEN, OPEN + 130, RE + .0042, 0), ('LidLo', -OPEN - 130, -OPEN - BOW, RE + .0034, None)):
            o = len(LV); nl = 16; nf = 16
            for a in range(nf + 1):
                for b in range(nl + 1):
                    lam = math.radians(-90 + 180 * b / nl); bow = BOW * math.cos(lam) ** 1.5
                    e0 = lo + bow if edge is not None else lo; e1 = hi if edge is not None else hi + bow      # (the bowed edge is the upper lid's lower one, the lower lid's upper one)
                    phi = math.radians(e0 + (e1 - e0) * a / nf)
                    LV.append(c + ((out_l * math.cos(phi) + up_l * math.sin(phi)) * math.cos(lam) + lat_l * math.sin(lam)) * rad); LUV.append(lid_uv)
            for a in range(nf):
                for b in range(nl):
                    i0 = o + a * (nl + 1) + b
                    LF.append((i0, i0 + 1, i0 + nl + 2, i0 + nl + 1)); LM.append(0)
            LG.setdefault(name + side, []).extend(range(o, len(LV)))
            if edge is not None:                              # the lash line: a thin dark band along the upper lid's edge
                o = len(LV)
                for a in range(2):
                    for b in range(nl + 1):
                        lam = math.radians(-80 + 160 * b / nl); phi = math.radians(lo + BOW * math.cos(lam) ** 1.5 - .8 + 6.4 * a)
                        LV.append(c + ((out_l * math.cos(phi) + up_l * math.sin(phi)) * math.cos(lam) + lat_l * math.sin(lam)) * (rad + .0009)); LUV.append(lid_uv)
                for b in range(nl):
                    LF.append((o + b, o + b + 1, o + nl + 2 + b, o + nl + 1 + b)); LM.append(1)
                LG.setdefault(name + side, []).extend(range(o, len(LV)))
    eo = face_part('HEyes', arm, EV, EF, [green, black, shine], EM, [v * k for v in EV], {}, groups=EG)
    lo_ = face_part('HLids', arm, LV, LF, [skin, line], LM, [v * k for v in LV], {}, LUV, groups=LG)
    for ob in (eo, lo_):                                      # every face looking away from its eye's centre
        m2 = ob.data; bm = bmesh.new(); bm.from_mesh(m2)
        for f in bm.faces:
            cen = f.calc_center_median() / k
            ec = min((e[2] for e in eyes), key=lambda cc: (cc - cen).length)
            f.normal_update()
            if f.normal.dot(cen - ec) < 0:
                f.normal_flip()
        bm.to_mesh(m2); bm.free()
    print('FACE: body verts moved', sum(1 for i in range(len(raw)) if (laugh[i] - raw[i]).length > 1e-6), '; mouth verts', len(V), 'eye verts', len(EV), 'lid verts', len(LV), '; pupil half-angle', PUPIL, 'lids open at', OPEN)


def face_check(arm, mesh, k):
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_WORKBENCH'; scene.display.shading.light = 'STUDIO'; scene.display.shading.color_type = 'TEXTURE'
    scene.render.resolution_x = 800; scene.render.resolution_y = 700
    for m in bpy.data.materials:          # (so the flat-coloured parts show their colour in this preview)
        b = m.node_tree.nodes.get('Principled BSDF') if m.node_tree else None
        if b and not b.inputs['Base Color'].links:
            m.diffuse_color = b.inputs['Base Color'].default_value
    cam = scene.camera
    if cam is None:
        cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); scene.collection.objects.link(cam); scene.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = .62 * k

    def setk(laugh=0.0, up_edge=114.0, lo_edge=-84.0, look=(0, 0)):
        for o in bpy.data.objects:
            if o.type == 'MESH' and o.data.shape_keys:
                for kb in o.data.shape_keys.key_blocks[1:]:
                    kb.value = laugh if kb.name == 'Laugh' else 0.0
        for pb in arm.pose.bones:
            if pb.name[:-1] in ('LidUp', 'LidLo', 'Eye'):
                pb.rotation_mode = 'XYZ'
                pb.rotation_euler = (math.radians(up_edge - 114), 0, 0) if pb.name.startswith('LidUp') else (math.radians(lo_edge + 84), 0, 0) if pb.name.startswith('LidLo') else (math.radians(look[1]), 0, math.radians(look[0]))
        bpy.context.view_layer.update()

    def shots(tag, views):
        for name, d in views:
            dv = Vector(d).normalized(); cam.location = Vector((0, 0, 1.52 * k)) + dv * 6
            cam.rotation_euler = (-dv).to_track_quat('-Z', 'Y').to_euler()
            for mode in ('TEXTURE', 'SINGLE'):
                scene.display.shading.color_type = mode
                scene.render.filepath = '%s/face_%s_%s_%s.png' % (check_dir, tag, name, mode[:3]); bpy.ops.render.render(write_still=True)
    allv = (('front', (0, -1, 0)), ('q', (.7, -1, .1)), ('side', (1, -.15, 0)), ('low', (.3, -1, -.5)), ('top', (.3, -1, .6)))
    setk(); shots('rest', allv)
    setk(laugh=.5, up_edge=55, lo_edge=-38); shots('half', allv[:2])
    setk(laugh=1, up_edge=11, lo_edge=9); shots('laugh', allv)
    scene.display.shading.show_backface_culling = True       # (as the game draws it: single-sided skin)
    shots('cull', (('lowside', (1, -.55, -.45)), ('under', (.15, -1, -.9)), ('side', (1, -.25, -.1)), ('lowq', (.6, -1, -.6))))
    setk(laugh=.5, up_edge=11, lo_edge=9); shots('cullhalf', (('lowside', (1, -.55, -.45)), ('under', (.15, -1, -.9))))
    setk(laugh=1, up_edge=11, lo_edge=9)
    scene.display.shading.show_backface_culling = False
    setk(up_edge=-11, lo_edge=-13); shots('blink', allv[:3])
    setk(up_edge=40, lo_edge=-50); shots('halfblink', allv[:2])
    setk(look=(21, 0)); shots('lookA', allv[:2])
    setk(look=(-21, 0)); shots('lookB', allv[:2])
    setk(look=(0, 21)); shots('lookC', allv[:2])
    setk()


def body():
    arm, mesh = load()
    fix_weights(mesh, arm)
    aim_hands(arm)
    k, m = fit(arm, mesh)
    if check_dir:
        check(arm, mesh)
    mesh.data.transform(m); arm.data.transform(m)
    mesh.data.update(); bpy.context.view_layer.update()
    arm.name = 'Rig'; mesh.name = 'Body'
    build_face(arm, mesh, k)
    if check_dir:
        face_check(arm, mesh, k)
    export(out_dir + '/naifrog.glb')
    print('BODY tris', tris(mesh.data), 'scale', round(k, 4))
    for n in ('Hips', 'UpperL', 'ForeL', 'HandL', 'MiddleL1', 'LegL', 'ShinL', 'FootL', 'ToeL', 'Head'):
        print('  ', n, tuple(round(c, 3) for c in arm.data.bones[n].head_local))
    return k


def viewarm():
    """The frog's own right arm for the first-person rig: cut square across the upper arm just outside the armpit,
    then carried on back as a plain sleeve well past where a shoulder would be, so its end is never in the picture.
    Same skin, same texture, smooth normals; drawn two-sided."""
    arm, mesh = load()
    fix_weights(mesh, arm)
    aim_hands(arm)
    k, m = fit(arm, mesh)
    me = mesh.data
    vg = mesh.vertex_groups
    own = {g.index for g in vg if g.name.endswith('L') or (g.name[-1].isdigit() and g.name[-2] == 'L')}
    own = {i for i in own if any(vg[i].name.startswith(p) for p in ['Upper', 'Fore', 'Hand'] + FINGERS)}
    upper = vg['UpperL']
    sh = arm.data.bones['UpperL'].head_local.copy(); elbow = arm.data.bones['ForeL'].head_local.copy()
    axis = (elbow - sh).normalized()
    cut = sh + axis * (elbow - sh).length * .38
    hand = arm.data.bones['HandL'].head_local.copy()
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=cut, plane_no=-axis, clear_outer=True)
    isl = islands_of(bm)
    keep = min(isl, key=lambda i: min((v.co - hand).length for v in i))
    bmesh.ops.delete(bm, geom=[v for i in isl if i is not keep for v in i], context='VERTS')
    uv = bm.loops.layers.uv.active; dl = bm.verts.layers.deform.active
    rim = [e for e in bm.edges if e.is_boundary]
    ref = rim[0].link_loops[0][uv].uv.copy()
    old_faces = set(bm.faces)
    ext = bmesh.ops.extrude_edge_only(bm, edges=rim)
    new_verts = [g for g in ext['geom'] if isinstance(g, bmesh.types.BMVert)]
    sleeve = (elbow - sh).length * 3.2
    centre = sum((v.co for v in new_verts), Vector()) / len(new_verts)
    for v in new_verts:
        v.co = centre + (v.co - centre) * 1.04 - axis * sleeve
        v[dl].clear(); v[dl][upper.index] = 1.0
    end = [e for e in bm.edges if e.is_boundary]
    bmesh.ops.holes_fill(bm, edges=end, sides=0)
    for f in bm.faces:
        f.smooth = True
        if f not in old_faces:
            for l in f.loops:
                l[uv].uv = ref
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(me); bm.free(); me.update()
    print('SLEEVE rim edges', len(rim), 'length', round(sleeve * k, 3), 'verts', len(me.vertices))
    # the removed torso must not pull on the arm
    for v in me.vertices:
        lost = [g.group for g in v.groups if g.group not in own]
        for gi in lost:
            vg[gi].remove([v.index])
        s = sum(g.weight for g in v.groups)
        if s < .01:
            upper.add([v.index], 1.0, 'REPLACE')
        else:
            for g in v.groups:
                g.weight /= s
    for mat in me.materials:
        mat.use_backface_culling = False
    turn = Matrix.Rotation(math.pi, 4, 'Z')
    mesh.data.transform(turn @ m); arm.data.transform(turn @ m)
    for b in arm.data.bones:      # it stays a right arm; the first-person rig drives ...R
        n = b.name
        if n.endswith('L'):
            b.name = n[:-1] + 'tmpR'
        elif len(n) > 2 and n[-1].isdigit() and n[-2] == 'L':
            b.name = n[:-2] + 'tmpR' + n[-1]
        elif n.endswith('R'):
            b.name = n[:-1] + 'tmpL'
        elif len(n) > 2 and n[-1].isdigit() and n[-2] == 'R':
            b.name = n[:-2] + 'tmpL' + n[-1]
    for b in arm.data.bones:
        b.name = b.name.replace('tmp', '')
    mesh.data.update(); bpy.context.view_layer.update()
    arm.name = 'Rig'; mesh.name = 'Arm'
    export(out_dir + '/naifrog_viewarm.glb')
    print('VIEWARM tris', tris(me))
    for n in ('UpperR', 'ForeR', 'HandR', 'MiddleR1'):
        print('  ', n, tuple(round(c, 3) for c in arm.data.bones[n].head_local))


def check(arm, mesh):
    """Stress poses on the fixed weights, rendered flat: thighs swung apart fore and aft, arms down, a deep knee bend."""
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'; scene.display.shading.color_type = 'TEXTURE'
    scene.render.resolution_x = 800; scene.render.resolution_y = 800
    cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); scene.collection.objects.link(cam); scene.camera = cam
    cd.type = 'ORTHO'; cd.ortho_scale = 2.3

    def shot(name, d):
        d = Vector(d).normalized()
        cam.location = Vector((0, 0, .85)) + d * 6
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        scene.render.filepath = check_dir + '/' + name + '.png'
        bpy.ops.render.render(write_still=True)

    def turn(name, axis, angle):
        """Rotate a bone about a model-space axis through its head."""
        pb = arm.pose.bones[name]
        bpy.context.view_layer.update()
        mat = pb.matrix.copy(); head = mat.to_translation()
        rot = Matrix.Translation(head) @ Matrix.Rotation(angle, 4, Vector(axis)) @ Matrix.Translation(-head)
        pb.matrix = rot @ mat
        bpy.context.view_layer.update()

    shot('bind_front', (0, -1, 0)); shot('bind_side', (1, 0, 0))
    turn('LegR', (1, 0, 0), -.6); turn('LegL', (1, 0, 0), .5)
    turn('ShinL', (1, 0, 0), -.9)
    turn('UpperR', (0, 1, 0), 1.0); turn('UpperL', (0, 1, 0), -1.0)
    shot('stride_front', (.35, -1, .15)); shot('stride_side', (1, 0, 0)); shot('stride_back', (-.4, 1, .2))
    cd.ortho_scale = 1.0
    for name, d in (('pit_front', (0, -1, 0)), ('pit_back', (0, 1, 0)), ('pit_q', (-.6, -1, .1)), ('pit_low', (-.3, -1, -.7))):
        dv = Vector(d).normalized(); cam.location = Vector((-.36, 0, 1.08)) + dv * 6
        cam.rotation_euler = (-dv).to_track_quat('-Z', 'Y').to_euler()
        for mode in ('TEXTURE', 'SINGLE'):
            scene.display.shading.color_type = mode; scene.render.filepath = check_dir + '/' + name + '_' + mode + '.png'; bpy.ops.render.render(write_still=True)
    scene.display.shading.color_type = 'TEXTURE'; cd.ortho_scale = 2.3
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


body()
viewarm()
