# ============================================================ V38 arcade set (电玩城)
# exec'd by tools/mapkit_v33.py. Interactive machines carry the nodes scripts/arcade.gd expects:
# 'Control' (press E), 'StatusLamp' (own material), claw 'Emitter', dance tiles + 'AnimatedDisplay';
# the module root gets meta arcade_kind. Fronts face +z.


def lamp_node(p, r=.3):
    extra_nodes.append({'name': 'StatusLamp', 'pos': list(p), 'mesh': {'shape': 'cyl', 'r': r, 'h': r, 'mat': 'lamp'}})


def start_knob(p, normal, style='button', plate=.9, size=1.0, up=None):
    """V86: where the machine's start button / lever sits: on the surface at p, sticking out along normal. scripts/
    arcade.gd builds the moving knob there (a big glowing push button, or a pull lever swinging in the normal-up
    plane), a backing plate of side `plate` (0 when the kit already has a panel) and the 'E' hint, and lights / moves
    it when the machine is started. `up` (default world up, or the machine front for an upward button) is the
    direction a lever leans back toward and gets pulled away from."""
    meta = {'control_style': style, 'control_normal': list(normal), 'control_plate': plate, 'control_size': size}
    if up:
        meta['control_up'] = list(up)
    extra_nodes.append({'name': 'StartKnob', 'pos': list(p), 'meta': meta})


def placed(build, pos, yaw=0.0, tilt=0.0):
    """V79: run build() (parts made around the origin, facing +z) and move what it made to pos, turned by yaw
    degrees (as Godot rotation.y) and tipped back by tilt degrees."""
    before = set(bpy.context.scene.objects)
    build()
    m = Matrix.Translation(Vector(point(pos))) @ Matrix.Rotation(math.radians(yaw), 4, 'Z') @ Matrix.Rotation(math.radians(tilt), 4, 'X')
    for o in set(bpy.context.scene.objects) - before:
        o.matrix_world = m @ o.matrix_world


PLUSH_COLOURS = {'bear': ['plush', 'mustard', 'paint_pink'], 'bunny': ['paint_white', 'paint_pink', 'plush'], 'frog': ['leaf', 'yellow'],
                 'duck': ['yellow'], 'cat': ['orange', 'paint_white', 'paint_blue']}


def plush_toy(kind, s=1.0, colour=None):
    """V79: a sitting plush toy about s tall (bear, bunny, frog, duck, cat) at the origin, facing +z: a soft body
    and head, ears or eyes on stalks, a muzzle or beak, stubby arms and legs - so a claw machine full of them reads
    as toys, not blobs."""
    c = colour or PLUSH_COLOURS[kind][0]
    seg = 10
    e = lambda name, p, r, key=c, sg=seg: ell(name, (p[0] * s, p[1] * s, p[2] * s), (r[0] * s, r[1] * s, r[2] * s), key, seg=sg)
    if kind == 'duck':
        e('Plush body', (0, .30, 0), (.36, .30, .40)); e('Plush head', (0, .72, .10), (.24, .23, .22))
        e('Plush beak', (0, .68, .33), (.12, .05, .11), 'orange', 8)
        for x in (-1, 1):
            e('Plush wing', (x * .33, .34, -.02), (.08, .18, .24)); e('Plush foot', (x * .14, .04, .26), (.10, .04, .13), 'orange', 8)
            e('Plush eye', (x * .10, .80, .27), (.035, .035, .025), 'black', 6)
        return
    if kind == 'frog':
        e('Plush body', (0, .30, 0), (.40, .30, .36)); e('Plush belly', (0, .30, .22), (.28, .22, .16), 'cream')
        for x in (-1, 1):
            e('Plush eye bulb', (x * .17, .62, .10), (.13, .13, .12)); e('Plush eye', (x * .17, .64, .21), (.07, .07, .03), 'paint_white', 8)
            e('Plush pupil', (x * .17, .64, .235), (.035, .035, .02), 'black', 6)
            e('Plush leg', (x * .27, .08, .18), (.15, .08, .2)); e('Plush arm', (x * .30, .28, .20), (.08, .16, .08))
        e('Plush mouth', (0, .46, .33), (.14, .02, .02), 'paint_red', 6)
        return
    # Bears, bunnies and cats share a body: a round tummy, a big head, arms in front, legs out.
    e('Plush body', (0, .30, 0), (.32, .30, .28)); e('Plush tummy', (0, .28, .18), (.20, .18, .12), 'cream')
    e('Plush head', (0, .76, .02), (.28, .26, .25))
    e('Plush muzzle', (0, .70, .23), (.12, .08, .07), 'cream', 8)
    e('Plush nose', (0, .73, .30), (.035, .03, .025), 'black' if kind == 'bear' else 'paint_pink', 6)
    for x in (-1, 1):
        e('Plush eye', (x * .10, .82, .22), (.035, .04, .025), 'black', 6)
        e('Plush arm', (x * .29, .36, .10), (.09, .17, .09)); e('Plush leg', (x * .15, .08, .20), (.11, .09, .15))
        if kind == 'bear':
            e('Plush ear', (x * .19, 1.0, 0), (.09, .09, .05))
        elif kind == 'bunny':
            e('Plush ear', (x * .10, 1.16, -.02), (.07, .24, .05)); e('Plush ear in', (x * .10, 1.16, .02), (.04, .18, .02), 'paint_pink', 6)
        else:
            o = cyl('Plush ear', (x * .16 * s, .99 * s, 0), .08 * s, .16 * s, c, verts=4, r2=.005)
            o.rotation_euler.y = x * .25


def plush_pile(origin, n, scale, rng_, spread=(1.0, 1.0), lift=None):
    """Scatter n plush toys around origin (x, y, z), random kinds, colours and turns."""
    kinds = list(PLUSH_COLOURS)
    for i in range(n):
        kind = kinds[(i + rng_.randrange(5)) % 5]
        colour = rng_.choice(PLUSH_COLOURS[kind])
        dx, dz = rng_.uniform(-spread[0], spread[0]), rng_.uniform(-spread[1], spread[1])
        y = origin[1] + (lift(dx, dz) if lift else 0.0)
        placed(lambda: plush_toy(kind, scale * rng_.uniform(.85, 1.15), colour), (origin[0] + dx, y, origin[2] + dz), rng_.uniform(-50, 50), rng_.uniform(-12, 18))


if want('claw_machine'):
    start('claw_machine')
    module_meta['arcade_kind'] = 'claw'
    box('Claw base', (0, 1.6, 0), (3.0, 3.2, 2.6), 'neon_pink' if False else 'paint_pink', .08)
    box('Base trim', (0, 3.15, 1.31), (3.0, .1, .04), 'neon_cyan', 0)
    for x in (-1.45, 1.45):
        for z in (-1.25, 1.25):
            box('Glass post', (x, 4.9, z), (.1, 3.4, .1), 'chrome', .02)
    for s in ((0, 4.9, 1.25, 2.8, 3.4, .04), (0, 4.9, -1.25, 2.8, 3.4, .04)):
        box('Glass', (s[0], s[1], s[2]), (s[3], s[4], s[5]), 'glass', 0)
    for x in (-1.45, 1.45):
        box('Glass', (x, 4.9, 0), (.04, 3.4, 2.4), 'glass', 0)
    box('Canopy', (0, 7.1, 0), (3.1, 1.0, 2.7), 'paint_pink', .08)
    box('Marquee', (0, 7.1, 1.37), (2.6, .7, .04), 'neon_yellow', 0)
    # V79: a heap of little plush toys (were 14 coloured blobs).
    pr = random.Random(381)
    plush_pile((0, 3.2, -.1), 9, .62, pr, (.95, .75))
    plush_pile((0, 3.55, -.1), 4, .62, pr, (.6, .5))
    rod('Gantry', (-1.3, 6.4, 0), (1.3, 6.4, 0), .05, 'chrome', 6)
    rod('Claw cable', (0, 6.4, 0), (0, 5.4, 0), .02, 'chrome', 4)
    for a in (0, 2.1, 4.2):
        rod('Claw finger', (0, 5.4, 0), (.3 * math.cos(a), 5.0, .3 * math.sin(a)), .04, 'chrome', 4)
    box('Prize chute', (-.9, 2.6, 1.32), (.9, .9, .06), 'black', .02)
    box('Start panel', (0, 2.0, 1.33), (1.2, .7, .08), 'black', .03)
    start_knob((0, 2.0, 1.37), (0, 0, 1), plate=0, size=.8)
    rod('Joystick', (.6, 3.3, 1.35), (.6, 3.7, 1.45), .05, 'black', 6); ell('Joystick ball', (.6, 3.75, 1.47), (.13, .13, .13), 'paint_red', seg=8)
    collision((0, 3.8, 0), (3.0, 7.6, 2.6))
    extra_nodes.append({'name': 'Control', 'pos': [0, 2.0, 1.48]})
    extra_nodes.append({'name': 'Emitter', 'pos': [0, 3.0, 1.95]})
    lamp_node((0, 7.75, 0))
    save(None, [3.0, 2.6])

if want('hockey_table'):
    start('hockey_table')
    module_meta['arcade_kind'] = 'hockey'
    # 气垫球: playing surface 3.56 (puck runs x +-4.25, z +-1.4 at 3.70, see arcade.gd).
    box('Table body', (0, 1.7, 0), (9.6, 3.4, 3.2), 'paint_blue', .08, True)
    box('Table top', (0, 3.48, 0), (10.0, .16, 3.6), 'paint_white', .03, True)
    box('Centre line', (0, 3.565, 0), (.06, .01, 3.4), 'paint_red', 0)
    ring('Centre circle', (0, 3.57, 0), .9, .03, 'paint_red')
    for z in (-1.75, 1.75):
        box('Rail', (0, 3.68, z), (10.0, .25, .12), 'neon_cyan', .02, True)
    for x in (-4.95, 4.95):
        box('End rail', (x, 3.68, 0), (.12, .25, 3.6), 'neon_cyan', .02, True)
        box('Goal slot', (x, 3.57, 0), (.14, .02, 1.2), 'black', 0)
    for x in (-3.6, 3.6):
        cyl('Mallet', (x, 3.7, .6), .32, .25, 'paint_red' if x < 0 else 'paint_blue')
    box('End panel', (-5.2, 2.2, 0), (.4, 1.2, 1.4), 'black', .04, True)
    start_knob((-5.4, 2.05, 0), (-1, 0, 0), 'lever', plate=0)
    cyl('Score post', (0, 5.6, -2.0), .1, 4.4, 'chrome')
    box('Score board', (0, 7.6, -2.0), (3.0, 1.2, .3), 'black', .04)
    for x in (-.8, .8):
        box('Score digits', (x, 7.6, -1.84), (.9, .7, .02), 'neon_yellow', 0)
    extra_nodes.append({'name': 'Control', 'pos': [-5.48, 2.2, 0]})
    lamp_node((0, 8.45, -2.0))
    save(3.56, [10.6, 4.2])

if want('dance_stage'):
    start('dance_stage')
    module_meta['arcade_kind'] = 'dance'
    # 跳舞机: four light-up pads on a 22 cm stage; the waves throw dancers off one side.
    box('Stage', (0, .45, 1.9), (8.0, .9, 5.8), 'black', .06, True)
    box('Stage glow', (0, .88, 4.81), (8.0, .06, .04), 'neon_pink', 0)
    box('Pad frame', (0, .905, 1.85), (7.6, .01, 5.3), 'chrome', 0)
    box('Cabinet', (0, 4.5, -2.1), (8.0, 9.0, 2.2), 'black', .06, True)
    box('Screen bezel', (0, 5.6, -.99), (6.4, 4.0, .04), 'iron', .02)
    for x in (-3.4, 3.4):
        box('Speaker', (x, 2.6, -.95), (1.0, 2.4, .1), 'black', .04)
        for y in (2.0, 3.1):
            vring('Speaker cone', (x, y, -.88), .35, .06, 'chrome')
        box('Neon arch', (x, 6.0, -.95), (.14, 8.0, .14), 'neon_cyan', 0)
    box('Neon arch', (0, 9.95, -.95), (6.94, .14, .14), 'neon_cyan', 0)
    rod('Hand bar', (-3.2, 2.7, -.55), (3.2, 2.7, -.55), .06, 'chrome', 6)
    for x in (-3.2, 3.2):
        rod('Bar post', (x, .9, -.55), (x, 2.7, -.55), .06, 'chrome', 6)
    box('Coin box', (4.25, 2.0, 0), (.5, 1.4, 1.0), 'black', .04, True)
    start_knob((4.5, 2.0, 0), (1, 0, 0), 'lever', plate=0)
    for x in (-1.85, 1.85):
        for z in (.55, 3.15):
            extra_nodes.append({'name': 'DanceTile', 'pos': [x, .92, z], 'mesh': {'shape': 'box', 'size': [3.5, .04, 2.4], 'mat': 'lamp'}, 'meta': {'dance_tile': True}})
    extra_nodes.append({'name': 'AnimatedDisplay', 'pos': [0, 5.6, -.96], 'mesh': {'shape': 'box', 'size': [6.0, 3.6, .02], 'mat': 'screen'}})
    extra_nodes.append({'name': 'Control', 'pos': [4.55, 2.0, 0]})
    lamp_node((0, 9.3, -2.1))
    save(.9, [8.6, 8.2])

if want('jump_pad'):
    start('jump_pad')
    # Neon launch pad: launches the player in their look direction (attractions.gd launch_pad).
    # V79: a sloped rim (1.9 at the floor -> 1.25 on top, 27 degrees) so you walk straight onto it - the old
    # straight 0.3 edge stopped you and needed a hop.
    cyl('Pad base', (0, .15, 0), 1.9, .3, 'black', verts=32, r2=1.25)
    collisions.append({'shape': 'convex', 'points': [[r * math.cos(k * math.pi / 8), y, r * math.sin(k * math.pi / 8)] for k in range(16) for r, y in ((1.9, 0.0), (1.25, .3))], 'surface': 'tile'})
    ring('Pad ring', (0, .31, 0), 1.15, .07, 'neon_cyan')
    ring('Pad ring', (0, .31, 0), .7, .05, 'neon_pink')
    for a in (0, 2.09, 4.19):
        box_y('Pad chevron', (.4 * math.cos(a), .31, .4 * math.sin(a)), (.35, .02, .12), 'neon_yellow', -math.degrees(a), bevel=0)
    extra_nodes.append({'name': 'LaunchPad', 'pos': [0, .3, 0], 'meta': {'launch_pad': True}})
    save(.3, [3.8, 3.8])

if want('vr_base'):
    start('vr_base')
    cyl('VR floor', (0, .04, 0), 6.4, .08, 'carpet')
    ring('VR rim', (0, .1, 0), 6.4, .12, 'neon_purple')
    for i in range(14):
        a = i * 2 * math.pi / 14
        if i in (0, 7):
            continue
        cyl('Rail post', (7.0 * math.cos(a), 1.2, 7.0 * math.sin(a)), .12, 2.4, 'chrome', True)
        b = a + 2 * math.pi / 14
        if i + 1 not in (7, 14):
            ax, az, bx, bz = 7.0 * math.cos(a), 7.0 * math.sin(a), 7.0 * math.cos(b), 7.0 * math.sin(b)
            rod('Rail', (ax, 2.3, az), (bx, 2.3, bz), .05, 'neon_cyan', 6)
            rod('Rail', (ax, 1.3, az), (bx, 1.3, bz), .04, 'neon_purple', 6)
            # V79: the rope is a real barrier now (it used to let you walk straight through between the posts).
            collisions.append({'shape': 'box', 'pos': [(ax + bx) / 2, 1.2, (az + bz) / 2], 'size': [math.hypot(bx - ax, bz - az), 2.4, .2],
                               'rot': [0, math.degrees(math.atan2(-(bz - az), bx - ax)), 0], 'surface': 'tile'})
    cyl('Sign post', (7.6, 3.0, 2.0), .1, 6.0, 'chrome')
    box('VR sign', (7.6, 6.4, 2.0), (.2, 1.4, 2.6), 'neon_purple', .04)
    save(None, [15.0, 15.0])

if want('vr_spinner'):
    start('vr_spinner')
    # V79: deck 4.6 (was 5.6) so there is a walkway between it and the now-solid rope fence (7.0).
    cyl('VR deck', (0, .2, 0), 4.6, .4, 'black', True)
    ring('Deck glow', (0, .42, 0), 4.35, .06, 'neon_cyan')
    cyl('Centre pillar', (0, 2.9, 0), 1.0, 5.0, 'black', True)
    for y in (1.6, 3.0, 4.4):
        ring('Pillar ring', (0, y, 0), 1.03, .06, 'neon_pink')
    # V79: four VR motion seats facing out (were egg pods that read as toilets): a motion base on pistons, a
    # racing seat with bolsters, armrests and joysticks, and the VR headset hanging on its arm in front of the face.
    def vr_seat():
        cyl('Motion base', (0, .65, 0), .85, .5, 'black', verts=20)
        ring('Base glow', (0, .92, 0), .86, .05, 'neon_purple')
        for k in range(3):
            q = k * 2 * math.pi / 3
            rod('Piston', (.5 * math.cos(q), .9, .5 * math.sin(q)), (.55 * math.cos(q), 1.4, .55 * math.sin(q)), .08, 'chrome', 8)
        box('Seat platform', (0, 1.45, 0), (1.7, .2, 1.9), 'chrome', .03)
        box('Footrest', (0, 1.25, 1.05), (1.2, .12, .5), 'chrome', .02)
        box('Seat cushion', (0, 1.75, .1), (1.4, .35, 1.3), 'velvet', .12)
        o = box('Seat back', (0, 2.75, -.62), (1.4, 1.9, .3), 'velvet', .12); o.rotation_euler.x = -.26
        o = box('Headrest', (0, 3.85, -.92), (.9, .45, .3), 'black', .1); o.rotation_euler.x = -.26
        for x in (-1, 1):
            o = box('Bolster', (x * .78, 2.55, -.5), (.22, 1.7, .4), 'neon_pink', .08); o.rotation_euler.x = -.26
            box('Armrest', (x * .85, 2.3, .2), (.24, .14, 1.0), 'black', .04)
            rod('Joystick', (x * .85, 2.35, .6), (x * .85, 2.75, .65), .05, 'black', 6)
            ell('Joystick ball', (x * .85, 2.8, .66), (.1, .1, .1), 'paint_red', seg=8)
        rod('Headset arm', (0, 3.9, -1.15), (0, 4.75, -.7), .07, 'chrome', 8)
        rod('Headset arm', (0, 4.75, -.7), (0, 4.75, .2), .07, 'chrome', 8)
        rod('Headset cable', (0, 4.75, .2), (0, 4.45, .25), .03, 'black', 6)
        box('VR headset', (0, 4.25, .25), (.8, .42, .5), 'black', .1)
        box('Headset visor', (0, 4.25, .51), (.7, .26, .03), 'neon_cyan', 0)
        ring('Head strap', (0, 4.25, .05), .38, .04, 'black')
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        x, z = 3.5 * math.cos(a), 3.5 * math.sin(a)
        yaw = math.degrees(math.pi / 2 - a)          # local +z (the seat's front) points outward
        placed(vr_seat, (x, .4, z), yaw)
        th = math.radians(yaw)
        local = lambda lx, lz: (x + lx * math.cos(th) + lz * math.sin(th), z - lx * math.sin(th) + lz * math.cos(th))
        c1 = local(0, .1); c2 = local(0, -.7)
        collisions.append({'shape': 'box', 'pos': [c1[0], 1.2, c1[1]], 'size': [1.7, 1.6, 2.0], 'rot': [0, yaw, 0], 'surface': 'fabric'})
        collisions.append({'shape': 'box', 'pos': [c2[0], 3.0, c2[1]], 'size': [1.6, 2.2, .45], 'rot': [0, yaw, 0], 'surface': 'fabric'})
    save(2.0, [11.2, 11.2])

if want('racing_sim'):
    start('racing_sim')
    for s in (-1, 1):
        x = s * 1.6
        box('Sim base', (x, .5, 0), (3.0, 1.0, 5.0), 'black', .06, True)
        box('Base neon', (x, .2, 2.51), (2.8, .08, .04), 'neon_yellow' if s < 0 else 'neon_green', 0)
        box('Bucket seat', (x, 1.5, 1.0), (1.8, 1.0, 1.8), 'paint_red' if s < 0 else 'paint_blue', .2, True)
        box_r('Seat back', (x, 2.6, 1.9), (1.8, 2.2, .3), 'paint_red' if s < 0 else 'paint_blue', rx=-12, solid=True)
        box('Screen hood', (x, 2.8, -1.9), (3.0, 3.6, 1.2), 'black', .1, True)
        box('ScreenGlass_sim', (x, 2.9, -1.28), (2.6, 2.0, .02), 'screen', 0)
        vring('Steering wheel', (x, 2.4, -.6), .45, .07, 'black')
        box('Pedals', (x, 1.1, -1.0), (1.0, .2, .4), 'chrome', .02)
        box('Marquee', (x, 5.0, -1.9), (2.8, .7, 1.0), 'neon_cyan' if s < 0 else 'neon_pink', .04)
    # V65: the screens play; E starts a race and the seats jolt.
    module_meta['arcade_kind'] = 'racing'
    # V86: a start console between the two seats at the front; V87: a pull lever on top (the user asked for levers on
    # this row), leaning back and pulled toward you.
    box('Start console', (0, 1.4, 2.05), (1.1, .8, .8), 'black', .05, True)
    box('Console neon', (0, 1.79, 2.46), (1.1, .04, .04), 'neon_cyan', 0)
    start_knob((0, 1.8, 2.05), (0, 1, 0), 'lever', plate=.7, up=(0, 0, -1))
    extra_nodes.append({'name': 'Control', 'pos': [0, 1.8, 2.7]})
    lamp_node((0, 5.7, -1.9), .25)
    save(2.0, [6.2, 5.0])

if want('basketball_machine'):
    start('basketball_machine')
    # 投篮机: run up the step and the 12 degree ball lane to stand under the hoop (4.0 high).
    box('Front step', (0, .6, 5.5), (3.6, 1.2, 1.0), 'paint_red', .05, True)
    box('Front cabinet', (0, 1.2, 4.0), (3.6, 2.4, 2.0), 'black', .05, True)
    box('Cabinet glow', (0, 2.3, 5.01), (3.4, .1, .04), 'neon_yellow', 0)
    box('Lane body', (0, 1.2, -.8), (3.6, 2.4, 7.6), 'black', .05, True)
    th = math.degrees(math.atan2(1.6, 7.6)); LL = math.hypot(7.6, 1.6)
    ny, nz = math.cos(math.radians(th)), math.sin(math.radians(th))
    box_r('Ball lane', (0, 3.2 - .15 * ny, -.8 - .15 * nz), (3.4, .3, LL), 'oak', rx=th, solid=True, surface='wood')
    for x in (-1.85, 1.85):
        box('Side net', (x, 4.2, -.8), (.1, 3.6, 7.6), 'glass', .01, True)
        box('Net frame', (x, 6.05, -.8), (.14, .12, 7.6), 'paint_red', .01)
    box('Backboard wall', (0, 8.0, -4.8), (3.6, 8.0, .3), 'black', .04, True)
    box('Backboard', (0, 9.6, -4.6), (2.4, 1.6, .08), 'paint_white', .02)
    box('Backboard square', (0, 9.3, -4.55), (.9, .7, .02), 'paint_red', 0)
    ring('Hoop', (0, 8.9, -4.1), .55, .05, 'orange')
    box('Score display', (0, 11.0, -4.6), (3.0, 1.0, .1), 'neon_yellow', .02)
    # V79: no balls fixed to the machine any more - the real ones roll out of it.
    # V65: E sends basketballs rolling down the lane from the hoop end.
    module_meta['arcade_kind'] = 'hoops'
    start_knob((0, 1.78, 5.0), (0, 0, 1), plate=.85, size=1.1)   # V86: on the cabinet face above the step
    extra_nodes.append({'name': 'Control', 'pos': [0, 1.9, 6.15]})
    extra_nodes.append({'name': 'Emitter', 'pos': [0, 4.7, -3.4]})
    lamp_node((0, 11.8, -4.6))
    save(4.0, [3.8, 11.2])

if want('coin_pusher'):
    start('coin_pusher')
    box('Pusher cabinet', (0, 1.6, 0), (6.0, 3.2, 4.4), 'paint_red', .1, True)
    box('Pusher glass', (0, 4.6, 0), (5.6, 2.8, 4.0), 'glass', .02)
    box('Pusher roof', (0, 6.2, 0), (6.0, .5, 4.4), 'paint_red', .08)
    collision((0, 4.75, 0), (6.0, 3.1, 4.4))
    for i in range(40):
        cyl('Coin', (rng.uniform(-2.4, 2.4), 3.3 + (i % 3) * .05, rng.uniform(-1.6, 1.6)), .18, .05, 'gold')
    # V65: the pusher shelf slides back and forth; E spills coins out of the tray.
    module_meta['arcade_kind'] = 'pusher'
    extra_nodes.append({'name': 'Pusher', 'pos': [0, 3.7, -.8], 'mesh': {'shape': 'box', 'size': [5.2, .3, 2.0], 'mat': 'chrome'}})
    start_knob((0, 2.5, 2.2), (0, 0, 1), plate=.85)   # V86: between the two coin slot panels
    extra_nodes.append({'name': 'Control', 'pos': [0, 2.4, 2.35]})
    extra_nodes.append({'name': 'Emitter', 'pos': [0, 1.7, 2.9]})
    lamp_node((0, 6.75, 0))
    for s in (-1, 1):
        box('Coin slot panel', (s * 1.5, 2.6, 2.21), (2.0, 1.0, .04), 'neon_yellow', 0)
        box('Coin tray', (s * 1.5, 1.2, 2.3), (1.6, .3, .4), 'chrome', .02)
    for x in range(-2, 3):
        ell('Bulb', (x * 1.2, 6.5, 2.2), (.18, .18, .18), 'lamp', seg=8)
    save(None, [6.0, 4.6])

if want('boxing_machine'):
    start('boxing_machine')
    box('Boxing cabinet', (0, 4.0, -.3), (2.4, 8.0, 1.6), 'black', .06, True)
    box('Score panel', (0, 6.6, .51), (1.8, 1.2, .04), 'neon_yellow', 0)
    box('Arm mount', (0, 5.2, .45), (.6, .6, .5), 'chrome', .03)
    # V65: the punch bag swings out from BagPivot (scripts/arcade.gd builds and swings it).
    module_meta['arcade_kind'] = 'boxing'
    extra_nodes.append({'name': 'BagPivot', 'pos': [0, 5.2, .75]})
    start_knob((.72, 2.2, .5), (0, 0, 1), plate=.8)   # V86: under the glove rack
    extra_nodes.append({'name': 'Control', 'pos': [1.0, 2.2, 1.0]})
    lamp_node((0, 8.3, -.3))
    box('Glove rack', (1.0, 3.0, .55), (.3, .5, .3), 'chrome', .02)
    ell('Glove', (1.0, 3.4, .7), (.3, .25, .35), 'paint_red', seg=10)
    save(None, [2.4, 2.4])

if want('token_machine'):
    start('token_machine')
    box('Token cabinet', (0, 2.8, 0), (2.0, 5.6, 1.6), 'paint_blue', .08, True)
    box('Token screen', (0, 4.0, .81), (1.4, 1.0, .02), 'screen', 0)
    box('Note slot', (0, 3.0, .82), (.8, .1, .04), 'black', 0)
    box('Coin cup', (0, 1.4, .9), (1.0, .4, .3), 'chrome', .03)
    box('Token sign', (0, 5.9, 0), (2.0, .6, 1.6), 'neon_yellow', .04)
    module_meta['arcade_kind'] = 'tokens'
    start_knob((0, 2.2, .8), (0, 0, 1), plate=.8)   # V86: between the coin cup and the note slot
    extra_nodes.append({'name': 'Control', 'pos': [0, 2.0, .95]})
    extra_nodes.append({'name': 'Emitter', 'pos': [0, 1.5, 1.4]})
    lamp_node((0, 6.45, 0), .25)
    save(None, [2.0, 1.8])

if want('prize_counter'):
    start('prize_counter')
    # 兑奖台, also the 速递 drop-off (same tiers as the park prize stand):
    # plush bin 1.0 -> prize crate 2.0 -> gift tower 3.0 -> glass counter 4.0.
    cyl('Plush bin', (-4.2, .5, 2.4), 1.0, 1.0, 'paint_pink', True, r2=1.1)
    for i in range(4):
        ell('Plush', (-4.5 + i * .3, .95, 2.2 + (i % 2) * .4), (.3, .28, .3), ['plush', 'yellow', 'teal', 'paint_blue'][i])
    box('Prize crate', (-3.6, 1.0, 0), (2.0, 2.0, 2.0), 'neon_purple', .06, True)
    box('Gift tower', (-1.3, 1.5, -.4), (2.2, 3.0, 2.2), 'paint_blue', .06, True)
    box('Gift ribbon', (-1.3, 1.5, -.4), (2.24, 3.04, .2), 'yellow', .01)
    box('Prize counter', (2.0, 2.0, -1.4), (4.4, 4.0, 3.0), 'black', .06, True)
    box('Showcase glass', (2.0, 2.6, .11), (4.2, 2.4, .04), 'glass', 0)
    for i in range(4):
        ell('Showcase prize', (.6 + i * .95, 2.2, -.2), (.3, .35, .3), ['neon_pink', 'neon_cyan', 'yellow', 'plush'][i])
    box('Counter top', (2.0, 4.05, -1.4), (4.6, .1, 3.2), 'chrome', .02)
    for x in (-.2, 4.2):
        cyl('Wall post', (x, 4.75, -3.1), .12, 9.5, 'chrome', True)
    box('Prize wall', (2.0, 7.0, -3.05), (4.4, 6.0, .2), 'carpet', .03, True)
    for i in range(12):
        ell('Hanging plush', (.4 + (i % 4) * 1.05, 5.2 + (i // 4) * 1.5, -2.8), (.38, .45, .3), ['plush', 'yellow', 'teal', 'paint_blue'][i % 4])
    ell('Giant teddy', (2.0, 9.6, -2.6), (.9, 1.0, .7), 'mustard')
    box('Neon sign', (2.0, 10.7, -2.95), (3.6, .8, .1), 'neon_pink', .02)
    # V65: E at the counter: plush prizes pop over the glass.
    module_meta['arcade_kind'] = 'prize'
    # V86: a service podium in front of the glass, its button on top.
    cyl('Podium post', (2.0, .95, .75), .14, 1.9, 'chrome', True)
    cyl('Podium foot', (2.0, .05, .75), .45, .1, 'black')
    box('Podium top', (2.0, 2.0, .75), (.8, .2, .7), 'neon_purple', .04, True)
    start_knob((2.0, 2.1, .75), (0, 1, 0), plate=.62, size=.85)
    extra_nodes.append({'name': 'Control', 'pos': [2.0, 2.3, 1.2]})   # V86: in front of the podium (was behind it at .3)
    extra_nodes.append({'name': 'Emitter', 'pos': [2.0, 4.8, -.6]})
    lamp_node((2.0, 11.35, -2.95), .25)
    save(4.0, [9.8, 6.8])

if want('fight_cabinet'):
    start('fight_cabinet')
    box('Cabinet body', (0, 3.6, -.2), (2.6, 7.2, 2.0), 'paint_blue', .06, True)
    box_r('ScreenGlass_fight', (0, 5.0, .82), (2.2, 1.8, .04), 'screen', rx=-10)
    box_r('Control deck', (0, 3.4, 1.15), (2.6, .3, 1.0), 'black', rx=8, solid=True)
    for i in range(6):
        ell('Arcade button', (-.4 + (i % 3) * .3, 3.55, 1.0 + (i // 3) * .25), (.08, .04, .08), ['neon_pink', 'neon_yellow', 'neon_cyan'][i % 3], seg=8)
    rod('Stick', (-.9, 3.5, 1.1), (-.9, 3.9, 1.1), .04, 'black', 6); ell('Stick ball', (-.9, 3.95, 1.1), (.12, .12, .12), 'paint_red', seg=8)
    box('Marquee', (0, 7.0, .5), (2.5, .8, .9), 'neon_purple', .04)
    for s in (-1, 1):
        box('Side art', (s * 1.32, 3.5, -.2), (.02, 5.6, 1.7), 'neon_cyan' if s < 0 else 'neon_pink', 0)
    module_meta['arcade_kind'] = 'fight'
    # V86: a big start button on the cabinet front under the control deck (the deck itself is above a player's eyes).
    start_knob((0, 2.3, .8), (0, 0, 1), plate=.85)
    extra_nodes.append({'name': 'Control', 'pos': [0, 2.4, 1.6]})
    lamp_node((0, 7.55, .5), .22)
    save(None, [2.6, 2.6])

if want('photo_booth'):
    start('photo_booth')
    # 大头贴: walk in behind the curtain; inside a camera screen and a bench. A hiding spot.
    W, D, H = 5.0, 4.0, 8.0
    box('Booth back', (0, H / 2, -D / 2 + .1), (W, H, .2), 'paint_pink', .04, True)
    for x in (-W / 2 + .1, W / 2 - .1):
        box('Booth side', (x, H / 2, 0), (.2, H, D), 'paint_pink', .04, True)
    for x0, x1 in ((-W / 2, -1.2), (1.2, W / 2)):
        box('Booth front', ((x0 + x1) / 2, H / 2, D / 2 - .1), (x1 - x0, H, .2), 'paint_pink', .04, True)
    box('Booth header', (0, 7.0, D / 2 - .1), (2.4, 2.0, .2), 'paint_pink', .04, True)
    box('Booth roof', (0, H + .1, 0), (W + .2, .2, D + .2), 'paint_white', .04, True)
    for i in range(6):
        box('Curtain strip', (-1.0 + i * .4, 3.5, D / 2 + .02), (.36, 5.6, .03), 'neon_purple' if i % 2 else 'plush', 0)
    box('Camera screen', (W / 2 - .22, 4.2, 0), (.04, 1.6, 2.2), 'screen', 0)
    ell('Camera', (W / 2 - .25, 5.3, 0), (.1, .2, .2), 'black', seg=8)
    box('Booth bench', (-1.3, .9, -1.2), (2.0, 1.8, 1.2), 'black', .1, True)
    box('Ring light', (W / 2 - .22, 5.3, 0), (.02, .9, .9), 'lamp', 0)
    box('Backdrop', (0, 4.0, -D / 2 + .21), (4.4, 6.0, .02), 'neon_purple', 0)
    for i, k in enumerate(['neon_cyan', 'neon_yellow', 'neon_pink']):
        box('Star sticker', (-1.8, 5.4 + i * .7, D / 2 + .01), (.4, .4, .02), k, 0)
    # V65: E inside by the camera: three flashes.
    module_meta['arcade_kind'] = 'photo'
    start_knob((W / 2 - .2, 2.3, .6), (-1, 0, 0), plate=.8)   # V86: on the side wall under the camera screen
    extra_nodes.append({'name': 'Control', 'pos': [W / 2 - .45, 2.3, .6]})
    extra_nodes.append({'name': 'FlashPoint', 'pos': [W / 2 - .6, 5.3, 0]})
    lamp_node((0, H + .45, 0), .25)
    save(1.8, [5.2, 4.2])

if want('neon_column'):
    start('neon_column')
    box('Column', (0, 6.0, 0), (1.6, 12.0, 1.6), 'black', .04, True)
    for i, (x, z) in enumerate(((-.81, 0), (.81, 0), (0, -.81), (0, .81))):
        box('Neon tube', (x, 6.0, z), (.06 if x else .5, 11.0, .5 if x else .06), ['neon_cyan', 'neon_pink', 'neon_purple', 'neon_yellow'][i], 0)
    save(None, [1.7, 1.7])

if want('arcade_bench'):
    start('arcade_bench')
    box('Bench seat', (0, 1.4, 0), (5.0, .8, 1.8), 'velvet', .2, True)
    box('Bench base', (0, .5, 0), (4.6, 1.0, 1.4), 'black', .05)
    box('Bench glow', (0, .1, .71), (4.6, .06, .04), 'neon_purple', 0)
    collision((0, .5, 0), (4.6, 1.0, 1.4))
    save(1.8, [5.0, 1.8])

if want('arcade_stool'):
    start('arcade_stool')
    cyl('Stool base', (0, .08, 0), .7, .16, 'chrome')
    cyl('Stool pole', (0, .95, 0), .1, 1.6, 'chrome', True)
    cyl('Stool seat', (0, 1.72, 0), .75, .2, 'paint_red', True)
    ring('Foot ring', (0, .8, 0), .5, .04, 'chrome')
    save(1.8, [1.5, 1.5])
