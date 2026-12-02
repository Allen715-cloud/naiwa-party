# ============================================================ V63 home set, part 2 (小白客厅 rebuild)
# exec'd by tools/mapkit_v33.py. Adds what a real Chinese flat's living space has beyond the V36 set:
# an open kitchen (counters with sink / hob / small appliances, wall cabinets you can crouch under,
# an island with bar stools), the balcony (washing machine, laundry basket, storage cabinet), a 玄关柜
# with a slat screen, zig-zag wall cat steps up to a wall catwalk, and a robot vacuum you can ride.
# Counters are 90 cm (3.6); the wall cabinets start 70 cm higher (6.4), so on a counter you crouch.

COUNTER_H, COUNTER_D = 3.6, 2.4


def counter_body(L):
    box('Counter carcass', (0, COUNTER_H / 2 - .06, 0), (L, COUNTER_H - .12, COUNTER_D), 'paint_white', .03)
    box('Kick board', (0, .2, COUNTER_D / 2 - .12), (L - .1, .4, .04), 'iron', 0)
    n = int(L / 2)
    for i in range(n):
        x = -L / 2 + (i + .5) * L / n
        box('Cabinet door', (x, 1.95, COUNTER_D / 2 + .02), (L / n - .1, 3.0, .05), 'oak', .02)
        box('Door handle', (x, 3.1, COUNTER_D / 2 + .07), (.7, .06, .05), 'chrome', 0)
    box('Worktop', (0, COUNTER_H - .06, .05), (L + .05, .12, COUNTER_D + .1), 'marble', .02)
    box('Splashback', (0, COUNTER_H + 1.4, -COUNTER_D / 2 + .03), (L, 2.8, .05), 'tile', 0)
    collision((0, COUNTER_H / 2, 0), (L, COUNTER_H, COUNTER_D))


if want('kitchen_counter_sink'):
    start('kitchen_counter_sink')
    # Counter run with a double sink, mixer tap, dish rack and washing-up liquid (back against -z).
    L = 6.0
    counter_body(L)
    for x in (-.85, .85):
        box('Sink bowl', (x, COUNTER_H - .2, .15), (1.5, .3, 1.4), 'steel', .03)
    rod('Tap', (0, COUNTER_H, -.85), (0, COUNTER_H + 1.2, -.85), .06, 'chrome', 8)
    rod('Tap spout', (0, COUNTER_H + 1.2, -.85), (0, COUNTER_H + 1.05, -.1), .05, 'chrome', 8)
    box('Dish rack', (2.2, COUNTER_H + .35, .1), (1.4, .7, 1.2), 'chrome', .02)
    for i in range(4):
        cyl('Rack plate', (2.0 + i * .14, COUNTER_H + .55, .1), .4, .04, 'ceramic', verts=16).rotation_euler.y = math.pi / 2
    cyl('Soap bottle', (-2.3, COUNTER_H + .4, -.6), .16, .8, 'leaf', verts=10)
    save(COUNTER_H, [L, COUNTER_D])

if want('kitchen_counter_hob'):
    start('kitchen_counter_hob')
    # Counter run with a gas hob, a wok and a stockpot, salt and soy sauce, the range hood above.
    L = 6.0
    counter_body(L)
    box('Hob glass', (0, COUNTER_H + .03, .1), (3.6, .06, 1.8), 'black', .02)
    for x in (-.9, .9):
        ring('Burner', (x, COUNTER_H + .08, .1), .35, .06, 'iron')
    ell('Wok', (-.9, COUNTER_H + .35, .1), (.8, .28, .8), 'iron', seg=14)
    rod('Wok handle', (-.2, COUNTER_H + .5, .1), (.6, COUNTER_H + .6, .1), .05, 'wood', 6)
    cyl('Stockpot', (.9, COUNTER_H + .45, .1), .55, .8, 'steel', verts=16)
    cyl('Pot lid', (.9, COUNTER_H + .87, .1), .57, .06, 'steel', verts=16)
    cyl('Soy sauce', (2.4, COUNTER_H + .4, -.7), .14, .8, 'soy', verts=10)
    cyl('Salt jar', (2.0, COUNTER_H + .25, -.7), .18, .5, 'paint_white', verts=10)
    box('Range hood', (0, 8.4, -.45), (4.0, 1.6, 1.5), 'steel', .04)
    box('Hood chimney', (0, 10.6, -.85), (1.4, 2.8, .7), 'steel', .02)
    box('Hood light', (0, 7.58, -.2), (3.2, .04, .4), 'lamp', 0)
    collision((0, 8.4, -.45), (4.0, 1.6, 1.5))
    save(COUNTER_H, [L, COUNTER_D])

if want('kitchen_counter_plain'):
    start('kitchen_counter_plain')
    # Counter run with a rice cooker, microwave, chopping board and fruit bowl - all low enough to crouch past.
    L = 6.0
    counter_body(L)
    box('Microwave', (-1.6, COUNTER_H + .6, -.3), (2.0, 1.2, 1.4), 'paint_white', .06)
    box('Microwave door', (-1.85, COUNTER_H + .6, .41), (1.3, .9, .03), 'black', 0)
    collision((-1.6, COUNTER_H + .6, -.3), (2.0, 1.2, 1.4))
    cyl('Rice cooker', (.6, COUNTER_H + .45, -.4), .55, .9, 'paint_white', verts=16)
    ell('Cooker lid', (.6, COUNTER_H + .9, -.4), (.55, .18, .55), 'paint_pink', seg=12)
    box('Chopping board', (2.0, COUNTER_H + .05, .4), (1.6, .1, 1.0), 'oak', .02)
    ell('Fruit bowl', (2.2, COUNTER_H + .25, -.5), (.6, .22, .6), 'ceramic', seg=12)
    for i, k in enumerate(['paint_red', 'orange', 'yellow']):
        ell('Fruit', (2.0 + i * .22, COUNTER_H + .45, -.5 + (i % 2) * .2), (.2, .2, .2), k, seg=8)
    save(COUNTER_H, [L, COUNTER_D])

if want('wall_cabinet'):
    start('wall_cabinet')
    # Kitchen wall cabinet run (hung with its base at local y 0; back against -z), 6 x 1.4 x 3.0.
    L, D, H = 6.0, 1.4, 3.0
    box('Wall cabinet', (0, H / 2, 0), (L, H, D), 'paint_white', .03)
    for i in range(3):
        x = -L / 2 + (i + .5) * L / 3
        box('Wall cabinet door', (x, H / 2, D / 2 + .02), (L / 3 - .08, H - .1, .05), 'oak', .02)
        box('Door handle', (x, .3, D / 2 + .07), (.7, .06, .05), 'chrome', 0)
    box('Under light', (0, -.02, .2), (L - .4, .04, .3), 'lamp', 0)
    collision((0, H / 2, 0), (L, H, D))
    save(None, [L, D])

if want('kitchen_island'):
    start('kitchen_island')
    # 中岛 with a breakfast-bar overhang on +z (stools go there); top at 3.6.
    L, D = 9.0, 2.6
    box('Island body', (0, 1.75, -.3), (L, 3.5, D), 'oak', .04)
    box('Island panel', (0, 1.75, -.3 - D / 2 - .02), (L - .4, 3.0, .04), 'paint_white', .02)
    box('Island top', (0, 3.54, .1), (L + .3, .12, D + 1.1), 'marble', .02)
    ell('Fruit bowl', (-2.4, 3.85, .2), (.7, .25, .7), 'ceramic', seg=12)
    for i, k in enumerate(['paint_red', 'yellow', 'leaf', 'orange']):
        ell('Fruit', (-2.7 + i * .22, 4.05, .1 + (i % 2) * .25), (.2, .2, .2), k, seg=8)
    cyl('Vase', (2.6, 4.2, -.2), .28, 1.2, 'jade', verts=14, r2=.18)
    for i in range(3):
        rod('Flower', (2.6 + (i - 1) * .12, 4.8, -.2), (2.6 + (i - 1) * .35, 6.0, -.2), .03, 'leaf', 6)
        ell('Blossom', (2.6 + (i - 1) * .35, 6.05, -.2), (.2, .16, .2), 'paint_pink', seg=8)
    collision((0, 1.75, -.3), (L, 3.5, D))
    collision((0, 3.54, .1), (L + .3, .12, D + 1.1))
    save(3.6, [L + .3, D + 1.1])

if want('bar_stool'):
    start('bar_stool')
    # Bar stool, seat 65 cm (2.6): a step up to the island.
    cyl('Stool seat', (0, 2.5, 0), .75, .2, 'leather', True, verts=20)
    cyl('Stool pole', (0, 1.3, 0), .1, 2.3, 'chrome', verts=10)
    ring('Foot ring', (0, .9, 0), .45, .05, 'chrome')
    cyl('Stool base', (0, .06, 0), .55, .12, 'chrome', verts=18)
    collision((0, 1.3, 0), (.9, 2.6, .9))
    save(2.6, [1.5, 1.5])

if want('washing_machine'):
    start('washing_machine')
    # Front-loading washer (faces +z), top at 3.4, a folded towel on it.
    box('Washer body', (0, 1.7, 0), (2.4, 3.4, 2.4), 'paint_white', .08)
    ring('Door ring', (0, 1.5, 1.22), .8, .1, 'chrome').rotation_euler.x = math.pi / 2
    cyl('Door glass', (0, 1.5, 1.22), .72, .06, 'glass', verts=24).rotation_euler.x = math.pi / 2
    box('Control panel', (0, 3.05, 1.21), (2.2, .5, .02), 'black', 0)
    cyl('Dial', (.7, 3.05, 1.24), .14, .06, 'chrome', verts=14).rotation_euler.x = math.pi / 2
    box('Folded towel', (-.2, 3.5, 0), (1.4, .2, 1.0), 'towel', .06)
    collision((0, 1.7, 0), (2.4, 3.4, 2.4))
    save(3.4, [2.4, 2.4])

if want('home_laundry'):
    start('home_laundry')
    cyl('Basket', (0, .7, 0), .85, 1.4, 'sisal', verts=18, r2=.95)
    ell('Laundry', (0, 1.45, 0), (.8, .35, .8), 'linen', lumpy=.06, seg=12)
    ell('Sock', (.4, 1.7, .3), (.3, .1, .14), 'paint_red', seg=8)
    collision((0, .8, 0), (1.8, 1.6, 1.8))
    save(1.6, [1.9, 1.9])

if want('balcony_cabinet'):
    start('balcony_cabinet')
    # Tall balcony storage cupboard (faces +z), mop and bucket beside it.
    box('Cupboard', (0, 4.0, 0), (4.0, 8.0, 2.0), 'paint_white', .05)
    for x in (-1.0, 1.0):
        box('Cupboard door', (x, 4.0, 1.02), (1.9, 7.8, .05), 'cream', .02)
        box('Handle', (x - .7 * (1 if x > 0 else -1) * -1, 4.0, 1.08), (.06, .8, .05), 'chrome', 0)
    cyl('Bucket', (2.6, .6, .5), .5, 1.2, 'paint_blue', verts=14, r2=.6)
    rod('Mop handle', (2.6, .3, .5), (2.4, 6.0, -.4), .05, 'oak', 6)
    collision((0, 4.0, 0), (4.0, 8.0, 2.0))
    save(None, [4.0, 2.0])

if want('entry_cabinet'):
    start('entry_cabinet')
    # 玄关柜: a low cabinet (top 3.6, walkable) with a wooden slat screen above it up to 9.0.
    L, D = 10.0, 1.6
    box('Entry cabinet', (0, 1.8, 0), (L, 3.6, D), 'rosewood', .04)
    for i in range(4):
        box('Cabinet door', (-L / 2 + 1.25 + i * 2.5, 1.9, D / 2 + .02), (2.4, 3.2, .05), 'oak', .02)
    box('Cabinet top', (0, 3.64, 0), (L + .1, .08, D + .1), 'oak', .02)
    for i in range(21):
        x = -L / 2 + .25 + i * .475
        box('Screen slat', (x, 6.3, 0), (.18, 5.3, .5), 'oak', .01)
    box('Screen rail', (0, 9.0, 0), (L, .2, .6), 'rosewood', .02)
    cyl('Key dish', (-3.2, 3.8, .3), .4, .12, 'ceramic', verts=14)
    cyl('Entry vase', (3.0, 4.4, .2), .3, 1.5, 'jade', verts=14, r2=.16)
    collision((0, 1.82, 0), (L, 3.64, D))
    collision((0, 6.4, 0), (L, 5.5, .5))
    save(3.64, [L, D])

CAT_SPOTS = [(-1.0, 2.35), (1.0, 2.35), (1.0, .8), (-1.0, .8)]   # left-front, right-front, right-back, left-back
for key, sign in (('wall_cat_steps', 1), ('wall_cat_steps_l', -1)):
    if want(key):
        start(key)
        # Wall cat cubes (猫爬墙) spiralling up: back against local z = 0, cubes out to z = 3.1, rising
        # 1.3 a step through four spots (the same spot repeats only every 5.2, so there is headroom);
        # the top cube (9.1) is right-back, against the wall at +x (wall_cat_steps) or -x (_l).
        for k in range(7):
            sx, sz = CAT_SPOTS[k % 4]
            x = sign * sx
            y = 1.3 * (k + 1)
            box('Cat cube', (x, y - .25, sz), (1.9, .5, 1.45), 'oak', .05)
            box('Cube pad', (x, y + .01, sz), (1.7, .03, 1.25), 'sisal', 0)
            collision((x, y - .25, sz), (1.9, .5, 1.45), 'wood')
        for x in (-2.0, 2.0):
            box('Cube post', (x * .99, 4.6, 1.6), (.12, 9.2, .12), 'iron', .01)
        box('Wall plate', (0, 4.6, .03), (4.0, 9.2, .06), 'oak', .01)
        save(None, [4.0, 3.1])
if want('robot_vacuum'):
    start('robot_vacuum')
    # 扫地机器人: rideable (a moving platform), 0.4 high.
    cyl('Vacuum body', (0, .2, 0), .95, .34, 'paint_white', verts=28)
    cyl('Vacuum top', (0, .38, 0), .9, .04, 'black', verts=28)
    cyl('Lidar dome', (0, .5, -.3), .25, .2, 'paint_white', verts=16)
    box('Bumper', (0, .2, -.88), (1.2, .2, .1), 'iron', .02)
    ell('Status light', (0, .42, .4), (.08, .03, .08), 'neon_green', seg=8)
    cyl('Vacuum shadow', (0, .02, 0), .9, .02, 'black', verts=20)
    collision((0, .2, 0), (1.8, .4, 1.8))
    save(.4, [1.9, 1.9])

if want('home_desk'):
    start('home_desk')
    # Work-from-home desk (faces +z): monitor, keyboard, mug, desk lamp, a stack of books; top 3.0.
    L, D = 7.0, 2.8
    box('Desk top', (0, 2.95, 0), (L, .12, D), 'oak', .03)
    for x in (-L / 2 + .2, L / 2 - .2):
        box('Desk side', (x, 1.45, 0), (.16, 2.9, D - .1), 'paint_white', .02)
    box('Drawer unit', (L / 2 - 1.3, 1.45, .1), (2.2, 2.9, D - .3), 'paint_white', .03)
    for y in (.8, 2.0):
        box('Drawer front', (L / 2 - 1.3, y, D / 2 - .03), (2.0, 1.0, .05), 'oak', .02)
    box('Monitor', (-.6, 4.3, -.8), (3.2, 1.9, .12), 'black', .03)
    box('Monitor screen', (-.6, 4.3, -.73), (3.0, 1.7, .02), 'screen', 0)
    rod('Monitor stand', (-.6, 3.0, -.85), (-.6, 3.5, -.85), .08, 'chrome', 8)
    box('Keyboard', (-.6, 3.06, .2), (2.2, .08, .7), 'iron', .01)
    cyl('Mug', (1.4, 3.25, .3), .18, .45, 'paint_red', verts=12)
    for i in range(3):
        box('Book', (2.6, 3.08 + i * .2, -.5), (1.2, .18, .9), ['teal', 'mustard', 'paint_blue'][i], .02, rot=i * 8)
    rod('Lamp arm', (2.8, 3.0, -1.0), (2.2, 4.6, -.6), .05, 'iron', 6)
    cyl('Lamp head', (2.0, 4.6, -.4), .3, .4, 'mustard', verts=12, r2=.12)
    collision((0, 2.95, 0), (L, .12, D))
    collision((L / 2 - 1.3, 1.45, .1), (2.2, 2.9, D - .3))
    collision((-L / 2 + .2, 1.45, 0), (.16, 2.9, D - .1))
    save(3.0, [L, D])

if want('home_office_chair'):
    start('home_office_chair')
    # Swivel office chair, seat 1.9, back up to 4.6.
    box('Chair seat', (0, 1.9, 0), (1.9, .3, 1.8), 'iron', .1)
    box('Chair back', (0, 3.4, -.85), (1.8, 2.3, .25), 'iron', .1)
    cyl('Gas lift', (0, 1.1, 0), .1, 1.4, 'chrome', verts=10)
    for i in range(5):
        a = i * 2 * math.pi / 5
        rod('Chair leg', (0, .35, 0), (math.cos(a) * 1.0, .2, math.sin(a) * 1.0), .07, 'chrome', 6)
        ell('Caster', (math.cos(a) * 1.0, .14, math.sin(a) * 1.0), (.14, .14, .14), 'black', seg=8)
    collision((0, 1.05, 0), (1.9, 2.1, 1.8))
    collision((0, 3.4, -.85), (1.8, 2.3, .25))
    save(2.05, [2.1, 2.1])

if want('cat_tunnel'):
    start('cat_tunnel')
    # Crinkle cat tunnel along x: inside 2.4 high, so you only get through it crouching.
    L, RAD = 6.0, 1.35
    for i in range(9):
        x = -L / 2 + i * L / 8
        ring('Tunnel hoop', (x, RAD, 0), RAD, .07, 'iron').rotation_euler.y = math.pi / 2
    for k in range(18):
        a = 2 * math.pi * k / 18
        if abs(math.cos(a) + 1) < .2:
            continue                                    # open along the floor
        o = box('Tunnel cloth', (0, RAD + math.cos(a) * RAD, math.sin(a) * RAD), (L, .05, 2 * math.pi * RAD / 18 + .06), 'teal' if k % 2 else 'velvet', 0)
        o.rotation_euler.x = a
    ell('Toy mouse', (2.0, .2, .3), (.3, .16, .18), 'stone_grey', seg=8)
    collision((0, 2.6, 0), (L, .2, 2.8))
    collision((0, 1.35, 1.35), (L, 2.6, .12))
    collision((0, 1.35, -1.35), (L, 2.6, .12))
    save(None, [L, 2.8])
