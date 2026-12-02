# ============================================================ V61 park additions (奶蛙游乐园 rebuilt)
# exec'd by tools/mapkit_v33.py after the depot / spa sets (uses wedge / tilt). Humped lagoon bridges, a
# mirror maze, the log-flume tower with its stairs and flume, two viewing terraces, the frog castle
# backdrop and lagoon rocks. The yellow frog-face decorations belong to this park only.

def frog_head(c, s):
    """Yellow 奶蛙 face badge (park-only decoration), facing +z."""
    ell('Frog head', c, (1.0 * s, .82 * s, .3 * s), 'yellow', seg=16)
    for x in (-.52, .52):
        ell('Frog eye', (c[0] + x * s, c[1] + .3 * s, c[2] + .25 * s), (.22 * s, .24 * s, .08 * s), 'paint_white', seg=10)
        ell('Frog pupil', (c[0] + x * s, c[1] + .3 * s, c[2] + .31 * s), (.1 * s, .12 * s, .04 * s), 'black', seg=8)
    box('Frog smile', (c[0], c[1] - .28 * s, c[2] + .28 * s), (.7 * s, .04 * s, .04 * s), 'black', 0)


if want('arch_bridge'):
    start('arch_bridge')
    # Humped footbridge over the lagoon: 10 long (along z), 4.4 wide, crown 1.4 above the banks.
    L, W, H = 10.0, 4.4, 1.4
    for s in (-1, 1):
        z0, z1 = s * L / 2, 0.0
        verts = [(-W / 2, 0, z0), (W / 2, 0, z0), (-W / 2, 0, z1), (W / 2, 0, z1), (-W / 2, H, z1), (W / 2, H, z1)] if s > 0 else \
                [(-W / 2, 0, z1), (W / 2, 0, z1), (-W / 2, 0, z0), (W / 2, 0, z0), (-W / 2, H, z1), (W / 2, H, z1)]
        th = math.atan2(H, L / 2)
        n = 10
        for k in range(n):
            t = (k + .5) / n
            z = z0 + (z1 - z0) * t
            y = H * t
            o = box('Bridge plank', (0, y - .08, z), (W, .16, L / 2 / n + .02), 'pine', .02)
            o.rotation_euler.x = th * (1 if s > 0 else -1)
        for x in (-W / 2 + .1, W / 2 - .1):
            for k in range(4):
                t = k / 3
                z = z0 + (z1 - z0) * t
                rod('Rail post', (x, H * t, z), (x, H * t + 2.6, z), .1, 'yellow', 8)
            rod('Handrail', (x, 2.6, z0), (x, H + 2.6, z1), .08, 'paint_white', 8)
        pts = [[-W / 2, 0, z0], [W / 2, 0, z0], [-W / 2, H, z1], [W / 2, H, z1], [-W / 2, H - .3, z1], [W / 2, H - .3, z1], [-W / 2, -.3, z0], [W / 2, -.3, z0]]
        collisions.append({'shape': 'convex', 'points': pts, 'surface': 'wood'})
        for x in (-W / 2 + .1, W / 2 - .1):
            collisions.append({'shape': 'box', 'pos': [x, H / 2 + 1.3, z0 / 2], 'size': [.2, 2.6, L / 2], 'rot': [math.degrees(th) * (1 if s > 0 else -1), 0, 0], 'surface': 'tile'})
    box('Bridge keystone', (0, H + .2, 0), (W + .3, .3, .5), 'paint_red', .03)
    save(None, [W + .4, L])

if want('mirror_maze'):
    start('mirror_maze')
    # 镜子迷宫: 16 x 16, walls 6 high on a 4 x 4 grid of cells, mirror panels both faces, an entrance on
    # each side, several loops inside; striped awnings over the entrances.
    H, T = 6.0, .3
    # V76: each mirror face also gets a marker (centre on the glass, outward normal, size) - scripts/mirrors.gd
    # turns the nearest ones into live mirrors; the silver panel stays underneath for the rest.
    def panel_marker(pos, normal, size):
        extra_nodes.append({'name': 'MirrorPanel%d' % len(extra_nodes), 'pos': list(pos), 'meta': {'mirror_panel': True, 'mirror_normal': list(normal), 'mirror_size': list(size)}})
    def seg(a, b, horiz):
        if horiz:
            (x0, z), x1 = a, b
            c, L = ((x0 + x1) / 2, z), x1 - x0
            box('Maze frame', (c[0], H / 2, c[1]), (L, H, T), 'paint_white', .02)
            for s in (-1, 1):
                box('Mirror', (c[0], H / 2 + .2, c[1] + s * (T / 2 + .01)), (L - .3, H - .8, .02), 'mirror', 0)
                panel_marker((c[0], H / 2 + .2, c[1] + s * (T / 2 + .02)), (0, 0, s), (L - .3, H - .8))
            collision((c[0], H / 2, c[1]), (L, H, T))
        else:
            (x, z0), z1 = a, b
            c, L = (x, (z0 + z1) / 2), z1 - z0
            box('Maze frame', (c[0], H / 2, c[1]), (T, H, L), 'paint_white', .02)
            for s in (-1, 1):
                box('Mirror', (c[0] + s * (T / 2 + .01), H / 2 + .2, c[1]), (.02, H - .8, L - .3), 'mirror', 0)
                panel_marker((c[0] + s * (T / 2 + .02), H / 2 + .2, c[1]), (s, 0, 0), (L - .3, H - .8))
            collision((c[0], H / 2, c[1]), (T, H, L))
    # Outer walls with one gap each (N x -4..0, S x 0..4, W z 0..4, E z -4..0).
    for x0, x1 in ((-8, -4), (0, 8)):
        seg((x0, -8), x1, True)
    for x0, x1 in ((-8, 0), (4, 8)):
        seg((x0, 8), x1, True)
    for z0, z1 in ((-8, 0), (4, 8)):
        seg((-8, z0), z1, False)
    for z0, z1 in ((-8, -4), (0, 8)):
        seg((8, z0), z1, False)
    for x0, z in ((-8, -4), (0, -4), (-4, 0), (4, 0), (-8, 4), (0, 4)):
        seg((x0, z), x0 + 4, True)
    for x, z0 in ((-4, -4), (4, -8), (0, 0), (4, 4)):
        seg((x, z0), z0 + 4, False)
    box('Maze floor', (0, .02, 0), (15.8, .04, 15.8), 'paint_pink', .01)
    for (x, z, a) in ((-2, -8.6, 0), (2, 8.6, 180), (-8.6, 2, 90), (8.6, -2, -90)):
        o = box('Awning', (x, H + .3, z), (4.6, .3, 1.6), 'paint_red', .04, rot=a)
        for k in range(4):
            box('Awning stripe', (x + (k - 1.5) * 1.1 * math.cos(math.radians(a)), H + .47, z - (k - 1.5) * 1.1 * math.sin(math.radians(a))), (.5, .04, 1.6) if a in (0, 180) else (1.6, .04, .5), 'paint_white', 0)
    for x, z in ((-8, -8), (8, -8), (-8, 8), (8, 8)):
        cyl('Corner tower', (x, H / 2 + .5, z), .7, H + 1, 'paint_blue', verts=12)
        cyl('Tower cap', (x, H + 1.6, z), .9, 1.2, 'paint_red', verts=12, r2=.05)
    frog_head((0, H + 1.6, 8.2), 1.4)
    save(None, [17.0, 17.0])

FLUME_TOP = 10.0
if want('log_flume'):
    start('log_flume')
    # Log flume down into the lagoon: wooden trough from the tower deck (local z -9, height 10) to an exit
    # 2.4 over the water at z +9 (so the lagoon stays walkable underneath); a SlideSurface carries riders.
    L, top, bot = 18.0, FLUME_TOP, 2.4
    th = math.atan2(top - bot, L)
    S = math.hypot(top - bot, L) - .4
    n2 = (math.cos(th), math.sin(th))
    mid = (top + bot) / 2
    tilt('Flume bed', (0, mid - n2[0] * .15, -n2[1] * .15), (3.2, .3, S), 'pine', th, .03, True)
    tilt('Flume water', (0, mid + n2[0] * .02, n2[1] * .02), (2.8, .02, S - .2), 'water', th, 0)
    for s in (-1, 1):
        tilt('Flume side', (s * 1.7, mid + n2[0] * .5, n2[1] * .5), (.25, 1.4, S), 'wood', th, .04, True)
    for k in range(5):
        t = (k + .5) / 5
        z = -L / 2 + L * t
        y = top - (top - bot) * t - .3
        rod('Flume strut', (-1.6, y, z), (1.6, y, z), .1, 'wood', 6)
        for s in (-1, 1):
            rod('Flume leg', (s * 1.5, -1.4, z), (s * 1.5, y, z), .14, 'wood', 6)
    # V76: no log boat parked at the bottom - riders ran into it and lost their speed (user).
    extra_nodes.append({'name': 'SlideSurface', 'pos': [0, mid, 0], 'rot': [math.degrees(th), 0, 0], 'meta': {'sliding_surface': True, 'slide_half': [1.5, S / 2], 'slide_speed': 12.0}})
    save(None, [3.8, L])

if want('flume_tower'):
    start('flume_tower')
    # Wooden tower: deck 5 x 5 at height 10, roofed; rails except the flume start (-x) and the stair top (+z).
    D = 5.0
    box('Tower deck', (0, FLUME_TOP - .2, 0), (D, .4, D), 'pine', .03, True)
    for x in (-2.3, 2.3):
        for z in (-2.3, 2.3):
            box('Tower post', (x, FLUME_TOP / 2, z), (.4, FLUME_TOP, .4), 'wood', .03, True)
            rod('Roof post', (x, FLUME_TOP, z), (x, FLUME_TOP + 4.4, z), .1, 'wood', 6)
    for k in range(4):
        y = 1.5 + k * 2.2
        box('Tower brace', (0, y, -2.3), (4.6, .2, .2), 'wood', .02)
        box('Tower brace', (2.3, y, 0), (.2, .2, 4.6), 'wood', .02)
    box('Tower roof', (0, FLUME_TOP + 4.6, 0), (6.2, .3, 6.2), 'paint_red', .04)
    cyl('Roof peak', (0, FLUME_TOP + 5.6, 0), 3.0, 1.8, 'paint_red', verts=4, r2=.1).rotation_euler.z = math.radians(45)
    # Rails: north (-z) and east (+x) closed; west is the flume start, south is the stair top.
    box('Deck rail', (0, FLUME_TOP + 1.6, -2.4), (5.0, 3.2, .16), 'yellow', .02, True)
    box('Deck rail', (2.4, FLUME_TOP + 1.6, 0), (.16, 3.2, 5.0), 'yellow', .02, True)
    frog_head((0, FLUME_TOP + 3.0, -2.6), .9)
    save(FLUME_TOP, [6.2, 6.2])

if want('wood_stairs10'):
    start('wood_stairs10')
    # Wooden stairs up to the tower deck: 8 rises of 1.25, 1.8 treads, 4 wide; top at -z.
    W, RISE, T, n = 4.0, 1.25, 1.8, 8
    run = T * n
    th = math.atan2(RISE * n, run)
    S = math.hypot(RISE * n, run)
    for i in range(n):
        top = RISE * (i + 1)
        z = run / 2 - T * (i + .5)
        box('Tread', (0, top - .15, z), (W, .3, T), 'pine', .02)
    # V80: the steps (1.25 rises) collide as one walkable 35 degree ramp - you walk straight up instead of hopping
    # every step - with a flat landing into the tower deck (V81: starting past the ramp's crest, no lip).
    # V82: shared helpers (mapkit_v33.stair_ramp / stair_rail); the railings are solid.
    stair_ramp(W, RISE * n, run, RISE, 'wood')
    for s in (-1, 1):
        stair_rail(s * (W / 2 + .1), RISE * n, run, RISE)
        tilt('Stringer', (s * (W / 2 + .1), RISE * n / 2 - .5, 0), (.2, .8, S), 'wood', th, .02)
        tilt('Handrail', (s * (W / 2 + .1), RISE * n / 2 + 3.8, 0), (.14, .14, S), 'yellow', th, .02)
        for k in range(5):
            t = k / 4
            rod('Stair post', (s * (W / 2 + .1), RISE * n * t, run / 2 - run * t), (s * (W / 2 + .1), RISE * n * t + 4.0, run / 2 - run * t), .08, 'wood', 6)
    save(None, [W + .4, run])

if want('park_terrace'):
    start('park_terrace')
    # Viewing terrace: 14 x 5, top 2.4, stairs (two 1.2 steps) at both ends, low rail along the back.
    W, D, H = 14.0, 5.0, 2.4
    box('Terrace', (0, H / 2, 0), (W, H, D), 'sandstone', .06, True)
    box('Terrace top', (0, H + .02, 0), (W - .2, .04, D - .2), 'paint_red', .01)
    for s in (-1, 1):
        for k, h in enumerate((1.2, 2.4)):
            x = s * (W / 2 + 2.4 - k * 1.2 - .6)
            box('Terrace step', (x, h / 2, 0), (1.2, h, D), 'sandstone', .04, True)
    box('Back rail', (0, H + 1.2, -D / 2 + .1), (W, 2.4, .2), 'paint_white', .03, True)
    for x in (-6.0, -2.0, 2.0, 6.0):
        cyl('Rail post', (x, H + 1.3, -D / 2 + .1), .18, 2.6, 'yellow', verts=10)
    for x in (-4.5, 4.5):
        box('Planter', (x, H + .5, D / 2 - .5), (2.4, 1.0, .8), 'wood', .04)
        ell('Flowers', (x, H + 1.1, D / 2 - .5), (1.2, .4, .4), 'paint_pink', seg=10)
    save(H, [W + 4.8, D])

if want('frog_castle'):
    start('frog_castle')
    # 奶蛙城堡 backdrop against the north wall (faces +z): curtain wall with a closed gate, four towers with
    # blue cone roofs and yellow flags, a big frog face over the gate.
    W, D, H = 30.0, 4.0, 14.0
    box('Castle wall', (0, H / 2, 0), (W, H, D), 'paint_white', .1, True)
    for k in range(13):
        box('Merlon', (-W / 2 + 1.2 + k * 2.3, H + .6, 0), (1.2, 1.2, D), 'paint_white', .06)
    box('Gate', (0, 4.0, D / 2 + .02), (6.0, 8.0, .1), 'rosewood', .02)
    ell('Gate arch', (0, 8.0, D / 2 + .02), (3.0, 1.6, .06), 'rosewood', seg=16)
    box('Gate band', (0, 3.0, D / 2 + .08), (6.0, .3, .04), 'gold', 0)
    for x, h in ((-13.0, 20.0), (-6.5, 17.0), (6.5, 17.0), (13.0, 20.0)):
        cyl('Castle tower', (x, h / 2, 0), 2.2, h, 'paint_white', True, verts=16)
        cyl('Tower roof', (x, h + 2.4, 0), 2.7, 4.8, 'paint_blue', verts=16, r2=.05)
        rod('Flag pole', (x, h + 4.6, 0), (x, h + 7.0, 0), .05, 'black', 6)
        box('Flag', (x + .8, h + 6.4, 0), (1.5, .9, .05), 'yellow', 0)
        for y in (h * .45, h * .75):
            box('Tower window', (x, y, 2.2), (.8, 1.4, .1), 'paint_blue', 0)
    frog_head((0, 11.0, D / 2 + .1), 2.6)
    save(None, [W + 2, D + 2])

if want('lake_rock'):
    start('lake_rock')
    ell('Rock', (0, .9, 0), (2.0, 1.5, 1.6), 'stone_grey', lumpy=.08, seg=14)
    ell('Rock', (1.5, .6, .9), (1.1, 1.0, 1.0), 'stone_grey', lumpy=.07, seg=12)
    ell('Moss', (-.2, 2.2, 0), (1.0, .2, .8), 'leaf', lumpy=.04, seg=10)
    collision((.2, 1.1, .2), (3.6, 2.2, 3.0))
    save(None, [4.2, 3.6])


# ------------------------------------------------------------------ V83 big Ferris wheel
# The old wheel (a v24 scene scaled x2) hung its cabins right on the rim, so the turning rim, spokes and face
# pushed through the cabins and their riders (user: riders jittered on its insides). This one is built like a
# real wheel: two rims with their spokes in planes either side of the cabins (z +-RIM_Z), the cabins swinging on
# hanger bars between them in a clear middle plane - nothing that turns ever passes through a cabin, and you can
# jump from cabin to cabin along that plane. Wheel plane x-y, axle along z; the builder composes the parts
# (big_wheel) and attractions.gd turns them.
WHEEL_HUB, WHEEL_R, RIM_Z, FRAME_Z, CABIN_HANG, WHEEL_N = 16.0, 10.5, 2.5, 3.6, 5.2, 10
if want('ferris_frame'):
    start('ferris_frame')
    # Static: an A-frame each side (planes z = +-FRAME_Z) carrying the axle.
    for s in (-1, 1):
        z = s * FRAME_Z
        for x in (-7.2, 7.2):
            rod('Frame leg', (x, 0, z), (0, WHEEL_HUB, z), .32, 'paint_white', 10)
            box('Footing', (x, .3, z), (1.6, .6, 1.6), 'concrete', .05, True)
        for y in (5.0, 10.5):
            w = 7.2 * (1 - y / WHEEL_HUB)
            rod('Frame brace', (-w, y, z), (w, y, z), .16, 'paint_white', 8)
        box('Bearing', (0, WHEEL_HUB, z), (1.5, 1.5, .9), 'iron', .08, True)
    rod('Axle', (0, WHEEL_HUB, -FRAME_Z - .4), (0, WHEEL_HUB, FRAME_Z + .4), .5, 'iron', 16)
    save(None, [16.0, 2 * FRAME_Z + 1.6])

if want('ferris_rotor'):
    start('ferris_rotor')
    auto_ground = False   # modelled round its hub: nothing here lies on a floor (the lower hanger bars and spokes need collision)
    # Turning part, modelled round the hub (origin): hub drum, two rims, spokes, the hanger bars the cabins swing on.
    drum('Hub drum', (0, 0, 0), 1.5, .56, 2 * RIM_Z + .4, 'paint_red', seg=32)
    for s in (-1, 1):
        z = s * RIM_Z
        vring('Rim', (0, 0, z), WHEEL_R, .22, 'yellow')
        vring('Inner rim', (0, 0, z), WHEEL_R * .55, .12, 'paint_white')
        for k in range(WHEEL_N * 2):
            a = k * math.pi / WHEEL_N
            r0 = 1.4 if k % 2 == 0 else WHEEL_R * .55
            rod('Spoke', (math.cos(a) * r0, math.sin(a) * r0, z), (math.cos(a) * WHEEL_R, math.sin(a) * WHEEL_R, z), .1, 'paint_white', 8)
        for k in range(WHEEL_N * 2):
            a = (k + .5) * math.pi / WHEEL_N
            ell('Rim bulb', (math.cos(a) * WHEEL_R, math.sin(a) * WHEEL_R, z * 1.1), (.16, .16, .16), 'lamp', seg=8)
    for k in range(WHEEL_N):
        a = k * 2 * math.pi / WHEEL_N
        rod('Hanger bar', (math.cos(a) * WHEEL_R, math.sin(a) * WHEEL_R, -RIM_Z), (math.cos(a) * WHEEL_R, math.sin(a) * WHEEL_R, RIM_Z), .13, 'iron', 10)
    frog_face((0, 0, -RIM_Z - .45), 1.1, yaw=180)   # on the hub, toward the park
    module_meta.update({'wheel_radius': WHEEL_R, 'wheel_hub': WHEEL_HUB, 'cabin_hang': CABIN_HANG, 'wheel_count': WHEEL_N})
    save(None, [2 * WHEEL_R + 1, 2 * RIM_Z + 1])

if want('ferris_cabin'):
    start('ferris_cabin')
    # Open cabin, floor top at the origin, hanging CABIN_HANG below its pivot: low walls (hop over them to jump to
    # the next cabin), corner posts, a roof, a yoke up to the hanger bar, one bench along the back.
    L, D = 3.4, 3.0
    box('Cabin floor', (0, -.15, 0), (L, .3, D), 'paint_white', .04, True)
    for z in (-D / 2 + .07, D / 2 - .07):
        box('Cabin wall', (0, .4, z), (L, .8, .14), 'paint_red', .03, True)
    for x in (-L / 2 + .07, L / 2 - .07):
        box('Cabin wall', (x, .4, 0), (.14, .8, D), 'paint_red', .03, True)
    for x in (-L / 2 + .1, L / 2 - .1):
        for z in (-D / 2 + .1, D / 2 - .1):
            rod('Cabin post', (x, .8, z), (x, 4.45, z), .07, 'chrome', 8)
    box('Cabin roof', (0, 4.6, 0), (L + .4, .3, D + .4), 'paint_red', .06, True)
    box('Roof cap', (0, 4.85, 0), (L - .4, .2, D - .4), 'paint_white', .04)
    for z in (-1.2, 1.2):
        rod('Yoke', (0, 4.9, z), (0, CABIN_HANG, z), .1, 'iron', 8)
        cyl('Yoke eye', (0, CABIN_HANG, z), .2, .14, 'iron', verts=10).rotation_euler.x = math.pi / 2
    box('Cabin bench', (0, .3, D / 2 - .5), (L - .6, .6, .6), 'leather', .06, True)
    save(None, [L + .4, D + .4])