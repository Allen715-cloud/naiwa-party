# ============================================================ V62 community supermarket set (小超市 rebuild)
# exec'd by tools/mapkit_v33.py after the store / depot sets (uses product_row, tilt, pallet, wrapped_load).
# A 社区超市 at the game's giant scale (4 units = 1 m): short double-sided gondolas whose tops are a
# running layer (7.3, gaps of 5 can be sprint-jumped), rolling stock ladders up to them, bag lockers,
# nested carts, anti-theft gates, a service desk with the cigarette cabinet, a deli counter, seafood
# tanks, a tiered produce island, bulk bins, glass-door freezers, a stockroom with pallet racking.

GONDOLA_H = 7.2
TOP_Y = GONDOLA_H + .1


def r_off(a):
    return (-.45, .1, .45, -.1)[a % 4]


FACING_UNITS = 1024 / 180.0   # one painted strip (assets/textures/mart/<kind>.png) spans 5.69 units
FACING_H = 256 / 180.0


def flat_box(name, p, s, key):
    """A plain 8-corner box (no subdivision, no bevel): hidden filler and thin shelf parts (V69)."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=point(p))
    o = bpy.context.object
    o.dimensions = (s[0], s[2], s[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, name, key)


def facing(name, x0, x1, y, z, side, key):
    """V69: a painted strip of goods facing +z (side 1) or -z (side -1), bottom on the shelf, UVs repeating."""
    w = x1 - x0
    bpy.ops.mesh.primitive_plane_add(size=1, location=point(((x0 + x1) / 2, y + FACING_H / 2, z)))
    o = bpy.context.object
    o.scale = (w, FACING_H, 1)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler = (math.pi / 2, 0, 0 if side > 0 else math.pi)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    for loop in o.data.uv_layers.active.data:
        loop.uv.x *= w / FACING_UNITS
    return finish(o, name, key)


def mart_row(x0, x1, y, z, depth, kind, side, step=.62):
    """One shelf of goods. V69: a painted strip of product facings (transparent between products) in front of a
    dark filler block, instead of ~18 low-poly product models per shelf - far fewer vertices, better looking."""
    flat_box('Goods filler', ((x0 + x1) / 2, y + .42, z - side * .05), (x1 - x0, .84, depth * .75), 'rubber')
    facing('Goods facing', x0, x1, y, z + side * depth * .42, side, 'facing_' + kind)


def tile_quad(name, p, sx, sz, key, tile, cols=4, rows=2):
    """V75: a flat, upward-facing picture of goods (sx along x, sz along z) showing one tile of a 4 x 2 atlas
    (assets/textures/mart/<produce|deli|bulk>.png, tools/mart_goods_v75.gd) - a crate of fruit, a deli tray, a bin."""
    bpy.ops.mesh.primitive_plane_add(size=1, location=point(p))
    o = bpy.context.object
    o.scale = (sx, sz, 1)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    col, row = tile % cols, tile // cols
    for loop in o.data.uv_layers.active.data:
        loop.uv.x = (col + loop.uv.x) / cols
        loop.uv.y = 1 - (row + 1) / rows + loop.uv.y / rows
    return finish(o, name, key)


def mart_gondola(name, kinds, W=12.0):
    """Double-sided gondola, W long + end caps, 3.2 deep, walkable top at TOP_Y."""
    start(name)
    D, H = 3.2, GONDOLA_H
    box('Backboard', (0, H / 2, 0), (W, H, .2), 'paint_white', .02)
    box('Kick plate', (0, .3, 0), (W, .6, D), 'paint_white', .04)
    for s in (-1, 1):
        box('Upright', (s * (W / 2 - .1), H / 2, 0), (.2, H, D), 'paint_white', .02)
        for j, y in enumerate((.6, 2.2, 3.8, 5.4)):
            flat_box('Shelf', (0, y, s * .85), (W - .4, .1, 1.5), 'chrome')
            flat_box('Price strip', (0, y - .05, s * 1.6), (W - .4, .22, .04), 'yellow')
            mart_row(-W / 2 + .3, W / 2 - .3, y + .05, s * .85, 1.4, kinds[j % len(kinds)], s)
        # Shelf talkers: little red promo flags sticking out of the price strips.
        for x, y in ((-W / 2 + 2.0, 2.2), (W / 2 - 3.1, 3.8), (-.6, 5.4)):
            flat_box('Shelf talker', (x, y + .32, s * 1.68), (.7, .5, .03), 'paint_red')
    for s in (-1, 1):
        box('End cap', (s * (W / 2 + .35), H / 2, 0), (.5, H, D), 'paint_red', .04)
        box('End sign', (s * (W / 2 + .62), H - 1.0, 0), (.06, 1.2, D - .6), 'yellow', .02)
        for y in (1.4, 3.2):
            flat_box('End cap hook bar', (s * (W / 2 + .66), y, 0), (.05, .06, D - .8), 'chrome')
    box('Top deck', (0, H + .05, 0), (W + 1.2, .1, D), 'paint_red', .02)
    collision((0, (H + .1) / 2, 0), (W + 1.2, H + .1, D))
    save(TOP_Y, [W + 1.2, D])


for key, kinds in (('mart_gondola_snacks', ['bag', 'box', 'bag', 'box']), ('mart_gondola_drinks', ['can', 'bottle', 'can', 'bottle']),
                   ('mart_gondola_daily', ['roll', 'jar', 'bottle', 'roll']), ('mart_gondola_noodles', ['cup', 'box', 'cup', 'bag']),
                   ('mart_gondola_grain', ['rice', 'jar', 'bottle', 'rice'])):
    if want(key):
        mart_gondola(key, kinds)

if want('mart_wall_shelf'):
    start('mart_wall_shelf')
    # Single-sided wall run (back against local -z, goods facing +z).
    W, D, H = 12.0, 1.8, GONDOLA_H
    box('Wall back', (0, H / 2, -D / 2 + .1), (W, H, .2), 'paint_white', .02)
    box('Kick plate', (0, .3, 0), (W, .6, D), 'paint_white', .04)
    for x in (-W / 2 + .1, W / 2 - .1):
        box('Upright', (x, H / 2, 0), (.2, H, D), 'paint_white', .02)
    for j, y in enumerate((.6, 2.2, 3.8, 5.4)):
        flat_box('Shelf', (0, y, .1), (W - .4, .1, 1.5), 'chrome')
        flat_box('Price strip', (0, y - .05, .86), (W - .4, .22, .04), 'yellow')
        mart_row(-W / 2 + .3, W / 2 - .3, y + .05, .15, 1.2, ['rice', 'cup', 'jar', 'bag'][j], 1)
    box('Top deck', (0, H + .05, 0), (W, .1, D), 'paint_blue', .02)
    collision((0, (H + .1) / 2, 0), (W, H + .1, D))
    save(TOP_Y, [W, D])

if want('stock_ladder'):
    start('stock_ladder')
    # Rolling stock ladder (理货梯) leaning on a gondola end cap at local z = 0; climb from +z.
    top = TOP_Y + .6
    for x in (-.75, .75):
        rod('Ladder rail', (x, .3, 1.55), (x, top, .15), .07, 'yellow', 8)
        rod('Back leg', (x, .3, 1.55), (x, .3, .3), .06, 'steel', 6)
        rod('Grab hoop', (x, top, .15), (x, top + 1.1, -.5), .06, 'yellow', 8)
        cyl('Caster', (x, .2, 1.65), .2, .16, 'black').rotation_euler.x = math.pi / 2
    for i in range(11):
        y = .7 + i * .66
        z = 1.55 - (y - .3) / (top - .3) * 1.4
        box('Ladder tread', (0, y, z), (1.5, .08, .42), 'steel', .01)
    box('Warning band', (0, 2.0, 1.46), (1.5, .3, .04), 'black', 0)
    extra_nodes.append({'name': 'LadderZone', 'pos': [0, 0, .75], 'meta': {'ladder': True, 'ladder_half': [.85, (TOP_Y + .4) / 2, .75]}})
    save(None, [1.8, 1.8])

if want('bag_lockers'):
    start('bag_lockers')
    # 存包柜: 6 x 4 small lockers with number plates and a keypad in the middle (faces +z).
    W, D, H = 10.0, 2.0, 7.6
    box('Locker body', (0, H / 2, 0), (W, H, D), 'paint_white', .05)
    for c in range(6):
        for r in range(4):
            x, y = -W / 2 + .85 + c * 1.66, 1.0 + r * 1.75
            if (c, r) in ((2, 1), (3, 1)):
                continue
            box('Locker door', (x, y, D / 2 + .02), (1.5, 1.6, .06), 'paint_blue' if (c + r) % 3 else 'teal', .02)
            box('Number plate', (x - .35, y + .5, D / 2 + .06), (.4, .26, .02), 'yellow', 0)
            box('Keyhole', (x + .5, y, D / 2 + .06), (.1, .2, .02), 'chrome', 0)
    box('Keypad panel', (0, 2.75, D / 2 + .02), (3.2, 1.6, .08), 'black', .02)
    box('Keypad screen', (0, 3.0, D / 2 + .07), (1.6, .8, .02), 'screen', 0)
    box('Ticket slot', (.9, 2.35, D / 2 + .07), (.6, .14, .02), 'chrome', 0)
    box('Locker header', (0, H + .3, 0), (W, .6, D), 'paint_red', .03)
    collision((0, (H + .6) / 2, 0), (W, H + .6, D))
    save(None, [W, D])

if want('cart_row'):
    start('cart_row')
    # Four nested shopping carts along +x (handles at -x).
    for k in range(4):
        dx = -2.0 + k * 1.3
        box('Cart floor', (dx, 1.4, 0), (3.2, .06, 2.0), 'chrome', .01)
        for z in (-1.0, 1.0):
            for y in (1.9, 2.5, 3.1):
                rod('Side wire', (dx - 1.6, y, z), (dx + 1.6, y + .1, z), .04, 'chrome', 6)
            rod('Side post', (dx + 1.6, 1.4, z), (dx + 1.6, 3.4, z), .05, 'chrome', 6)
            rod('Leg', (dx - 1.4, .4, z * .9), (dx - 1.4, 1.4, z), .05, 'chrome', 6)
            rod('Leg', (dx + 1.4, .4, z * .8), (dx + 1.4, 1.4, z), .05, 'chrome', 6)
            for x in (-1.4, 1.4):
                cyl('Wheel', (dx + x, .25, z * .85), .25, .15, 'black').rotation_euler.x = math.pi / 2
        rod('Handle', (dx - 1.9, 3.6, -1.0), (dx - 1.9, 3.6, 1.0), .08, 'paint_red', 8)
    rod('Corral rail', (-3.9, 2.0, -1.25), (3.9, 2.0, -1.25), .07, 'steel', 8)
    collision((0, 1.8, 0), (7.6, 3.6, 2.2))
    save(None, [7.6, 2.4])

if want('push_cart'):
    start('push_cart')
    # V77 a cart you can push (scripts/shopping_carts.gd): nose toward +x, red handle at -x; E behind it.
    # Wire basket on a chassis with a bottom tray and four casters, a fold-down child seat, a logo plate.
    module_meta['shopping_cart'] = True
    L, Wd, fl, bh = 3.4, 2.1, 1.5, 1.9
    box('Cart floor', (0, fl, 0), (L, .05, Wd), 'chrome', .01)
    for k in range(6):
        rod('Floor wire', (-L / 2, fl + .04, -Wd / 2 + (k + .5) * Wd / 6), (L / 2, fl + .04, -Wd / 2 + (k + .5) * Wd / 6), .025, 'chrome', 5)
    for z in (-Wd / 2, Wd / 2):
        for y in (.5, 1.0, 1.45, bh):
            rod('Side wire', (-L / 2, fl + y, z), (L / 2, fl + y, z), .035 if y == bh else .025, 'chrome', 6)
        for k in range(9):
            x = -L / 2 + k * L / 8
            rod('Side post', (x, fl, z), (x, fl + bh, z), .025, 'chrome', 5)
    for x in (-L / 2, L / 2):
        for y in (.5, 1.0, 1.45, bh):
            rod('End wire', (x, fl + y, -Wd / 2), (x, fl + y, Wd / 2), .035 if y == bh else .025, 'chrome', 6)
        for k in range(1, 6):
            z = -Wd / 2 + k * Wd / 6
            rod('End post', (x, fl, z), (x, fl + bh, z), .025, 'chrome', 5)
    box('Child seat', (-L / 2 + .35, fl + 1.1, 0), (.05, 1.1, Wd - .5), 'paint_red', .02)
    box('Logo plate', (L / 2 + .04, fl + 1.2, 0), (.04, .55, 1.0), 'paint_red', .02)
    box('Logo stripe', (L / 2 + .07, fl + 1.2, 0), (.02, .12, .8), 'yellow', 0)
    for z in (-Wd / 2 + .25, Wd / 2 - .25):
        rod('Chassis rail', (-L / 2 + .1, .5, z), (L / 2 - .3, .5, z), .06, 'chrome', 8)
        rod('Back leg', (-L / 2 + .1, .5, z), (-L / 2 + .05, fl, z), .06, 'chrome', 8)
        rod('Front leg', (L / 2 - .3, .5, z), (L / 2 - .1, fl, z), .06, 'chrome', 8)
        for x in (-L / 2 + .25, L / 2 - .35):
            box('Caster fork', (x, .38, z), (.12, .24, .2), 'steel', .01)
            cyl('Caster', (x, .2, z), .2, .14, 'black', verts=14).rotation_euler.x = math.pi / 2
    box('Bottom tray', (0, .58, 0), (L - .7, .04, Wd - .5), 'chrome', .01)
    # V126: the handle at the humanoid 奶蛙's chest (2.2), off the back wall's lowest wire - at the basket's top
    # (3.7) it was over the frog's head, out of reach of its short arms. Keep in step with scripts/frog_human.gd.
    for z in (-Wd / 2 + .06, Wd / 2 - .06):
        rod('Handle post', (-L / 2, fl + .5, z), (-L / 2 - .45, 2.2, z), .05, 'chrome', 6)
    rod('Handle', (-L / 2 - .45, 2.2, -Wd / 2 - .06), (-L / 2 - .45, 2.2, Wd / 2 + .06), .1, 'paint_red', 12)
    collision((-.25, (fl + bh + .45) / 2, 0), (L + .5, fl + bh + .35, Wd + .1))
    save(None, [L + .6, Wd + .2])

if want('eas_gate'):
    start('eas_gate')
    # Anti-theft pedestal (防盗门): acrylic panel on a grey base with a green light strip.
    box('Gate base', (0, .2, 0), (.5, .4, 1.9), 'steel', .04)
    box('Gate panel', (0, 2.7, 0), (.14, 4.6, 1.6), 'glass', 0)
    box('Gate frame', (0, 2.7, .82), (.2, 4.6, .1), 'paint_white', .02)
    box('Gate frame', (0, 2.7, -.82), (.2, 4.6, .1), 'paint_white', .02)
    box('Light strip', (0, 4.8, 0), (.22, .14, 1.6), 'neon_green', 0)
    collision((0, 2.5, 0), (.5, 5.0, 1.9))
    save(None, [.6, 2.0])

if want('service_desk'):
    start('service_desk')
    # 服务台: customer side +z, staff -z, top at 3.9.
    L, D, H = 7.0, 3.0, 3.8
    box('Desk body', (0, H / 2, 0), (L, H, D), 'paint_white', .06)
    box('Desk front', (0, 1.9, D / 2 + .02), (L - .4, 2.6, .05), 'paint_red', .02)
    box('Desk stripe', (0, 3.4, D / 2 + .03), (L - .4, .2, .04), 'yellow', 0)
    box('Desk top', (0, H + .05, 0), (L + .2, .1, D + .2), 'steel', .02)
    box('Monitor', (1.6, H + .9, -.6), (1.4, 1.0, .12), 'black', .03)
    box('Monitor screen', (1.6, H + .9, -.53), (1.2, .8, .02), 'screen', 0)
    box('Lottery box', (-2.0, H + .6, .4), (1.2, 1.0, .8), 'paint_red', .04)
    cyl('Desk bell', (-.4, H + .2, .7), .22, .3, 'chrome', r2=.06)
    for x in (-2.4, 2.4):
        rod('Sign post', (x, H, -1.2), (x, H + 3.6, -1.2), .05, 'chrome', 6)
    box('Desk sign', (0, H + 3.4, -1.2), (5.6, 1.2, .1), 'paint_blue', .03)
    box('Sign icon', (0, H + 3.4, -1.13), (1.0, .8, .02), 'paint_white', 0)
    collision((0, (H + .1) / 2, 0), (L + .2, H + .1, D + .2))
    save(H + .1, [L + .2, D + .2])

if want('cig_cabinet'):
    start('cig_cabinet')
    # Wall cabinet of cigarette packs behind glass (back against local -z, faces +z).
    W, D, H = 8.0, 1.2, 8.0
    box('Cabinet back', (0, H / 2, -D / 2 + .1), (W, H, .2), 'paint_white', .02)
    for x in (-W / 2 + .1, W / 2 - .1):
        box('Cabinet side', (x, H / 2, 0), (.2, H, D), 'black', .02)
    box('Cabinet base', (0, .9, 0), (W, 1.8, D), 'black', .03)
    box('Cabinet crown', (0, H - .3, 0), (W, .6, D), 'black', .03)
    box('Crown light', (0, H - .3, D / 2 + .01), (W - .6, .3, .02), 'lamp', 0)
    for r in range(7):
        y = 2.0 + r * .78
        box('Pack shelf', (0, y, 0), (W - .4, .05, D - .3), 'chrome', 0)
        for i in range(16):
            box('Pack', (-W / 2 + .55 + i * .46, y + .3, .1), (.36, .52, .5), PRODUCT_KEYS[(i * 3 + r) % len(PRODUCT_KEYS)], .01)
    box('Cabinet glass', (0, 4.6, D / 2 - .05), (W - .4, 5.2, .05), 'glass', 0)
    collision((0, H / 2, 0), (W, H, D))
    save(None, [W, D])

if want('deli_counter'):
    start('deli_counter')
    # Serve-over deli counter (熟食柜): customer side +z, sloped glass, trays of meat and sausages.
    L, D = 10.0, 3.2
    box('Counter base', (0, 1.2, 0), (L, 2.4, D), 'paint_white', .05)
    box('Base panel', (0, 1.2, D / 2 + .02), (L - .4, 1.8, .05), 'steel', .02)
    box('Kick strip', (0, .2, D / 2 + .03), (L - .4, .4, .04), 'black', 0)
    box('Display deck', (0, 2.45, .2), (L - .4, .1, D - .6), 'chrome', .01)
    for i in range(8):
        x = -L / 2 + 1.0 + i * 1.15
        box('Tray', (x, 2.55, .3), (1.0, .1, 1.6), 'chrome', .01)
        tile_quad('Deli goods', (x, 2.615, .3), .98, 1.58, 'facing_deli', i)   # V75: a painted tray of 熟食 (was 3 blobs)
        box('Price tag', (x, 2.7, 1.2), (.4, .25, .02), 'yellow', 0)
    tilt('Sneeze glass', (0, 3.3, 1.0), (L - .3, .06, 1.9), 'glass', math.radians(55), 0)
    box('Glass top', (0, 4.2, -.3), (L - .3, .06, 1.4), 'glass', 0)
    box('Counter light', (0, 4.15, -.3), (L - .6, .06, .2), 'lamp', 0)
    for x in (-L / 2 + .1, L / 2 - .1):
        box('Counter end', (x, 2.2, 0), (.2, 4.4, D), 'steel', .02)
    box('Scale', (L / 2 - 1.2, 4.35, -.9), (.8, .3, .7), 'paint_white', .03)
    collision((0, 2.2, 0), (L, 4.4, D))
    save(None, [L, D])

if want('fish_tank'):
    start('fish_tank')
    # Seafood tanks (水产): steel stand, three glass tanks of water, fish, bubbles and air lines.
    W, D = 10.0, 2.8
    box('Tank stand', (0, 1.1, 0), (W, 2.2, D), 'steel', .04)
    box('Stand panel', (0, 1.1, D / 2 + .02), (W - .4, 1.6, .04), 'paint_blue', .02)
    box('Tank water', (0, 4.0, 0), (W - .5, 3.3, D - .5), 'water', 0)
    box('Tank glass', (0, 4.15, 0), (W - .2, 3.7, D - .2), 'glass', 0)
    for x in (-W / 6, W / 6):
        box('Tank divider', (x, 4.15, 0), (.06, 3.7, D - .3), 'glass', 0)
    box('Tank rim', (0, 6.05, 0), (W, .12, D), 'steel', .02)
    r = random.Random(62)
    for i in range(16):
        x = r.uniform(-W / 2 + .9, W / 2 - .9)
        y = r.uniform(2.8, 5.0)
        z = r.uniform(-.7, .7)
        d = 1 if i % 2 else -1          # which way it swims (along x)
        key = 'fish' if i % 3 else 'orange'
        # V75: a fish, not a disc: tapered body, forked tail, dorsal fin, eyes.
        ell('Fish', (x, y, z), (.5, .2, .13), key, seg=12)
        ell('Fish', (x - d * .38, y, z), (.2, .14, .1), key, seg=8)
        for s in (-1, 1):
            o = ell('Fish tail', (x - d * .62, y + s * .1, z), (.16, .06, .025), key, seg=8)
            o.rotation_euler.y = d * s * .6
        ell('Fish fin', (x - d * .05, y + .2, z), (.2, .07, .02), key, seg=8)
        for s in (-1, 1):
            ell('Fish eye', (x + d * .34, y + .05, z + s * .1), (.045, .045, .03), 'paint_white', seg=8)
            ell('Fish pupil', (x + d * .36, y + .05, z + s * .12), (.022, .022, .015), 'black', seg=6)
    for i in range(10):
        cx, cz = r.uniform(-4, 4), r.uniform(-.6, .6)
        ell('Crab', (cx, 2.45, cz), (.3, .12, .24), 'orange', seg=10)
        for s in (-1, 1):   # V75: claws and legs, so a crab is not a pebble
            ell('Crab claw', (cx + s * .22, 2.47, cz + .34), (.1, .07, .13), 'orange', seg=8)
            rod('Crab arm', (cx + s * .16, 2.45, cz + .18), (cx + s * .22, 2.46, cz + .28), .03, 'orange', 4)
            for k in range(3):
                rod('Crab leg', (cx + s * .25, 2.45, cz - .1 + k * .1), (cx + s * .48, 2.36, cz - .16 + k * .14), .025, 'orange', 4)
    for x in (-W / 3, 0, W / 3):
        rod('Air line', (x, 6.1, -.9), (x, 2.6, -.9), .04, 'black', 6)
        for k in range(5):
            ell('Bubble', (x + r.uniform(-.1, .1), 2.9 + k * .6, -.85), (.07, .07, .07), 'ice', seg=6)
    box('Price board', (0, 6.9, -D / 2 + .2), (6.0, 1.2, .1), 'paint_red', .03)
    box('Price board panel', (0, 6.9, -D / 2 + .27), (5.4, .8, .02), 'paint_white', 0)
    collision((0, 3.1, 0), (W, 6.2, D))
    save(None, [W, D])

if want('produce_island'):
    start('produce_island')
    # Tiered fruit and veg island (果蔬岛), both long sides: tiers 1.2 / 2.1 / spine 3.0 - hop up it.
    L = 8.0
    for name, h, w in (('Island tier', 1.2, 4.4), ('Island tier', 2.1, 2.6), ('Island spine', 3.0, .8)):
        box(name, (0, h / 2, 0), (L, h, w), 'wood', .04)
        collision((0, h / 2, 0), (L, h, w), 'wood')
    # V75: each crate shows a painted top view of its fruit or veg (apples, oranges, bananas, cabbages,
    # tomatoes, aubergines, carrots, broccoli) instead of four blobs.
    for s in (-1, 1):
        for t, (y, z) in enumerate(((1.2, 1.75), (2.1, .85))):
            for i in range(5):
                x = -L / 2 + .85 + i * 1.58
                box('Crate', (x, y + .18, s * z), (1.4, .36, .8), 'cardboard', .02)
                tile_quad('Produce', (x, y + .37, s * z), 1.3, .72, 'facing_produce', (i * 3 + t * 5 + (s > 0) * 2) % 8)
    for x in (-L / 2 - .1, L / 2 + .1):
        box('Island end', (x, 1.5, 0), (.2, 3.0, 4.4), 'paint_white', .02)
        rod('Sign stick', (x, 3.0, 0), (x, 4.6, 0), .04, 'chrome', 6)
        box('Price sign', (x, 4.8, 0), (.06, .8, 1.6), 'yellow', .02)
    save(3.0, [L + .4, 4.4])

if want('bulk_bins'):
    start('bulk_bins')
    # 散装区: two back-to-back banks of sloped clear bins (beans, rice, nuts) with scoops.
    L, D, H = 8.0, 3.0, 4.6
    box('Bin frame', (0, H / 2, 0), (L, H, .3), 'steel', .02)
    box('Bin base', (0, .6, 0), (L, 1.2, D), 'steel', .03)
    goods = ['corn', 'soy', 'mushroom', 'noodle', 'char', 'egg', 'chili', 'sand']
    for s in (-1, 1):
        for r, y in enumerate((1.6, 3.0)):
            for i in range(4):
                x = -L / 2 + 1.0 + i * 2.0
                box('Bin', (x, y + .5, s * .8), (1.8, 1.1, 1.2), 'glass', 0)
                flat_box('Bin fill', (x, y + .3, s * .8), (1.7, .6, 1.1), goods[(i + r * 4) % 8])
                tile_quad('Bulk goods', (x, y + .61, s * .8), 1.7, 1.1, 'facing_bulk', (i + r * 4) % 8)   # V75: painted grains
                box('Bin label', (x, y + 1.2, s * 1.4), (.9, .25, .02), 'yellow', 0)
        rod('Scoop rail', (-L / 2 + .4, 1.4, s * 1.45), (L / 2 - .4, 1.4, s * 1.45), .04, 'chrome', 6)
        for i in range(4):
            cyl('Scoop', (-L / 2 + 1.0 + i * 2.0, 1.25, s * 1.45), .18, .3, 'chrome', r2=.12)
    box('Bin hood', (0, H + .1, 0), (L, .2, D), 'paint_white', .02)
    collision((0, (H + .2) / 2, 0), (L, H + .2, D))
    save(None, [L, D])

if want('door_freezer'):
    start('door_freezer')
    # Glass-door upright freezer (立式冷柜), frosty bags of dumplings and ice cream (faces +z).
    W, D, H = 6.0, 2.8, 8.0
    # V75: a hollow cabinet (back, sides, top, base) - the old solid body hid everything behind the doors.
    box('Freezer back', (0, H / 2, -D / 2 + .1), (W, H, .2), 'paint_white', .03)
    for x in (-W / 2 + .1, W / 2 - .1):
        box('Freezer side', (x, H / 2, -.1), (.2, H, D - .2), 'paint_white', .03)
    box('Freezer top', (0, H - .4, -.1), (W, .8, D - .2), 'paint_white', .03)
    box('Freezer base', (0, .6, -.1), (W, 1.2, D - .2), 'paint_white', .03)
    box('Freezer inside', (0, 4.2, -.9), (W - .5, 6.6, .1), 'ice', 0)   # V75: a frosty back panel (a full block hid the goods)
    for y in (1.6, 3.2, 4.8, 6.4):
        box('Freezer shelf', (0, y, .3), (W - .6, .05, D - .9), 'chrome', 0)
        mart_row(-W / 2 + .4, W / 2 - .4, y + .03, .45, 1.2, 'frozen', 1)   # V75: painted bags of 水饺 / 汤圆 / 雪糕 (was blobs)
    for x in (-2.0, 0.0, 2.0):
        box('Freezer door', (x, 4.2, D / 2 - .05), (1.9, 6.8, .08), 'glass', 0)
        rod('Door handle', (x + .8, 3.2, D / 2 + .05), (x + .8, 5.2, D / 2 + .05), .05, 'chrome', 6)
    box('Freezer header', (0, H - .4, D / 2 - .1), (W, .8, .1), 'paint_blue', .02)
    collision((0, H / 2, 0), (W, H, D))
    save(None, [W, D])

if want('mart_rack'):
    start('mart_rack')
    # Stockroom racking, two bays: bay A (x < 0) has one deck at 3.6 (free at its outer end) with carton steps to 6.0,
    # bay B (x > 0) decks at 3.6 and 7.2 - climb A's cartons, hop across to B's top deck.
    W, D = 12.0, 3.6
    for x in (-W / 2, 0.0, W / 2):
        for z in (-D / 2 + .1, D / 2 - .1):
            box('Rack upright', (x, 4.6, z), (.2, 9.2, .2), 'paint_blue', .01)
            collision((x, 4.6, z), (.2, 9.2, .2))
        for y in (1.2, 3.0, 4.8, 6.6, 8.4):
            rod('Upright brace', (x, y, -D / 2 + .1), (x, y + .9, D / 2 - .1), .04, 'paint_blue', 6)
    for x0, x1, levels in ((-W / 2, 0.0, (3.6,)), (0.0, W / 2, (3.6, 7.2))):
        cx, w = (x0 + x1) / 2, x1 - x0
        for y in levels:
            for z in (-D / 2 + .1, D / 2 - .1):
                box('Rack beam', (cx, y - .15, z), (w - .2, .3, .16), 'orange', .01)
            box('Wire deck', (cx, y - .05, 0), (w - .2, .1, D - .2), 'steel', .01)
            collision((cx, y - .05, 0), (w - .2, .1, D - .2))
        pallet(cx, 0, 0, w - .8, D - .6)
        wrapped_load(cx, .55, 0, w - 1.2, D - .9, 2.4, 620 + int(cx))
        collision((cx, 1.5, 0), (w - .8, 3.0, D - .6), 'wood')
    pallet(3.0, 3.6, 0, 5.0, 3.0)
    wrapped_load(3.0, 4.15, 0, 4.4, 2.6, 2.4, 627)
    collision((3.0, 3.6 + 1.5, 0), (5.0, 3.0, 3.0), 'wood')
    for x, h in ((-3.3, 1.2), (-1.1, 2.4)):
        for k in range(int(h / 1.2)):
            box('Carton', (x, 3.6 + .6 + k * 1.2, 0), (2.2, 1.2, 2.4), 'cardboard', .05)
            box('Carton tape', (x, 3.6 + 1.19 + k * 1.2, 0), (2.22, .02, .3), 'mustard', 0)
        collision((x, 3.6 + h / 2, 0), (2.2, h, 2.4), 'wood')
    save(None, [W + .2, D])

if want('mart_pallet_jack'):
    start('mart_pallet_jack')
    # Hand pallet truck under a pallet of cartons; tiller toward +x.
    pallet(0, 0, 0, 4.0, 3.4)
    wrapped_load(0, .55, 0, 3.6, 3.0, 2.4, 621)
    for z in (-.8, .8):
        box('Fork', (0, .15, z), (4.2, .16, .5), 'paint_red', .02)
    box('Pump body', (2.4, .7, 0), (.6, 1.0, 1.6), 'paint_red', .04)
    rod('Tiller', (2.5, 1.2, 0), (3.4, 3.8, 0), .07, 'black', 8)
    rod('Tiller grip', (3.4, 3.8, -.4), (3.4, 3.8, .4), .07, 'black', 8)
    cyl('Steer wheel', (2.6, .3, 0), .3, .3, 'black').rotation_euler.x = math.pi / 2
    collision((.4, 1.5, 0), (4.8, 3.0, 3.4), 'wood')
    save(None, [5.4, 3.4])

if want('strip_curtain'):
    start('strip_curtain')
    # PVC strip curtain over a 4.4 wide doorway (no collision - walk straight through).
    box('Curtain rail', (0, 9.1, 0), (4.8, .25, .3), 'steel', .02)
    for i in range(10):
        x = -2.0 + i * .445
        box('PVC strip', (x, 4.6, (i % 2) * .04), (.4, 8.8, .02), 'glass', 0)
    box('Staff sign', (0, 9.8, .18), (2.6, .9, .06), 'paint_red', .02)
    box('Staff sign panel', (0, 9.8, .22), (2.2, .6, .02), 'paint_white', 0)
    save(None, [4.8, .3])

if want('rice_stack'):
    start('rice_stack')
    # Promo 堆头 of rice sacks in three steps (1.2 / 2.4 / 3.6), price board on a pole.
    for h, w in ((1.2, 4.8), (2.4, 3.2), (3.6, 1.6)):
        collision((0, h / 2, 0), (w, h, w), 'wood')
    r = random.Random(64)
    for h, w in ((1.2, 4.8), (2.4, 3.2), (3.6, 1.6)):
        n = int(w / 1.6)
        for i in range(n):
            for j in range(n):
                x, z = -w / 2 + .8 + i * 1.6, -w / 2 + .8 + j * 1.6
                if h > 1.2 and abs(x) < w / 2 - 1.6 + .01 and abs(z) < w / 2 - 1.6 + .01 and h < 3.6:
                    continue
                ell('Rice sack', (x, h - .6, z), (.78, .62, .74), 'sack', lumpy=.03, seg=12)
                box('Sack print', (x, h - .55, z + (.7 if z > 0 else -.7)), (.8, .5, .02), 'paint_red' if (i + j) % 2 else 'leaf', 0)
    box('Stack skirt', (0, .55, 0), (4.85, 1.1, 4.85), 'paint_red', .02)
    rod('Promo pole', (2.2, 1.2, 2.2), (2.2, 6.2, 2.2), .05, 'chrome', 6)
    box('Promo board', (2.2, 6.4, 2.2), (2.4, 1.6, .08), 'yellow', .03, rot=45)
    box('Promo price', (2.2, 6.4, 2.25), (1.6, .9, .02), 'paint_red', 0, rot=45)
    save(3.6, [4.85, 4.85])

if want('oil_stack'):
    start('oil_stack')
    # Promo 堆头 of cooking-oil cases (1.2 / 2.4), bottles showing on top.
    for h, w in ((1.2, 4.4), (2.4, 2.4)):
        collision((0, h / 2, 0), (w, h, w), 'wood')
        n = int(w / 1.1)
        for i in range(n):
            for j in range(n):
                x, z = -w / 2 + w / n * (i + .5), -w / 2 + w / n * (j + .5)
                box('Oil case', (x, h - .6, z), (1.06, 1.18, 1.06), 'cardboard', .03)
                box('Case print', (x, h - .6, z), (1.08, .4, 1.08), 'yellow', 0)
    for i in range(4):
        for j in range(4):
            cyl('Oil bottle', (-.75 + i * .5, 2.4 + .45, -.75 + j * .5), .2, .9, 'yellow', r2=.14)
            cyl('Oil cap', (-.75 + i * .5, 2.4 + .95, -.75 + j * .5), .08, .12, 'paint_red')
    save(2.4, [4.4, 4.4])

if want('top_cartons'):
    start('top_cartons')
    # Overstock cartons left on a gondola top (jump over them).
    for x, h in ((-1.3, 1.2), (1.3, 1.2)):
        box('Overstock carton', (x, h / 2, 0), (2.4, h, 2.4), 'cardboard', .05)
        box('Carton tape', (x, h - .01, 0), (2.42, .02, .3), 'mustard', 0)
    collision((0, .6, 0), (5.0, 1.2, 2.4), 'wood')
    save(1.2, [5.0, 2.4])

if want('kids_ride'):
    start('kids_ride')
    # Coin-operated kiddie ride (摇摇车): a little red bus on a rocking base.
    box('Ride base', (0, .3, 0), (3.0, .6, 4.0), 'paint_blue', .08)
    ell('Bus body', (0, 1.9, 0), (1.3, 1.1, 1.9), 'paint_red', seg=16)
    box('Bus window', (0, 2.4, -.9), (1.8, .7, .5), 'glass', 0)
    ell('Headlight', (-.6, 1.7, -1.85), (.22, .22, .08), 'yellow', seg=8)
    ell('Headlight', (.6, 1.7, -1.85), (.22, .22, .08), 'yellow', seg=8)
    box('Seat', (0, 2.6, .5), (1.2, .3, 1.0), 'paint_white', .06)
    rod('Steering column', (0, 2.6, -.4), (0, 3.2, -.2), .05, 'black', 6)
    ring('Steering wheel', (0, 3.25, -.2), .35, .05, 'black')
    for x in (-1.2, 1.2):
        for z in (-1.2, 1.2):
            cyl('Bus wheel', (x, .9, z), .45, .3, 'black').rotation_euler.y = math.pi / 2
    box('Coin box', (1.2, 1.2, 1.7), (.5, 1.2, .5), 'yellow', .04)
    collision((0, 1.6, 0), (3.0, 3.2, 4.0))
    save(None, [3.0, 4.0])

for key, icon in (('aisle_sign_snacks', 'bag'), ('aisle_sign_drinks', 'bottle'), ('aisle_sign_daily', 'roll'), ('aisle_sign_fresh', 'fish')):
    if want(key):
        start(key)
        # Hanging double-sided aisle sign, its rods running 5 up to the ceiling. No collision.
        band = {'bag': 'paint_red', 'bottle': 'paint_blue', 'roll': 'teal', 'fish': 'leaf'}[icon]
        box('Sign board', (0, 0, 0), (5.2, 1.7, .16), 'paint_white', .03)
        box('Sign band', (0, .62, 0), (5.2, .44, .18), band, .02)
        box('Number disc', (-1.8, -.15, 0), (.9, .9, .2), 'yellow', .04)
        for s in (-1, 1):
            if icon == 'bag':
                ell('Icon', (.9, -.15, s * .1), (.5, .55, .06), 'orange', seg=10)
            elif icon == 'bottle':
                cyl('Icon', (.9, -.15, s * .1), .2, .9, 'paint_blue', r2=.14)
            elif icon == 'roll':
                cyl('Icon', (.9, -.15, s * .1), .4, .12, 'paint_white').rotation_euler.x = math.pi / 2
            else:
                ell('Icon', (.9, -.15, s * .1), (.7, .3, .06), 'fish', seg=10)
        for x in (-2.2, 2.2):
            rod('Hanging rod', (x, .85, 0), (x, 5.0, 0), .03, 'chrome', 6)
        save(None, [.1, .1])

