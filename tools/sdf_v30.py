"""V30 character modelling helpers, run inside Blender's Python.

Characters are described as signed distance fields (negative inside) built
from smooth unions of ellipsoids and round cones.  The field is sampled on a
grid, written as an OpenVDB level set and meshed by Blender, so the body is a
single continuous surface instead of separately joined primitives.  The same
per-part fields later produce the skin weights, which keeps the blend between
body parts identical to the blend used for the surface.
"""
import math, os, tempfile
import numpy as np
import bpy, bmesh
import openvdb
from mathutils import Vector


# ---------------------------------------------------------------- primitives
def _v(x):
    return np.asarray(x, dtype=np.float32)


def length(v):
    return np.sqrt((v * v).sum(-1))


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def rot(axis, deg):
    """Rotation matrix (3x3) about a principal axis."""
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    if axis == "x":
        return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], np.float32)
    if axis == "y":
        return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], np.float32)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], np.float32)


def ellipsoid(P, c, r, R=None):
    """Approximate ellipsoid distance.  R rotates the ellipsoid (local->world)."""
    q = P - _v(c)
    if R is not None:
        q = q @ R  # world -> local  (R orthonormal)
    r = _v(r)
    k0 = length(q / r)
    k1 = length(q / (r * r))
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def sphere(P, c, r):
    return length(P - _v(c)) - r


def round_cone(P, a, b, r1, r2):
    a, b = _v(a), _v(b)
    ba = b - a
    l2 = float(ba @ ba)
    rr = r1 - r2
    a2 = l2 - rr * rr
    il2 = 1.0 / l2
    pa = P - a
    y = pa @ ba
    z = y - l2
    x = pa * l2 - y[:, None] * ba
    x2 = (x * x).sum(-1)
    y2 = y * y * l2
    z2 = z * z * l2
    k = math.copysign(1.0, rr) * rr * rr * x2 if rr != 0 else np.zeros_like(x2)
    d3 = (np.sqrt(np.maximum(x2 * a2 * il2, 0)) + y * rr) * il2 - r1
    d1 = np.sqrt(x2 + z2) * il2 - r2
    d2 = np.sqrt(x2 + y2) * il2 - r1
    return np.where(np.sign(z) * a2 * z2 > k, d1, np.where(np.sign(y) * a2 * y2 < k, d2, d3))


def chain(P, pts, radii, k=0.0):
    """Smoothly joined round cones through a list of points."""
    d = None
    for i in range(len(pts) - 1):
        s = round_cone(P, pts[i], pts[i + 1], radii[i], radii[i + 1])
        d = s if d is None else smin(d, s, k)
    return d


def plane_cut(P, n, offset):
    """Half-space: negative on the side n points away from."""
    return P @ _v(n) - offset


# ------------------------------------------------------------------ sampling
def sample(field, lo, hi, voxel, chunk=24):
    lo, hi = np.array(lo, np.float64), np.array(hi, np.float64)
    n = np.ceil((hi - lo) / voxel).astype(int) + 1
    xs = (lo[0] + np.arange(n[0]) * voxel).astype(np.float32)
    ys = (lo[1] + np.arange(n[1]) * voxel).astype(np.float32)
    zs = (lo[2] + np.arange(n[2]) * voxel).astype(np.float32)
    out = np.empty((n[0], n[1], n[2]), np.float32)
    X, Y = np.meshgrid(xs, ys, indexing="ij")
    for z0 in range(0, n[2], chunk):
        zz = zs[z0:z0 + chunk]
        P = np.empty((n[0], n[1], len(zz), 3), np.float32)
        P[..., 0] = X[..., None]
        P[..., 1] = Y[..., None]
        P[..., 2] = zz[None, None, :]
        out[:, :, z0:z0 + len(zz)] = field(P.reshape(-1, 3)).reshape(n[0], n[1], len(zz))
    return out, lo


def mesh_from_field(name, field, lo, hi, voxel, adaptivity=0.0):
    grid_values, origin = sample(field, lo, hi, voxel)
    band = voxel * 4
    # Positive inside so Blender's volume mesher treats the body as density.
    dens = np.clip(-grid_values, -band, band)
    grid = openvdb.FloatGrid(-band)
    grid.copyFromArray(dens, ijk=(0, 0, 0))
    m = np.identity(4)
    m[0, 0] = m[1, 1] = m[2, 2] = voxel
    m[3, :3] = origin
    grid.transform = openvdb.createLinearTransform(m.tolist())
    grid.name = "density"
    path = os.path.join(tempfile.gettempdir(), f"v30_{name}.vdb")
    openvdb.write(path, grids=[grid])

    vol_data = bpy.data.volumes.new(name + "_vdb")
    vol_data.filepath = path
    vol_obj = bpy.data.objects.new(name + "_vol", vol_data)
    bpy.context.scene.collection.objects.link(vol_obj)
    # A tiny mesh carrier receives the generated surface.
    me = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    mod = obj.modifiers.new("v2m", "VOLUME_TO_MESH")
    mod.object = vol_obj
    mod.grid_name = "density"
    mod.threshold = 0.0
    mod.adaptivity = adaptivity
    mod.resolution_mode = "GRID"
    mod.use_smooth_shade = True
    dg = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(dg)
    new = bpy.data.meshes.new_from_object(ev)
    obj.modifiers.clear()
    obj.data = new
    bpy.data.meshes.remove(me)
    bpy.data.objects.remove(vol_obj)
    bpy.data.volumes.remove(vol_data)
    os.remove(path)
    _clean(obj)
    return obj


def _clean(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    for p in obj.data.polygons:
        p.use_smooth = True


def select_only(obj):
    bpy.context.view_layer.update()
    for o in bpy.context.scene.objects:
        if o is not None:
            o.select_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def apply_modifier(obj, mtype, **props):
    select_only(obj)
    m = obj.modifiers.new(mtype.lower(), mtype)
    for k, v in props.items():
        setattr(m, k, v)
    bpy.ops.object.modifier_apply(modifier=m.name)


def relax(obj, iterations=6, factor=0.5):
    apply_modifier(obj, "CORRECTIVE_SMOOTH", iterations=iterations, factor=factor,
                   smooth_type="SIMPLE", use_only_smooth=True, rest_source="ORCO")


def decimate(obj, target_tris):
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    if tris > target_tris:
        apply_modifier(obj, "DECIMATE", ratio=target_tris / tris, use_collapse_triangulate=True)
    for p in obj.data.polygons:
        p.use_smooth = True


def verts_np(obj):
    co = np.empty(len(obj.data.vertices) * 3, np.float32)
    obj.data.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)


def normals_np(obj):
    n = np.empty(len(obj.data.vertices) * 3, np.float32)
    obj.data.vertices.foreach_get("normal", n)
    return n.reshape(-1, 3)


def project_to_field(points, field, steps=12, eps=1e-3):
    """Move points onto the zero set of a field along its gradient."""
    p = points.astype(np.float32).copy()
    for _ in range(steps):
        d = field(p)
        g = np.stack([
            field(p + _v([eps, 0, 0])) - field(p - _v([eps, 0, 0])),
            field(p + _v([0, eps, 0])) - field(p - _v([0, eps, 0])),
            field(p + _v([0, 0, eps])) - field(p - _v([0, 0, eps])),
        ], -1) / (2 * eps)
        gl = np.maximum(length(g), 1e-6)
        p -= (d / gl / gl)[:, None] * g
    return p


def hit_from_front(xz, field, y0=-1.0, y1=0.4, steps=200):
    """First surface crossing along +Y for each (x, z): a front orthographic ray."""
    n = len(xz)
    ys = np.linspace(y0, y1, steps).astype(np.float32)
    P = np.empty((n, steps, 3), np.float32)
    P[..., 0] = xz[:, 0:1]
    P[..., 1] = ys[None, :]
    P[..., 2] = xz[:, 1:2]
    d = field(P.reshape(-1, 3)).reshape(n, steps)
    first = np.argmax(d < 0, axis=1)
    lo = ys[np.maximum(first - 1, 0)].copy()
    hi = ys[first].copy()
    for _ in range(25):
        mid = (lo + hi) / 2
        q = np.stack([xz[:, 0], mid, xz[:, 1]], 1).astype(np.float32)
        inside = field(q) < 0
        hi = np.where(inside, mid, hi)
        lo = np.where(inside, lo, mid)
    return np.stack([xz[:, 0], hi, xz[:, 1]], 1).astype(np.float32)


# ------------------------------------------------------------------- shading
def set_colours(obj, rgb, name="SkinColour"):
    me = obj.data
    if name in me.color_attributes:
        me.color_attributes.remove(me.color_attributes[name])
    attr = me.color_attributes.new(name, "FLOAT_COLOR", "POINT")
    rgba = np.ones((len(me.vertices), 4), np.float32)
    rgba[:, :3] = rgb
    attr.data.foreach_set("color", rgba.ravel())
    me.color_attributes.active_color = attr
    return attr


def srgb(hexstr):
    h = hexstr.lstrip("#")
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4).astype(np.float32)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t, np.float32)
    if t.ndim == 1:
        t = t[:, None]
    return a * (1 - t) + b * t


def principled(name, colour=None, rough=0.5, attr=None, image=None, normal_image=None, spec=0.4, coat=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Specular IOR Level"].default_value = spec
    if coat:
        bsdf.inputs["Coat Weight"].default_value = coat
    if image is not None:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    elif attr is not None:
        ca = nt.nodes.new("ShaderNodeVertexColor")
        ca.layer_name = attr
        nt.links.new(ca.outputs["Color"], bsdf.inputs["Base Color"])
    elif colour is not None:
        c = srgb(colour) if isinstance(colour, str) else colour
        bsdf.inputs["Base Color"].default_value = (*c, 1)
    if normal_image is not None:
        nt_ = nt.nodes.new("ShaderNodeTexImage")
        nt_.image = normal_image
        normal_image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(nt_.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def smart_uv(obj, margin=0.004):
    select_only(obj)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=margin, area_weight=0.6)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake_attribute_to_image(obj, attr, size, img_name):
    """Bake a colour attribute into an sRGB image via an emission bake."""
    img = bpy.data.images.new(img_name, size, size, alpha=False)
    mat = bpy.data.materials.new(img_name + "_bake")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    ca = nt.nodes.new("ShaderNodeVertexColor")
    ca.layer_name = attr
    nt.links.new(ca.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.nodes.active = tex
    old = list(obj.data.materials)
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    _bake(obj, "EMIT")
    obj.data.materials.clear()
    for m in old:
        obj.data.materials.append(m)
    bpy.data.materials.remove(mat)
    return img


def _bake(obj, kind, margin=8):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 1
    sc.render.bake.margin = margin
    select_only(obj)
    bpy.ops.object.bake(type=kind)


def pack(img):
    img.pack()


# ------------------------------------------------------------------- rigging
def make_armature(name, bones):
    """bones: list of (name, parent, head, tail).  Blender coordinates."""
    arm = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(obj)
    select_only(obj)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = {}
    for bname, parent, head, tail in bones:
        b = arm.edit_bones.new(bname)
        b.head, b.tail = Vector(head), Vector(tail)
        if parent:
            b.parent = eb[parent]
        eb[bname] = b
    # Roll: keep each bone's Z axis pointing forward (-Y) like the V23 rig.
    for b in arm.edit_bones:
        b.align_roll(Vector((0, -1, 0)))
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def skin(obj, rig, weights):
    """weights: dict bone -> per-vertex array; normalised and limited to 4."""
    names = list(weights)
    W = np.stack([weights[n] for n in names], 1).astype(np.float32)
    W = np.maximum(W, 0)
    # keep the four strongest influences
    if W.shape[1] > 4:
        idx = np.argsort(-W, 1)[:, 4:]
        np.put_along_axis(W, idx, 0, 1)
    W /= np.maximum(W.sum(1, keepdims=True), 1e-8)
    obj.vertex_groups.clear()
    for j, n in enumerate(names):
        vg = obj.vertex_groups.new(name=n)
        col = W[:, j]
        nz = np.nonzero(col > 1e-4)[0]
        for w in np.unique(np.round(col[nz], 3)):
            ids = nz[np.round(col[nz], 3) == w].tolist()
            vg.add(ids, float(w), "REPLACE")
    obj.parent = rig
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = rig


def rigid_skin(obj, rig, bone):
    obj.vertex_groups.clear()
    vg = obj.vertex_groups.new(name=bone)
    vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    obj.parent = rig
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = rig


def part_weights(P, parts, temperature):
    """Soft assignment from per-part distance fields (smaller = closer)."""
    names = list(parts)
    D = np.stack([parts[n](P) for n in names], 1)
    D = D - D.min(1, keepdims=True)
    W = np.exp(-D / temperature)
    W /= W.sum(1, keepdims=True)
    return {n: W[:, i] for i, n in enumerate(names)}


# -------------------------------------------------------------- misc meshing
def mesh_object(name, verts, faces, material=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, v)) for v in verts], [], faces)
    me.update()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    if material:
        me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = True
    return obj


def tube(name, path_pts, radius, material=None, segs=10, caps=True):
    """A tube following a polyline; radius may be a scalar or per point."""
    pts = [np.array(p, np.float64) for p in path_pts]
    rs = radius if hasattr(radius, "__len__") else [radius] * len(pts)
    verts, faces = [], []
    up = np.array([0, 0, 1.0])
    for i, p in enumerate(pts):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        ref = up if abs(t @ up) < 0.9 else np.array([1.0, 0, 0])
        a = np.cross(t, ref)
        a /= np.linalg.norm(a)
        b = np.cross(t, a)
        for s in range(segs):
            ang = 2 * math.pi * s / segs
            verts.append(p + rs[i] * (math.cos(ang) * a + math.sin(ang) * b))
    for i in range(len(pts) - 1):
        for s in range(segs):
            a0, a1 = i * segs + s, i * segs + (s + 1) % segs
            faces.append((a0, a1, a1 + segs, a0 + segs))
    if caps:
        c0 = len(verts)
        verts.append(pts[0])
        c1 = len(verts)
        verts.append(pts[-1])
        last = (len(pts) - 1) * segs
        for s in range(segs):
            faces.append((c0, (s + 1) % segs, s))
            faces.append((c1, last + s, last + (s + 1) % segs))
    return mesh_object(name, verts, faces, material)


def uv_sphere(name, centre, radii, material=None, seg=32, rings=16, R=None):
    verts, faces = [], []
    for i in range(rings + 1):
        th = math.pi * i / rings
        for j in range(seg):
            ph = 2 * math.pi * j / seg
            v = np.array([math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th)]) * radii
            if R is not None:
                v = R @ v
            verts.append(v + np.array(centre))
    for i in range(rings):
        for j in range(seg):
            a, b = i * seg + j, i * seg + (j + 1) % seg
            faces.append((a, b, b + seg, a + seg))
    obj = mesh_object(name, verts, faces, material)
    select_only(obj)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-6)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def export_glb(path, objects):
    for o in bpy.context.scene.objects:
        o.select_set(o in objects)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=False, export_skins=True, export_morph=True,
                              export_animations=False, export_yup=True,
                              export_image_format="AUTO")
