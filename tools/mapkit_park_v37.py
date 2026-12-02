# ============================================================ V37 park set (奶蛙游乐园)
# exec'd by tools/mapkit_v33.py. 4 units = 1 m; 耄耋 2.64 u, 奶蛙 3.04 u, jump apex 2.17 u.
# Rides with moving parts are split into a static base and a moving part; tools/build_maps_v33.gd
# (RIDES) joins them and attractions.gd turns or swings the moving body.


def box_r(name, p, s, key, rx=0.0, rz=0.0, solid=False, surface='tile', bevel=.03):
    """Box tilted about the game x axis (rx) or z axis (rz), in degrees; collision tilts too."""
    o = box(name, p, s, key, bevel)
    o.rotation_euler = (math.radians(rx), -math.radians(rz), 0)
    if solid:
        collisions.append({'shape': 'box', 'pos': list(p), 'size': list(s), 'rot': [rx, 0, rz], 'surface': surface})
    return o


def box_y(name, p, s, key, yaw=0.0, solid=False, bevel=.03, surface='tile'):
    """Box turned about the vertical axis by yaw degrees (Godot rotation.y), collision included."""
    o = box(name, p, s, key, bevel, rot=yaw)
    if solid:
        collisions.append({'shape': 'box', 'pos': list(p), 'size': list(s), 'rot': [0, yaw, 0], 'surface': surface})
    return o


def frog_face(p, s=1.0, yaw=0.0, key='yellow'):
    """奶蛙 head: round yellow face, bulging eyes, blush and a thin smile; faces local +z turned by yaw."""
    x, y, z = p
    q = math.radians(yaw)
    at = lambda a, b: (x + a * math.cos(q) + b * math.sin(q), z - a * math.sin(q) + b * math.cos(q))
    o = ell('Frog head', (x, y, z), (1.0 * s, .82 * s, .62 * s), key); o.rotation_euler.z = q
    for sx in (-1, 1):
        ex, ez = at(sx * .42 * s, .1 * s); ell('Frog eye', (ex, y + .52 * s, ez), (.32 * s, .3 * s, .3 * s), key)
        ex, ez = at(sx * .42 * s, .3 * s); ell('Eye white', (ex, y + .56 * s, ez), (.21 * s, .21 * s, .21 * s), 'paint_white')
        ex, ez = at(sx * .42 * s, .44 * s); ell('Pupil', (ex, y + .57 * s, ez), (.1 * s, .12 * s, .1 * s), 'black')
        ex, ez = at(sx * .62 * s, .5 * s); ell('Blush', (ex, y - .06 * s, ez), (.15 * s, .08 * s, .08 * s), 'paint_pink')
    mx, mz = at(0, .6 * s); box('Smile', (mx, y - .2 * s, mz), (.6 * s, .05 * s, .05 * s), 'black', .01, rot=yaw)


if want('park_slide'):
    start('park_slide')
    # Playground slide tower (1.5 m deck): a real staircase on local -x, the chute on local +x.
    # The stairs collide as one 33.7 degree ramp so players walk up; the chute carries the
    # 'SlideSurface' node that attractions.gd uses to push sliders down.
    for x in (-1.7, 1.7):
        for z in (-1.7, 1.7):
            cyl('Post', (x, 5.0, z), .22, 10.0, 'paint_blue', True)
    box('Deck', (0, 5.85, 0), (3.8, .3, 3.8), 'paint_red', .04, True)
    for z in (-1.82, 1.82):
        box('Side panel', (0, 6.65, z), (3.4, 1.3, .12), 'paint_blue', .03, True)
        for x in (-1.0, 0, 1.0):
            ell('Panel porthole', (x, 6.7, z * 1.03), (.28, .28, .06), 'yellow')
    box('Roof plate', (0, 9.9, 0), (3.9, .2, 3.9), 'paint_white')
    o = cyl('Roof', (0, 10.75, 0), 2.95, 1.5, 'paint_red', verts=4, r2=.06); o.rotation_euler.z = math.pi / 4
    frog_face((0, 12.2, 0), 1.25, yaw=90)
    # Stairs: ten 15 cm steps over 9 units, stringers, handrails and a balustrade.
    for i in range(10):
        xc = -10.9 + .9 * i + .45
        box('Stair tread', (xc, .6 * (i + 1) - .09, 0), (.9, .18, 2.4), 'oak', .03)
        box('Stair riser', (xc - .43, .6 * i + .3, 0), (.04, .6, 2.3), 'paint_white', .01)
    ang = math.degrees(math.atan2(6.0, 9.0)); L = math.hypot(9.0, 6.0)
    for z in (-1.26, 1.26):
        box_r('Stringer', (-6.4, 2.85, z), (L, .5, .14), 'paint_blue', rz=ang)
        rod('Handrail', (-11.2, 2.2, z), (-1.9, 8.4, z), .07, 'yellow', 8)
        for i in range(0, 10, 2):
            x0 = -10.9 + .9 * i + .45
            rod('Baluster', (x0, .6 * (i + 1), z), (x0, .6 * (i + 1) + 2.0, z), .05, 'paint_white', 6)
    n = (-math.sin(math.radians(ang)), math.cos(math.radians(ang)))
    collisions.append({'shape': 'box', 'pos': [-6.85 - n[0] * .2, 3.0 - n[1] * .2, 0], 'size': [L, .4, 2.4], 'rot': [0, 0, ang], 'surface': 'wood'})
    for x in (-6.4, -3.6):
        cyl('Stair leg', (x, (6.0 * (x + 10.9) / 9.0) / 2, 0), .15, 6.0 * (x + 10.9) / 9.0 - .2, 'paint_blue')
    # Chute: 1.9 -> 10.2 along x, 6.0 -> 0.4 high (34 degrees), a run-out lip at the bottom.
    dx, dy = 8.3, 5.6
    cang = math.degrees(math.atan2(dy, dx)); CL = math.hypot(dx, dy)
    nx, ny = math.sin(math.radians(cang)), math.cos(math.radians(cang))
    mx, my = 1.9 + dx / 2, 6.0 - dy / 2
    box_r('Chute bed', (mx - nx * .15, my - ny * .15, 0), (CL, .3, 2.4), 'yellow', rz=-cang, solid=True)
    for z in (-1.28, 1.28):
        box_r('Chute wall', (mx + nx * .4, my + ny * .4, z), (CL, .8, .16), 'paint_red', rz=-cang, solid=True)
        rod('Chute lip', (1.9 + nx * .8, 6.0 + ny * .8, z), (10.2 + nx * .8, .4 + ny * .8, z), .1, 'paint_red', 8)
    box('Run-out', (11.0, .2, 0), (1.6, .4, 2.4), 'yellow', .05, True)
    for x in (5.0, 8.2):
        h = 6.0 - (x - 1.9) * dy / dx - .35
        cyl('Chute leg', (x, h / 2, 0), .16, h, 'paint_blue')
    extra_nodes.append({'name': 'SlideSurface', 'pos': [mx - nx * .12, my - ny * .12, 0], 'rot': [cang, 90, 0],
                        'scale': [1, 1, CL / 7.12], 'meta': {'sliding_surface': True, 'slide_speed': 12.0}})
    save(6.0, [23.4, 3.9])

if want('trampoline'):
    start('trampoline')
    # Round trampoline (30 cm): the bounce pad launches players to about 2.5 m (attractions.gd).
    cyl('Frame skirt', (0, .55, 0), 2.35, 1.1, 'paint_blue', True)
    cyl('Mat', (0, 1.12, 0), 1.95, .04, 'rubber')
    ring('Safety pad', (0, 1.14, 0), 2.15, .2, 'paint_red')
    ell('Frog print', (0, 1.15, 0), (.8, .02, .65), 'yellow')
    for i in range(8):
        a = i * math.pi / 4
        rod('Spring', (1.95 * math.cos(a), 1.12, 1.95 * math.sin(a)), (2.3 * math.cos(a), 1.08, 2.3 * math.sin(a)), .04, 'chrome', 6)
    extra_nodes.append({'name': 'BouncePad', 'pos': [0, 1.1, 0], 'scale': [1.6, 1, 1.6],
                        'meta': {'launch_pad': True, 'launch_speed': 2.5, 'launch_lift': 20.4}})
    save(1.1, [4.7, 4.7])

if want('teacup_base'):
    start('teacup_base')
    cyl('Ride floor', (0, .04, 0), 7.9, .08, 'concrete')
    ring('Curb', (0, .14, 0), 7.95, .16, 'paint_white')
    for i in range(18):
        a = i * math.pi / 9
        if i in (0, 9):
            continue
        x, z = 8.7 * math.cos(a), 8.7 * math.sin(a)
        cyl('Fence post', (x, 1.2, z), .14, 2.4, 'paint_blue', True)
        b = (i + 1) * math.pi / 9
        if i + 1 not in (9, 18):
            rod('Fence rope', (x, 2.1, z), (8.7 * math.cos(b), 2.1, 8.7 * math.sin(b)), .06, 'paint_pink', 6)
    cyl('Sign post', (9.6, 2.5, 1.6), .12, 5.0, 'paint_white')
    frog_face((9.6, 5.6, 1.6), .9, yaw=90)
    save(None, [18.2, 18.2])

if want('teacup_spinner'):
    start('teacup_spinner')
    cyl('Turntable', (0, .25, 0), 7.3, .5, 'paint_white', True)
    ring('Turntable band', (0, .52, 0), 5.9, .08, 'paint_pink')
    cyl('Teapot body', (0, 2.1, 0), 1.9, 3.2, 'paint_pink', True, r2=1.5)
    cyl('Teapot lid', (0, 3.9, 0), 1.3, .4, 'paint_white'); ell('Lid knob', (0, 4.3, 0), (.35, .3, .35), 'yellow')
    rod('Teapot spout', (1.5, 2.2, 0), (3.0, 3.7, 0), .3, 'paint_pink', 12)
    vring('Teapot handle', (-2.1, 2.4, 0), .85, .2, 'paint_pink')
    colours = ['paint_red', 'paint_blue', 'yellow', 'teal']
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        x, z = 4.5 * math.cos(a), 4.5 * math.sin(a)
        cyl('Saucer', (x, .62, z), 2.0, .24, 'paint_white')
        cyl('Cup', (x, 1.5, z), 1.55, 1.6, colours[i], True, r2=1.75)
        ring('Cup rim', (x, 2.3, z), 1.72, .1, 'paint_white')
        cyl('Cup seat', (x, 2.0, z), 1.45, .62, 'leather')
        h = a + math.pi
        vring('Cup handle', (x + 1.85 * math.cos(h + 1.2), 1.6, z + 1.85 * math.sin(h + 1.2)), .45, .13, colours[i])
        for j in range(5):
            d = h + j * 1.25
            ell('Polka dot', (x + 1.68 * math.cos(d), 1.55, z + 1.68 * math.sin(d)), (.22, .22, .22), 'paint_white')
    save(2.3, [14.6, 14.6])

if want('bumper_rink'):
    start('bumper_rink')
    # Interior 20 x 15 with an entrance in the middle of both long sides.
    box('Rink floor', (0, .04, 0), (20.4, .08, 15.4), 'iron', .02)
    for x in range(-9, 10, 2):
        box('Floor line', (x, .085, 0), (.05, .01, 15.2), 'paint_white', 0)
    for z in (-7.8, 7.8):
        for x0, x1 in ((-10.2, -1.9), (1.9, 10.2)):
            box('Bumper wall', ((x0 + x1) / 2, .6, z), (x1 - x0, 1.2, .4), 'paint_blue', .06, True)
            rod('Bumper top', (x0, 1.25, z), (x1, 1.25, z), .22, 'rubber', 10)
    for x in (-10.3, 10.3):
        box('Bumper wall', (x, .6, 0), (.4, 1.2, 15.2), 'paint_blue', .06, True)
        rod('Bumper top', (x, 1.25, -7.8), (x, 1.25, 7.8), .22, 'rubber', 10)
    for x in (-10.9, 10.9):
        for z in (-8.4, 8.4):
            cyl('Canopy post', (x, 5.0, z), .3, 10.0, 'paint_red', True)
    box('Ceiling grid', (0, 9.6, 0), (21.6, .12, 16.6), 'iron', .02)
    for i in range(11):
        box('Canopy stripe', (-10.0 + i * 2.0, 10.2, 0), (2.0, .2, 17.2), 'paint_red' if i % 2 else 'paint_white', .02)
    for z in (-8.6, 8.6):
        box('Valance', (0, 9.3, z), (22.2, .9, .12), 'yellow', .02)
        for i in range(19):
            ell('Bulb', (-10.8 + i * 1.2, 8.75, z * 1.01), (.16, .2, .16), 'lamp')
    for x in (-10.9, 10.9):
        box('Valance', (x * 1.01, 9.3, 0), (.12, .9, 17.2), 'yellow', .02)
    frog_face((0, 11.6, 8.7), 1.2)
    save(1.2, [22.4, 17.4])

if want('bumper_car'):
    start('bumper_car')
    # V45: one drivable bumper car (scripts/bumper_cars.gd), origin on the rink floor, nose along +x.
    box('Car bumper', (0, .42, 0), (2.7, .36, 1.95), 'rubber', .15)
    box('Car body', (0, .85, 0), (2.4, .7, 1.7), 'paint_red', .2)
    # V125: laid out round the humanoid 奶蛙 sitting in it (scripts/frog_human.gd seats, the same frog-relative
    # places as the 车车爆 cabins): a cushion and a backrest at the back (the pole stays behind it), and a ring wheel
    # on a column up front where the frog's fists close on it, clear of its belly. (Was a seat block mid-car and a
    # small disc wheel low down, inside the seated frog.) Keep in step with scripts/frog_human.gd seat_info.
    box('Car seat', (-.75, 1.375, 0), (.8, .35, 1.3), 'leather', .1)
    box('Car seat back', (-.85, 1.9, 0), (.2, 1.4, 1.3), 'leather', .08)
    bc_hub, bc_r = (.89, 2.33, 0), .44   # (names of their own: these kits share one namespace - R is the project root)
    rod('Steering column', (1.02, 1.2, 0), bc_hub, .05, 'black', 6)
    ring('Steering wheel', bc_hub, bc_r, .06, 'black').rotation_euler.y = math.radians(-97.4)   # face to the driver, top 7.4 degrees toward it
    for bc_d in ((0, 0, 1), (0, 0, -1), (.129, -.992, 0)):   # three spokes: left, right, down
        rod('Steering spoke', bc_hub, (bc_hub[0] + bc_d[0] * bc_r, bc_hub[1] + bc_d[1] * bc_r, bc_d[2] * bc_r), .03, 'black', 6)
    ell('Steering hub', bc_hub, (.12, .12, .12), 'black', seg=10)
    for s in (-1, 1):
        ell('Car eye', (1.15, 1.3, s * .4), (.2, .2, .2), 'paint_white')
        ell('Car pupil', (1.3, 1.32, s * .4), (.08, .1, .1), 'black')
    rod('Pole', (-1.0, 1.2, 0), (-1.0, 9.45, 0), .05, 'chrome', 6)
    ell('Pole spark', (-1.0, 9.45, 0), (.12, .12, .12), 'lamp', seg=8)
    collision((0, .64, 0), (2.7, 1.25, 1.95))
    save(1.27, [2.7, 1.95])

if want('pirate_frame'):
    start('pirate_frame')
    # A-frames 11.6 high at z = +-3; the boat (pirate_boat) hangs from the axle and swings about z.
    lean = math.degrees(math.atan2(5.5, 11.6)); LL = math.hypot(5.5, 11.6)
    for zz in (-3.0, 3.0):
        for s in (-1, 1):
            box_r('A leg', (s * 2.75, 5.8, zz), (.5, LL, .5), 'paint_red', rz=s * lean, solid=True)
            box('Footing', (s * 5.5, .3, zz), (1.4, .6, 1.4), 'concrete', .05, True)
        box('Brace', (0, 5.0, zz), (6.3, .3, .3), 'paint_white', .03, True)
        box('Apex cap', (0, 11.8, zz), (1.0, 1.0, .7), 'yellow', .05)
    rod('Axle', (0, 11.6, -3.4), (0, 11.6, 3.4), .35, 'iron', 16)
    rod('Flag pole', (0, 12.3, 3.0), (0, 15.0, 3.0), .06, 'chrome', 6)
    box('Flag', (.9, 14.4, 3.0), (1.6, 1.0, .05), 'black', .01)
    ell('Flag frog', (.9, 14.4, 3.04), (.3, .26, .05), 'yellow')
    box('Boarding deck', (0, .8, 4.4), (9.0, 1.6, 2.2), 'oak', .05, True)
    box('Boarding step', (0, .4, 6.0), (3.0, .8, 1.0), 'oak', .04, True)
    for x in (-4.4, 4.4):
        box('Deck rail', (x, 2.3, 4.4), (.12, 1.4, 2.2), 'paint_white', .02, True)
    save(1.6, [12.0, 13.2])

if want('pirate_boat'):
    start('pirate_boat')
    # Modelled at rest: hull bottom 1.0 at mid-ships curving up to 2.4 at the ends, deck 2.8.
    for i in range(13):
        xc = -6.0 + i
        b = 1.0 + .04 * xc * xc
        for z in (-1.65, 1.65):
            box('Hull side', (xc, (b + 3.8) / 2, z), (1.04, 3.8 - b, .2), 'paint_red' if i % 2 else 'paint_red', .02)
            box('Hull stripe', (xc, 3.55, z * 1.04), (1.04, .25, .06), 'yellow', .01)
        box('Hull bottom', (xc, b + .15, 0), (1.04, .3, 3.3), 'oak', .02)
    for x in (-6.55, 6.55):
        box('Transom', (x, 3.4, 0), (.2, 2.2, 3.5), 'paint_red', .03)
    box('Deck', (0, 2.65, 0), (11.0, .3, 3.1), 'oak', .04, True)
    for z in (-1.65, 1.65):
        collision((0, 3.3, z), (12.6, 1.0, .2))
    for xb in (-3.0, -1.0, 1.0, 3.0):
        box('Bench', (xb, 3.25, 0), (.7, .9, 3.1), 'oak', .04, True)
    for x in (-5.4, 5.4):
        box('Castle', (x, 3.3, 0), (1.6, 1.0, 3.1), 'oak', .04, True)
    cyl('Mast', (0, 6.1, 0), .18, 4.8, 'oak', True)
    box('Sail', (0, 6.8, 0), (3.0, 3.0, .06), 'paint_white', .01)
    for y in (6.0, 7.6):
        box('Sail stripe', (0, y, .04), (3.0, .4, .02), 'paint_red', .005)
    frog_face((6.9, 4.3, 0), .9, yaw=90)
    for z in (-1.6, 1.6):
        for x in (-4.4, 4.4):
            rod('Arm', (0, 11.6, z), (x, 3.0, z), .17, 'iron', 10)
        rod('Arm', (0, 11.6, z), (0, 3.0, z), .17, 'iron', 10)
    save(2.8, [14.0, 3.6])

if want('park_gate'):
    start('park_gate')
    for x in (-7.0, 7.0):
        box('Gate pillar', (x, 4.5, 0), (1.6, 9.0, 1.6), 'paint_red', .06, True)
        for y in (1.0, 8.2):
            box('Pillar band', (x, y, 0), (1.75, .3, 1.75), 'yellow', .03)
        ell('Pillar ball', (x, 9.6, 0), (.9, .9, .9), 'yellow')
    box('Arch beam', (0, 9.6, 0), (15.0, 1.2, 1.0), 'paint_white', .06)
    for i in range(7):
        for zs in (.52, -.52):
            box('Arch stripe', (-6.0 + i * 2.0, 9.6, zs), (1.0, 1.2, .04), 'paint_red', .01)
    box('Sign board', (0, 11.3, 0), (9.0, 2.2, .3), 'yellow', .08)
    for i, k in enumerate(['paint_red', 'paint_blue', 'paint_pink', 'teal', 'orange', 'paint_red']):
        for zs in (.3, -.3):
            ell('Sign balloon', (-3.75 + i * 1.5, 11.3, zs), (.5, .62, .2), k)
    frog_face((0, 13.6, 0), 2.0, yaw=180)
    for s in (-1, 1):
        for j, k in enumerate(['paint_pink', 'paint_blue', 'yellow']):
            rod('Balloon string', (s * 7.0, 10.4, 0), (s * (7.5 + j * .5), 13.5 + j * .5, .3), .015, 'paint_white', 4)
            ell('Balloon', (s * (7.5 + j * .5), 14.0 + j * .5, .3), (.55, .7, .55), k)
    save(None, [15.8, 1.8])

if want('park_bench'):
    start('park_bench')
    for x in (-2.3, 2.3):
        box('Cast frame', (x, .85, 0), (.2, 1.7, 1.7), 'iron', .05)
        box_r('Back frame', (x, 2.6, -.9), (.2, 1.9, .2), 'iron', rx=-10)
    for i in range(4):
        box('Seat slat', (0, 1.72, -.6 + i * .42), (5.2, .14, .34), 'oak', .03, chip=.004)
    for i in range(3):
        box_r('Back slat', (0, 2.2 + i * .5, -.92 - i * .08), (5.2, .3, .1), 'oak', rx=-10)
    collision((0, 1.65, 0), (5.2, .3, 1.7)); collision((0, .7, 0), (4.8, 1.4, .3)); collision((0, 2.7, -1.0), (5.2, 1.6, .2))
    save(1.8, [5.4, 2.0])

if want('trash_bin'):
    start('trash_bin')
    cyl('Bin', (0, 1.7, 0), .9, 3.4, 'teal', True, r2=1.0)
    cyl('Lid', (0, 3.5, 0), 1.05, .22, 'black'); cyl('Lid slot', (0, 3.62, 0), .5, .06, 'iron')
    for y in (.5, 2.9):
        ring('Bin band', (0, y, 0), .93 + y * .02, .05, 'paint_white')
    frog_face((0, 2.0, .9), .4)
    save(3.6, [2.1, 2.1])

if want('park_lamp'):
    start('park_lamp')
    cyl('Lamp base', (0, .4, 0), .45, .8, 'iron', True)
    cyl('Lamp pole', (0, 5.0, 0), .14, 9.0, 'iron', True)
    for s in (-1, 1):
        rod('Lamp arm', (0, 9.0, 0), (s * 1.0, 9.6, 0), .06, 'iron', 6)
        ell('Lamp globe', (s * 1.0, 9.25, 0), (.45, .5, .45), 'lamp')
        cyl('Lamp cap', (s * 1.0, 9.8, 0), .35, .2, 'iron', r2=.1)
    ell('Finial', (0, 9.9, 0), (.18, .3, .18), 'yellow')
    save(None, [1.0, 1.0])

if want('flower_bed'):
    start('flower_bed')
    pf('flower-bed-708e73', (-1.6, 0, 0), (3.2, 3.0, 3.2), center=True); pf('flower-bed-708e73', (1.6, 0, 0), (3.2, 3.0, 3.2), 180, center=True)   # V106
    collision((0, .6, 0), (6.4, 1.2, 3.2))
    save(1.2, [6.4, 3.2])

if want('queue_rail'):
    start('queue_rail')
    # Switchback queue: three 1.3-wide lanes, rails too high to jump (3.2) and too low to crawl under.
    rails = [(-4.0, 4.0, -2.1), (-4.0, 2.6, -.7), (-2.6, 4.0, .7), (-4.0, 4.0, 2.1)]
    for x0, x1, z in rails:
        for x in (x0, x1):
            cyl('Rail post', (x, 1.6, z), .12, 3.2, 'chrome')
        for y in (1.9, 3.05):
            rod('Rail', (x0, y, z), (x1, y, z), .06, 'chrome', 8)
        box('Rail banner', ((x0 + x1) / 2, 2.45, z), (x1 - x0 - .3, .8, .04), 'paint_red' if z < 0 else 'paint_blue', .01)
        collision(((x0 + x1) / 2, 1.6, z), (x1 - x0 + .24, 3.2, .2))
    save(None, [8.4, 4.6])

if want('snack_kiosk'):
    start('snack_kiosk')
    box('Kiosk body', (0, 4.6, -.5), (7.0, 9.2, 4.0), 'paint_white', .06, True)
    for y in (2.2, 6.8):
        box('Kiosk stripe', (0, y, 1.52), (7.0, .4, .04), 'paint_pink', .01)
    box('Counter', (0, 2.1, 2.0), (7.0, 4.2, 1.0), 'oak', .05, True)
    box('Serving hatch', (0, 6.2, 1.49), (5.6, 3.0, .06), 'black', .02)
    for i in range(7):
        box_r('Awning stripe', (-3.0 + i, 8.1, 2.4), (1.0, .12, 2.2), 'paint_red' if i % 2 else 'paint_white', rx=18)
    box('Roof', (0, 9.35, -.5), (7.4, .3, 4.4), 'paint_red', .04)
    cyl('Cone sign', (0, 11.0, -.5), .9, 2.4, 'mustard', r2=.05).rotation_euler.x = math.pi
    for j, k in enumerate(['paint_pink', 'paint_white', 'mustard']):
        ell('Scoop', (0, 12.4 + j * .55, -.5), (.95 - j * .12, .62, .95 - j * .12), k)
    for x in (-2.4, -1.2, 0, 1.2, 2.4):
        cyl('Cup stack', (x, 4.5, 2.1), .25, .6, 'paint_white', r2=.3)
    save(4.2, [7.4, 5.2])

if want('picnic_table'):
    start('picnic_table')
    box('Table top', (0, 2.9, 0), (4.4, .2, 2.4), 'oak', .04, True, chip=.004)
    for z in (-1.75, 1.75):
        box('Bench plank', (0, 1.72, z), (4.4, .16, .9), 'oak', .04, True, chip=.004)
    for x in (-1.8, 1.8):
        box_r('A leg', (x, 1.45, -.6), (.2, 3.0, .2), 'oak', rx=22); box_r('A leg', (x, 1.45, .6), (.2, 3.0, .2), 'oak', rx=-22)
        box('Leg brace', (x, 1.6, 0), (.2, .15, 4.3), 'oak', .02)
        for z in (-1.0, 1.0):
            collision((x, .8, z), (.22, 1.6, .22))
    cyl('Umbrella pole', (0, 6.0, 0), .08, 6.2, 'chrome', True)
    o = cyl('Umbrella', (0, 9.3, 0), 3.4, 1.2, 'paint_red', verts=8, r2=.1)
    cyl('Umbrella lining', (0, 8.72, 0), 3.35, .04, 'paint_white', verts=8)
    save(3.0, [4.4, 4.4])

if want('ice_cream_cart'):
    start('ice_cream_cart')
    box('Cart body', (0, 1.9, 0), (3.6, 2.6, 1.8), 'paint_white', .12, True)
    box('Cart stripe', (0, 2.6, .91), (3.6, .35, .04), 'paint_pink', .01)
    for x in (-1.2, 1.2):
        vring('Cart wheel', (x, .6, .95), .55, .1, 'black'); vring('Cart wheel', (x, .6, -.95), .55, .1, 'black')
    rod('Cart handle', (-1.8, 2.8, -.6), (-2.6, 3.0, -.6), .06, 'chrome', 6); rod('Cart handle', (-1.8, 2.8, .6), (-2.6, 3.0, .6), .06, 'chrome', 6)
    rod('Cart handle bar', (-2.6, 3.0, -.6), (-2.6, 3.0, .6), .06, 'chrome', 6)
    box('Freezer lid', (0, 3.25, 0), (3.2, .1, 1.5), 'chrome', .02)
    for i, k in enumerate(['paint_pink', 'mustard', 'paint_white', 'leaf']):
        x = -1.2 + i * .8
        cyl('Cone', (x, 3.65, -.2), .18, .7, 'mustard', r2=.02).rotation_euler.x = math.pi
        ell('Scoop', (x, 4.1, -.2), (.25, .22, .25), k)
    cyl('Parasol pole', (1.3, 5.2, .4), .06, 4.0, 'chrome')
    cyl('Parasol', (1.3, 7.3, .4), 2.0, .8, 'paint_pink', verts=10, r2=.08)
    save(3.2, [4.4, 2.2])

if want('balloon_cart'):
    start('balloon_cart')
    box('Balloon cart', (0, 1.1, 0), (2.4, 2.2, 1.6), 'paint_blue', .1, True)
    for x in (-.8, .8):
        vring('Wheel', (x, .5, .85), .45, .08, 'black')
    ks = ['paint_red', 'paint_pink', 'yellow', 'paint_blue', 'teal', 'orange', 'paint_white', 'purple']
    for i in range(14):
        a = i * 2.39; r = .6 + (i % 3) * .45
        bx, bz, by = r * math.cos(a), r * math.sin(a), 7.2 + (i % 4) * .6
        rod('String', (0, 2.2, 0), (bx, by - .6, bz), .012, 'paint_white', 4)
        ell('Balloon', (bx, by, bz), (.5, .62, .5), ks[i % len(ks)])
    frog_face((0, 9.9, 0), .7)
    save(2.2, [2.6, 1.8])

if want('prize_stand'):
    start('prize_stand')
    # 套圈 prize booth, also the 速递 drop-off: plush basket 1.0 -> prize crate 2.0 -> gift box 3.0 ->
    # booth counter 4.0 (route in tools/layout_park_v37.py); the canopy is high enough to jump under.
    cyl('Plush basket', (-4.2, .5, 2.4), 1.0, 1.0, 'sisal', True, r2=1.1)
    for i, k in enumerate(['paint_pink', 'yellow', 'teal']):
        ell('Plush', (-4.5 + i * .35, .85, 2.1 + (i % 2) * .5), (.3, .3, .3), k)
    box('Prize crate', (-3.6, 1.0, 0), (2.0, 2.0, 2.0), 'paint_blue', .06, True)
    box('Crate ribbon', (-3.6, 1.0, 0), (2.04, 2.04, .2), 'yellow', .01); box('Crate ribbon', (-3.6, 1.0, 0), (.2, 2.04, 2.04), 'yellow', .01)
    box('Gift box', (-1.3, 1.5, -.4), (2.2, 3.0, 2.2), 'paint_pink', .06, True)
    box('Gift ribbon', (-1.3, 1.5, -.4), (2.24, 3.04, .22), 'paint_white', .01); box('Gift ribbon', (-1.3, 1.5, -.4), (.22, 3.04, 2.24), 'paint_white', .01)
    box('Booth counter', (2.0, 2.0, -1.4), (4.4, 4.0, 3.0), 'paint_red', .06, True)
    box('Counter top', (2.0, 4.05, -1.4), (4.6, .1, 3.2), 'oak', .02)
    for x in (-.2, 4.2):
        cyl('Booth post', (x, 5.25, -3.1), .14, 10.5, 'paint_white', True)
    box('Prize wall', (2.0, 7.2, -3.05), (4.4, 6.4, .2), 'oak', .04, True)
    for i in range(12):
        ell('Hanging prize', (.4 + (i % 4) * 1.05, 5.4 + (i // 4) * 1.6, -2.8), (.38, .42, .3), ['paint_pink', 'yellow', 'teal', 'paint_blue'][i % 4])
    for i in range(6):
        cyl('Ring peg', (.8 + (i % 3) * 1.2, 4.35, -2.2 + (i // 3) * 1.2), .06, .6, 'chrome')
    box('Canopy', (2.0, 10.6, -1.4), (4.8, .3, 3.6), 'paint_red', .04)
    for i in range(5):
        box('Canopy scallop', (.2 + i * .9, 10.25, .4), (.85, .45, .05), 'paint_white' if i % 2 else 'yellow', .02)
    frog_face((2.0, 11.7, -1.6), .9)
    save(4.0, [9.8, 6.8])
