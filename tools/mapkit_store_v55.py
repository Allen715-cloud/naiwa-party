# ============================================================ V55 store set (小超市)
# exec'd by tools/mapkit_v33.py (uses box_y / frog-free park helpers). A neighbourhood 便利店 at the
# game's giant scale (4 units = 1 m): 1.8 m gondola shelves, a checkout counter, chest freezers,
# open drinks coolers (lower bottles drinkable), produce, a water pallet that doubles as stairs.

PRODUCT_KEYS = ['paint_red', 'paint_blue', 'yellow', 'orange', 'teal', 'leaf', 'paint_pink', 'mustard', 'paint_white']


def product_row(x0, x1, y, z, depth, kind, side, step=.62):
    """One shelf of goods from x0 to x1; side +1 faces +z, -1 faces -z."""
    x = x0 + step / 2
    i = 0
    while x < x1 - step / 2 + 1e-6:
        k = PRODUCT_KEYS[(i * 7 + int(y * 3) + (3 if side > 0 else 0)) % len(PRODUCT_KEYS)]
        if kind == 'box':
            h = rng.uniform(.9, 1.25)
            box('Cereal box', (x, y + h / 2, z), (.48, h, depth * .7), k, .02)
            box('Box label', (x, y + h * .6, z + side * depth * .36), (.36, .3, .01), 'paint_white', 0)
        elif kind == 'bottle':
            cyl('Bottle', (x, y + .45, z), .17, .9, k, r2=.12)
            cyl('Cap', (x, y + .95, z), .08, .1, 'paint_white')
        elif kind == 'can':
            for dz in (-.3, .3):
                cyl('Can', (x, y + .26, z + dz * side), .19, .52, k)
        elif kind == 'bag':
            ell('Snack bag', (x, y + .45, z), (.26, .45, .16 + depth * .1), k, seg=10)
        elif kind == 'jar':
            cyl('Jar', (x, y + .3, z), .2, .6, 'bottle')
            cyl('Jar lid', (x, y + .63, z), .21, .08, k)
        x += step
        i += 1


def gondola(name, kinds):
    """Double-sided gondola shelf run, 16 long, 3.2 deep, 7.2 tall; goods on four shelves a side."""
    start(name)
    W, D, H = 16.0, 3.2, 7.2
    box('Backboard', (0, H / 2, 0), (W, H, .2), 'paint_white', .02)
    box('Kick plate', (0, .3, 0), (W, .6, D), 'paint_white', .04)
    for s in (-1, 1):
        box('Upright', (s * (W / 2 - .1), H / 2, 0), (.2, H, D), 'paint_white', .02)
        for j, y in enumerate((.6, 2.2, 3.8, 5.4)):
            box('Shelf', (0, y, s * .85), (W - .4, .1, 1.5), 'chrome', .01)
            box('Price strip', (0, y - .05, s * 1.6), (W - .4, .22, .04), 'yellow', 0)
            product_row(-W / 2 + .3, W / 2 - .3, y + .05, s * .85, 1.4, kinds[j % len(kinds)], s)
    for s in (-1, 1):
        box('End cap', (s * (W / 2 + .35), H / 2, 0), (.5, H, D), 'paint_red', .04)
        box('End sign', (s * (W / 2 + .62), H - 1.0, 0), (.06, 1.2, D - .6), 'yellow', .02)
    box('Top trim', (0, H + .05, 0), (W + 1.2, .1, D), 'paint_red', .02)
    collision((0, H / 2, 0), (W + 1.2, H, D))
    save(None, [W + 1.2, D])


if want('gondola_snacks'):
    gondola('gondola_snacks', ['bag', 'box', 'bag', 'box'])
if want('gondola_drinks'):
    gondola('gondola_drinks', ['can', 'bottle', 'can', 'bottle'])
if want('gondola_daily'):
    gondola('gondola_daily', ['jar', 'box', 'bottle', 'box'])

if want('wall_snacks'):
    start('wall_snacks')
    # Single-sided wall shelving (against the wall at -z, goods facing +z).
    W, D, H = 16.0, 1.8, 7.2
    box('Wall back', (0, H / 2, -D / 2 + .1), (W, H, .2), 'paint_white', .02)
    box('Kick plate', (0, .3, 0), (W, .6, D), 'paint_white', .04)
    for x in (-W / 2 + .1, W / 2 - .1):
        box('Upright', (x, H / 2, 0), (.2, H, D), 'paint_white', .02)
    for j, y in enumerate((.6, 2.2, 3.8, 5.4)):
        box('Shelf', (0, y, .1), (W - .4, .1, 1.5), 'chrome', .01)
        box('Price strip', (0, y - .05, .86), (W - .4, .22, .04), 'yellow', 0)
        product_row(-W / 2 + .3, W / 2 - .3, y + .05, .15, 1.2, ['bag', 'box', 'jar', 'can'][j], 1)
    box('Header', (0, H + .5, -D / 2 + .3), (W, 1.0, .2), 'paint_blue', .03)
    collision((0, H / 2, 0), (W, H, D))
    save(None, [W, D])

if want('checkout_counter'):
    start('checkout_counter')
    # 收银台 (110 cm counter): customer side +z, cashier side -z. Walkable top at 3.6.
    L, D, H = 9.0, 2.6, 3.6
    box('Counter body', (0, H / 2, 0), (L, H, D), 'paint_white', .06)
    box('Counter panel', (0, 1.6, D / 2 + .01), (L - .6, 2.4, .04), 'teal', .02)
    box('Counter top', (0, H + .06, 0), (L + .2, .12, D + .2), 'steel', .03)
    box('Conveyor belt', (-1.4, H + .14, .2), (5.0, .06, 1.6), 'rubber', .02)
    box('Belt divider', (-2.6, H + .3, .2), (.15, .3, 1.5), 'paint_red', .02)
    box('Register', (2.6, H + .8, -.5), (1.4, 1.0, 1.0), 'black', .06)
    box('Register screen', (2.6, H + 1.6, -.45), (1.2, .7, .08), 'screen', .02)
    box('Card reader', (1.4, H + .35, .7), (.35, .5, .3), 'black', .03)
    box('Scanner glass', (.6, H + .16, .3), (.8, .04, .8), 'glass', 0)
    # Impulse rack along the customer side: a white back, three wire shelves, sweets on each.
    box('Candy rack back', (-1.7, 1.5, D / 2 + .08), (3.8, 3.0, .12), 'paint_white', .02)
    for y in (.5, 1.3, 2.1):
        box('Candy shelf', (-1.7, y, D / 2 + .4), (3.8, .06, .6), 'chrome', .01)
        for i, k in enumerate(['paint_red', 'yellow', 'paint_pink', 'teal', 'orange', 'paint_blue']):
            box('Candy', (-3.3 + i * .64, y + .2, D / 2 + .42), (.5, .34, .36), k, .03)
    collision((0, H / 2 + .06, 0), (L + .2, H + .12, D + .2))
    save(H + .12, [L + .2, D + 1.4])

if want('basket_stack'):
    start('basket_stack')
    # Three nested red shopping baskets, 1.2 high: a step up to the counter.
    for i in range(3):
        y = .2 + i * .4
        box('Basket', (0, y, 0), (1.8, .4, 1.3), 'paint_red', .06)
        box('Basket rim', (0, y + .19, 0), (1.85, .04, 1.35), 'black', .01)
    rod('Basket handle', (-.6, 1.2, 0), (.6, 1.2, 0), .04, 'black', 6)
    collision((0, .6, 0), (1.8, 1.2, 1.3))
    save(1.2, [1.8, 1.3])

if want('basket_tower'):
    start('basket_tower')
    for i in range(6):
        y = .2 + i * .4
        box('Basket', (0, y, 0), (1.8, .4, 1.3), 'paint_blue' if i % 2 else 'paint_red', .06)
        box('Basket rim', (0, y + .19, 0), (1.85, .04, 1.35), 'black', .01)
    collision((0, 1.2, 0), (1.8, 2.4, 1.3))
    save(2.4, [1.8, 1.3])

if want('shopping_cart'):
    start('shopping_cart')
    # Chrome cart, 1 m long; nose along +x.
    box('Cart floor', (0, 1.4, 0), (3.2, .06, 2.0), 'chrome', .01)
    for z in (-1.0, 1.0):
        for y in (1.9, 2.5, 3.1):
            rod('Side wire', (-1.6, y, z), (1.6, y, z), .04, 'chrome', 6)
        rod('Side post', (-1.6, 1.4, z), (-1.6, 3.4, z), .05, 'chrome', 6)
        rod('Side post', (1.6, 1.4, z), (1.6, 3.4, z), .05, 'chrome', 6)
        rod('Leg', (-1.4, .4, z * .9), (-1.4, 1.4, z), .05, 'chrome', 6)
        rod('Leg', (1.4, .4, z * .8), (1.4, 1.4, z), .05, 'chrome', 6)
        for x in (-1.4, 1.4):
            cyl('Wheel', (x, .25, z * .85), .25, .15, 'black').rotation_euler.x = math.pi / 2
    rod('Handle', (-1.9, 3.6, -1.0), (-1.9, 3.6, 1.0), .08, 'paint_red', 8)
    collision((0, 1.8, 0), (3.6, 3.6, 2.1))
    save(None, [3.6, 2.1])

if want('chest_freezer'):
    start('chest_freezer')
    # Ice-cream chest freezer with a glass lid; walkable top at 3.4.
    L, D, H = 8.0, 3.2, 3.4
    box('Freezer body', (0, H / 2 - .1, 0), (L, H - .2, D), 'paint_white', .1)
    box('Freezer stripe', (0, 2.2, D / 2 + .01), (L - .4, .5, .04), 'paint_blue', .02)
    box('Freezer base', (0, .15, 0), (L - .2, .3, D - .2), 'black', .03)
    box('Glass lid', (0, H, 0), (L - .3, .08, D - .3), 'glass', 0)
    for i in range(12):
        x = -3.2 + (i % 6) * 1.28; z = -.7 if i < 6 else .7
        box('Ice cream tub', (x, H - .5, z), (1.0, .6, 1.1), PRODUCT_KEYS[i % len(PRODUCT_KEYS)], .08)
    collision((0, H / 2, 0), (L, H, D))
    save(H, [L, D])

if want('store_cooler'):
    start('store_cooler')
    # Open-front multideck drinks chiller (faces +z); the two lower decks are drinkable.
    W, D, H = 6.0, 2.8, 8.0
    box('Cooler back', (0, H / 2, -D / 2 + .1), (W, H, .2), 'black', .03, True)
    for x in (-W / 2 + .05, W / 2 - .05):
        box('Cooler side', (x, H / 2, 0), (.1, H, D), 'paint_white', .03, True)
    box('Cooler canopy', (0, H - .4, 0), (W, .8, D), 'paint_white', .04, True)
    box('Canopy light', (0, H - .85, .9), (W - .4, .1, .3), 'lamp', 0)
    box('Cooler base', (0, .55, -.1), (W, 1.1, D - .4), 'black', .03, True)
    for y in (1.1, 2.5, 3.9, 5.3):
        box('Cooler shelf', (0, y + .03, -.1), (W - .2, .06, D - .5), 'chrome', .01, True)
        box('Price strip', (0, y - .05, D / 2 - .3), (W - .2, .2, .04), 'yellow', 0)
    colours = ['paint_red', 'leaf', 'orange', 'paint_blue', 'mustard', 'teal']
    for r, y in enumerate((1.1, 2.5, 3.9, 5.3)):
        for i in range(7):
            x = -2.4 + i * .8
            if r < 2:
                extra_nodes.append({'name': 'Drink%d' % (r * 7 + i), 'pos': [x, y + .45, .55],
                                    'mesh': {'shape': 'cyl', 'r': .16, 'h': .84, 'mat': colours[(i + r) % len(colours)]}, 'meta': {'tea_bottle': True}})
            else:
                cyl('Bottle', (x, y + .45, .1), .16, .84, colours[(i + r) % len(colours)])
                cyl('Bottle', (x, y + .45, -.6), .16, .84, colours[(i + r + 2) % len(colours)])
    save(None, [W, D])

if want('produce_stand'):
    start('produce_stand')
    # Tiered fruit and veg crates (faces +z), 6 x 4, top at 3.0.
    for j, (y, z) in enumerate(((.8, 1.2), (1.8, .0), (2.8, -1.2))):
        box('Stand tier', (0, y / 2, z), (6.0, y, 1.2), 'cardboard', .03)
        for i in range(4):
            x = -2.2 + i * 1.47
            box('Crate', (x, y + .15, z), (1.3, .3, 1.1), 'wood', .02)
            kind = ['paint_red', 'orange', 'yellow', 'leaf'][(i + j) % 4]
            for a in range(5):
                ell('Fruit', (x + rng.uniform(-.4, .4), y + .45, z + rng.uniform(-.35, .35)),
                    (.22, .2, .22) if kind != 'yellow' else (.32, .12, .14), kind, seg=10)
    box('Price sign', (0, 3.6, -1.2), (2.4, .8, .06), 'yellow', .02)
    collision((0, 1.5, 0), (6.0, 3.0, 3.6))
    save(None, [6.0, 3.6])

if want('water_pallet'):
    start('water_pallet')
    # A pallet of shrink-wrapped water packs stacked in three steps (1.2 / 2.4 / 3.6) along +x.
    box('Pallet', (0, .15, 0), (7.4, .3, 2.6), 'wood', .02)
    for t, x in enumerate((-2.4, 0.0, 2.4)):
        h = 1.2 * (t + 1)
        box('Water packs', (x, (h + .3) / 2, 0), (2.4, h - .3, 2.4), 'blueplastic', .08)
        for k in range(t + 1):
            box('Pack band', (x, .3 + k * 1.2 + .45, 1.22), (2.4, .18, .02), 'paint_blue', 0)
        collision((x, h / 2, 0), (2.4, h, 2.4))
    save(3.6, [7.4, 2.6])

if want('box_steps'):
    start('box_steps')
    # Two stacks of delivery cartons: 1.2 and 2.4 high, side by side along +x.
    for x, h in ((-1.3, 1.2), (1.3, 2.4)):
        for k in range(int(h / 1.2)):
            box('Carton', (x, .6 + k * 1.2, 0), (2.4, 1.2, 2.4), 'cardboard', .05)
            box('Carton tape', (x, 1.19 + k * 1.2, 0), (2.42, .02, .3), 'mustard', 0)
        collision((x, h / 2, 0), (2.4, h, 2.4))
    save(2.4, [5.0, 2.4])

if want('can_pyramid'):
    start('can_pyramid')
    # Promo pyramid of cans on a low table.
    box('Promo table', (0, .5, 0), (3.0, 1.0, 3.0), 'paint_red', .06)
    for level in range(5):
        n = 5 - level
        for i in range(n):
            for j in range(n):
                cyl('Promo can', (-(n - 1) * .25 + i * .5, 1.25 + level * .5, -(n - 1) * .25 + j * .5), .22, .5,
                    'yellow' if (i + j + level) % 2 else 'paint_red')
    collision((0, 1.6, 0), (3.0, 3.2, 3.0))
    save(None, [3.0, 3.0])

if want('store_door'):
    start('store_door')
    # Automatic sliding glass doors set against the wall (faces +z), with a welcome mat.
    box('Door frame', (0, 5.0, 0), (8.6, 10.0, .3), 'steel', .03)
    box('Door dark', (0, 4.6, .02), (7.6, 9.2, .3), 'black', 0)
    for x in (-1.9, 1.9):
        box('Glass door', (x, 4.6, .2), (3.7, 9.0, .08), 'glass', 0)
        box('Door handle bar', (x - .2 * (1 if x > 0 else -1) * -1, 4.4, .28), (.1, 2.2, .06), 'chrome', .01)
    box('Door sensor', (0, 9.6, .3), (1.2, .4, .3), 'black', .04)
    box('Sensor light', (0, 9.6, .46), (.3, .15, .02), 'neon_green', 0)
    box('Welcome mat', (0, .02, 2.2), (6.0, .04, 3.6), 'rubber', .02)
    save(None, [8.6, 4.0])

if want('wet_floor_sign'):
    start('wet_floor_sign')
    for s in (-1, 1):
        o = box('Sign board', (0, 1.5, s * .35), (1.4, 3.0, .08), 'yellow', .03)
        o.rotation_euler.x = s * math.radians(12)
    ell('Slip icon', (0, 1.8, .52), (.3, .5, .02), 'black', seg=8)
    save(None, [1.4, 1.2])

if want('store_bin'):
    start('store_bin')
    cyl('Bin', (0, 1.6, 0), .9, 3.2, 'paint_blue', True, r2=1.0)
    cyl('Bin lid', (0, 3.25, 0), 1.0, .18, 'paint_white')
    box('Recycle mark', (0, 2.0, .98), (.8, .8, .04), 'neon_green', 0)
    save(3.4, [2.0, 2.0])
