# ============================================================ V60 spa set (奶蛙洗浴中心 rebuilt)
# exec'd by tools/mapkit_v33.py. The two-storey 洗浴中心: marble columns, grand staircases with a red
# runner and gold banisters, a water slide from the first-floor gallery into the big pool, pool steps,
# a crystal chandelier, sauna benches and stove, a TV wall, the buffet, foot-bath basins, ping-pong
# and mahjong tables, a gold lobby screen, glass entrance doors and lobby sofas.

UPPER = 12.0  # first-floor deck top


def column(H):
    box('Column base', (0, .3, 0), (1.9, .6, 1.9), 'marble', .05)
    cyl('Base torus', (0, .75, 0), .85, .3, 'marble', verts=24)
    cyl('Column shaft', (0, H / 2, 0), .66, H - 1.6, 'marble', True, verts=24, r2=.6)
    for k in range(12):
        a = k * math.pi / 6
        rod('Flute', (math.cos(a) * .64, 1.0, math.sin(a) * .64), (math.cos(a) * .58, H - 1.0, math.sin(a) * .58), .05, 'paint_white', 5)
    cyl('Gold ring', (0, H - .95, 0), .72, .18, 'gold', verts=24)
    cyl('Capital', (0, H - .55, 0), .95, .6, 'gold', verts=24, r2=.7)
    box('Abacus', (0, H - .12, 0), (2.0, .24, 2.0), 'marble', .04)


if want('spa_column'):
    start('spa_column')
    column(11.5)
    save(None, [2.0, 2.0])
if want('spa_column_tall'):
    start('spa_column_tall')
    column(23.6)
    save(None, [2.0, 2.0])

if want('grand_stair'):
    start('grand_stair')
    # Grand staircase: rises 12 over 17 toward -z, 5 wide. Collision is the smooth slope (so it walks like
    # a ramp); visually 24 marble steps with a red runner and gold banisters on both sides.
    L, W, H, n = 17.0, 5.0, UPPER, 24
    th = math.atan2(H, L)
    S = math.hypot(H, L)
    for i in range(n):
        top = H * (i + 1) / n
        z = L / 2 - L * (i + .5) / n
        box('Stair step', (0, top / 2, z), (W, top, L / n + .02), 'marble', .02)
        box('Step nosing', (0, top - .03, z + L / n / 2 - .06), (W, .06, .12), 'gold', 0)
        box('Runner', (0, top + .01, z), (W * .55, .02, L / n), 'paint_red', 0)
    n2 = (math.cos(th), math.sin(th))
    for s in (-1, 1):
        x = s * (W / 2 + .12)
        tilt('Stringer', (x, H / 2 + n2[0] * .3, n2[1] * .3), (.24, .9, S), 'rosewood', th, .03)
        tilt('Banister', (x, H / 2 + n2[0] * 3.9, n2[1] * 3.9), (.22, .22, S), 'gold', th, .03)
        for k in range(9):
            t = (k + .5) / 9
            yb, zb = H * t, L / 2 - L * t
            rod('Baluster', (x, yb, zb), (x, yb + 3.8, zb), .08, 'gold', 8)
        cyl('Newel post', (x, 2.0, L / 2 - .2), .28, 4.0, 'rosewood', verts=12)
        ell('Newel knob', (x, 4.15, L / 2 - .2), (.34, .3, .34), 'gold', seg=10)
        # Shortened so its tilted ends don't lean out past the foot of the stairs at head height.
        collisions.append({'shape': 'box', 'pos': [x, H / 2 + n2[0] * 2.2, n2[1] * 2.2], 'size': [.24, 3.6, S - 6.0], 'rot': [math.degrees(th), 0, 0], 'surface': 'tile'})
    collisions.append({'shape': 'convex', 'points': [[-W / 2, 0, L / 2], [W / 2, 0, L / 2], [-W / 2, 0, -L / 2], [W / 2, 0, -L / 2], [-W / 2, H, -L / 2], [W / 2, H, -L / 2]], 'surface': 'tile'})
    save(None, [W + .6, L])

for key, sx in (('grand_stair_turn_e', 1), ('grand_stair_turn_w', -1)):
    if not want(key):
        continue
    start(key)
    # V82 grand staircase with a turn (user: the straight flight ran its foot into the entrance wall, so from the
    # lobby you only saw its side and couldn't tell it went upstairs). Upper flight along the side wall rising 12 -
    # LAND over 14 toward -z (top at local z -7), a landing in the corner (z 7 .. 11.7), and a short lower flight
    # off the landing facing the lobby (toward -sx), so its foot and newel posts face you as you come in.
    W, LAND, D = 5.0, 12.0 - 14.0 * 12.0 / 17.0, 4.7   # same 35 degree slope as before; landing 2.12 up, 4.7 deep
    zl0, zl1 = 7.0, 7.0 + D
    xl = -sx * 2.5                                    # landing / lower-flight seam
    xf = xl - sx * 3.0                                # lower flight foot
    n_up, n_lo = 20, 3
    for i in range(n_up):
        top = LAND + (UPPER - LAND) * (i + 1) / n_up
        z = 7.0 - 14.0 * (i + .5) / n_up
        box('Stair step', (0, top / 2, z), (W, top, 14.0 / n_up + .02), 'marble', .02)
        box('Step nosing', (0, top - .03, z + 14.0 / n_up / 2 - .06), (W, .06, .12), 'gold', 0)
        box('Runner', (0, top + .01, z), (W * .55, .02, 14.0 / n_up), 'paint_red', 0)
    box('Landing', (0, LAND / 2, (zl0 + zl1) / 2), (W, LAND, D), 'marble', .02)
    box('Runner', (0, LAND + .01, (zl0 + zl1) / 2 - .3), (W * .55, .02, D - .6), 'paint_red', 0)
    box('Runner', ((xl + sx * W * .275) / 2, LAND + .01, (zl0 + zl1) / 2 - .3), (2.5 + W * .275, .02, W * .55), 'paint_red', 0)
    for i in range(n_lo):
        top = LAND * (i + 1) / n_lo
        x = xf + sx * (i + .5)
        box('Stair step', (x, top / 2, (zl0 + zl1) / 2), (1.02, top, D), 'marble', .02)
        box('Step nosing', (x - sx * .44, top - .03, (zl0 + zl1) / 2), (.12, .06, D), 'gold', 0)
        box('Runner', (x, top + .01, (zl0 + zl1) / 2 - .3), (1.0, .02, W * .55), 'paint_red', 0)
    # Banister: up the lower flight's open (north) side, round the turn, up the upper flight's lobby side.
    # V84: built from exact end points (user: the balusters hung in the air and the rail stuck out past the turn - the
    # old tilted rail was centred off the slope, and the balusters stood just outside the steps). Every baluster now
    # stands on the tread under it, 18 cm in from the open edge; the rails run newel to newel at RH over the treads.
    RH, rise_up = 3.6, (UPPER - LAND) / n_up
    xi = -sx * (W / 2 - .18)                          # upper flight: line of the balusters
    zr = zl0 + .18                                    # lower flight: line of the balusters
    xfn = xf - sx * .3                                # foot newel, on the floor just before the first step
    z_top = -7.0 + .2                                 # top newel, on the last step
    tread_up = lambda z: LAND + rise_up * (min(n_up - 1, max(0, int((7.0 - z) / (14.0 / n_up)))) + 1)
    tread_lo = lambda x: LAND * (min(n_lo - 1, max(0, int((x - xf) * sx / 1.0))) + 1) / n_lo
    rail_up_y = lambda z: LAND + RH + (UPPER - LAND) * (zr - z) / (zr - z_top)
    rail_lo_y = lambda x: RH + LAND * (x - xfn) / (xi - xfn)
    rod('Banister', (xi, LAND + RH, zr), (xi, UPPER + RH, z_top), .11, 'gold', 8)
    for k in range(10):
        zb = 7.0 - 14.0 * (k + .5) / 10
        rod('Baluster', (xi, tread_up(zb), zb), (xi, rail_up_y(zb), zb), .07, 'gold', 8)
    rod('Banister', (xfn, RH, zr), (xi, LAND + RH, zr), .11, 'gold', 8)
    for k in range(n_lo):
        xb = xf + sx * (k + .5)
        rod('Baluster', (xb, tread_lo(xb), zr), (xb, rail_lo_y(xb), zr), .07, 'gold', 8)
    for x, y, z in ((xfn, 0.0, zr), (xi, LAND, zr), (xi, UPPER, z_top)):
        cyl('Newel post', (x, y + (RH + .2) / 2, z), .26, RH + .2, 'rosewood', verts=12)
        ell('Newel knob', (x, y + RH + .35, z), (.32, .28, .32), 'gold', seg=10)
    # Collisions: smooth slopes (solid under, like the marble steps), the landing a hair lower than both flights'
    # ends (a lip of 1 cm up onto the upper flight is a walkable 12 degrees; never a lip at the crest of a slope),
    # and banister walls following the slopes.
    collisions.append({'shape': 'convex', 'points': [[-W / 2, 0, 7.0], [W / 2, 0, 7.0], [-W / 2, 0, -7.0], [W / 2, 0, -7.0],
                                                     [-W / 2, UPPER, -7.0], [W / 2, UPPER, -7.0], [-W / 2, LAND, 7.0], [W / 2, LAND, 7.0]], 'surface': 'tile'})
    collision((0, (LAND - .01) / 2, (zl0 + zl1) / 2), (W, LAND - .01, D), 'tile')
    collisions.append({'shape': 'convex', 'points': [[xf, 0, zl0], [xf, 0, zl1], [xl, 0, zl0], [xl, 0, zl1], [xl, LAND, zl0], [xl, LAND, zl1]], 'surface': 'tile'})
    rail_up = [[xi + dx, LAND + (UPPER - LAND) * (7.0 - z) / 14.0 + dy, z] for z in (6.6, z_top) for dy in (0.0, RH) for dx in (-.12, .12)]
    collisions.append({'shape': 'convex', 'points': rail_up, 'surface': 'tile'})
    rail_lo = [[x, min(LAND, max(0.0, LAND * (x - xf) * sx / 3.0)) + dy, zr + dz] for x in (xf + sx * .6, xi) for dy in (0.0, RH) for dz in (-.12, .12)]
    collisions.append({'shape': 'convex', 'points': rail_lo, 'surface': 'tile'})
    save(None, [8.0, 18.7])

if want('water_slide'):
    start('water_slide')
    # Fibreglass water slide from the gallery edge (local z -9, deck height 12) down to just above the pool
    # water at z +9 (exit 2.4 up, so the pool stays walkable underneath); a SlideSurface carries riders down fast.
    L, top, bot = 18.0, UPPER, 2.4  # exit high enough over the pool to walk under; riders drop into the water
    th = math.atan2(top - bot, L)
    S = math.hypot(top - bot, L) - .4
    n2 = (math.cos(th), math.sin(th))
    mid = (top + bot) / 2
    tilt('Slide bed', (0, mid - n2[0] * .15, -n2[1] * .15), (3.2, .3, S), 'blueplastic', th, .05, True)
    for s in (-1, 1):
        tilt('Slide wall', (s * 1.7, mid + n2[0] * .5, n2[1] * .5), (.25, 1.4, S), 'paint_blue', th, .1, True)
        tilt('Slide lip', (s * 1.7, mid + n2[0] * 1.2, n2[1] * 1.2), (.4, .14, S), 'paint_white', th, .05)
    for k in range(6):
        t = (k + .5) / 6
        z = -L / 2 + L * t
        y = top - (top - bot) * t - .3
        rod('Slide strut', (-1.5, y, z), (1.5, y, z), .08, 'chrome', 8)
        if k in (1, 3):
            for s in (-1, 1):
                rod('Slide leg', (s * 1.4, -1.4, z), (s * 1.4, y, z), .12, 'chrome', 8)
    box('Start plate', (0, top + .02, -L / 2 - .7), (3.2, .04, 1.4), 'paint_blue', .01)
    extra_nodes.append({'name': 'SlideSurface', 'pos': [0, mid, 0], 'rot': [math.degrees(th), 0, 0], 'meta': {'sliding_surface': True, 'slide_half': [1.5, S / 2], 'slide_speed': 12.0, 'exit_carry': 0.0}})  # V76: ends over the deep pool - drop straight in
    save(None, [3.8, L])

if want('pool_steps'):
    start('pool_steps')
    # Two tiled steps down into a pool 1.4 deep (origin at the pool bed, steps rise toward +z), chrome rails.
    for i, h in enumerate((.7, 1.4)):
        box('Pool step', (0, h / 2, -.4 + i * .8), (3.0, h, .8), 'tile', .03, True)
        box('Step edge', (0, h - .02, -.02 + i * .8 - .4 + .38), (3.0, .04, .06), 'paint_blue', 0)
    for s in (-1, 1):
        rod('Pool rail', (s * 1.35, 1.4, .9), (s * 1.35, 3.2, .9), .06, 'chrome', 8)
        rod('Pool rail', (s * 1.35, 3.2, .9), (s * 1.35, 3.2, -.3), .06, 'chrome', 8)
        rod('Pool rail', (s * 1.35, 3.2, -.3), (s * 1.35, .9, -.6), .06, 'chrome', 8)
    save(None, [3.0, 1.6])

if want('chandelier'):
    start('chandelier')
    # Crystal chandelier hanging from its origin (the ceiling): gold frame, three tiers of drops, bulbs.
    rod('Chain', (0, 0, 0), (0, -2.5, 0), .06, 'gold', 6)
    for tier, (y, r, n) in enumerate(((-3.0, 1.2, 10), (-4.2, 2.2, 16), (-5.4, 3.0, 22))):
        ring('Frame ring', (0, y, 0), r, .07, 'gold')
        for k in range(n):
            a = k * 2 * math.pi / n
            x, z = math.cos(a) * r, math.sin(a) * r
            ell('Crystal drop', (x, y - .55, z), (.11, .32, .11), 'glass', seg=6)
            if k % 2 == 0:
                ell('Bulb', (x, y + .2, z), (.14, .2, .14), 'lamp', seg=8)
        for k in range(4):
            a = k * math.pi / 2
            rod('Spoke', (0, -2.6, 0), (math.cos(a) * r, y, math.sin(a) * r), .04, 'gold', 5)
    ell('Bottom finial', (0, -6.3, 0), (.4, .6, .4), 'glass', seg=10)
    save(None, [6.4, 6.4])

if want('sauna_bench'):
    start('sauna_bench')
    # Tiered sauna benches, 10 wide: seats at 1.2 / 2.4 / 3.6 stepping back toward -z (against a wall).
    for i, h in enumerate((1.2, 2.4, 3.6)):
        z = 1.6 - i * 1.6
        box('Bench riser', (0, h / 2, z), (10.0, h, 1.6), 'pine', .03, True)
        for k in range(5):
            box('Bench slat', (0, h + .02, z - .6 + k * .3), (10.0, .04, .24), 'pine', .01)
    box('Backrest', (0, 4.6, -2.1), (10.0, 2.0, .2), 'pine', .02)
    for x in (-3.0, 2.5):
        box('Towel', (x, 1.25, 1.4), (1.6, .06, 1.0), 'towel', .02)
    save(3.6, [10.0, 4.8])

if want('sauna_stove'):
    start('sauna_stove')
    box('Stove body', (0, 1.4, 0), (2.4, 2.8, 2.0), 'iron', .08, True)
    box('Stove guard', (0, 1.6, 0), (3.2, 3.2, 2.8), 'pine', .02)
    box('Guard hollow', (0, 1.6, 0), (3.0, 3.25, 2.6), 'black', 0)
    for i in range(14):
        a = i * 2.4
        ell('Hot stone', (math.cos(a) * .6 * (i % 3) / 2, 3.0 + (i % 4) * .12, math.sin(a) * .5 * (i % 3) / 2), (.32, .22, .3), 'stone_grey', lumpy=.05, seg=8)
    cyl('Water bucket', (2.3, .5, .6), .45, 1.0, 'pine', verts=14)
    rod('Ladle', (2.3, 1.0, .6), (2.0, 2.0, .2), .05, 'pine', 6)
    collision((0, 1.6, 0), (3.2, 3.2, 2.8), 'wood')
    save(None, [4.0, 3.0])

if want('tv_wall'):
    start('tv_wall')
    # Rest-hall video wall (faces +z), 16 x 8 in a gold frame on a dark panel.
    box('TV backing', (0, 6.0, -.15), (18.0, 10.0, .3), 'black', .03)
    box('TV frame', (0, 6.0, .02), (16.6, 8.6, .12), 'gold', .02)
    box('TV screen', (0, 6.0, .1), (16.0, 8.0, .04), 'screen', 0)
    for i, k in enumerate(('neon_cyan', 'neon_pink', 'neon_yellow')):
        box('Screen glow', (-5 + i * 5, 6.4 + (i - 1) * .8, .13), (3.6, 2.2, .01), k, 0)
    save(None, [18.0, .6])

if want('buffet_counter'):
    start('buffet_counter')
    # Buffet counter (faces +z), 12 long, 90 cm: food trays under a sneeze guard.
    box('Counter', (0, 1.8, 0), (12.0, 3.6, 2.6), 'rosewood', .05)
    box('Counter top', (0, 3.66, 0), (12.2, .12, 2.8), 'marble', .02)
    collision((0, 1.86, 0), (12.2, 3.72, 2.8), 'wood')
    foods = ['meat', 'corn', 'leaf', 'noodle', 'egg', 'chili', 'fish', 'mushroom']
    for i in range(8):
        x = -5.25 + i * 1.5
        box('Tray', (x, 3.8, .2), (1.3, .16, 1.6), 'chrome', .01)
        for k in range(5):
            ell('Food', (x + (k % 3 - 1) * .32, 4.0, .2 + (k // 3 - .5) * .5), (.24, .14, .22), foods[i], seg=8)
    box('Sneeze guard', (0, 5.0, .9), (12.0, .06, 1.6), 'glass', 0)
    for x in (-5.9, 0, 5.9):
        rod('Guard post', (x, 3.7, 1.6), (x, 5.0, 1.6), .05, 'chrome', 6)
    box('Plate stack', (5.6, 4.1, -.8), (1.0, .8, 1.0), 'ceramic', .1)
    save(None, [12.2, 2.8])

if want('buffet_table'):
    start('buffet_table')
    # Square dining table (75 cm) with four stools.
    box('Table top', (0, 2.95, 0), (3.6, .14, 3.6), 'rosewood', .03)
    cyl('Table pedestal', (0, 1.45, 0), .3, 2.9, 'gold', verts=12)
    cyl('Table foot', (0, .08, 0), 1.0, .16, 'gold', verts=16)
    collision((0, 2.95, 0), (3.6, .14, 3.6), 'wood')
    collisions.append({'shape': 'cylinder', 'pos': [0, 1.45, 0], 'radius': .32, 'height': 2.9, 'surface': 'wood'})
    for a in range(4):
        x, z = math.sin(a * math.pi / 2) * 2.7, math.cos(a * math.pi / 2) * 2.7
        cyl('Stool seat', (x, 1.75, z), .7, .22, 'velvet', True, verts=16)
        cyl('Stool leg', (x, .82, z), .14, 1.64, 'gold', True, verts=8)
    box('Bowl', (.6, 3.15, .3), (.7, .25, .7), 'ceramic', .1)
    box('Teacup', (-.8, 3.15, -.5), (.35, .3, .35), 'ceramic', .05)
    save(3.0, [7.0, 7.0])

if want('foot_bath'):
    start('foot_bath')
    # Wooden foot-bath tub with steaming water and a low stool.
    cyl('Foot tub', (0, .7, 0), 1.0, 1.4, 'oak', True, verts=18, r2=.85)
    for y in (.3, 1.1):
        cyl('Tub band', (0, y, 0), 1.02, .12, 'iron', verts=18)
    cyl('Tub water', (0, 1.3, 0), .85, .04, 'water', verts=18)
    box('Low stool', (0, .6, 2.0), (1.6, 1.2, 1.2), 'rosewood', .05, True)
    save(1.4, [2.2, 3.4])

if want('pingpong_table'):
    start('pingpong_table')
    # Ping-pong table (2.74 x 1.525 m, 76 cm) with its net.
    box('Table', (0, 2.95, 0), (11.0, .14, 6.1), 'teal', .02)
    box('Centre line', (0, 3.03, 0), (11.0, .01, .08), 'paint_white', 0)
    box('Edge line', (0, 3.03, 3.0), (11.0, .01, .08), 'paint_white', 0)
    box('Edge line', (0, 3.03, -3.0), (11.0, .01, .08), 'paint_white', 0)
    box('Net', (0, 3.4, 0), (.06, .62, 6.6), 'black', 0, True)   # V82: solid (it sat half on the table top)
    for x in (-4.6, 4.6):
        for z in (-2.5, 2.5):
            box('Table leg', (x, 1.45, z), (.2, 2.9, .2), 'black', .02, True)
    collision((0, 2.95, 0), (11.0, .14, 6.1), 'wood')
    for x, z in ((3.0, 1.0), (-2.6, -1.4)):
        box('Paddle', (x, 3.06, z), (.6, .04, .9), 'paint_red', .02)
    ell('Ball', (.4, 3.15, .8), (.1, .1, .1), 'paint_white', seg=8)
    save(3.0, [11.0, 6.6])

if want('mahjong_table'):
    start('mahjong_table')
    # Mahjong table: green felt square with a wall of tiles, four chairs.
    box('MJ table', (0, 2.9, 0), (4.4, .2, 4.4), 'rosewood', .04)
    box('Felt', (0, 3.01, 0), (4.0, .02, 4.0), 'leaf', 0)
    box('MJ base', (0, 1.4, 0), (3.6, 2.8, 3.6), 'rosewood', .05)
    collision((0, 1.5, 0), (4.4, 3.0, 4.4), 'wood')
    for s in range(4):
        for k in range(8):
            a = s * math.pi / 2
            off = -1.4 + k * .4
            x = math.cos(a) * 1.45 + math.sin(a) * off
            z = math.sin(a) * 1.45 - math.cos(a) * off
            box('Tile', (x, 3.18, z), (.34, .3, .26), 'paint_white', .02, rot=math.degrees(a))
    # V82: proper chairs facing the table (the side chairs had their backs turned 90 degrees - cos(90) is 6e-17,
    # not 0, so `if z` treated them as front chairs - user): the back legs run up into the back posts, a top rail
    # and a splat between them; the seat and back are solid.
    for ox, oz in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        across = (abs(oz), abs(ox))     # unit vector along the chair's width (x, z)
        at = lambda d, w, y: (ox * d + across[0] * w, y, oz * d + across[1] * w)
        size = lambda w, h, d: (w * across[0] + d * abs(ox), h, w * across[1] + d * abs(oz))
        box('MJ chair seat', at(3.4, 0, 1.7), size(1.8, .25, 1.8), 'rosewood', .04, True)
        for w in (-.75, .75):
            rod('Chair leg', at(2.65, w, 0), at(2.65, w, 1.6), .08, 'rosewood', 6)          # front legs
            rod('Back post', at(4.15, w, 0), at(4.15, w, 4.1), .09, 'rosewood', 6)          # back legs up into the back
        box('Chair top rail', at(4.15, 0, 4.1), size(1.9, .2, .22), 'rosewood', .04)
        box('Chair splat', at(4.15, 0, 3.0), size(1.1, 2.0, .12), 'rosewood', .02, True)
        box('Chair apron', at(3.4, 0, 1.45), size(1.7, .25, 1.7), 'rosewood', .02)
    save(3.0, [9.0, 9.0])

if want('lobby_screen'):
    start('lobby_screen')
    # Gold relief screen (faces +z): waves and a rising sun-free mountain motif on lacquer, 10 x 8.
    box('Screen panel', (0, 4.4, 0), (10.0, 8.0, .4), 'lacquer', .04, True)
    for y in (.45, 8.35):
        box('Screen frame', (0, y, .22), (10.4, .3, .12), 'gold', .02)
    for x in (-5.05, 5.05):
        box('Screen frame', (x, 4.4, .22), (.3, 8.2, .12), 'gold', .02)
    for i in range(5):
        y = 1.6 + i * .7
        for k in range(6):
            ell('Wave', (-4.0 + k * 1.6 + (i % 2) * .8, y, .3), (.75, .22, .06), 'gold', seg=10)
    for x, h in ((-2.5, 2.4), (0, 3.4), (2.6, 2.0)):
        o = box('Peak', (x, 5.6 + h / 4, .3), (h, h, .06), 'gold', .02)
        o.rotation_euler.y = math.radians(45)
    box('Screen foot', (0, .3, 0), (10.6, .6, 1.2), 'rosewood', .04)
    save(None, [10.6, 1.2])

if want('entrance_doors'):
    start('entrance_doors')
    # Glass entrance doors with gold frames set into the south wall (faces +z inside... set with angle 180).
    box('Door surround', (0, 5.5, 0), (13.0, 11.0, .3), 'gold', .04)
    box('Door recess', (0, 4.8, .05), (11.6, 9.6, .3), 'black', 0)
    for x in (-4.2, -1.4, 1.4, 4.2):
        box('Glass door', (x, 4.8, .25), (2.6, 9.4, .08), 'glass', 0)
        box('Door handle', (x + (.9 if x < 0 else -.9), 4.6, .32), (.1, 2.2, .08), 'gold', .01)
    box('Door canopy', (0, 11.2, .9), (14.0, .5, 2.0), 'gold', .05)
    box('Door mat', (0, .02, 2.4), (11.0, .04, 3.6), 'paint_red', .01)
    save(None, [14.0, 4.2])

if want('lobby_sofa'):
    start('lobby_sofa')
    # Leather waiting sofa (faces +z).
    box('Sofa seat', (0, 1.0, .2), (6.0, 1.0, 2.6), 'leather', .2, True)
    box('Sofa back', (0, 2.2, -1.0), (6.0, 2.4, .8), 'leather', .25, True)
    for s in (-1, 1):
        box('Sofa arm', (s * 3.2, 1.6, .1), (.6, 1.8, 2.8), 'leather', .2, True)
    for x in (-1.6, 1.6):
        box('Cushion', (x, 1.6, .3), (2.8, .3, 2.2), 'leather', .12)
    save(1.5, [6.8, 2.8])

if want('pool_ramp'):
    start('pool_ramp')
    # Gentle tiled ramp out of a pool 1.4 deep (origin at the bed, rising toward +z over 4.2), chrome rails.
    L, W, H = 4.2, 3.0, 1.4
    th = math.atan2(H, L)
    wedge('Pool ramp', [(-W / 2, 0, -L / 2), (W / 2, 0, -L / 2), (-W / 2, 0, L / 2), (W / 2, 0, L / 2), (-W / 2, H, L / 2), (W / 2, H, L / 2)], 'tile')
    for i in range(1, 6):
        t = i / 6
        tilt('Grip line', (0, H * t + .01, -L / 2 + L * t), (W - .3, .03, .12), 'paint_blue', -th, 0)
    for s in (-1, 1):
        rod('Pool rail', (s * 1.35, .2, -L / 2 + .3), (s * 1.35, 2.0, -L / 2 + .3), .06, 'chrome', 8)
        rod('Pool rail', (s * 1.35, 2.0, -L / 2 + .3), (s * 1.35, 3.2, L / 2 - .2), .06, 'chrome', 8)
        rod('Pool rail', (s * 1.35, 3.2, L / 2 - .2), (s * 1.35, 1.4, L / 2 - .2), .06, 'chrome', 8)
    collisions.append({'shape': 'convex', 'points': [[-W / 2, 0, -L / 2], [W / 2, 0, -L / 2], [-W / 2, 0, L / 2], [W / 2, 0, L / 2], [-W / 2, H, L / 2], [W / 2, H, L / 2]], 'surface': 'tile'})
    save(None, [W, L])

if want('spa_ramp_deep'):
    start('spa_ramp_deep')
    # V68: the same ramp for the deeper bathhouse pools (1.5 deep, 4.5 long, same slope).
    L, W, H = 4.5, 3.0, 1.5
    th = math.atan2(H, L)
    wedge('Pool ramp', [(-W / 2, 0, -L / 2), (W / 2, 0, -L / 2), (-W / 2, 0, L / 2), (W / 2, 0, L / 2), (-W / 2, H, L / 2), (W / 2, H, L / 2)], 'tile')
    for i in range(1, 6):
        t = i / 6
        tilt('Grip line', (0, H * t + .01, -L / 2 + L * t), (W - .3, .03, .12), 'paint_blue', -th, 0)
    for s in (-1, 1):
        rod('Pool rail', (s * 1.35, .2, -L / 2 + .3), (s * 1.35, 2.0, -L / 2 + .3), .06, 'chrome', 8)
        rod('Pool rail', (s * 1.35, 2.0, -L / 2 + .3), (s * 1.35, 3.3, L / 2 - .2), .06, 'chrome', 8)
        rod('Pool rail', (s * 1.35, 3.3, L / 2 - .2), (s * 1.35, 1.5, L / 2 - .2), .06, 'chrome', 8)
    collisions.append({'shape': 'convex', 'points': [[-W / 2, 0, -L / 2], [W / 2, 0, -L / 2], [-W / 2, 0, L / 2], [W / 2, 0, L / 2], [-W / 2, H, L / 2], [W / 2, H, L / 2]], 'surface': 'tile'})
    save(None, [W, L])