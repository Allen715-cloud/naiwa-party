# ============================================================ V66 BBQ street set (曼巴烧烤摊 rebuild)
# exec'd by tools/mapkit_v33.py. A Chinese roadside 烧烤摊 at night at the game's giant scale:
# charcoal grill carts, folding tables and red plastic stools on the pavement, beer crates you can
# climb, a skewer display fridge, the shop's stainless counter, a cargo tricycle, e-scooters, street
# lamps, chain-link fencing and a hoop for the street court across the road, an outdoor AC unit, a
# drinks vending machine and the steel stair / ladder up to the shop's roof terrace.

def beer_bottle(x, y0, z, top_only=False):
    """V75: a beer bottle as it really is (25 cm = 1.0 tall, 6.5 cm across): body, shoulder, long neck, crown cap
    and a paper label - the old tapered tube read as a cucumber. top_only: just what shows above a crate."""
    if not top_only:
        cyl('Beer bottle', (x, y0 + .29, z), .13, .58, 'bottle', verts=14)
        cyl('Bottle label', (x, y0 + .3, z), .134, .26, 'paint_white', verts=14)
    cyl('Beer bottle', (x, y0 + .66, z), .13, .16, 'bottle', verts=14, r2=.05)
    cyl('Beer bottle', (x, y0 + .86, z), .048, .24, 'bottle', verts=10)
    cyl('Neck foil', (x, y0 + .9, z), .052, .08, 'yellow', verts=10)
    cyl('Bottle cap', (x, y0 + 1.0, z), .058, .05, 'chrome', verts=10)


if want('bbq_grill_cart'):
    start('bbq_grill_cart')
    # 炭烤炉 on a cart (faces +z): glowing charcoal, rows of skewers, a fan and a tray; top 3.4.
    L, D = 6.4, 2.0
    box('Grill trough', (0, 2.9, 0), (L, .9, D), 'steel', .04)
    box('Grill coals', (0, 3.32, 0), (L - .4, .08, D - .4), 'ember', 0)
    for i in range(14):
        x = -L / 2 + .45 + i * .43
        rod('Skewer', (x, 3.45, -.8), (x, 3.45, .9), .025, 'chrome', 4)
        for k in range(3):
            ell('Kebab', (x, 3.48, -.35 + k * .35), (.13, .1, .14), ['meat', 'chili', 'mushroom'][(i + k) % 3], seg=6)
    for x in (-L / 2 + .3, L / 2 - .3):
        for z in (-D / 2 + .2, D / 2 - .2):
            rod('Cart leg', (x, .3, z), (x, 2.5, z), .07, 'iron', 6)
            cyl('Cart wheel', (x, .3, z), .3, .14, 'black', verts=12).rotation_euler.x = math.pi / 2
    box('Lower shelf', (0, 1.0, 0), (L - .4, .08, D - .3), 'iron', .01)
    box('Charcoal sack', (-1.6, 1.5, 0), (1.4, .9, 1.0), 'sack', .1)
    box('Spice tray', (L / 2 + .5, 3.3, 0), (1.0, .2, 1.6), 'steel', .02)
    for k, c in enumerate(['chili', 'mustard', 'char']):
        cyl('Spice tub', (L / 2 + .5, 3.5, -.5 + k * .5), .18, .3, c, verts=10)
    box('Hand fan', (-L / 2 + .6, 3.6, .9), (.9, .05, .7), 'sisal', 0)
    collision((0, 1.7, 0), (L, 3.4, D))
    save(3.4, [L + 1.0, D])

if want('folding_table'):
    start('folding_table')
    # 折叠桌 (75 cm = 3.0): a cat walks under it; beer bottles, skewer plates, a roll of tissue.
    S = 3.4
    box('Table top', (0, 2.95, 0), (S, .1, S), 'paint_white', .02)
    box('Table skirt', (0, 2.8, 0), (S - .1, .2, S - .1), 'paint_white', .02)
    for x in (-S / 2 + .15, S / 2 - .15):
        for z in (-S / 2 + .15, S / 2 - .15):
            rod('Table leg', (x, 0, z), (x, 2.8, z), .06, 'chrome', 6)
    for x, z in ((-.8, -.6), (.9, .7), (-.3, .9)):
        beer_bottle(x, 3.0, z)
    box('Skewer plate', (.3, 3.04, -.5), (1.2, .06, .8), 'paint_white', .02)
    for k in range(4):
        rod('Plate skewer', (-.2 + k * .25, 3.1, -.85), (.1 + k * .25, 3.1, -.15), .02, 'meat', 4)
    cyl('Tissue roll', (-1.1, 3.22, .2), .26, .44, 'paint_white', verts=16)
    cyl('Roll core', (-1.1, 3.445, .2), .08, .02, 'cardboard', verts=10)
    collision((0, 2.95, 0), (S, .1, S))
    for x in (-S / 2 + .15, S / 2 - .15):
        for z in (-S / 2 + .15, S / 2 - .15):
            collision((x, 1.4, z), (.15, 2.8, .15))
    save(3.0, [S, S])

if want('plastic_stool'):
    start('plastic_stool')
    # 红色塑料凳 (45 cm = 1.8), a step up to the table.
    cyl('Stool top', (0, 1.72, 0), .6, .16, 'paint_red', verts=16)
    cyl('Stool body', (0, .85, 0), .5, 1.6, 'paint_red', verts=16, r2=.62)
    cyl('Stool hole', (0, 1.81, 0), .12, .02, 'black', verts=10)
    collision((0, .9, 0), (1.2, 1.8, 1.2))
    save(1.8, [1.3, 1.3])

if want('beer_crates'):
    start('beer_crates')
    # Stacked plastic beer crates in three steps (1.2 / 2.4 / 3.6): green and yellow, bottles showing.
    for k, (x, h) in enumerate(((-1.7, 1.2), (0, 2.4), (1.7, 3.6))):
        for j in range(int(h / 1.2)):
            box('Beer crate', (x, .6 + j * 1.2, 0), (1.6, 1.16, 2.2), 'leaf' if (k + j) % 2 else 'yellow', .05)
        for b in range(6):
            beer_bottle(x - .5 + (b % 3) * .5, h - .66, -.6 + (b // 3) * 1.2, top_only=True)   # V75: necks and caps showing
        collision((x, h / 2, 0), (1.6, h, 2.2))
    save(None, [5.0, 2.2])

if want('skewer_fridge'):
    start('skewer_fridge')
    # 串串展示柜: glass-door fridge of raw skewers on trays (faces +z).
    W, D, H = 4.8, 2.6, 7.4
    # V75: a hollow cabinet - the old solid body hid the skewers behind the glass door.
    box('Fridge back', (0, H / 2, -D / 2 + .1), (W, H, .2), 'paint_white', .03)
    for x in (-W / 2 + .1, W / 2 - .1):
        box('Fridge side', (x, H / 2, -.1), (.2, H, D - .2), 'paint_white', .03)
    box('Fridge top', (0, H - .4, -.1), (W, .8, D - .2), 'paint_white', .03)
    box('Fridge base', (0, .5, -.1), (W, 1.0, D - .2), 'paint_white', .03)
    box('Fridge inside', (0, 3.9, -D / 2 + .25), (W - .4, 6.0, .1), 'ice', 0)
    for y in (1.6, 3.1, 4.6, 6.1):
        box('Tray shelf', (0, y, .3), (W - .5, .05, D - .9), 'chrome', 0)
        for i in range(7):
            x = -W / 2 + .7 + i * .57
            rod('Raw skewer', (x, y + .12, -.2), (x, y + .12, .8), .02, 'chrome', 4)
            for k in range(3):
                ell('Raw meat', (x, y + .16, -.05 + k * .3), (.12, .09, .12), ['meat', 'paint_pink', 'leaf', 'mushroom'][(i + k) % 4], seg=6)
    box('Glass door', (0, 3.9, D / 2 - .05), (W - .3, 6.2, .06), 'glass', 0)
    rod('Door handle', (W / 2 - .4, 3.0, D / 2 + .05), (W / 2 - .4, 5.0, D / 2 + .05), .05, 'chrome', 6)
    box('Fridge header', (0, H - .4, D / 2 - .1), (W, .8, .1), 'paint_blue', .02)
    collision((0, H / 2, 0), (W, H, D))
    save(None, [W, D])

if want('bbq_counter'):
    start('bbq_counter')
    # The shop's stainless prep counter (back against -z): pots, a rice cooker, a cleaver on a board.
    L, D, H = 10.0, 2.6, 3.6
    box('Counter body', (0, H / 2, 0), (L, H, D), 'steel', .04)
    box('Counter top', (0, H + .03, 0), (L + .1, .06, D + .1), 'chrome', .01)
    for x in (-3.5, -1.0):
        cyl('Stock pot', (x, H + .5, -.3), .6, 1.0, 'steel', verts=16)
        cyl('Pot lid', (x, H + 1.03, -.3), .62, .06, 'steel', verts=16)
    box('Chopping board', (1.8, H + .08, .3), (1.8, .12, 1.2), 'oak', .02)
    box('Cleaver', (2.0, H + .2, .3), (.6, .04, .3), 'chrome', 0)
    cyl('Rice cooker', (4.0, H + .45, -.4), .55, .9, 'paint_white', verts=16)
    for i, c in enumerate(['soy', 'chili', 'mustard', 'leaf']):
        cyl('Sauce bottle', (-4.4 + i * .4, H + .4, .6), .14, .8, c, verts=8)
    collision((0, H / 2, 0), (L, H, D))
    save(H, [L, D])

if want('cargo_trike'):
    start('cargo_trike')
    # 三轮车 parked by the kerb (front along +x): cargo bed at 2.8 with beer crates and a gas bottle.
    box('Cargo bed', (-1.4, 2.6, 0), (6.4, .3, 4.2), 'paint_blue', .05)
    for s in (-1, 1):
        box('Bed side', (-1.4, 3.3, s * 2.05), (6.4, 1.1, .12), 'paint_blue', .03)
    box('Bed back', (-4.55, 3.3, 0), (.12, 1.1, 4.2), 'paint_blue', .03)
    for x, z in ((-2.8, -.9), (-2.8, .9), (-.6, -.9)):
        box('Load crate', (x, 3.35, z), (1.6, 1.2, 1.6), 'yellow', .05)
    cyl('Gas bottle', (-.6, 3.6, .95), .5, 1.7, 'paint_blue', verts=14)
    for z in (-2.0, 2.0):
        cyl('Rear wheel', (-2.2, 1.0, z), 1.0, .4, 'black', verts=18).rotation_euler.x = math.pi / 2
    cyl('Front wheel', (4.0, 1.0, 0), 1.0, .4, 'black', verts=18).rotation_euler.x = math.pi / 2
    rod('Frame', (1.8, 2.4, 0), (4.0, 1.0, 0), .12, 'paint_red', 8)
    rod('Fork', (4.0, 1.0, 0), (3.6, 4.2, 0), .1, 'chrome', 8)
    rod('Handlebar', (3.6, 4.2, -1.0), (3.6, 4.2, 1.0), .08, 'chrome', 8)
    box('Saddle', (2.2, 3.4, 0), (1.2, .4, .9), 'leather', .1)
    rod('Seat post', (2.2, 2.4, 0), (2.2, 3.2, 0), .08, 'chrome', 6)
    collision((-1.4, 1.4, 0), (6.4, 2.8, 4.2))
    collision((-2.2, 3.35, 0), (3.6, 1.2, 3.4))
    collision((3.2, 1.6, 0), (2.0, 3.2, 1.2))
    save(2.8, [10.4, 4.4])

if want('e_scooter'):
    start('e_scooter')
    # 电动车 on its stand (front along +x).
    cyl('Scooter rear wheel', (-2.0, .9, 0), .9, .4, 'black', verts=18).rotation_euler.x = math.pi / 2
    cyl('Scooter front wheel', (2.1, .9, 0), .9, .4, 'black', verts=18).rotation_euler.x = math.pi / 2
    box('Scooter body', (-.6, 2.0, 0), (3.6, 1.4, 1.3), 'paint_white', .3)
    box('Footboard', (.6, 1.1, 0), (1.8, .3, 1.3), 'black', .06)
    box('Seat', (-1.0, 2.9, 0), (2.2, .4, 1.1), 'black', .15)
    rod('Steering column', (1.8, 1.4, 0), (1.5, 4.0, 0), .12, 'paint_white', 8)
    rod('Bars', (1.5, 4.0, -1.0), (1.5, 4.0, 1.0), .08, 'black', 6)
    ell('Headlight', (1.9, 3.5, 0), (.25, .25, .2), 'lamp', seg=10)
    box('Rear box', (-2.2, 3.5, 0), (1.3, 1.0, 1.2), 'paint_red', .1)
    collision((0, 1.6, 0), (5.2, 3.2, 1.3))
    save(None, [6.0, 1.6])

if want('street_lamp'):
    start('street_lamp')
    cyl('Lamp base', (0, .4, 0), .5, .8, 'iron', verts=12)
    cyl('Lamp pole', (0, 6.0, 0), .18, 12.0, 'iron', verts=10, r2=.12)
    rod('Lamp arm', (0, 11.6, 0), (2.4, 12.0, 0), .1, 'iron', 6)
    box('Lamp head', (2.6, 11.85, 0), (1.4, .35, .6), 'iron', .05)
    box('Lamp glow', (2.6, 11.65, 0), (1.2, .04, .45), 'lamp', 0)
    collision((0, 3.0, 0), (.6, 6.0, .6))
    save(None, [1.0, 1.0])

if want('chain_fence'):
    start('chain_fence')
    # Chain-link fence panel, 6 long, 8 high: posts, rails and a wire diamond grid.
    L, H = 6.0, 8.0
    for x in (-L / 2, L / 2):
        cyl('Fence post', (x, H / 2, 0), .12, H, 'stone_grey', verts=8)
    for y in (.3, H - .1):
        rod('Fence rail', (-L / 2, y, 0), (L / 2, y, 0), .07, 'stone_grey', 6)
    n = 12
    for i in range(n + 1):
        x = -L / 2 + i * L / n
        rod('Wire', (x, .3, 0), (min(L / 2, x + 3.9), min(H - .1, .3 + 3.9 * 2), 0), .015, 'stone_grey', 3)
        rod('Wire', (x, .3, 0), (max(-L / 2, x - 3.9), min(H - .1, .3 + 3.9 * 2), 0), .015, 'stone_grey', 3)
    collision((0, H / 2, 0), (L, H, .2))
    save(None, [L, .3])

if want('bball_hoop'):
    start('bball_hoop')
    # Street basketball hoop on a pole (faces +z): rim 3.05 m (12.2), weathered backboard, a chain net.
    cyl('Hoop base', (0, .5, -1.2), .9, 1.0, 'concrete', verts=12)
    cyl('Hoop pole', (0, 7.0, -1.2), .25, 14.0, 'paint_blue', verts=12)
    rod('Hoop arm', (0, 13.0, -1.2), (0, 13.0, 0), .15, 'paint_blue', 8)
    box('Backboard', (0, 13.4, 0), (7.2, 4.2, .2), 'paint_white', .04)
    box('Board square', (0, 12.9, .12), (2.4, 1.8, .04), 'orange', 0)
    ring('Rim', (0, 12.2, .9), .9, .08, 'orange')
    for i in range(10):
        a = i * 2 * math.pi / 10
        rod('Net chain', (.9 * math.cos(a), 12.2, .9 + .9 * math.sin(a)), (.55 * math.cos(a), 10.8, .9 + .55 * math.sin(a)), .02, 'chrome', 3)
    collision((0, 7.0, -1.2), (.6, 14.0, .6))
    collision((0, .5, -1.2), (1.8, 1.0, 1.8))
    save(None, [1.8, 2.8])

if want('bbq_ac_unit'):
    start('bbq_ac_unit')
    # Outdoor AC unit (faces +z): a step (2.2) up the shop's side.
    box('AC case', (0, 1.1, 0), (3.2, 2.2, 1.3), 'paint_white', .06)
    cyl('Fan grille', (-.5, 1.1, .66), .8, .04, 'iron', verts=20).rotation_euler.x = math.pi / 2
    for i in range(5):
        box('Fin', (1.0, .5 + i * .3, .66), (.9, .05, .02), 'iron', 0)
    rod('AC pipe', (1.3, 2.2, -.3), (1.3, 4.0, -.6), .06, 'chrome', 6)
    collision((0, 1.1, 0), (3.2, 2.2, 1.3))
    save(2.2, [3.2, 1.3])

if want('drink_vending'):
    start('drink_vending')
    # Drinks vending machine (faces +z), lit front.
    box('Vending body', (0, 3.6, 0), (4.0, 7.2, 3.0), 'paint_red', .06)
    box('Vending window', (-.4, 4.4, 1.51), (2.8, 3.8, .04), 'glass', 0)
    for r in range(4):
        for c in range(6):
            cyl('Vending can', (-1.5 + c * .44, 3.0 + r * .9, 1.2), .17, .55, ['paint_blue', 'yellow', 'leaf', 'orange', 'paint_white', 'teal'][(r + c) % 6], verts=8)
    box('Vending light', (-.4, 6.5, 1.52), (2.8, .3, .03), 'lamp', 0)
    box('Coin panel', (1.5, 4.0, 1.52), (.6, 1.6, .04), 'black', 0)
    box('Drop slot', (0, 1.1, 1.52), (2.4, .6, .04), 'black', 0)
    collision((0, 3.6, 0), (4.0, 7.2, 3.0))
    save(None, [4.0, 3.0])

if want('iron_stair'):
    start('iron_stair')
    # Steel stair up to the roof terrace: rises 10.5 over 16 toward -z, 3.2 wide, open treads, handrails.
    L, W, H = 16.0, 3.2, 10.5
    n = 15
    for i in range(n):
        z = L / 2 - (i + .5) * L / n
        y = (i + 1) * H / n
        box('Stair tread', (0, y - .06, z), (W - .3, .12, L / n + .05), 'iron', .01)
    # V75: +th (tilt drops the +z end): stringers and handrails now climb with the treads toward -z - they used
    # to slope the other way, crossing the steps in an X.
    th = math.atan2(H, L)
    for s in (-1, 1):
        tilt('Stringer', (s * (W / 2 - .1), H / 2 - .2, 0), (.2, .5, math.hypot(L, H)), 'iron', th)
        tilt('Handrail', (s * (W / 2 - .05), H / 2 + 3.0, 0), (.1, .1, math.hypot(L, H)), 'paint_red', th)
        for k in range(5):
            z = L / 2 - k * L / 4
            y = (L / 2 - z) / L * H
            rod('Rail post', (s * (W / 2 - .05), y, z), (s * (W / 2 - .05), y + 3.0, z), .05, 'iron', 6)
    # V82: a walkable slab under the open treads (the old solid wedge filled the space under the stairs - an air wall,
    # user) and railings that follow the slope (the old upright boxes floated 5-8 high along the whole length).
    stair_ramp(W - .3, H, L, H / n)
    for s in (-1, 1):
        stair_rail(s * (W / 2 - .05), H, L, H / n, height=3.0)
    save(None, [W, L])

if want('iron_ladder'):
    start('iron_ladder')
    # Fixed steel ladder up a wall at local z = 0 to the terrace (10.5); climb from +z.
    for x in (-.6, .6):
        rod('Ladder rail', (x, 0, .25), (x, 11.6, .25), .06, 'iron', 6)
    for i in range(23):
        rod('Ladder rung', (-.6, .45 + i * .45, .25), (.6, .45 + i * .45, .25), .04, 'iron', 4)
    for x in (-.6, .6):
        rod('Ladder hoop', (x, 10.5, .25), (x, 11.6, -.4), .05, 'paint_red', 6)
    extra_nodes.append({'name': 'LadderZone', 'pos': [0, 0, .6], 'meta': {'ladder': True, 'ladder_half': [.8, 5.45, .65]}})
    save(None, [1.4, .5])

# V106: real bikes on the street (Polyfork models; the V66 block scooters were removed in V75 for being too crude).
# Length along x, so a layout angle turns them on the road.
if want('pf_moped'):
    start('pf_moped')
    pf('delivery-moped-1aa2ce', (0, 0, 0), 3.4, 90, center=True)
    collision((0, 1.7, 0), (5.6, 3.4, 1.8))
    save(None, [6.2, 2.4])

if want('pf_motorcycle'):
    start('pf_motorcycle')
    pf('touring-motorcycle-3b1ad3', (0, 0, 0), 3.2, 90, center=True)
    collision((0, 1.5, 0), (7.0, 3.0, 2.0))
    save(None, [7.6, 3.0])

if want('pf_bicycle'):
    start('pf_bicycle')
    pf('city-bicycle-5b67d1', (0, 0, 0), 3.2, 90, center=True)
    collision((0, 1.5, 0), (5.0, 3.0, 1.0))
    save(None, [5.4, 2.0])
