# ============================================================ V57 depot set (速递 map: 快递分拣中心)
# exec'd by tools/mapkit_v33.py. A parcel sorting warehouse at the game's giant scale (4 units = 1 m):
# a 1.2 m loading dock with ramps and stairs, roll-up dock doors, box-truck beds (body colour is
# recoloured per team in Godot: the paint_red mesh), 6 m pallet racks, a 45 cm loop conveyor, a
# forklift, a freight lift, mezzanine railings / stairs / office, sorting chutes and warehouse props.

DOCK_H = 4.8


def wedge(name, verts, key='concrete'):
    """Closed prism from six Godot-space points: bottom quad a b c d (z+ end a b), top edge e f over c d."""
    me = bpy.data.meshes.new(name)
    faces = [(0, 2, 3, 1), (2, 4, 5, 3), (0, 1, 5, 4), (0, 4, 2), (1, 3, 5)]
    me.from_pydata([point(v) for v in verts], [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    _subdivide(o)
    finish(o, name, key)
    for f in o.data.polygons:
        f.use_smooth = False
    return o


def tilt(name, p, s, key, angle, bevel=.03, solid=False):
    """Box tilted about x by angle (radians; +angle drops its +z end), as in Godot rotation_degrees.x."""
    o = box(name, p, s, key, bevel)
    o.rotation_euler.x = angle
    if solid:
        collisions.append({'shape': 'box', 'pos': list(p), 'size': list(s), 'rot': [math.degrees(angle), 0, 0], 'surface': 'tile'})
    return o


def hazard_strip(x0, x1, y, z, h, d, step=.8, face=False):
    """Yellow / black hazard blocks from x0 to x1."""
    x, i = x0, 0
    while x < x1 - 1e-6:
        w = min(step, x1 - x)
        box('Hazard', (x + w / 2, y, z), (w, h, d), 'yellow' if i % 2 == 0 else 'black', 0)
        x += step
        i += 1


def wrapped_load(x, y, z, w, d, h, seed):
    """Pallet load: cartons in a stack, stretch-wrapped."""
    r = random.Random(seed)
    nx, nz = max(1, int(w / 1.3)), max(1, int(d / 1.3))
    levels = max(1, int(h / 1.2))
    cw, cd = w / nx, d / nz
    for k in range(levels):
        for i in range(nx):
            for j in range(nz):
                if k == levels - 1 and r.random() < .3:
                    continue
                box('Load carton', (x - w / 2 + cw * (i + .5), y + k * 1.2 + .58, z - d / 2 + cd * (j + .5)), (cw - .06, 1.16, cd - .06), 'cardboard', .03)
    # Two strapping bands round the stack instead of a tinted wrap, so the cartons read.
    for xx in (x - w / 4, x + w / 4):
        box('Strap', (xx, y + levels * .6, z), (.12, levels * 1.2 + .02, d + .06), 'paper', 0)


def pallet(x, y, z, w=4.4, d=4.0):
    for zz in (-d / 2 + .3, 0, d / 2 - .3):
        box('Pallet block', (x, y + .14, z + zz), (w, .28, .5), 'wood', .02)
    for xx in [-w / 2 + .35 + i * (w - .7) / 5 for i in range(6)]:
        box('Pallet board', (x + xx, y + .5, z), (.62, .1, d), 'wood', .01)
    for zz in (-d / 2 + .3, d / 2 - .3):
        box('Pallet stringer', (x, y + .38, z + zz), (w, .14, .5), 'wood', .01)


# ------------------------------------------------------------------ loading dock
if want('dock_ramp'):
    start('dock_ramp')
    # Concrete dock ramp 7 wide, rising 4.8 over 14.4 toward -z; kerbs and handrails both sides.
    L, W, H = 14.4, 7.0, DOCK_H
    th = math.atan2(H, L)
    S = math.hypot(H, L)
    wedge('Ramp body', [(-W / 2, 0, L / 2), (W / 2, 0, L / 2), (-W / 2, 0, -L / 2), (W / 2, 0, -L / 2), (-W / 2, H, -L / 2), (W / 2, H, -L / 2)], 'concrete')
    n = (math.cos(th), math.sin(th))  # (y, z) of the slope normal
    for i in range(1, 12):
        t = i / 12
        tilt('Grip strip', (0, H * (1 - t) + n[0] * .01, -L / 2 + L * t + n[1] * .01), (W - 1.2, .04, .3), 'steel', th, 0)
    for s in (-1, 1):
        x = s * (W / 2 - .25)
        tilt('Kerb', (x, H / 2 + n[0] * .3, n[1] * .3), (.5, .6, S), 'yellow', th, .05)   # V68: visual only (its end was a lip at the foot)
        tilt('Handrail', (x, H / 2 + n[0] * 3.9, n[1] * 3.9), (.14, .14, S), 'yellow', th, .03)
        tilt('Mid rail', (x, H / 2 + n[0] * 2.3, n[1] * 2.3), (.1, .1, S), 'yellow', th, .02)
        # V68: the rail collider is a slope-following prism with VERTICAL ends starting 1.0 up from the toe; the old
        # tilted box leaned out past the foot at head height and snagged anyone stepping on near the edge.
        # Its front end is a pointed nose (outer edge only), so brushing it slides you inward onto the ramp.
        outer, inner = s * W / 2, s * (W / 2 - .3)
        yz = lambda z: H * (L / 2 - z) / L
        za, zm, zb = L / 2 - 1.0, L / 2 - 2.6, -L / 2
        pts = [[outer, yz(za) + dy, za] for dy in (.5, 4.1)]
        pts += [[xx, yz(z) + dy, z] for z in (zm, zb) for dy in (.5, 4.1) for xx in (outer, inner)]
        collisions.append({'shape': 'convex', 'points': pts, 'surface': 'tile'})
        for k in range(5):
            t = (k + .5) / 5
            yb = H * (1 - t)
            zb = -L / 2 + L * t
            rod('Rail post', (x, yb + .5, zb), (x, yb + 4.0, zb), .09, 'yellow', 8)
    collisions.append({'shape': 'convex', 'points': [[-W / 2, 0, L / 2], [W / 2, 0, L / 2], [-W / 2, 0, -L / 2], [W / 2, 0, -L / 2], [-W / 2, H, -L / 2], [W / 2, H, -L / 2]], 'surface': 'tile'})
    save(None, [W, L])

if want('dock_stairs'):
    start('dock_stairs')
    # Steel stairs up the dock face: four 1.2 rises, 2.4 treads, 6 wide; top step meets the dock at -z.
    W, RISE, T = 6.0, 1.2, 2.4
    run = T * 4
    for i in range(4):
        top = RISE * (i + 1)
        z = run / 2 - T * (i + .5)
        box('Stair block', (0, top / 2, z), (W, top, T), 'iron', .03)
        box('Tread plate', (0, top + .02, z), (W - .2, .04, T - .1), 'steel', .01)
        box('Nosing', (0, top - .05, z + T / 2 - .12), (W, .12, .25), 'yellow', .02)
    for s in (-1, 1):
        x = s * (W / 2 + .1)
        for i in range(5):
            z = run / 2 - T * i
            y = RISE * i
            rod('Rail post', (x, y, z), (x, y + 4.0, z), .09, 'yellow', 8)
        rod('Handrail', (x, 4.0, run / 2), (x, 4.0 + RISE * 4, -run / 2), .08, 'yellow', 8)
    # V68: walk straight up - a slope under the treads instead of 1.2 risers you had to jump.
    collisions.append({'shape': 'convex', 'points': [[-W / 2, 0, run / 2], [W / 2, 0, run / 2], [-W / 2, 0, -run / 2], [W / 2, 0, -run / 2], [-W / 2, RISE * 4, -run / 2], [W / 2, RISE * 4, -run / 2]], 'surface': 'tile'})
    save(DOCK_H, [W + .4, run])

if want('dock_edge16'):
    start('dock_edge16')
    # Hazard edge along the dock front (front face at z = 0, dock at -z), 16 long.
    hazard_strip(-8, 8, DOCK_H + .015, -.35, .03, .7)
    hazard_strip(-8, 8, DOCK_H - .55, .03, 1.1, .06, face=True)
    box('Edge angle', (0, DOCK_H - .05, .02), (16, .1, .1), 'steel', .01)
    save(None, [16, .8])

if want('dock_door'):
    start('dock_door')
    # Frame of a 10 x 12 dock door in the wall plane z = 0 (inside = +z), sill at the dock top.
    y0 = DOCK_H
    for s in (-1, 1):
        box('Jamb guard', (s * 5.35, y0 + 2.2, .35), (.5, 4.4, .5), 'yellow', .05, True)
        for k in range(3):
            box('Guard stripe', (s * 5.35, y0 + .8 + k * 1.3, .61), (.52, .4, .02), 'black', 0)
        box('Jamb trim', (s * 5.1, y0 + 6.0, .25), (.2, 12.0, .1), 'steel', .01)
        box('Dock seal', (s * 5.45, y0 + 6.0, -.7), (.9, 12.0, 1.2), 'black', .2)
    box('Header seal', (0, y0 + 12.4, -.7), (11.8, .9, 1.2), 'black', .2)
    box('Head trim', (0, y0 + 12.1, .25), (10.4, .2, .1), 'steel', .01)
    o = cyl('Roll housing', (0, y0 + 12.9, .9), .8, 11.0, 'iron', verts=20)
    o.rotation_euler.y = math.pi / 2
    box('Housing hood', (0, y0 + 13.4, .9), (11.2, .5, 1.8), 'paint_white', .04)
    box('Leveler plate', (0, y0 + .02, 1.7), (8.6, .06, 3.2), 'steel', .01)
    box('Leveler lip', (0, y0 + .02, -.6), (8.6, .06, 1.2), 'steel', .01)
    hazard_strip(-4.3, 4.3, y0 + .055, 3.35, .02, .3)
    box('Control box', (6.4, y0 + 4.2, .3), (1.0, 1.6, .5), 'paint_white', .04)
    box('Control button', (6.4, y0 + 4.5, .56), (.3, .3, .06), 'paint_red', 0)
    box('Control button', (6.4, y0 + 3.9, .56), (.3, .3, .06), 'leaf', 0)
    extra_nodes.append({'name': 'DoorLamp', 'pos': [-6.4, y0 + 12.6, .3], 'mesh': {'shape': 'box', 'size': [1.0, 1.0, .25], 'mat': 'paint_white', 'glow': True}})
    extra_nodes.append({'name': 'DoorSign', 'pos': [0, y0 + 15.6, .2], 'mesh': {'shape': 'box', 'size': [8.0, 2.6, .14], 'mat': 'paint_white'}})
    save(None, [13.0, 1.4])

if want('roll_door'):
    start('roll_door')
    # Roll-up door curtain hanging down from its origin (top of the opening): 10.2 x 12.
    for i in range(24):
        y = -.25 - i * .5
        box('Door slat', (0, y, 0), (10.2, .46, .14), 'steel', .03)
        box('Slat rib', (0, y - .22, .07), (10.2, .05, .04), 'iron', 0)
    box('Bottom bar', (0, -11.9, 0), (10.2, .25, .22), 'black', .03)
    box('Lift handle', (0, -10.8, .12), (1.2, .14, .12), 'black', .02)
    collision((0, -6.0, 0), (10.0, 12.0, .3))
    save(None, [10.2, .3])

if want('box_truck'):
    start('box_truck')
    # Box-truck bed backed onto a dock door: rear opening at z = 0, 15.2 deep toward -z, floor at y = 0,
    # 9.6 wide and 9.2 high inside. The body colour (paint_red) is swapped for the team colour.
    W, Hh, D = 9.6, 9.2, 15.2
    box('Bed floor', (0, -.25, -D / 2), (W + .8, .5, D), 'wood', .02)
    for i in range(12):
        box('Floor plank', (-W / 2 + .4 + i * .8, .005, -D / 2), (.76, .02, D - .2), 'oak', .01)
    collision((0, -.25, -D / 2), (W + .8, .5, D))
    for s in (-1, 1):
        box('Inner lining', (s * (W / 2 + .15), Hh / 2, -D / 2), (.3, Hh, D), 'oak', .02)
        box('Body skin', (s * (W / 2 + .38), Hh / 2, -D / 2), (.12, Hh + .3, D + .1), 'paint_red', .02)
        box('Team band', (s * (W / 2 - .02), 1.5, -D / 2 - .4), (.04, 1.2, D - 1.0), 'paint_red', 0)
        for y in (3.2, 6.2):
            box('Track rail', (s * (W / 2 - .02), y, -D / 2), (.05, .26, D - .3), 'steel', 0)
        for k in range(7):
            box('Wall rib', (s * (W / 2 - .03), Hh / 2, -1.0 - k * 2.2), (.06, Hh - .2, .2), 'steel', 0)
        collision((s * (W / 2 + .25), Hh / 2, -D / 2), (.5, Hh, D))
        box('Rear post', (s * (W / 2 + .25), Hh / 2, -.2), (.6, Hh + .6, .4), 'paint_red', .04)
        box('Post reflector', (s * (W / 2 + .25), 1.4, .02), (.3, 1.0, .04), 'orange', 0)
    box('Roof', (0, Hh + .15, -D / 2), (W + .8, .3, D), 'paint_white', .02)
    box('Rear header', (0, Hh + .2, -.2), (W + 1.1, .6, .4), 'paint_red', .04)
    collision((0, Hh + .15, -D / 2), (W + .8, .3, D))
    box('Front wall', (0, Hh / 2, -D + .15), (W, Hh, .3), 'oak', .02)
    collision((0, Hh / 2, -D + .15), (W, Hh, .3))
    box('Ceiling lamp', (0, Hh - .06, -D / 2), (1.0, .1, D - 4), 'lamp', 0)
    # Cartons already loaded at the front of the bed.
    for x, z, h in ((-2.9, -13.6, 2.4), (0.0, -13.6, 3.6), (2.9, -13.6, 2.4), (-2.9, -11.2, 1.2), (2.9, -11.4, 1.2)):
        for k in range(int(h / 1.2)):
            box('Loaded carton', (x, .6 + k * 1.2, z), (2.6, 1.16, 2.2), 'cardboard', .04)
            box('Carton tape', (x, 1.17 + k * 1.2, z), (2.62, .02, .3), 'mustard', 0)
        collision((x, h / 2, z), (2.6, h, 2.2))
    save(None, [W + 1.1, D])

# ------------------------------------------------------------------ storage
if want('pallet_rack'):
    start('pallet_rack')
    # 6 m selective pallet rack, 16.6 long (x) x 4.4 deep; three bays; beams at 1.5 / 3 / 4.5 m.
    frames = (-8.1, -2.7, 2.7, 8.1)
    for x in frames:
        for z in (-2.05, 2.05):
            box('Upright', (x, 12.0, z), (.26, 24.0, .26), 'paint_blue', .02)
            collision((x, 12.0, z), (.26, 24.0, .26))
            box('Foot plate', (x, .03, z), (.5, .06, .5), 'steel', .01)
        for k in range(8):
            y0, y1 = 1.0 + k * 2.8, 3.8 + k * 2.8
            rod('Brace', (x, y0, -2.0 if k % 2 == 0 else 2.0), (x, y1, 2.0 if k % 2 == 0 else -2.0), .06, 'paint_blue', 6)
        box('End guard', (x, .6, -2.4), (.6, 1.2, .25), 'yellow', .04)
        box('End guard', (x, .6, 2.4), (.6, 1.2, .25), 'yellow', .04)
    r = random.Random(57)
    for b in range(3):
        cx = (frames[b] + frames[b + 1]) / 2
        bw = frames[b + 1] - frames[b] - .3
        for level in (6.0, 12.0, 18.0):
            for z in (-2.05, 2.05):
                box('Beam', (cx, level - .25, z), (bw, .5, .2), 'orange', .03)
            box('Wire deck', (cx, level + .02, 0), (bw, .05, 4.0), 'chrome', .005)
            collision((cx, level - .25, 0), (bw, .5, 4.3))
            if r.random() < .85:
                pallet(cx, level + .05, 0)
                wrapped_load(cx, level + .65, 0, 4.0, 3.6, r.choice((2.4, 3.6, 4.8)), r.randint(0, 9999))
        pallet(cx, 0, 0)
        collision((cx, .3, 0), (4.4, .6, 4.0))
        if b == 1:
            wrapped_load(cx, .6, 0, 3.4, 2.6, 2.4, 571)
            collision((cx, 1.8, 0), (3.5, 2.4, 2.7))
        box('Load sign', (cx, 5.3, 2.18), (1.6, .6, .04), 'paint_white', 0)
        box('Load sign', (cx, 5.3, -2.18), (1.6, .6, .04), 'paint_white', 0)
    save(None, [16.6, 4.4])

if want('pallet_stack'):
    start('pallet_stack')
    for k in range(6):
        pallet(0, k * .6, 0)
    collision((0, 1.8, 0), (4.4, 3.6, 4.0), 'wood')
    save(3.6, [4.4, 4.0])

if want('pallet_jack'):
    start('pallet_jack')
    # Hand pallet truck; forks toward -z, handle at +z.
    for x in (-.85, .85):
        box('Fork', (x, .25, -1.2), (.7, .3, 4.4), 'paint_red', .04)
        cyl('Fork roller', (x, .12, -3.2), .12, .5, 'rubber', verts=10).rotation_euler.y = math.pi / 2
    box('Pump body', (0, .7, 1.25), (2.4, 1.1, .7), 'paint_red', .06)
    cyl('Steer wheel', (0, .35, 1.5), .35, .3, 'rubber', verts=14).rotation_euler.y = math.pi / 2
    rod('Handle', (0, 1.0, 1.4), (0, 4.4, 2.6), .08, 'black', 8)
    rod('Grip', (-.5, 4.4, 2.6), (.5, 4.4, 2.6), .1, 'black', 8)
    collision((0, .35, -.9), (2.4, .7, 5.0))
    save(None, [2.4, 5.6])

# ------------------------------------------------------------------ sorting
if want('conveyor_8') or want('conveyor_corner'):
    for key, length in (('conveyor_8', 8.0), ('conveyor_corner', 3.4)):
        if not want(key):
            continue
        start(key)
        # 45 cm belt conveyor: belt top at 1.8, 3.0 belt between steel side channels (3.4 overall).
        T = 1.8
        if key == 'conveyor_8':
            box('Belt', (0, T - .05, 0), (length, .1, 3.0), 'rubber', .01)
            for i in range(8):
                box('Belt seam', (-length / 2 + .5 + i, T + .002, 0), (.04, .01, 2.9), 'black', 0)
            for s in (-1, 1):
                box('Side channel', (0, T - .25, s * 1.6), (length, .5, .2), 'steel', .02)
                box('Channel lip', (0, T - .01, s * 1.6), (length, .02, .22), 'yellow', 0)
            for x in (-length / 2 + .6, 0, length / 2 - .6):
                for s in (-1, 1):
                    rod('Leg', (x, 0, s * 1.4), (x, T - .5, s * 1.4), .1, 'steel', 8)
                rod('Cross brace', (x, .6, -1.4), (x, .6, 1.4), .06, 'steel', 6)
            box('Return belt', (0, .9, 0), (length - .4, .06, 2.8), 'rubber', 0)
            box('Drive box', (length / 2 - 1.4, 1.0, 1.85), (1.2, .7, .4), 'paint_blue', .04)
        else:
            box('Turn table', (0, T - .05, 0), (length, .1, length), 'chrome', .01)
            for i in range(7):
                a = (i + .5) / 7 * math.pi / 2
                rod('Taper roller', (-length / 2 + .2, T, -length / 2 + .2), (-length / 2 + .2 + 3.0 * math.cos(a), T, -length / 2 + .2 + 3.0 * math.sin(a)), .09, 'steel', 8)
            for x, z in ((-1.4, -1.4), (1.4, -1.4), (-1.4, 1.4), (1.4, 1.4)):
                rod('Leg', (x, 0, z), (x, T - .1, z), .1, 'steel', 8)
            box('Corner skirt', (0, T - .25, 0), (length, .5, length), 'steel', .02)
        collision((0, T / 2, 0), (length, T, 3.4))
        save(T, [length, 3.4])

if want('scan_arch'):
    start('scan_arch')
    # Barcode scanning tunnel over the belt (belt runs along x through it).
    for z in (-2.25, 2.25):
        box('Arch post', (0, 3.2, z), (.6, 6.4, .5), 'steel', .03, True)
    box('Scanner head', (0, 6.7, 0), (1.6, 1.0, 5.0), 'paint_blue', .06)
    box('Head glass', (0, 6.18, 0), (1.2, .04, 3.4), 'screen', 0)
    box('Laser line', (0, 1.82, 0), (.06, .01, 3.0), 'lantern', 0)
    box('Status screen', (0, 5.4, 2.6), (1.4, .9, .1), 'screen', .02)
    box('Arch sign', (0, 7.5, 0), (1.0, .6, 3.0), 'yellow', .02)
    save(None, [1.0, 5.0])

if want('infeed_chute'):
    start('infeed_chute')
    # Gravity roller chute dropping parcels onto the belt: top hopper at x = -7 (y 7.4), outlet at x = 0 (y 2.0).
    th = math.atan2(5.4, 7.0)
    S = math.hypot(5.4, 7.0)
    o = box('Chute bed', (-3.5, 4.7, 0), (S, .14, 2.2), 'chrome', .02)
    o.rotation_euler.y = th  # Blender y = Godot -z; tilts the bed so +x goes down
    for i in range(10):
        t = (i + .5) / 10
        rr = rod('Chute roller', (-7 + 7 * t, 7.4 - 5.4 * t + .12, -1.0), (-7 + 7 * t, 7.4 - 5.4 * t + .12, 1.0), .1, 'steel', 8)
    for s in (-1, 1):
        o = box('Chute side', (-3.5, 5.0, s * 1.15), (S, .6, .1), 'paint_blue', .02)
        o.rotation_euler.y = th
    for x, h in ((-6.6, 7.2), (-3.6, 4.9)):
        for s in (-1, 1):
            box('Chute post', (x, h / 2, s * 1.3), (.3, h, .3), 'steel', .02, True)
    box('Hopper', (-8.0, 8.6, 0), (2.6, 2.4, 3.0), 'paint_blue', .06)
    box('Hopper lip', (-8.0, 9.85, 0), (2.8, .1, 3.2), 'yellow', 0)
    for k, (dx, dz) in enumerate(((-.5, -.6), (.4, .5), (0, -.1))):
        box('Waiting parcel', (-8.0 + dx, 10.2 + k * .2, dz), (1.0, .7, .8), 'cardboard', .04, rot=k * 17)
    for s in (-1, 1):
        box('Hopper post', (-8.0, 3.7, s * 1.3), (.3, 7.4, .3), 'steel', .02, True)
    save(None, [9.6, 3.2])

if want('sort_cubbies'):
    start('sort_cubbies')
    # Double-sided sorting wall (分拣格口): 9.6 long, 3.2 deep, 7.2 high, pigeonholes both faces.
    W, D, H = 9.6, 3.2, 7.2
    box('Cubby back', (0, H / 2, 0), (W, H, .14), 'paint_white', .02)
    for x in [-W / 2 + i * 1.6 for i in range(7)]:
        box('Cubby divider', (x, H / 2, 0), (.1, H, D), 'paint_white', .01)
    for y in (0.05, 1.8, 3.6, 5.4, 7.15):
        box('Cubby shelf', (0, y, 0), (W, .1, D), 'paint_white', .01)
    r = random.Random(5701)
    tags = ['paint_red', 'yellow', 'paint_blue', 'leaf']
    for s in (-1, 1):
        for i in range(6):
            for j in range(4):
                x = -W / 2 + .8 + i * 1.6
                y = .1 + j * 1.8
                box('Slot tag', (x, y + 1.62, s * 1.61), (.6, .2, .02), tags[(i + j) % 4], 0)
                if r.random() < .55:
                    h = r.uniform(.5, 1.2)
                    box('Sorted parcel', (x, y + h / 2, s * .8), (r.uniform(.8, 1.3), h, r.uniform(.7, 1.2)), r.choice(('cardboard', 'cardboard', 'paper')), .03, rot=r.uniform(-8, 8))
    collision((0, H / 2, 0), (W, H, D))
    save(None, [W, D])

if want('sort_chute'):
    start('sort_chute')
    # Sorting chute / slide from the 2.5 m mezzanine (top at z = -6.5, y 10) down to the floor at z = +6.5.
    th = math.atan2(10.0, 13.0)
    Su = 15.8
    n = (math.cos(th), math.sin(th))
    tilt('Chute bed', (0, 5.0 - n[0] * .2, -n[1] * .2), (3.6, .4, Su), 'chrome', th, .02, True)
    for s in (-1, 1):
        tilt('Chute wall', (s * 1.95, 5.0 + n[0] * .4 + math.sin(th) * .6, n[1] * .4 - math.cos(th) * .6), (.3, 1.6, Su - 1.2), 'yellow', th, .04, True)
    for k in range(4):
        t = (k + .5) / 4
        y = 10 * (1 - t) - .6
        z = -6.5 + 13 * t
        if y > 1.0:
            for s in (-1, 1):
                rod('Chute leg', (s * 1.6, 0, z), (s * 1.6, y, z), .1, 'steel', 8)
    box('Run-out plate', (0, .02, 7.4), (3.6, .04, 2.0), 'steel', .01)
    hazard_strip(-1.8, 1.8, .05, 8.3, .02, .2)
    extra_nodes.append({'name': 'SlideSurface', 'pos': [0, 5.0, 0], 'rot': [math.degrees(th), 0, 0], 'meta': {'sliding_surface': True, 'slide_half': [1.8, Su / 2]}})
    save(None, [4.2, 13.0])

if want('packing_table'):
    start('packing_table')
    # 90 cm packing bench, 8 x 3.2; you can run underneath (3.4 clear).
    box('Bench top', (0, 3.5, 0), (8.0, .2, 3.2), 'oak', .03)
    for x in (-3.8, 3.8):
        for z in (-1.4, 1.4):
            box('Bench leg', (x, 1.7, z), (.2, 3.4, .2), 'steel', .02)
            collision((x, 1.7, z), (.2, 3.4, .2))
    collision((0, 3.5, 0), (8.0, .2, 3.2))
    box('Tape gun', (-2.6, 3.8, .4), (.9, .4, .3), 'paint_red', .04)
    cyl('Tape roll', (-2.2, 3.85, .4), .25, .2, 'mustard', verts=14).rotation_euler.x = math.pi / 2
    box('Flat cartons', (1.2, 3.68, -.6), (3.0, .16, 2.0), 'cardboard', .01)
    box('Open carton', (2.8, 4.2, .6), (1.4, 1.2, 1.2), 'cardboard', .03)
    box('Parcel scale', (-.6, 3.66, .6), (1.4, .12, 1.4), 'steel', .02)
    box('Scale display', (-.6, 3.9, 1.35), (.8, .4, .1), 'screen', .01)
    rod('Monitor arm', (3.4, 3.6, -1.3), (3.4, 5.6, -1.3), .06, 'steel', 6)
    box('Label printer', (-3.4, 3.9, -.8), (.8, .6, .8), 'paint_white', .04)
    box('Label roll', (-3.4, 4.25, -.8), (.5, .1, .5), 'paper', 0)
    save(3.6, [8.0, 3.2])

if want('parcel_cage'):
    start('parcel_cage')
    # Roll cage (80 x 80 x 160 cm) full of parcels.
    for x in (-1.5, 1.5):
        for z in (-1.5, 1.5):
            rod('Cage post', (x, .5, z), (x, 6.6, z), .06, 'chrome', 6)
            cyl('Caster', (x * .9, .25, z * .9), .25, .2, 'rubber', verts=10).rotation_euler.y = math.pi / 2
    for y in (.6, 2.2, 3.8, 5.4, 6.6):
        for s in (-1, 1):
            rod('Cage bar', (-1.5, y, s * 1.5), (1.5, y, s * 1.5), .04, 'chrome', 6)
            rod('Cage bar', (s * 1.5, y, -1.5), (s * 1.5, y, 1.5), .04, 'chrome', 6)
    box('Cage floor', (0, .55, 0), (3.0, .1, 3.0), 'steel', .01)
    r = random.Random(5702)
    y = .6
    for k in range(5):
        h = r.uniform(.8, 1.3)
        box('Caged parcel', (r.uniform(-.5, .5), y + h / 2, r.uniform(-.5, .5)), (r.uniform(1.6, 2.6), h, r.uniform(1.6, 2.6)), r.choice(('cardboard', 'cardboard', 'paper')), .04, rot=r.uniform(-12, 12))
        y += h
    collision((0, 3.3, 0), (3.2, 6.6, 3.2))
    save(None, [3.2, 3.2])

for key, layout in (('carton_pile', ((-1.3, -.2, 2), (1.3, .3, 1), (0, 1.0, 1))), ('carton_pile_b', ((-1.3, 0, 3), (1.3, 0, 2), (1.3, 2.5, 1)))):
    if want(key):
        start(key)
        # Stacked shipping cartons you can climb: 1.2 per carton.
        for x, z, n in layout:
            for k in range(n):
                box('Carton', (x, .6 + k * 1.2, z), (2.4, 1.2, 2.4), 'cardboard', .05, rot=(k * 7) % 11 - 5)
                box('Carton tape', (x, 1.19 + k * 1.2, z), (2.42, .02, .3), 'mustard', 0, rot=(k * 7) % 11 - 5)
                box('Shipping label', (x + .5, .9 + k * 1.2, z + 1.21), (.8, .5, .02), 'paper', 0)
            collision((x, n * .6, z), (2.4, n * 1.2, 2.4), 'wood')
        save(None, [5.2, 5.0])

if want('trash_compactor'):
    start('trash_compactor')
    box('Compactor body', (0, 2.8, 0), (6.4, 5.6, 4.8), 'paint_blue', .1)
    box('Hopper mouth', (0, 4.6, 2.5), (4.0, 1.6, .3), 'black', .03)
    hazard_strip(-3.2, 3.2, .4, 2.42, .8, .04)
    box('Control panel', (2.6, 3.4, 2.45), (.8, 1.0, .1), 'paint_white', .02)
    box('Lift arm', (-3.4, 3.0, 0), (.3, 4.0, 3.6), 'iron', .03)
    collision((0, 2.8, 0), (6.4, 5.6, 4.8))
    save(None, [7.0, 5.0])

if want('safety_bollard'):
    start('safety_bollard')
    cyl('Bollard', (0, 2.0, 0), .35, 4.0, 'yellow', True, verts=16)
    for y in (1.4, 2.6):
        cyl('Bollard band', (0, y, 0), .36, .4, 'black', verts=16)
    cyl('Bollard cap', (0, 4.05, 0), .3, .1, 'yellow', verts=16)
    save(None, [.8, .8])

if want('wall_fan'):
    start('wall_fan')
    # Exhaust fan on a wall (faces +z).
    o = cyl('Fan ring', (0, 0, .15), 2.0, .3, 'iron', verts=28)
    o.rotation_euler.x = math.pi / 2
    o = cyl('Fan hub', (0, 0, .2), .4, .3, 'steel', verts=16)
    o.rotation_euler.x = math.pi / 2
    for i in range(5):
        o = box('Fan blade', (0, 0, .22), (.5, 3.4, .04), 'steel', .01)
        o.rotation_euler.y = i * math.pi / 5  # Blender y = Godot -z
    for i in range(5):
        box('Fan grille', (0, -1.6 + i * .8, .32), (3.6, .05, .04), 'iron', 0)
    save(None, [4.0, .5])

# ------------------------------------------------------------------ hazards and lifts
if want('forklift'):
    start('forklift')
    # Electric counterbalance forklift carrying a wrapped pallet; forks toward -z.
    box('Chassis', (0, 1.6, 1.0), (3.6, 2.4, 6.0), 'yellow', .2)
    box('Chassis stripe', (0, 2.3, 1.0), (3.66, .25, 6.04), 'black', 0)
    box('Counterweight', (0, 1.9, 4.6), (3.6, 3.0, 1.6), 'black', .35)
    box('Seat base', (0, 3.0, 2.0), (2.0, .4, 1.8), 'black', .1)
    box('Seat back', (0, 4.0, 2.8), (2.0, 1.8, .4), 'black', .15)
    box('Dashboard', (0, 3.4, -.6), (2.6, 1.0, 1.0), 'black', .1)
    o = cyl('Steering wheel', (0, 4.2, .1), .55, .1, 'black', verts=18)
    o.rotation_euler.x = math.radians(60)
    for x in (-1.6, 1.6):
        for z in (-1.6, 3.2):
            rod('Guard post', (x, 2.8, z), (x, 8.0, z), .1, 'black', 8)
    box('Guard roof', (0, 8.1, .8), (3.4, .2, 5.0), 'black', .04)
    for i in range(5):
        box('Guard slat', (0, 8.25, -1.2 + i), (3.2, .1, .14), 'iron', 0)
    cyl('Beacon', (1.2, 8.55, 2.8), .3, .5, 'lantern', verts=12)
    for x in (-1.2, 1.2):
        box('Mast rail', (x, 4.6, -2.4), (.35, 8.6, .5), 'iron', .03)
    box('Mast tie', (0, 8.8, -2.4), (2.8, .3, .5), 'iron', .03)
    box('Carriage', (0, 1.4, -2.8), (3.4, 2.0, .3), 'iron', .03)
    for x in (-.9, .9):
        box('Fork', (x, .38, -4.6), (.4, .18, 4.0), 'iron', .02)
    pallet(0, .48, -4.6, 4.2, 3.8)
    wrapped_load(0, 1.08, -4.6, 3.8, 3.4, 2.4, 5703)
    for x in (-1.95, 1.95):
        for z, r in ((-1.4, .75), (4.4, .62)):
            o = cyl('Wheel', (x, r, z), r, .6, 'rubber', verts=18)
            o.rotation_euler.y = math.pi / 2
            o = cyl('Hub', (x * 1.02, r, z), r * .45, .62, 'yellow', verts=12)
            o.rotation_euler.y = math.pi / 2
    box('Number plate', (0, 2.0, 5.42), (1.2, .5, .04), 'paint_white', 0)
    box('Rear lamp', (-1.4, 2.6, 5.42), (.4, .3, .04), 'lantern', 0)
    box('Rear lamp', (1.4, 2.6, 5.42), (.4, .3, .04), 'lantern', 0)
    collision((0, 1.8, 1.6), (4.0, 3.6, 7.8))
    collision((0, 1.8, -4.6), (4.2, 3.6, 4.0))
    collision((0, 4.6, -2.4), (3.0, 8.6, .6))
    save(None, [4.6, 12.0])

if want('lift_shaft'):
    start('lift_shaft')
    # Freight lift shaft round a 6.4 car, open on the -x (floor) and +x (mezzanine) faces, 14 tall.
    for x in (-3.45, 3.45):
        for z in (-3.45, 3.45):
            box('Shaft post', (x, 7.2, z), (.4, 14.4, .4), 'yellow', .03, True)
    for z in (-3.45, 3.45):
        box('Shaft mesh', (0, 7.0, z), (6.5, 13.6, .06), 'glass', 0)
        collision((0, 7.0, z), (6.5, 14.0, .2))
        for y in (.1, 4.8, 9.6, 14.2):
            box('Shaft rail', (0, y, z), (6.6, .2, .16), 'yellow', .02)
        for x in (-2.2, -1.1, 0, 1.1, 2.2):
            rod('Mesh bar', (x, .2, z), (x, 14.0, z), .025, 'chrome', 4)
    box('Shaft top', (0, 14.6, 0), (7.4, .5, 7.4), 'paint_blue', .05)
    box('Motor housing', (0, 15.4, 2.0), (3.0, 1.2, 2.0), 'iron', .06)
    for z in (-1.2, 1.2):
        rod('Hoist cable', (0, 14.4, z), (0, .5, z), .04, 'black', 6)
    box('Warning sign', (-3.5, 3.4, 2.6), (.04, 1.4, 1.2), 'yellow', 0)
    save(None, [7.4, 7.4])

if want('lift_car'):
    start('lift_car')
    # The moving car: origin at its deck surface. Rails on the +-z sides, open at +-x.
    box('Car deck', (0, -.15, 0), (6.2, .3, 6.2), 'steel', .02)
    for i in range(6):
        box('Deck tread', (0, .005, -2.6 + i * 1.04), (6.0, .01, .12), 'iron', 0)
    collision((0, -.15, 0), (6.2, .3, 6.2))
    for s in (-1, 1):
        hazard_strip(-3.1, 3.1, .015, s * 2.85, .02, .5)
    for z in (-2.95, 2.95):
        box('Car rail', (0, 4.0, z), (6.2, .16, .16), 'yellow', .02)
        box('Car rail', (0, 2.0, z), (6.2, .12, .12), 'yellow', .02)
        box('Kick plate', (0, .4, z), (6.2, .8, .1), 'yellow', .02)
        for x in (-3.0, 0, 3.0):
            rod('Car post', (x, 0, z), (x, 4.0, z), .07, 'yellow', 8)
        collision((0, 2.0, z), (6.2, 4.0, .2))
    box('Call panel', (2.4, 2.8, -2.8), (.7, 1.0, .1), 'paint_white', .02)
    box('Call light', (2.4, 3.1, -2.74), (.3, .3, .04), 'leaf', 0)
    save(None, [6.2, 6.2])

if want('lift_gate'):
    start('lift_gate')
    # Safety bar across a 6.4 opening (along x); the bar lifts when the car is level with it.
    for x in (-3.3, 3.3):
        box('Gate post', (x, 2.3, 0), (.3, 4.6, .3), 'yellow', .03, True)
    extra_nodes.append({'name': 'GateBar', 'pos': [0, 3.2, 0], 'mesh': {'shape': 'box', 'size': [6.3, .3, .2], 'mat': 'yellow'}})
    extra_nodes.append({'name': 'GateBarLow', 'pos': [0, 1.6, 0], 'mesh': {'shape': 'box', 'size': [6.3, .22, .16], 'mat': 'black'}})
    collision((0, 2.2, 0), (6.3, 4.4, .3))
    save(None, [6.9, .4])

# ------------------------------------------------------------------ mezzanine
for key, L in (('mezz_rail8', 8.0), ('mezz_rail4', 4.0)):
    if want(key):
        start(key)
        # Mezzanine guard rail along x: 1.1 m posts, top / mid rails and a toe board.
        n = int(L / 2)
        for i in range(n + 1):
            x = -L / 2 + i * L / n
            box('Rail post', (x, 2.2, 0), (.16, 4.4, .16), 'yellow', .02)
        box('Top rail', (0, 4.4, 0), (L, .18, .18), 'yellow', .03)
        box('Mid rail', (0, 2.4, 0), (L, .12, .12), 'yellow', .02)
        box('Toe board', (0, .3, 0), (L, .6, .08), 'yellow', .02)
        collision((0, 2.2, 0), (L, 4.4, .2))
        save(None, [L, .3])

if want('steel_stairs10'):
    start('steel_stairs10')
    # Open steel stairs up to the 2.5 m mezzanine: 8 rises of 1.25, 1.8 treads, 4.4 wide; top at -z.
    W, RISE, T, n = 4.4, 1.25, 1.8, 8
    run = T * n
    th = math.atan2(RISE * n, run)
    for i in range(n):
        top = RISE * (i + 1)
        z = run / 2 - T * (i + .5)
        box('Tread', (0, top - .15, z), (W, .3, T), 'iron', .02)
        box('Tread nosing', (0, top - .02, z + T / 2 - .1), (W, .06, .2), 'yellow', 0)
    S = math.hypot(RISE * n, run)
    # V82: the 1.25 steps were solid treads you had to hop one by one; now they walk as a ramp (with the landing
    # onto the mezzanine) and the railings are solid - the treads are visual.
    stair_ramp(W, RISE * n, run, RISE)
    for s in (-1, 1):
        stair_rail(s * (W / 2 + .1), RISE * n, run, RISE)
    for s in (-1, 1):
        tilt('Stringer', (s * (W / 2 + .1), RISE * n / 2 - .5, 0), (.2, .8, S), 'yellow', th, .02)
        tilt('Handrail', (s * (W / 2 + .1), RISE * n / 2 + 3.8, 0), (.14, .14, S), 'yellow', th, .02)
        for k in range(5):
            t = k / 4
            y = RISE * n * t
            z = run / 2 - run * t
            rod('Stair post', (s * (W / 2 + .1), y, z), (s * (W / 2 + .1), y + 4.2, z), .07, 'yellow', 8)
    save(None, [W + .4, run])

if want('site_office'):
    start('site_office')
    # Mezzanine office cabin 12 (x) x 10 (z) x 9.6: door at +z (x = 3), window bands on +z and +x.
    W, D, H, t = 12.0, 10.0, 9.6, .3
    # Back (-z) and west (-x) walls are solid.
    box('Office wall', (0, H / 2, -D / 2 + t / 2), (W, H, t), 'paint_white', .03, True)
    box('Office wall', (-W / 2 + t / 2, H / 2, 0), (t, H, D), 'paint_white', .03, True)
    # Front (+z): wall below the window band and the door gap at x 1.4 .. 4.6.
    for x0, x1 in ((-W / 2, 1.4), (4.6, W / 2)):
        cx, w = (x0 + x1) / 2, x1 - x0
        box('Office wall', (cx, 1.8, D / 2 - t / 2), (w, 3.6, t), 'paint_white', .03, True)
        box('Window glass', (cx, 5.4, D / 2 - t / 2), (w, 3.6, .08), 'glass', 0)
        box('Window frame', (cx, 7.25, D / 2 - t / 2), (w, .1, t + .06), 'steel', .01)
        box('Window frame', (cx, 3.6, D / 2 - t / 2), (w, .1, t + .06), 'steel', .01)
        collision((cx, 5.4, D / 2 - t / 2), (w, 3.6, t))
        box('Office wall', (cx, 8.45, D / 2 - t / 2), (w, 2.3, t), 'paint_white', .03, True)
    box('Door header', (3.0, 8.0, D / 2 - t / 2), (3.2, 3.2, t), 'paint_white', .03, True)
    box('Door frame', (3.0, 6.35, D / 2 - .02), (3.4, .16, .4), 'steel', .01)
    # East (+x) wall with a window band.
    box('Office wall', (W / 2 - t / 2, 1.8, 0), (t, 3.6, D), 'paint_white', .03, True)
    box('Window glass', (W / 2 - t / 2, 5.4, 0), (.08, 3.6, D - .4), 'glass', 0)
    collision((W / 2 - t / 2, 5.4, 0), (t, 3.6, D))
    box('Office wall', (W / 2 - t / 2, 8.45, 0), (t, 2.3, D), 'paint_white', .03, True)
    for z in (-2.5, 0, 2.5):
        box('Mullion', (W / 2 - t / 2, 5.4, z), (t + .06, 3.6, .12), 'steel', .01)
    box('Office roof', (0, H + .15, 0), (W + .2, .3, D + .2), 'iron', .03, True)
    box('Roof trim', (0, H + .35, D / 2), (W + .2, .2, .1), 'yellow', 0)
    # Inside: desk, monitor, chair, filing cabinet, whiteboard.
    box('Desk top', (-2.0, 3.0, -2.8), (5.6, .16, 2.6), 'oak', .03)
    for x in (-4.6, .6):
        box('Desk panel', (x, 1.46, -2.8), (.12, 2.92, 2.4), 'oak', .02)
    collision((-2.0, 1.56, -2.8), (5.6, 3.08, 2.6))
    box('Monitor', (-2.0, 4.2, -3.6), (2.0, 1.3, .12), 'black', .03)
    box('Monitor glow', (-2.0, 4.2, -3.53), (1.8, 1.1, .01), 'screen', 0)
    box('Keyboard', (-2.0, 3.12, -2.4), (1.6, .08, .5), 'black', .01)
    box('Paper tray', (.0, 3.2, -3.2), (1.0, .3, 1.2), 'paper', .02)
    box('Chair seat', (-2.0, 1.9, -.9), (1.6, .3, 1.6), 'black', .08)
    box('Chair back', (-2.0, 3.0, -.2), (1.6, 2.0, .25), 'black', .08)
    rod('Chair stem', (-2.0, .2, -.9), (-2.0, 1.8, -.9), .08, 'steel', 8)
    collision((-2.0, 1.0, -.9), (1.6, 2.0, 1.6))
    box('Filing cabinet', (-5.0, 2.6, 2.6), (1.6, 5.2, 2.2), 'steel', .04, True)
    for y in (1.0, 2.6, 4.2):
        box('Drawer handle', (-4.18, y, 2.6), (.04, .12, .8), 'chrome', 0)
    box('Whiteboard', (2.5, 5.2, -D / 2 + .34), (5.0, 3.0, .08), 'paint_white', .01)
    for i, k in enumerate(('paint_red', 'paint_blue', 'leaf', 'yellow')):
        box('Marker line', (1.0 + i * .9, 5.6 - i * .4, -D / 2 + .39), (1.8, .08, .01), k, 0)
    box('Ceiling panel', (0, H - .06, 0), (4.0, .08, 2.0), 'lamp', 0)
    save(None, [W + .2, D + .2])
