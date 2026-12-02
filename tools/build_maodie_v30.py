"""V30 耄耋: rebuilt from the user's model example screenshots and concept photo.

Run:  blender -b --factory-startup --python tools/build_maodie_v30.py -- [preview|full] [out_prefix]
Blender coordinates: Z up, cat faces -Y, left side is -X (same as the V18/V28 rig).
The face is the user's 耄耋概念图.png projected from the front; the rest of the
coat is procedural tabby calibrated to the photo.  Full stage writes
art_source/maodie_v30.blend and assets/models/compare_v30/maodie.glb only.
"""
import sys, os, math
import numpy as np
import bpy, bmesh

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sdf_v30 as S
import preview_v30 as PV

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
STAGE = ARGS[0] if ARGS else "preview"
PREFIX = ARGS[1] if len(ARGS) > 1 else os.path.join(HERE, "..", "captures", "v30_cat")
ROOT = os.path.abspath(os.path.join(HERE, ".."))
WORK = os.path.abspath(os.path.join(ROOT, ".."))
PHOTO = os.path.join(WORK, "耄耋概念图.png")

# ------------------------------------------------------------------ anatomy
HEAD_C = np.array([0.0, -0.10, 1.44])
HEAD_R = (0.36, 0.31, 0.30)
EYE_Z, EYE_X = 1.53, 0.16
NOSE_Z = 1.35
MOUTH_Z = 1.268
# V32 slimmer cat: forelegs stand in front of a narrower chest
SHOULDER = lambda s: (s * 0.17, -0.18, 0.95)
ELBOW = lambda s: (s * 0.18, -0.31, 0.55)
WRIST = lambda s: (s * 0.17, -0.36, 0.12)
TOE = lambda s: (s * 0.17, -0.49, 0.05)
HIP = lambda s: (s * 0.23, 0.25, 0.34)
# hind feet stay clear of the front paws so a raised paw does not pull them along
FOOT = lambda s: (s * 0.27, -0.03, 0.05)
# The tail wraps forward but stays clear of the hind foot and the right front paw,
# so neither drags it along when they move.
TAIL = [(0.0, 0.62, 0.14), (0.19, 0.69, 0.08), (0.45, 0.54, 0.06), (0.56, 0.18, 0.055),
        (0.49, -0.14, 0.055), (0.43, -0.30, 0.065), (0.39, -0.41, 0.09)]
TAIL_R = [0.075, 0.070, 0.066, 0.062, 0.058, 0.054, 0.046]


# ------------------------------------------------------------------ noise
def _hash(ix, iy, iz, seed):
    h = (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791) ^ (seed * 2654435761)
    h = (h ^ (h >> 13)) * 1274126177
    return ((h ^ (h >> 16)) & 0xFFFF).astype(np.float32) / 32767.5 - 1.0


def vnoise(P, scale, seed=0):
    Q = P.astype(np.float64) * scale
    i = np.floor(Q).astype(np.int64)
    f = (Q - i).astype(np.float32)
    u = f * f * (3 - 2 * f)
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (u[:, 0] if dx else 1 - u[:, 0]) * (u[:, 1] if dy else 1 - u[:, 1]) * (u[:, 2] if dz else 1 - u[:, 2])
                out = out + w * _hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed)
    return out


def fbm(P, scale, octaves=3, seed=0):
    a, s, out, norm = 1.0, scale, 0.0, 0.0
    for o in range(octaves):
        out = out + a * vnoise(P, s, seed + o)
        norm += a
        a *= 0.5
        s *= 2.03
    return out / norm


# ------------------------------------------------------------------ parts
def head(P):
    d = S.ellipsoid(P, HEAD_C, HEAD_R)
    # flatter crown, fuller cheeks
    d = S.smin(d, S.ellipsoid(P, HEAD_C + [0, -0.05, -0.07], (0.40, 0.27, 0.22)), 0.08)
    for s in (-1, 1):
        # cheek fluff and whisker pads
        d = S.smin(d, S.ellipsoid(P, (s * 0.23, -0.24, 1.34), (0.13, 0.12, 0.11)), 0.08)
        d = S.smin(d, S.ellipsoid(P, (s * 0.055, -0.38, 1.31), (0.07, 0.055, 0.052)), 0.05)
        # slight eye bulge under the projected photo
        d = S.smin(d, S.sphere(P, (s * EYE_X, -0.31, EYE_Z), 0.085), 0.05)
        # folded ears lying on the crown
        R = S.rot("z", -s * 25) @ S.rot("x", 60)
        d = S.smin(d, S.ellipsoid(P, (s * 0.195, -0.25, 1.64), (0.105, 0.04, 0.08), R), 0.03)
    d = S.smin(d, S.ellipsoid(P, (0, -0.37, 1.43), (0.06, 0.09, 0.075)), 0.05)   # nose bridge
    d = S.smin(d, S.ellipsoid(P, (0, -0.432, NOSE_Z + 0.01), (0.040, 0.035, 0.030)), 0.02)  # nose
    d = S.smin(d, S.ellipsoid(P, (0, -0.33, 1.205), (0.058, 0.06, 0.042)), 0.045)    # chin
    return d


def torso(P):
    d = S.ellipsoid(P, (0, -0.08, 0.78), (0.32, 0.27, 0.41))          # chest / bib
    d = S.smin(d, S.ellipsoid(P, (0, 0.16, 0.52), (0.33, 0.40, 0.42)), 0.14)   # belly
    d = S.smin(d, S.round_cone(P, (0, 0.0, 0.98), (0, 0.26, 0.70), 0.25, 0.27), 0.12)  # sloping back
    d = S.smin(d, S.ellipsoid(P, (0, 0.38, 0.30), (0.30, 0.25, 0.29)), 0.12)   # rump
    d = S.smin(d, S.round_cone(P, (0, -0.02, 0.95), (0, -0.08, 1.26), 0.26, 0.26), 0.10)  # neck
    d = S.smin(d, S.ellipsoid(P, (0, -0.15, 1.13), (0.27, 0.18, 0.13)), 0.08)  # ruff under the chin
    return d


def upper_leg(s):
    return lambda P: S.round_cone(P, SHOULDER(s), ELBOW(s), 0.115, 0.10)


def fore_leg(s):
    return lambda P: S.round_cone(P, ELBOW(s), WRIST(s), 0.095, 0.082)


def paw(s):
    def f(P):
        w, t = np.array(WRIST(s)), np.array(TOE(s))
        d = S.ellipsoid(P, (w + t) / 2 + [0, 0, -0.01], (0.085, 0.11, 0.05))
        d = S.smin(d, S.round_cone(P, w, (w + t) / 2, 0.078, 0.065), 0.03)
        for k in (-1.5, -0.5, 0.5, 1.5):  # toe beans
            d = S.smin(d, S.sphere(P, t + [k * 0.03 * s, 0.01 + abs(k) * 0.01, -0.012], 0.027), 0.02)
        return d
    return f


def hind(s):
    def f(P):
        d = S.ellipsoid(P, (s * 0.23, 0.25, 0.27), (0.18, 0.29, 0.25))   # haunch
        foot = S.ellipsoid(P, FOOT(s), (0.062, 0.14, 0.04))
        return S.smin(d, foot, 0.08)
    return f


def tail(P):
    return S.chain(P, TAIL, TAIL_R, 0.03)


PARTS = {
    "Head": head, "Torso": torso,
    "UpperL": upper_leg(-1), "UpperR": upper_leg(1),
    "ForeL": fore_leg(-1), "ForeR": fore_leg(1),
    "HandL": paw(-1), "HandR": paw(1),
    "LegL": hind(-1), "LegR": hind(1),
    "Tail": tail,
}


def field(P, fur=True):
    d = S.smin(PARTS["Torso"](P), PARTS["Head"](P), 0.10)
    for s in "LR":
        d = S.smin(d, PARTS["Leg" + s](P), 0.10)
        leg = S.smin(PARTS["Upper" + s](P), PARTS["Fore" + s](P), 0.03)
        leg = S.smin(leg, PARTS["Hand" + s](P), 0.03)
        d = S.smin(d, leg, 0.07)
    d = S.smin(d, PARTS["Tail"](P), 0.05)
    if fur:
        # soft clumps like the scanned reference; weaker on the face
        near = np.abs(d) < 0.05
        if near.any():
            Q = P[near]
            face = S.smoothstep(-0.30, -0.42, Q[:, 1]) * S.smoothstep(1.12, 1.2, Q[:, 2])
            d[near] += (fbm(Q, 22, 2, 7) * 0.0055 + vnoise(Q, 60, 3) * 0.0018) * (1 - 0.8 * face)
    return d


# -------------------------------------------------------------- photo face
def photo_uv(P):
    """Front projection calibrated on the photo's eyes (188,125)/(305,122)."""
    W, H = 517.0, 645.0
    k = (305 - 188) / (2 * EYE_X)
    u = 246.5 + P[:, 0] * k
    v = 123.5 + (EYE_Z - P[:, 2]) * k
    return np.stack([u / W, 1 - v / H], 1)


def face_mask(P, N):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    m = S.smoothstep(0.38, 0.78, -N[:, 1])
    m *= S.smoothstep(1.10, 1.24, z) * S.smoothstep(1.80, 1.72, z)
    m *= S.smoothstep(0.40, 0.30, np.abs(x)) * (y < -0.12)
    return m


def photo_palette():
    img = bpy.data.images.load(PHOTO, check_existing=True)
    w, h = img.size
    px = np.array(img.pixels[:], np.float32).reshape(h, w, 4)[::-1, :, :3]  # top row first

    def patch(u0, v0, u1, v1):
        return np.median(px[v0:v1, u0:u1].reshape(-1, 3), 0)
    # pixel values are sRGB-encoded; convert to linear for vertex colours
    lin = lambda c: np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4).astype(np.float32)
    cheek = lin(patch(120, 200, 165, 245))
    forehead = lin(patch(220, 55, 275, 95))
    chin = lin(patch(225, 245, 275, 270))
    return img, cheek, forehead, chin


def coat_colours(P, N, pal):
    _, cheek, forehead, chin = pal
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    base = np.clip(cheek * np.array([1.0, 0.90, 0.80], np.float32), 0, 1)
    dark = forehead * np.array([0.62, 0.5, 0.4], np.float32)
    cream = np.clip(chin * 1.05, 0, 1)
    c = np.tile(base, (len(P), 1))
    w = S.part_weights(P, PARTS, 0.03)
    n1 = fbm(P, 6, 3, 11)
    theta = np.arctan2(x, -(y - 0.10))
    body_st = np.sin(theta * 13.0 + n1 * 3.0 + z * 4.0)
    ring_z = np.sin(z * 42 + n1 * 2.5)
    tail_st = np.sin(theta * 15 + n1 * 2.0)
    crown = np.sin(x * 46 + n1 * 2.0) * S.smoothstep(1.55, 1.7, z)
    st = (body_st * (w["Torso"] + w["LegL"] + w["LegR"]) + ring_z * (w["UpperL"] + w["UpperR"] + w["ForeL"] + w["ForeR"])
          + tail_st * w["Tail"] + crown * w["Head"])
    back = S.smoothstep(-0.05, 0.35, y) + S.smoothstep(0.6, 0.95, N[:, 2]) * 0.4
    c = S.mix(c, dark, S.smoothstep(0.35, 0.95, st) * (0.6 + 0.3 * np.clip(back, 0, 1)))
    c = S.mix(c, base * 0.85, np.clip(back, 0, 1) * 0.25)
    # cream bib, belly, paws, muzzle underside
    bib = S.smoothstep(0.1, 0.6, -N[:, 1]) * S.smoothstep(1.18, 1.0, z) * S.smoothstep(0.30, 0.12, np.abs(x)) * (y < 0)
    paws = w["HandL"] + w["HandR"]
    c = S.mix(c, cream, np.clip(bib * 0.75 + paws * 0.6, 0, 1))
    c *= (1 + fbm(P, 30, 2, 5) * 0.06)[:, None]
    return np.clip(c, 0, 1)


# --------------------------------------------------------------- hiss mouth
MOUTH_W, MOUTH_H = 0.07, 0.03


def inside_mouth(x, z):
    return (x / MOUTH_W) ** 2 + ((z - MOUTH_Z) / MOUTH_H) ** 2 < 1


def outline_points(n=240):
    a = np.linspace(0, 2 * math.pi, n, endpoint=False)
    xz = np.stack([MOUTH_W * np.cos(a), MOUTH_Z + MOUTH_H * np.sin(a)], 1)
    return S.hit_from_front(xz.astype(np.float32), lambda Q: field(Q, False))


def jaw_offset(P, inner=False):
    """CatExpression: jaw drops, upper lip lifts, muzzle widens slightly."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    off = np.zeros_like(P)
    front = np.ones_like(y) if inner else S.smoothstep(-0.22, -0.32, y)
    r = np.sqrt((x / 1.25) ** 2 + (z - MOUTH_Z + 0.03) ** 2)
    jaw = front * S.smoothstep(MOUTH_Z + 0.004, MOUTH_Z - 0.01, z) * S.smoothstep(0.15, 0.06, r)
    off += jaw[:, None] * np.array([0, 0.012, -0.085])
    lip = front * S.smoothstep(MOUTH_Z - 0.004, MOUTH_Z + 0.01, z) * S.smoothstep(0.10, 0.04, np.sqrt((x / 1.3) ** 2 + (z - MOUTH_Z) ** 2))
    off += lip[:, None] * np.array([0, 0.006, 0.020])
    side = S.smoothstep(0.03, 0.07, np.abs(x)) * (jaw + lip)
    off[:, 0] += np.sign(x) * side * 0.012
    return off


def split_mouth(body, outline3):
    bm = bmesh.new()
    bm.from_mesh(body.data)
    # Faces whose centre lies in the mouth ellipse; patch and opening share
    # exactly the same border, so the closed face stays seamless.
    bm.faces.ensure_lookup_table()
    cen = np.array([f.calc_center_median()[:] for f in bm.faces], np.float32)
    ins = inside_mouth(cen[:, 0], cen[:, 2]) & (cen[:, 1] < -0.3)
    in_idx = set(np.nonzero(ins)[0].tolist())
    bm.free()
    patch = body.copy()
    patch.data = body.data.copy()
    patch.name = patch.data.name = "OpenCatMuzzle"
    bpy.context.scene.collection.objects.link(patch)
    for obj, keep_inside in ((body, False), (patch, True)):
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.faces.ensure_lookup_table()
        kill = [f for f in bm.faces if (f.index in in_idx) != keep_inside]
        bmesh.ops.delete(bm, geom=kill, context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bm.to_mesh(obj.data)
        bm.free()
    return patch


def build_cavity(outline3, material):
    ol = outline3[::4]
    n = len(ol)
    centre = ol.mean(0)
    rings = [ol + (ol - centre) * 0.10 + [0, 0.022, 0]]
    for t, depth in ((0.2, 0.03), (0.5, 0.07), (0.8, 0.10)):
        rings.append(ol + (centre - ol) * t + [0, depth, 0])
    verts = np.concatenate(rings + [[centre + [0, 0.12, 0]]]).astype(np.float32)
    faces = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i)
             for k in range(len(rings) - 1) for i in range(n)]
    c, last = len(verts) - 1, (len(rings) - 1) * n
    faces += [(last + i, last + (i + 1) % n, c) for i in range(n)]
    obj = S.mesh_object("LaughCatCavity", verts, faces, material)
    if np.mean([p.normal.y for p in obj.data.polygons]) > 0:
        obj.data.flip_normals()
    return obj


def fang(name, base, down, material):
    """Small conical fang pointing along `down`."""
    pts = [np.array(base) + np.array(down) * t for t in np.linspace(0, 1, 6)]
    return S.tube(name, pts, list(np.linspace(0.011, 0.0015, 6)), material, segs=10)


def build_whiskers(material):
    out = []
    for s in (-1, 1):
        root = np.array([s * 0.075, -0.43, 1.30])
        for i in range(7):
            a = (i - 3) * 0.055
            pts = []
            for t in np.linspace(0, 1, 9):
                pts.append(root + [s * (0.02 + t * 0.52), -0.02 + t * 0.12 - abs(a) * t * 0.3,
                                   a * 0.4 + t * a * 1.3 - 0.13 * t * t])
            out.append(S.tube("Whisker", pts, list(np.linspace(0.0022, 0.0008, 9)), material, segs=6, caps=False))
        for i in range(2):
            root = np.array([s * (EYE_X + 0.02 + i * 0.03), -0.36, EYE_Z + 0.07])
            pts = [root + [s * t * 0.10, -t * 0.03, t * 0.17 - t * t * 0.03] for t in np.linspace(0, 1, 7)]
            out.append(S.tube("Brow whisker", pts, list(np.linspace(0.0025, 0.001, 7)), material, segs=6, caps=False))
    return out


# ------------------------------------------------------------------ rigging
BONES = [("Root", None, (0, 0, 0), (0, 0, 0.7)), ("Spine", "Root", (0, 0, 1.0), (0, 0, 1.8))]
for _s, _n in ((-1, "L"), (1, "R")):
    BONES += [
        ("Upper" + _n, "Root", SHOULDER(_s), ELBOW(_s)),
        ("Fore" + _n, "Upper" + _n, ELBOW(_s), WRIST(_s)),
        ("Hand" + _n, "Fore" + _n, WRIST(_s), TOE(_s)),
        ("Leg" + _n, "Root", HIP(_s), FOOT(_s)),
    ]
BONES.append(("Tail", "Root", TAIL[0], TAIL[2]))


def body_weights(P):
    # Chest skin stays with the torso; the upper leg is mostly buried in the bib.
    parts = dict(PARTS)
    for k in ("UpperL", "UpperR"):
        parts[k] = (lambda f: (lambda Q: f(Q) + 0.03))(PARTS[k])
    w = S.part_weights(P, parts, 0.018)
    head_w = w.pop("Head")
    torso_w = w.pop("Torso")
    up = S.smoothstep(1.02, 1.22, P[:, 2])
    w["Spine"] = head_w + torso_w * up
    w["Root"] = torso_w * (1 - up)
    return w


# --------------------------------------------------------------- texturing
def bake_coat(obj, pal, size, with_photo=True):
    """Bake the procedural coat (+ projected photo) and a fur normal map."""
    img_photo = pal[0]
    S.smart_uv(obj)
    me = obj.data
    P = S.verts_np(obj)
    # photo projection UVs
    uvl = me.uv_layers.new(name="PhotoUV")
    me.uv_layers.active = me.uv_layers[0]
    loops_v = np.empty(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", loops_v)
    uv = photo_uv(P)[loops_v]
    uvl.data.foreach_set("uv", uv.astype(np.float32).ravel())
    albedo = bpy.data.images.new(obj.name + " albedo", size, size, alpha=False)
    normal = bpy.data.images.new(obj.name + " normal", size, size, alpha=False)
    normal.colorspace_settings.name = "Non-Color"

    mat = bpy.data.materials.new("bake")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    coat = nt.nodes.new("ShaderNodeVertexColor"); coat.layer_name = "SkinColour"
    mask = nt.nodes.new("ShaderNodeVertexColor"); mask.layer_name = "FaceMask"
    uvn = nt.nodes.new("ShaderNodeUVMap"); uvn.uv_map = "PhotoUV"
    ph = nt.nodes.new("ShaderNodeTexImage"); ph.image = img_photo; ph.extension = "EXTEND"
    nt.links.new(uvn.outputs["UV"], ph.inputs["Vector"])
    # fine hair streaks multiply the coat colour
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mapn = nt.nodes.new("ShaderNodeMapping"); mapn.inputs["Scale"].default_value = (1.0, 1.0, 5.0)
    nt.links.new(tc.outputs["Object"], mapn.inputs["Vector"])
    streak = nt.nodes.new("ShaderNodeTexNoise"); streak.inputs["Scale"].default_value = 160; streak.inputs["Detail"].default_value = 6
    nt.links.new(mapn.outputs["Vector"], streak.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeMapRange")
    ramp.inputs["From Min"].default_value = 0.3; ramp.inputs["From Max"].default_value = 0.7
    ramp.inputs["To Min"].default_value = 0.86; ramp.inputs["To Max"].default_value = 1.08
    nt.links.new(streak.outputs["Fac"], ramp.inputs["Value"])
    mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"
    mul.inputs["Factor"].default_value = 1.0
    nt.links.new(coat.outputs["Color"], mul.inputs[6])
    nt.links.new(ramp.outputs["Result"], mul.inputs[7])
    mixp = nt.nodes.new("ShaderNodeMix"); mixp.data_type = "RGBA"
    nt.links.new(mask.outputs["Color"], mixp.inputs["Factor"])
    nt.links.new(mul.outputs[2], mixp.inputs[6])
    nt.links.new(ph.outputs["Color"], mixp.inputs[7])
    em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(mixp.outputs[2] if with_photo else mul.outputs[2], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    target = nt.nodes.new("ShaderNodeTexImage"); target.image = albedo
    nt.nodes.active = target
    me.materials.clear()
    me.materials.append(mat)
    S._bake(obj, "EMIT")
    # fur normal: streaky bump, softer over the photo face
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.35
    nt.links.new(streak.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    target.image = normal
    sc = bpy.context.scene
    sc.render.bake.normal_space = "TANGENT"
    S._bake(obj, "NORMAL")
    me.materials.clear()
    bpy.data.materials.remove(mat)
    me.uv_layers.remove(me.uv_layers["PhotoUV"])
    for img in (albedo, normal):
        S.pack(img)
    final = S.principled("V31 tabby fur baked", rough=0.82, image=albedo, normal_image=normal, spec=0.25)
    me.materials.append(final)
    for a in ("SkinColour", "FaceMask"):
        if a in me.color_attributes:
            me.color_attributes.remove(me.color_attributes[a])
    return final


def colourise(obj, pal):
    P, N = S.verts_np(obj), S.normals_np(obj)
    S.set_colours(obj, coat_colours(P, N, pal))
    m = face_mask(P, N)
    S.set_colours(obj, np.stack([m, m, m], 1), "FaceMask")
    obj.data.color_attributes.active_color = obj.data.color_attributes["SkinColour"]


def preview_material(obj, pal):
    """Fast preview without baking: coat colour plus projected photo."""
    me = obj.data
    P = S.verts_np(obj)
    uvl = me.uv_layers.new(name="PhotoUV")
    loops_v = np.empty(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", loops_v)
    uvl.data.foreach_set("uv", photo_uv(P)[loops_v].astype(np.float32).ravel())
    mat = bpy.data.materials.new("preview coat")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.8
    coat = nt.nodes.new("ShaderNodeVertexColor"); coat.layer_name = "SkinColour"
    mask = nt.nodes.new("ShaderNodeVertexColor"); mask.layer_name = "FaceMask"
    uvn = nt.nodes.new("ShaderNodeUVMap"); uvn.uv_map = "PhotoUV"
    ph = nt.nodes.new("ShaderNodeTexImage"); ph.image = pal[0]; ph.extension = "EXTEND"
    nt.links.new(uvn.outputs["UV"], ph.inputs["Vector"])
    mixp = nt.nodes.new("ShaderNodeMix"); mixp.data_type = "RGBA"
    nt.links.new(mask.outputs["Color"], mixp.inputs["Factor"])
    nt.links.new(coat.outputs["Color"], mixp.inputs[6])
    nt.links.new(ph.outputs["Color"], mixp.inputs[7])
    nt.links.new(mixp.outputs[2], bsdf.inputs["Base Color"])
    me.materials.append(mat)


def keep_normals(obj):
    P = S.verts_np(obj)
    e = 0.004
    f = lambda Q: field(Q, False)
    g = np.stack([f(P + np.array(d, np.float32)) - f(P - np.array(d, np.float32))
                  for d in ((e, 0, 0), (0, e, 0), (0, 0, e))], 1)
    g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-8)
    obj.data.normals_split_custom_set_from_vertices([tuple(n) for n in g])


def add_key(obj, name="CatExpression", inner=False):
    P = S.verts_np(obj)
    obj.shape_key_add(name="Basis")
    k = obj.shape_key_add(name=name)
    k.data.foreach_set("co", (P + jaw_offset(P, inner)).astype(np.float32).ravel())
    return k


def build_buff_fur(body, rig, count=6500, seed=31, weight_fn=None):
    """BuffFur: short raised tufts over the coat, shown only while 手纸 empowers the
    cat (cat_feedback.gd toggles it; the first-person arm copy comes from the same mesh)."""
    me = body.data
    rng = np.random.default_rng(seed)
    me.calc_loop_triangles()
    n = len(me.loop_triangles)
    tv = np.empty(n * 3, np.int64); me.loop_triangles.foreach_get("vertices", tv); tv = tv.reshape(n, 3)
    tl = np.empty(n * 3, np.int64); me.loop_triangles.foreach_get("loops", tl); tl = tl.reshape(n, 3)
    uv_all = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv_all)
    uv_all = uv_all.reshape(-1, 2)
    V = S.verts_np(body)
    A, B, C = V[tv[:, 0]], V[tv[:, 1]], V[tv[:, 2]]
    cr = np.cross(B - A, C - A)
    area = np.linalg.norm(cr, axis=1) * 0.5
    nrm = cr / np.maximum(2 * area[:, None], 1e-9)
    cen = (A + B + C) / 3
    # no tufts over the photo face or under the paws
    ok = (face_mask(cen, nrm) < 0.2) & (nrm[:, 2] > -0.6)
    prob = area * ok
    prob /= prob.sum()
    pick = rng.choice(n, count, p=prob)
    r1, r2 = np.sqrt(rng.random(count)), rng.random(count)
    w0, w1, w2 = 1 - r1, r1 * (1 - r2), r1 * r2
    bary = lambda X: X[0] * w0[:, None] + X[1] * w1[:, None] + X[2] * w2[:, None]
    root = bary((A[pick], B[pick], C[pick]))
    uv = bary((uv_all[tl[pick, 0]], uv_all[tl[pick, 1]], uv_all[tl[pick, 2]]))
    nr = nrm[pick]
    tang = np.cross(nr, rng.normal(size=(count, 3)))
    tang /= np.linalg.norm(tang, axis=1, keepdims=True)
    length = rng.uniform(0.035, 0.058, count)
    tip = root + nr * length[:, None] + rng.normal(scale=0.012, size=(count, 3)) + np.array([0, 0.01, -0.008])
    verts = np.empty((count * 3, 3), np.float32)
    verts[0::3] = root - tang * 0.011 - nr * 0.004
    verts[1::3] = root + tang * 0.011 - nr * 0.004
    verts[2::3] = tip
    mat = body.data.materials[0].copy()
    mat.name = "V31 raised fur baked"
    mat.use_backface_culling = False
    obj = S.mesh_object("BuffFur", verts, [(3 * i, 3 * i + 1, 3 * i + 2) for i in range(count)], mat)
    uvl = obj.data.uv_layers.new(name="UVMap")
    uvl.data.foreach_set("uv", np.repeat(uv, 3, 0).astype(np.float32).ravel())
    w = (weight_fn or body_weights)(root.astype(np.float32))
    S.skin(obj, rig, {k: np.repeat(v, 3) for k, v in w.items()})
    return obj


def build_view_arm(rig, pal):
    """First-person right foreleg. The third-person upper leg is buried in the bib,
    so the view arm is meshed from the same leg fields on their own, coloured by the
    same coat function and skinned to the same bones."""
    def arm_field(P):
        d = S.smin(PARTS["UpperR"](P), PARTS["ForeR"](P), 0.03)
        d = S.smin(d, PARTS["HandR"](P), 0.03)
        near = np.abs(d) < 0.05
        if near.any():
            Q = P[near]
            d[near] += fbm(Q, 22, 2, 7) * 0.0055 + vnoise(Q, 60, 3) * 0.0018
        return d
    arm = S.mesh_from_field("ViewArmR", arm_field, (0.03, -0.62, 0.02), (0.40, 0.03, 1.16), 0.005)
    S.relax(arm, 2, 0.4)
    S.decimate(arm, 9000)
    P, N = S.verts_np(arm), S.normals_np(arm)
    S.set_colours(arm, coat_colours(P, N, pal))
    z = np.zeros(len(P), np.float32)
    S.set_colours(arm, np.stack([z, z, z], 1), "FaceMask")
    arm.data.color_attributes.active_color = arm.data.color_attributes["SkinColour"]
    bake_coat(arm, pal, 1024, with_photo=False)
    arm_w = lambda Q: S.part_weights(Q, {k: PARTS[k] for k in ("UpperR", "ForeR", "HandR")}, 0.025)
    S.skin(arm, rig, arm_w(P))
    fur = build_buff_fur(arm, rig, count=900, seed=7, weight_fn=arm_w)
    fur.name = "ArmBuffFur"
    for o in (arm, fur):
        o.hide_render = True
    return arm, fur


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    full = STAGE != "preview"
    voxel = 0.0055 if full else 0.010
    body = S.mesh_from_field("CatSculpt", field, (-0.62, -0.68, -0.03), (0.68, 0.76, 1.85), voxel)
    S.relax(body, 2, 0.4)
    if full:
        S.decimate(body, 70000)
    pal = photo_palette()
    colourise(body, pal)
    # texture the whole surface first so the muzzle patch shares the body atlas
    if full:
        bake_coat(body, pal, 2048)
    else:
        preview_material(body, pal)

    outline3 = outline_points()
    patch = split_mouth(body, outline3)
    cavity = build_cavity(outline3, S.principled("Cat mouth mucosa", colour="#360C10", rough=0.6))
    enamel = S.principled("Cat enamel", colour="#F3EEE4", rough=0.35, spec=0.5)
    top = outline3[np.argmax(outline3[:, 2])]
    fangs = [fang("LaughCatTooth", top + [s * 0.045, 0.012, -0.004], (0, -0.004, -0.032), enamel) for s in (-1, 1)]
    bot = outline3[np.argmin(outline3[:, 2])]
    low_fangs = [fang("LaughCatLowerTooth", bot + [s * 0.035, 0.014, 0.004], (0, -0.003, 0.018), enamel) for s in (-1, 1)]
    tongue = S.uv_sphere("LaughCatTongue", bot + np.array([0, 0.05, 0.012], np.float32), np.array([0.042, 0.04, 0.012]),
                         S.principled("Cat tongue", colour="#C25E68", rough=0.5), seg=24, rings=12)
    whiskers = build_whiskers(S.principled("Ivory whisker", colour="#F4F0E6", rough=0.4))

    for obj in (body, patch):
        keep_normals(obj)
    rig = S.make_armature("ActorRig", BONES)
    for obj in (body, patch):
        S.skin(obj, rig, body_weights(S.verts_np(obj)))
    for o in [cavity, tongue] + fangs + low_fangs + whiskers:
        S.rigid_skin(o, rig, "Spine")
    for o in (body, patch):
        add_key(o)
    for o in (cavity, tongue) + tuple(low_fangs):
        add_key(o, inner=True)
    if full:
        fur = build_buff_fur(body, rig)
        fur.hide_render = True

    if full:
        blend = os.path.join(ROOT, "art_source", "maodie_v30.blend")
        glb = os.path.join(ROOT, "assets", "models", "maodie.glb") if STAGE == "runtime" else os.path.join(ROOT, "assets", "models", "compare_v30", "maodie.glb")
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        S.export_glb(glb, [rig] + meshes)
        bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
        tris = sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons)
        print("EXPORTED", glb, "tris", tris)
        if STAGE == "runtime":
            arm, arm_fur = build_view_arm(rig, pal)
            arm_glb = os.path.join(ROOT, "assets", "models", "compare_v30", "maodie_viewarm_v31.glb")
            S.export_glb(arm_glb, [rig, arm, arm_fur])
            print("EXPORTED", arm_glb, "tris", sum(len(p.vertices) - 2 for o in (arm, arm_fur) for p in o.data.polygons))

    hissing = [cavity, tongue] + fangs + low_fangs
    for o in hissing:
        o.hide_render = True
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and not o.name.startswith(("Whisker", "Brow")):
            print("OBJ", o.name, len(o.data.polygons), "hidden" if o.hide_render else "shown")
    PV.setup_scene()
    shots = PV.render_views(PREFIX, 0.85, 1.75)
    face = PV.render_views(PREFIX + "_face", 1.32, 0.42, views=(("front", 0), ("three", 35)))
    PV.montage(face, PREFIX + "_face.png", 2)
    refs = [os.path.join(WORK, f"耄耋模型例子截图{i}.png") for i in (1, 2, 3)] + [PHOTO]
    PV.montage(shots + refs, PREFIX + "_vs_ref.png", 4)
    for o in hissing:
        o.hide_render = False
    patch.hide_render = True
    for o in (body, cavity, tongue) + tuple(low_fangs):
        o.data.shape_keys.key_blocks["CatExpression"].value = 1.0
    hiss = PV.render_views(PREFIX + "_hiss", 1.2, 0.9, views=(("front", 0), ("three", 30)))
    PV.montage(hiss, PREFIX + "_hiss.png", 2)
    if full:
        for o in hissing:
            o.hide_render = True
        patch.hide_render = False
        for o in (body, cavity, tongue) + tuple(low_fangs):
            o.data.shape_keys.key_blocks["CatExpression"].value = 0.0
        fur.hide_render = False
        buff = PV.render_views(PREFIX + "_buff", 0.85, 1.75, views=(("three", 35), ("back", 160)))
        PV.montage(buff, PREFIX + "_buff.png", 2)


main()
