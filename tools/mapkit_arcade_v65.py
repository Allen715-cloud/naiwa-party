# ============================================================ V65 arcade set, part 2 (电玩城 rebuild)
# exec'd by tools/mapkit_v33.py after the V38 arcade set (uses lamp_node). Two new working machines:
#   giant_crane  a walk-in giant claw machine (13 x 13, door in the front, prize chute front-right);
#                scripts/arcade.gd runs the claw: it picks someone inside, grabs them and drops them
#                out of the chute (ChuteExit, outside). Plush mounds inside are cover.
#   mole_table   打地鼠: a table you can climb (console 2.2 -> top 3.0); scripts/arcade.gd pops the
#                moles out of the 3 x 3 holes and launches whoever stands over one.

if want('giant_crane'):
    start('giant_crane')
    module_meta['arcade_kind'] = 'crane'
    S, H = 6.3, 10.0
    box('Crane floor', (0, .03, 0), (12.6, .06, 12.6), 'carpet', 0)
    for x in (-S, S):
        for z in (-S, S):
            box('Corner post', (x, 5.3, z), (.4, 10.6, .4), 'chrome', .04, True)
    for x0, x1, z in ((-S, S, -S), (-S, -1.6, S), (1.6, S, S)):
        box('Crane glass', ((x0 + x1) / 2, 5.15, z), (x1 - x0, H - .3, .1), 'glass', 0)
        collision(((x0 + x1) / 2, 5.15, z), (x1 - x0, H - .3, .1))
        box('Glass foot', ((x0 + x1) / 2, .25, z), (x1 - x0, .5, .2), 'paint_pink', .02)
    for x in (-S, S):
        box('Crane glass', (x, 5.15, 0), (.1, H - .3, 2 * S), 'glass', 0)
        collision((x, 5.15, 0), (.1, H - .3, 2 * S))
        box('Glass foot', (x, .25, 0), (.2, .5, 2 * S), 'paint_pink', .02)
    for x in (-1.6, 1.6):
        box('Door post', (x, 5.3, S), (.3, 10.6, .3), 'neon_pink', 0)
    box('Door header', (0, 10.0, S), (3.4, .6, .3), 'neon_cyan', 0)
    box('Crane roof', (0, 10.9, 0), (13.2, .5, 13.2), 'paint_pink', .06)
    box('Roof trim', (0, 10.6, S + .02), (13.2, .2, .1), 'neon_cyan', 0)
    for z in (-S + .4, S - .4):
        box('Gantry rail', (0, 10.5, z), (12.4, .2, .3), 'chrome', .02)
    box('Gantry rail', (0, 10.5, 0), (.3, .2, 12.4), 'chrome', .02)
    box('Marquee', (0, 12.0, S - .2), (8.0, 1.6, .3), 'neon_yellow', .04)
    for i in range(6):
        ell('Marquee bulb', (-3.5 + i * 1.4, 12.0, S - .02), (.2, .2, .1), 'lamp', seg=8)
    # Prize chute (front-right corner): a box you can stand on, its mouth dark.
    box('Prize chute', (4.95, 1.3, 4.95), (2.5, 2.6, 2.5), 'paint_white', .04, True)
    box('Chute mouth', (4.95, 2.62, 4.95), (2.0, .04, 2.0), 'black', 0)
    box('Chute flap', (4.95, 1.0, S + .08), (1.8, 1.6, .06), 'black', 0)
    box('Chute sign', (4.95, 3.5, S + .08), (1.8, .5, .06), 'neon_green', 0)
    # Mounds of plush toys to hide behind (soft collision), and loose toys. V79: real plush toys (bears, bunnies,
    # frogs, ducks, cats, a cat's size) piled on a soft heap, instead of coloured blobs.
    r = random.Random(650)
    for cx, cz, w, d, h in ((-4.2, -4.0, 2.6, 2.2, 1.6), (-.6, -4.6, 2.2, 1.6, 1.2), (3.6, -3.4, 2.4, 2.4, 1.8),
                            (-4.6, .6, 1.8, 2.6, 1.4), (4.0, .8, 2.0, 2.0, 1.2), (-1.4, 1.2, 2.2, 1.8, 1.0)):
        ell('Plush heap', (cx, 0, cz), (w * .5, h * .75, d * .5), 'plush', lumpy=.05, seg=14)
        heap = lambda dx, dz, w=w, d=d, h=h: max(0.0, h * .75 * math.sqrt(max(0.0, 1 - (dx / (w * .5)) ** 2 - (dz / (d * .5)) ** 2)) - .25)
        plush_pile((cx, 0, cz), 7, 1.45, r, (w * .4, d * .4), heap)
        collision((cx, h / 2, cz), (w * .8, h, d * .8), 'fabric')
    plush_pile((0, 0, -1.0), 10, 1.3, r, (5.0, 3.6))
    # Console outside, front-left.
    box('Crane console', (-4.4, 1.2, 7.3), (2.0, 2.4, 1.4), 'paint_pink', .06, True)
    box('Console top', (-4.4, 2.45, 7.3), (2.1, .1, 1.5), 'black', .02)
    start_knob((-3.95, 2.5, 7.5), (0, 1, 0), plate=0, size=1.15)   # V86 (was a fixed 'Big button')
    rod('Joystick', (-4.9, 2.5, 7.3), (-4.9, 3.1, 7.4), .06, 'black', 6); ell('Joystick ball', (-4.9, 3.15, 7.42), (.16, .16, .16), 'paint_red', seg=8)
    extra_nodes.append({'name': 'Control', 'pos': [-4.4, 1.9, 8.15]})
    extra_nodes.append({'name': 'ChuteExit', 'pos': [4.95, .15, 8.2]})
    lamp_node((0, 11.45, S - .2), .35)
    save(None, [13.4, 15.6])

if want('mole_table'):
    start('mole_table')
    module_meta['arcade_kind'] = 'moles'
    box('Mole table', (0, 1.45, 0), (6.0, 2.9, 6.0), 'paint_blue', .08)
    box('Mole top', (0, 2.95, 0), (6.0, .1, 6.0), 'yellow', .02)
    for x in (-1.8, 0, 1.8):
        for z in (-1.8, 0, 1.8):
            cyl('Mole hole', (x, 3.01, z), .62, .02, 'black', verts=20)
            ring('Hole rim', (x, 3.02, z), .66, .05, 'paint_red')
    for s in (-1, 1):
        box('Table bumper', (s * 3.0, 3.1, 0), (.16, .2, 6.0), 'paint_red', .04)
        box('Table bumper', (0, 3.1, s * 3.0), (6.0, .2, .16), 'paint_red', .04)
    collision((0, 1.5, 0), (6.0, 3.0, 6.0))
    box('Mole console', (0, 1.1, 3.55), (2.4, 2.2, 1.1), 'paint_red', .06, True)
    box('Console face', (0, 1.3, 4.11), (2.0, 1.4, .02), 'neon_yellow', 0)
    start_knob((.6, 2.2, 3.65), (0, 1, 0), plate=0, size=.9)   # V86 (was a fixed 'Start button')
    rod('Mallet handle', (-.7, 2.2, 3.5), (-.2, 2.9, 3.2), .07, 'oak', 6)
    cyl('Mallet head', (-.15, 2.95, 3.15), .3, .7, 'paint_red', verts=14).rotation_euler.y = math.pi / 2
    cyl('Score post', (0, 4.6, -3.2), .1, 3.2, 'chrome')
    box('Score board', (0, 6.4, -3.2), (3.0, 1.2, .3), 'black', .04)
    for x in (-.8, .8):
        box('Score digits', (x, 6.4, -3.04), (.9, .7, .02), 'neon_cyan', 0)
    extra_nodes.append({'name': 'Control', 'pos': [0, 1.9, 4.2]})
    lamp_node((0, 7.3, -3.2), .3)
    save(3.0, [6.0, 7.2])
