"""V108 车车爆 cars: turn the Polyfork low-poly cars (art_source/polyfork_v108) into game cars.

Per car: front turned to +Y (glTF -Z = Godot forward), scaled to 11 game units long, wheels as separate hub-centred
objects (Wheel_FL/FR/RL/RR), body faces split into three materials by their vertex colour - Body (as is),
Paint (the car's main colour, recoloured to the team colour in game) and Glass (made see-through in game) -
a sunroof cut through the roof above the passenger seat (front right; driver sits left), and a simple cabin:
dashboard, two seats, a sunroof frame and a separate SteeringWheel. Empties mark SeatDriver / SeatPassenger
(cabin floor under each seat) and Sunroof (roof hole centre).
Run: blender -b --factory-startup -P tools/rally_cars_v108.py

V125 cabin for the humanoid 奶蛙 sitting upright (scripts/frog_human.gd seat poses): its seated height (2.21 from
the cushion to the top of the head) did not fit under these roofs over the old .55 cushions, and the wheel sat 1.4
ahead at knee height, out of its short arms' reach. Now the cushions are as high as the roof allows (never higher
than before), the backrests start from them, and the wheel (R .44, a column to the dashboard) sits where the frog's
fists close on it a little above 9 and 3 without the rim touching its belly. Empties CushionDriver / CushionPassenger
mark the cushion tops. SeatDriver / SeatPassenger (the player's feet, the first-person eye) are unchanged.
"""
import bpy, bmesh, os, math
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'art_source', 'polyfork_v108')
OUT = os.path.join(HERE, '..', 'assets', 'models', 'rally')
LENGTH = 11.0       # game units, every car
HOLE = 1.75         # sunroof opening, game units square
FROG_SEATED = 2.21  # V125: cushion -> top of the seated 奶蛙's head
HEADROOM = .12      # the gap left under the roof's inside
WHEEL_R = .44       # V125 wheel: radius; centre ahead of the seat centre / over the cushion; tilt of its top toward
WHEEL_AHEAD, WHEEL_UP, WHEEL_TILT = 1.02, .78, 7.4   # the driver (degrees): frog_human.gd SEAT_HIP / SEAT_BACK / driver lean .22
# key: (file, paint colour, glass colour, glass only above this height in original metres)
CARS = {
    'hatch':    ('compact-hatchback-386417.glb',   (0.46, 0.25, 0.05), (0.03, 0.05, 0.08), 1.05),
    'suv':      ('family-crossover-suv-42027f.glb', (0.09, 0.12, 0.15), (0.27, 0.52, 0.69), 1.25),
    'hatch80':  ('hatchback-80s-e95554.glb',        (0.09, 0.46, 0.44), (0.01, 0.01, 0.02), 0.95),
    'pickup70': ('pickup-truck-70s-8c0080.glb',     (0.72, 0.62, 0.43), (0.14, 0.15, 0.17), 1.15),
    'ranger':   ('ranger-pickup-truck-97057d.glb',  (0.07, 0.22, 0.05), (0.05, 0.07, 0.09), 1.25),
}

def close(a, b, tol=0.025):
    return all(abs(a[i] - b[i]) <= tol for i in range(3))

def material(name, rgba):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = rgba
    return m

def box(bm, lo, hi):
    """Axis-aligned box between corners lo and hi into a bmesh."""
    r = bmesh.ops.create_cube(bm, size=1.0)
    for v in r['verts']:
        v.co = Vector((lo[i] + (hi[i] - lo[i]) * (v.co[i] + 0.5) for i in range(3)))
    return r['verts']

def paint_loops(me, faces, rgba):
    col = me.color_attributes.get('Color') or me.color_attributes.new('Color', 'BYTE_COLOR', 'CORNER')
    for f in faces:
        for li in f.loop_indices:
            col.data[li].color = rgba

def build(key, spec):
    fname, paint, glass, glass_zmin = spec
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, fname))
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    def under_wheel(o):
        p = o.parent
        while p:
            if p.name.lower().startswith('wheel'): return True
            p = p.parent
        return False
    wheels = [o for o in meshes if under_wheel(o)]
    for o in meshes:
        if o.data.users > 1: o.data = o.data.copy()   # wheels share one mesh in some cars
    # Bake every transform into world space, drop the empties.
    for o in meshes:
        mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw
    for o in [o for o in bpy.context.scene.objects if o.type != 'MESH']:
        bpy.data.objects.remove(o, do_unlink=True)
    body = max(meshes, key=lambda o: len(o.data.vertices))
    extras = [o for o in meshes if o is not body and o not in wheels]   # doors, tailgate: join into the body
    for o in meshes:
        bpy.context.view_layer.objects.active = o; o.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o.select_set(False)
    if extras:
        bpy.ops.object.select_all(action='DESELECT')
        for o in extras + [body]: o.select_set(True)
        bpy.context.view_layer.objects.active = body; bpy.ops.object.join()
    # Glass / paint split while the coordinates are still the source metres.
    me = body.data
    col = me.color_attributes['Color']
    mats = [material('Body', (1, 1, 1, 1)), material('Paint', (1, 1, 1, 1)), material('Glass', (.4, .55, .7, .4)), material('Interior', (1, 1, 1, 1))]
    me.materials.clear()
    for m in mats: me.materials.append(m)
    paint_faces = []
    for p in me.polygons:
        c = col.data[p.loop_indices[0]].color[:3]
        if close(c, glass) and p.center.z > glass_zmin:
            p.material_index = 2
        elif close(c, paint):
            p.material_index = 1; paint_faces.append(p)
        else:
            p.material_index = 0
    paint_loops(me, paint_faces, (1, 1, 1, 1))
    # Front to +Y and scale to LENGTH.
    length = body.dimensions.y; s = LENGTH / length
    M = Matrix.Scale(s, 4) @ Matrix.Rotation(math.pi, 4, 'Z')
    for o in [body] + wheels:
        o.matrix_world = M @ o.matrix_world
        bpy.context.view_layer.objects.active = o; o.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); o.select_set(False)
    # Wheels: hub-centred and named by corner (front +Y, right +X).
    for w in wheels:
        bpy.ops.object.select_all(action='DESELECT'); w.select_set(True); bpy.context.view_layer.objects.active = w
        bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
        w.name = 'Wheel_' + ('F' if w.location.y > 0 else 'R') + ('R' if w.location.x > 0 else 'L')
        w.data.materials.clear(); w.data.materials.append(mats[0])
    # Cabin measurements from the glass.
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
    gl = [f for f in bm.faces if f.material_index == 2]
    side = [f for f in gl if abs(f.normal.x) > .6]
    shield = [f for f in gl if f.normal.y > .3 and f.normal.z > .15]
    W = body.dimensions.x; bot = min(v.co.z for v in bm.verts); top = max(v.co.z for v in bm.verts)
    ys = [v.co.y for f in side for v in f.verts] or [0.0]
    cabin_front = max(ys)
    if shield:
        low = min((v.co for f in shield for v in f.verts), key=lambda c: c.z)
        dash_y, dash_z = low.y, low.z
    else:
        dash_y, dash_z = cabin_front, bot + (top - bot) * .55
    cab_back = min(ys)   # rear edge of the side glass: the back of a pickup's short cab
    seat_y = max(dash_y - 2.6, cab_back + 1.05)
    floor_z = max(bot + .9, dash_z + .7 - 1.68)   # a seated eye (1.68 up, crouched) at least .7 over the dashboard line
    xd, xp = -W * .22, W * .20
    tree = BVHTree.FromBMesh(bm)
    hit = tree.ray_cast(Vector((xp, seat_y + .2, top + 5)), Vector((0, 0, -1)))
    roof_z = hit[0].z if hit[0] else top
    # V125: the seated frog's head under the roof's inside (looked for straight up from over the driver's seat)
    liner = tree.ray_cast(Vector((xd, seat_y, roof_z - 1.0)), Vector((0, 0, 1)))   # (from over the waist-high panel cut out below)
    liner_z = liner[0].z if liner[0] else roof_z - .25
    cush = min(floor_z + .55, liner_z - HEADROOM - FROG_SEATED)
    bm.free()
    # Sunroof: slice the roof along the opening's four edges and delete what lies inside, top skin and headliner
    # alike (a boolean on these open low-poly shells sometimes added the cutter's volume instead of removing it).
    sbm2 = bmesh.new(); sbm2.from_mesh(me)
    x0, x1, y0, y1 = xp - HOLE / 2, xp + HOLE / 2, seat_y + .2 - HOLE / 2, seat_y + .2 + HOLE / 2
    for co, no in (((x0, 0, 0), (1, 0, 0)), ((x1, 0, 0), (1, 0, 0)), ((0, y0, 0), (0, 1, 0)), ((0, y1, 0), (0, 1, 0))):
        geom = sbm2.verts[:] + sbm2.edges[:] + sbm2.faces[:]
        bmesh.ops.bisect_plane(sbm2, geom=geom, plane_co=co, plane_no=no)
    doomed = [f for f in sbm2.faces if x0 < f.calc_center_median().x < x1 and y0 < f.calc_center_median().y < y1
              and f.calc_center_median().z > roof_z - .7]
    bmesh.ops.delete(sbm2, geom=doomed, context='FACES')
    # Hollow out the front cabin: these closed shells carry a horizontal panel at waist height straight through it
    # (from inside it reads as a table over the dashboard). Flat body faces in the cabin box go; glass, the door
    # sides, the headliner and the underside stay.
    yl, yh, zl, zh, xl = seat_y - 1.6, dash_y - .15, min(floor_z, cush) - .2, roof_z - .35, W / 2 - .45
    inside = [f for f in sbm2.faces if f.material_index in (0, 1) and abs(f.normal.z) > .7
              and abs(f.calc_center_median().x) < xl and yl < f.calc_center_median().y < yh and zl < f.calc_center_median().z < zh]
    bmesh.ops.delete(sbm2, geom=inside, context='FACES')
    print('CABIN %s: removed %d faces' % (key, len(inside)))
    sbm2.to_mesh(me); sbm2.free(); me.update()
    # Cabin: dashboard, seats, sunroof frame (vertex coloured, material Interior).
    ime = bpy.data.meshes.new('Interior'); ibm = bmesh.new()
    dash = box(ibm, (-W * .42, dash_y - .95, dash_z - 1.2), (W * .42, dash_y - .1, dash_z - .5))
    parts = [(dash, (.10, .10, .11, 1))]
    for x in (xd, xp):
        parts.append((box(ibm, (x - .65, seat_y - .65, cush - .55), (x + .65, seat_y + .65, cush)), (.22, .16, .12, 1)))
        parts.append((box(ibm, (x - .65, seat_y - 1.0, cush - .25), (x + .65, seat_y - .62, floor_z + 2.1)), (.22, .16, .12, 1)))
    # V125: the steering column, from the wheel's hub forward and down into the dashboard's back face
    wc = Vector((xd, seat_y + WHEEL_AHEAD, cush + WHEEL_UP))
    end = Vector((xd, dash_y - .95 + .08, min(dash_z - .85, wc.z - .15)))
    axis = end - wc
    col = bmesh.ops.create_cone(ibm, cap_ends=True, segments=8, radius1=.06, radius2=.06, depth=axis.length,
                                matrix=Matrix.Translation((wc + end) * .5) @ Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4())
    parts.append((col['verts'], (.06, .06, .07, 1)))
    cx, cy, h = xp, seat_y + .2, HOLE / 2
    for lo, hi in (((cx - h - .12, cy - h - .12, roof_z - .25), (cx + h + .12, cy - h, roof_z + .12)),
                   ((cx - h - .12, cy + h, roof_z - .25), (cx + h + .12, cy + h + .12, roof_z + .12)),
                   ((cx - h - .12, cy - h, roof_z - .25), (cx - h, cy + h, roof_z + .12)),
                   ((cx + h, cy - h, roof_z - .25), (cx + h + .12, cy + h, roof_z + .12))):
        parts.append((box(ibm, lo, hi), (.06, .06, .06, 1)))
    ibm.to_mesh(ime)
    col_i = ime.color_attributes.new('Color', 'BYTE_COLOR', 'CORNER')
    # colour per part: faces follow verts
    vcol = {}
    for verts, rgba in parts:
        for v in verts: vcol[v.index] = rgba
    for p in ime.polygons:
        rgba = vcol.get(p.vertices[0], (.2, .2, .2, 1))
        for li in p.loop_indices: col_i.data[li].color = rgba
    ime.materials.append(mats[3]); ibm.free()
    interior = bpy.data.objects.new('Interior', ime); bpy.context.scene.collection.objects.link(interior)
    # Steering wheel: a ring with three spokes, facing the driver, tilted back 25 degrees.
    R = WHEEL_R
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=.075, major_segments=20, minor_segments=6, location=(0, 0, 0))
    tor = bpy.context.active_object; sme = tor.data; sme.name = 'SteeringWheel'
    sbm = bmesh.new(); sbm.from_mesh(sme)
    for a in (math.pi / 2, math.pi * 7 / 6, math.pi * 11 / 6):   # three spokes and a hub
        for v in box(sbm, (0, -.045, -.03), (R, .045, .03)):
            v.co = Matrix.Rotation(a, 3, 'Z') @ v.co
    box(sbm, (-.14, -.14, -.07), (.14, .14, .07))
    sbm.to_mesh(sme); sbm.free()
    bpy.data.objects.remove(tor, do_unlink=True)
    cs = sme.color_attributes.new('Color', 'BYTE_COLOR', 'CORNER')
    for i in range(len(cs.data)): cs.data[i].color = (.06, .06, .07, 1)
    sme.materials.append(mats[3])
    wheel = bpy.data.objects.new('SteeringWheel', sme); bpy.context.scene.collection.objects.link(wheel)
    wheel.location = tuple(wc)
    wheel.rotation_euler = (math.radians(90 + WHEEL_TILT), 0, 0)   # (its top leans back a little toward the driver)
    # Markers.
    for name, at in (('SeatDriver', (xd, seat_y, floor_z)), ('SeatPassenger', (xp, seat_y, floor_z)), ('Sunroof', (xp, seat_y + .2, roof_z)),
                     ('CushionDriver', (xd, seat_y, cush)), ('CushionPassenger', (xp, seat_y, cush))):
        e = bpy.data.objects.new(name, None); e.location = at; bpy.context.scene.collection.objects.link(e)
    body.name = 'Body'
    for m in (me, ):
        m.color_attributes.active_color = m.color_attributes['Color']
        m.color_attributes.render_color_index = m.color_attributes.active_color_index
    for o in [interior, wheel] + wheels:
        cm = o.data.color_attributes
        if cm.get('Color'):
            cm.active_color = cm['Color']; cm.render_color_index = cm.active_color_index
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, 'car_%s.glb' % key)
    kw = dict(filepath=path, export_format='GLB', export_apply=True, export_yup=True)
    try:
        bpy.ops.export_scene.gltf(export_vertex_color='ACTIVE', **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    print('CAR %s scale=%.3f W=%.2f H=%.2f bot=%.2f seat_y=%.2f cab_back=%.2f floor=%.2f cushion=%.2f liner=%.2f roof=%.2f dash=(%.2f,%.2f) wheel=(%.2f,%.2f)' % (
        key, s, W, top - bot, bot, seat_y, cab_back, floor_z, cush, liner_z, roof_z, dash_y, dash_z, wc.y, wc.z))

for key, spec in CARS.items():
    build(key, spec)
