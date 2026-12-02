# ============================================================ V55 winter set (除除冰 map)
# exec'd by tools/mapkit_v33.py. Snowy decor round the frozen lake under the floating ice layers:
# snow-laden pines, a snowman, snow-capped rocks and drifts, a fence, a log cabin, a sled, lamps.

if want('snow_pine'):
    start('snow_pine')
    # 3.5 m pine: dark needles in four tiers, each with a cap of snow.
    cyl('Pine trunk', (0, 1.6, 0), .45, 3.2, 'rosewood', r2=.32)
    for i, (y, r) in enumerate(((3.6, 3.2), (6.4, 2.6), (8.9, 2.0), (11.2, 1.3))):
        cyl('Pine tier', (0, y, 0), r, 3.2, 'leaf', verts=12, r2=.15)
        cyl('Snow cap', (0, y + .55, 0), r * .72, 1.4, 'snow', verts=12, r2=.12)
        ell('Snow lip', (0, y - 1.25, 0), (r * 1.02, .22, r * 1.02), 'snow', seg=14)
    ell('Snow top', (0, 13.0, 0), (.35, .5, .35), 'snow', seg=10)
    collision((0, 2.0, 0), (1.0, 4.0, 1.0))
    save(None, [6.4, 6.4])

if want('snowman'):
    start('snowman')
    for y, r in ((1.6, 1.7), (4.2, 1.25), (6.2, .9)):
        ell('Snowball', (0, y, 0), (r, r * .95, r), 'snow', lumpy=.02)
    for x in (-.32, .32):
        ell('Coal eye', (x, 6.45, .8), (.1, .1, .06), 'black', seg=8)
    cyl('Carrot nose', (0, 6.2, 1.2), .14, .8, 'orange', verts=10, r2=.01).rotation_euler.x = math.pi / 2
    for i in range(3):
        ell('Coal button', (0, 4.6 - i * .45, 1.18), (.1, .1, .06), 'black', seg=8)
    ring('Scarf', (0, 5.35, 0), .95, .28, 'paint_red')
    box('Scarf tail', (.6, 4.8, .7), (.35, 1.0, .1), 'paint_red', .04)
    cyl('Hat brim', (0, 6.95, 0), .85, .12, 'black')
    cyl('Hat', (0, 7.5, 0), .55, 1.1, 'black')
    for s in (-1, 1):
        rod('Twig arm', (s * 1.1, 4.4, 0), (s * 2.6, 5.6, .2), .07, 'rosewood', 6)
    collision((0, 3.6, 0), (3.0, 7.2, 3.0))
    save(None, [3.4, 3.4])

if want('snow_rock'):
    start('snow_rock')
    ell('Boulder', (0, .9, 0), (2.0, 1.2, 1.6), 'stone_grey', lumpy=.08)
    ell('Boulder', (1.6, .6, .8), (1.1, .8, 1.0), 'stone_grey', lumpy=.08)
    ell('Snow cap', (0, 1.75, 0), (1.7, .45, 1.3), 'snow', lumpy=.03)
    ell('Snow cap', (1.6, 1.15, .8), (.9, .3, .8), 'snow', lumpy=.03)
    collision((.5, .9, .3), (3.6, 1.8, 2.8))
    save(None, [4.4, 3.4])

if want('snow_drift'):
    start('snow_drift')
    for i in range(5):
        ell('Drift', (rng.uniform(-3, 3), .3, rng.uniform(-1.2, 1.2)), (rng.uniform(1.2, 2.2), rng.uniform(.5, .9), rng.uniform(.9, 1.4)), 'snow', lumpy=.03)
    save(None, [8, 3])

if want('winter_fence'):
    start('winter_fence')
    # 12-unit picket fence with snow along the rails.
    for i in range(13):
        x = -6 + i
        box('Picket', (x, 1.4, 0), (.4, 2.8, .14), 'paint_white', .03)
        box('Picket snow', (x, 2.86, 0), (.44, .14, .2), 'snow', .05)
    for y in (.9, 2.1):
        box('Rail', (0, y, -.12), (12.4, .2, .1), 'paint_white', .02)
        box('Rail snow', (0, y + .14, -.12), (12.4, .1, .16), 'snow', .04)
    save(None, [12.4, .4])

if want('log_cabin'):
    start('log_cabin')
    # Small log cabin (faces +z): log walls, snowy roof, a warm window and a door.
    W, D, H = 14.0, 10.0, 7.0
    for i in range(10):
        y = .35 + i * .7
        for z in (-D / 2, D / 2):
            rod('Log', (-W / 2 - .4, y, z), (W / 2 + .4, y, z), .36, 'rosewood', 10)
        for x in (-W / 2, W / 2):
            rod('Log', (x, y, -D / 2 - .4), (x, y, D / 2 + .4), .36, 'rosewood', 10)
    box('Cabin core', (0, H / 2, 0), (W - .4, H, D - .4), 'rosewood', .02)
    for s in (-1, 1):
        o = box('Roof', (0, H + 2.1, s * 2.9), (W + 2.0, .5, 6.8), 'wood', .04); o.rotation_euler.x = s * math.radians(38)
        o = box('Roof snow', (0, H + 2.45, s * 2.85), (W + 2.0, .35, 6.8), 'snow', .1); o.rotation_euler.x = s * math.radians(38)
    box('Door', (-3.0, 2.6, D / 2 + .3), (2.4, 5.2, .2), 'wood', .04)
    box('Window', (3.0, 4.0, D / 2 + .3), (2.6, 2.0, .1), 'lamp', 0)
    box('Window frame', (3.0, 4.0, D / 2 + .35), (2.9, .2, .1), 'wood', 0)
    box('Chimney', (4.0, H + 4.0, -1.5), (1.4, 3.0, 1.4), 'stone_grey', .06)
    box('Chimney snow', (4.0, H + 5.6, -1.5), (1.6, .3, 1.6), 'snow', .08)
    collision((0, H / 2, 0), (W + .8, H, D + .8))
    save(None, [W + 2.0, D + 2.0])

if want('sled'):
    start('sled')
    for z in (-.7, .7):
        rod('Runner', (-1.8, .2, z), (1.6, .2, z), .07, 'paint_red', 8)
        rod('Runner curl', (1.6, .2, z), (2.1, .8, z), .07, 'paint_red', 8)
    for i in range(5):
        box('Sled slat', (-1.4 + i * .7, .6, 0), (.6, .1, 1.8), 'wood', .02)
    save(None, [4.2, 2.0])

if want('winter_lamp'):
    start('winter_lamp')
    cyl('Lamp post', (0, 4.5, 0), .16, 9.0, 'black', True)
    box('Lamp head', (0, 9.4, 0), (.9, 1.0, .9), 'black', .06)
    box('Lamp glass', (0, 9.35, 0), (.7, .7, .7), 'lamp', .02)
    cyl('Lamp snow', (0, 10.0, 0), .65, .25, 'snow', r2=.3)
    save(None, [1.0, 1.0])

if want('ice_pillar'):
    start('ice_pillar')
    # Frozen pillar that the floating ice layers seem to hang from (decor at the field corners).
    cyl('Ice pillar', (0, 15.0, 0), 1.1, 30.0, 'ice', verts=8, r2=.8)
    for y in (6.0, 15.0, 24.0):
        ell('Ice knot', (0, y, 0), (1.5, .8, 1.5), 'ice', seg=8)
    cyl('Pillar snow', (0, 30.2, 0), 1.0, .5, 'snow', r2=.4)
    collision((0, 15.0, 0), (2.0, 30.0, 2.0))
    save(None, [3.0, 3.0])
