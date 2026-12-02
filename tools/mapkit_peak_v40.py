# ============================================================ V40 peak set (攀登顶峰 · 奶蛙峰)
# exec'd by tools/mapkit_v33.py. A steep rock peak in the lagoon with a laughing 奶蛙 statue on top; the
# course spirals round it on wooden stations joined by trap sections. Unless noted, a module's
# origin is its top walking surface, so the layout places it at y = top.


def frustum_points(r0, y0, r1, y1, n):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        pts.append([r0 * math.cos(a), y0, r0 * math.sin(a)])
        pts.append([r1 * math.cos(a), y1, r1 * math.sin(a)])
    return pts


if want('island_peak'):
    start('island_peak')
    # Origin at sea level centre. 82-degree rock faces (not walkable) from r 16 at the sea bed to
    # r 9 at the 48.6-unit summit plateau; rock bands, grass ledges, a waterfall and a flag.
    TOP = 48.6
    bands = [(-2.2, 16.0, 'stone_grey'), (6.0, 14.9, 'concrete'), (14.0, 13.8, 'stone_grey'), (22.0, 12.7, 'concrete'), (30.0, 11.6, 'stone_grey'), (38.0, 10.5, 'concrete'), (TOP, 9.0, None)]
    for (y0, r0, key), (y1, r1, _) in zip(bands, bands[1:]):
        o = cyl('Rock band', (0, (y0 + y1) / 2, 0), r0, y1 - y0, key, verts=14, r2=r1)
        for v in o.data.vertices:
            v.co.x *= 1 + rng.uniform(-.015, .015); v.co.y *= 1 + rng.uniform(-.015, .015)
        ring('Grass ledge', (0, y1 - .1, 0), r1 + .05, .18, 'grass')
    cyl('Summit lawn', (0, TOP + .03, 0), 8.7, .06, 'grass', verts=14)
    collisions.append({'shape': 'convex', 'points': frustum_points(16.0, -2.2, 9.0, TOP, 14), 'surface': 'tile'})
    rad = lambda y: 16.0 - 7.0 * (y + 2.2) / (TOP + 2.2)
    for i in range(24):
        a = rng.uniform(0, 2 * math.pi); y = rng.uniform(1, TOP - 3); r = rad(y)
        ell('Boulder', (r * math.cos(a), y, r * math.sin(a)), (rng.uniform(.8, 1.6), rng.uniform(.5, 1.0), rng.uniform(.8, 1.6)), 'stone_grey', lumpy=.05)
    for i in range(11):
        y = 4 + i * 4.0
        box('Waterfall', (0, y, -rad(y) - .05), (1.6, 4.1, .1), 'sea', 0)
    box('Waterfall pool', (0, -.2, -16.6), (4.0, .1, 2.0), 'paint_white', 0)
    # The summit 奶蛙 statue is the real character model (builder special 'naifrog_statue').
    cyl('Summit flag pole', (5.5, TOP + 4.0, 4.5), .12, 8.0, 'chrome', True)
    box('Summit flag', (6.7, TOP + 7.0, 4.5), (2.4, 1.4, .06), 'paint_red', .01)
    save(TOP, [32.0, 32.0])
if want('wood_deck'):
    start('wood_deck')
    # A course station: 4.4 x 4.4 deck. V73: no corner posts (they stood in the way, without collision);
    # the stilts are laid out per station (layout_summit_v73.py) and only where nothing walkable is below.
    for i in range(5):
        box('Deck plank', (0, -.25, -1.76 + i * .88), (4.4, .5, .84), 'oak', .04, chip=.006)
    box('Deck frame', (0, -.6, 0), (4.5, .2, 4.5), 'wood', .03)
    collision((0, -.25, 0), (4.4, .5, 4.4))
    save(0.0, [4.4, 4.4])

if want('rock_pillar'):
    start('rock_pillar')
    o = box('Rock column', (0, -7.0, 0), (2.4, 14.0, 2.4), 'stone_grey', .2, True, chip=.05)
    box('Grass cap', (0, -.1, 0), (2.5, .2, 2.5), 'grass', .08)
    for i in range(4):
        ell('Moss', (rng.uniform(-1, 1), -rng.uniform(1, 6), 1.2 * (1 if i % 2 else -1)), (.5, .4, .2), 'leaf')
    save(0.0, [2.5, 2.5])

if want('float_rock'):
    start('float_rock')
    # Floating stepping rock (a bit of the peak broken off), hangs a stalactite of rock below.
    cyl('Float rock top', (0, -.4, 0), 1.4, .8, 'stone_grey', True, verts=9)
    cyl('Float rock root', (0, -2.0, 0), 1.3, 2.4, 'stone_grey', verts=9, r2=.15)
    cyl('Float rock grass', (0, -.02, 0), 1.35, .06, 'grass', verts=9)
    save(0.0, [2.8, 2.8])

if want('stilt_disc'):
    start('stilt_disc')
    cyl('Disc', (0, -.25, 0), 2.0, .5, 'oak', True, verts=10)
    ring('Disc rim', (0, -.05, 0), 2.0, .06, 'yellow')
    box('Disc post', (0, -1.5, 0), (.4, 2.0, .4), 'iron', .02)  # V73: the rest of the support is laid out per disc
    save(0.0, [4.0, 4.0])

if want('raft_platform'):
    start('raft_platform')
    for i in range(6):
        cyl('Raft log', (-1.25 + i * .5, -.25, 0), .24, 3.0, 'wood', verts=10).rotation_euler.x = math.pi / 2
    box('Raft lashing', (0, -.05, -1.0), (3.0, .05, .12), 'sisal', 0); box('Raft lashing', (0, -.05, 1.0), (3.0, .05, .12), 'sisal', 0)
    collision((0, -.25, 0), (3.0, .5, 3.0))
    for x in (-1.0, 1.0):
        cyl('Float barrel', (x, -.9, 0), .45, 2.4, 'paint_blue', verts=12).rotation_euler.x = math.pi / 2
    save(0.0, [3.0, 3.0])

if want('sink_plank'):
    start('sink_plank')
    # Sinks while more than one player stands on it (party_modes 'sink').
    for i in range(3):
        box('Old plank', (0, -.15, -.66 + i * .66), (2.0, .3, .62), 'wood', .03, chip=.01, lean=.02)
    box('Crack', (.3, .005, .1), (.9, .01, .04), 'black', 0)
    collision((0, -.15, 0), (2.0, .3, 2.0))
    box('Hanging rope', (0, -2.0, .9), (.05, 4.0, .05), 'sisal', 0); box('Hanging rope', (0, -2.0, -.9), (.05, 4.0, .05), 'sisal', 0)
    save(0.0, [2.0, 2.0])

if want('spin_post'):
    start('spin_post')
    cyl('Spin post', (0, -2.0, 0), .45, 2.4, 'iron')  # V73: the rest of the support is laid out per disc
    cyl('Gear housing', (0, -.9, 0), .9, .5, 'yellow', True)
    save(None, [1.8, 1.8])

if want('spin_deck'):
    start('spin_deck')
    # Turning disc (attractions.gd carousel).
    cyl('Spin disc', (0, -.25, 0), 2.7, .5, 'paint_white', True, verts=16)
    for i in range(8):
        a = i * math.pi / 4
        box_y('Spin stripe', (1.4 * math.cos(a), .005, 1.4 * math.sin(a)), (2.6, .01, .3), 'paint_red' if i % 2 else 'yellow', -math.degrees(a), bevel=0)
    cyl('Spin hub', (0, .03, 0), .5, .06, 'yellow')
    save(0.0, [5.4, 5.4])

if want('swing_frame'):
    start('swing_frame')
    # Frame for the swinging bridge: posts at z +-2.4, axle 6 above the deck (pivot at y 6).
    for z in (-2.4, 2.4):
        box('Swing post', (0, 1.6, z), (.4, 9.2, .4), 'wood', .03, True)
        ell('Post knob', (0, 6.2, z), (.3, .3, .3), 'paint_red', seg=10)
    rod('Swing axle', (0, 6.0, -2.6), (0, 6.0, 2.6), .18, 'iron', 12)
    save(None, [1.0, 5.2])

if want('swing_deck'):
    start('swing_deck')
    box('Swing deck', (0, -.2, 0), (3.2, .4, 2.6), 'oak', .05, True)
    for x in (-1.4, 1.4):
        for z in (-1.1, 1.1):
            rod('Swing rope', (x * .3, 6.0, z), (x, 0, z), .04, 'sisal', 6)
    box('Swing edge', (0, .02, 1.3), (3.2, .04, .06), 'yellow', 0); box('Swing edge', (0, .02, -1.3), (3.2, .04, .06), 'yellow', 0)
    save(0.0, [3.2, 2.6])

if want('pennant'):
    start('pennant')
    cyl('Pennant pole', (0, 1.6, 0), .06, 3.2, 'chrome')
    prism('Pennant flag', [(0, 3.1), (1.4, 2.75), (0, 2.4)], -.02, .02, 'paint_red')
    save(None, [1.5, .2])

if want('pennant_yellow'):
    start('pennant_yellow')
    cyl('Pennant pole', (0, 1.6, 0), .06, 3.2, 'chrome')
    prism('Pennant flag', [(0, 3.1), (1.4, 2.75), (0, 2.4)], -.02, .02, 'yellow')
    save(None, [1.5, .2])

if want('wood_deck_bracket'):
    start('wood_deck_bracket')
    # Upper-lap station: the deck hangs off the peak on two braces (local -z faces the rock).
    for i in range(5):
        box('Deck plank', (0, -.25, -1.76 + i * .88), (4.4, .5, .84), 'oak', .04, chip=.006)
    box('Deck frame', (0, -.6, 0), (4.5, .2, 4.5), 'wood', .03)
    collision((0, -.25, 0), (4.4, .5, 4.4))
    # V73: no corner posts; the braces reach 10 in (stations sit further out), the anchor end hides in the rock.
    for x in (-1.9, 1.9):
        for z in (-1.9, 1.9):
            box('Short stilt', (x, -1.6, z), (.26, 2.0, .26), 'wood', .02)
        rod('Brace', (x, -.6, 1.9), (x, -7.0, -10.0), .16, 'wood', 8)
        rod('Brace', (x, -.6, -1.9), (x, -5.0, -10.0), .16, 'wood', 8)
        box('Rock anchor', (x, -6.0, -10.1), (.6, 2.4, .6), 'iron', .04)
    save(0.0, [4.4, 4.4])

if want('blink_tile'):
    start('blink_tile')
    # Vanishing tile (arena_features.gd 'blink'): solid for a few seconds, flickers, then gone.
    box('Tile frame', (0, -.15, 0), (2.4, .3, 2.4), 'black', .04)
    box('Tile glass', (0, .005, 0), (2.2, .02, 2.2), 'neon_cyan', 0)
    for s in (-1, 1):
        box('Tile edge', (s * 1.15, .02, 0), (.08, .04, 2.4), 'neon_pink', 0); box('Tile edge', (0, .02, s * 1.15), (2.4, .04, .08), 'neon_pink', 0)
    collision((0, -.15, 0), (2.4, .3, 2.4))
    save(0.0, [2.4, 2.4])