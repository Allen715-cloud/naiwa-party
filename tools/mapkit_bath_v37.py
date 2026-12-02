# ============================================================ V37 bath set (奶蛙洗浴中心)
# exec'd by tools/mapkit_v33.py after the park set (uses box_r / box_y / frog_face from it).
# A Chinese 洗浴中心: reception, slipper racks, wooden lockers, scrub room, sauna, rest lounge.

if want('bath_reception'):
    start('bath_reception')
    # 前台: red lacquer counter with a marble top, key-tag board and a lucky coin.
    box('Counter', (0, 2.1, 1.3), (10.0, 4.2, 2.4), 'lacquer', .06, True)
    box('Counter top', (0, 4.3, 1.3), (10.4, .2, 2.8), 'marble', .04)
    for x in (-3.4, 0, 3.4):
        box('Counter panel', (x, 2.1, 2.52), (2.8, 3.2, .06), 'gold', .02)
    box('Back cabinet', (0, 4.5, -2.0), (10.0, 9.0, 1.2), 'rosewood', .05, True)
    for r in range(4):
        for i in range(10):
            cyl('Key hook', (-4.0 + i * .9, 5.2 + r * .9, -1.35), .05, .2, 'gold').rotation_euler.x = math.pi / 2
            box('Wrist key', (-4.0 + i * .9, 4.95 + r * .9, -1.36), (.25, .3, .04), ['paint_red', 'paint_blue', 'yellow'][(i + r) % 3], .02)
    box('Clock', (0, 8.6, -1.36), (1.2, 1.2, .1), 'paint_white', .05)
    cyl('Lucky coin', (3.6, 4.85, 1.75), .3, .06, 'gold').rotation_euler.x = math.pi / 2
    for x in (-3.0, -2.4):
        cyl('Tea cup', (x, 4.55, 1.0), .15, .3, 'paint_white')
    save(4.4, [10.4, 5.4])

if want('slipper_rack'):
    start('slipper_rack')
    for x in (-2.9, 2.9):
        box('Rack side', (x, 1.2, 0), (.16, 2.4, 1.4), 'pine', .03, True)
    for i, y in enumerate((.15, .9, 1.65, 2.32)):
        box('Rack shelf', (0, y, 0), (5.8, .12, 1.3), 'pine', .02, True)
        if i < 3:
            for j in range(6):
                k = ['paint_blue', 'paint_pink', 'paint_white'][(i + j) % 3]
                for s in (-.18, .18):
                    box('Slipper', (-2.3 + j * .92 + s, y + .14, .1), (.3, .14, .9), k, .06)
    save(2.4, [6.0, 1.4])

if want('bath_locker'):
    start('bath_locker')
    # Wooden 更衣柜: 3 columns x 4 rows, brass number plates, rubber wrist keys.
    box('Locker body', (0, 4.0, 0), (6.0, 8.0, 1.8), 'pine', .05, True)
    for c in range(3):
        for r in range(4):
            x, y = -2.0 + c * 2.0, 1.1 + r * 1.95
            box('Locker door', (x, y, .92), (1.84, 1.8, .06), 'oak', .03)
            box('Number plate', (x, y + .55, .96), (.5, .26, .02), 'gold', .01)
            vring('Wrist key', (x + .6, y - .1, .98), .16, .04, ['paint_red', 'paint_blue', 'yellow', 'teal'][(c + r) % 4])
    box('Locker plinth', (0, .1, .1), (6.1, .2, 1.8), 'rosewood', .02)
    save(8.0, [6.0, 1.9])

if want('bath_bench'):
    start('bath_bench')
    for i in range(5):
        box('Bench slat', (0, 1.72, -.72 + i * .36), (6.0, .14, .3), 'pine', .03, chip=.004)
    for x in (-2.6, 0, 2.6):
        box('Bench leg', (x, .82, 0), (.24, 1.64, 1.6), 'pine', .03)
    collision((0, 1.6, 0), (6.0, .3, 1.8)); collision((0, .75, 0), (5.4, 1.5, .4))
    save(1.8, [6.0, 1.8])

if want('scrub_bed'):
    start('scrub_bed')
    # 搓澡床: vinyl pad 65 cm up on a chrome frame; crouch underneath (1.95 fits, 2.98 does not).
    box('Scrub pad', (0, 2.35, 0), (7.6, .5, 2.8), 'velvet', .2, True)
    box('Pad seam', (0, 2.62, 0), (7.4, .04, 2.6), 'teal', .02)
    ell('Head rest', (-3.2, 2.72, 0), (.6, .2, .9), 'velvet')
    for x in (-3.4, 3.4):
        for z in (-1.1, 1.1):
            cyl('Frame leg', (x, 1.05, z), .1, 2.1, 'chrome', True)
        rod('Frame rail', (x, .5, -1.1), (x, .5, 1.1), .06, 'chrome', 6)
    rod('Frame rail', (-3.4, .5, 0), (3.4, .5, 0), .06, 'chrome', 6)
    cyl('Scrub basin', (4.6, .35, .6), .55, .7, 'paint_red', r2=.65)
    box('Scrub mitt', (4.6, .76, .6), (.4, .1, .3), 'paint_white', .04)
    save(2.6, [9.0, 2.8])

if want('lounge_recliner'):
    start('lounge_recliner')
    # 休息大厅躺椅: leather recliner, seat 45 cm, reclined back, raised foot rest.
    box('Recliner base', (0, .7, 0), (3.0, 1.4, 4.6), 'leather', .2, True)
    box('Seat cushion', (0, 1.6, .3), (2.6, .4, 3.0), 'leather', .2, True)
    box_r('Back rest', (0, 3.0, -1.9), (2.8, 3.2, .6), 'leather', rx=-28, solid=True)
    box_r('Foot rest', (0, 1.55, 2.5), (2.6, .4, 1.6), 'leather', rx=12)
    for x in (-1.5, 1.5):
        box('Arm rest', (x, 2.2, 0), (.4, .6, 3.0), 'leather', .15)
    box('Head towel', (0, 4.15, -2.6), (1.6, .1, .9), 'towel', .04)
    save(1.8, [3.2, 6.4])

if want('sauna_room'):
    start('sauna_room')
    # 汗蒸房: pine cabin with an open doorway; two bench tiers and a stone heater inside. Hide here.
    W, D, H, T = 11.0, 8.0, 8.0, .4
    box('Back wall', (0, H / 2, -D / 2 + T / 2), (W, H, T), 'pine', .04, True)
    for x in (-W / 2 + T / 2, W / 2 - T / 2):
        box('Side wall', (x, H / 2, 0), (T, H, D), 'pine', .04, True)
    for x0, x1 in ((-W / 2, -1.6), (1.6, W / 2)):
        box('Front wall', ((x0 + x1) / 2, H / 2, D / 2 - T / 2), (x1 - x0, H, T), 'pine', .04, True)
    box('Lintel', (0, 7.0, D / 2 - T / 2), (3.2, 2.0, T), 'pine', .04, True)
    box('Roof', (0, H + .2, 0), (W + .4, .4, D + .4), 'rosewood', .05, True)
    for x in (-1.75, 1.75):
        box('Door frame', (x, 3.0, D / 2), (.25, 6.0, .55), 'rosewood', .03)
    box('Door sign', (0, 7.0, D / 2 + .22), (2.4, .9, .06), 'lacquer', .03)
    box('Lower bench', (0, 1.6, -2.3), (W - 1.0, .3, 1.6), 'pine', .03, True)
    box('Upper bench', (0, 3.3, -3.2), (W - 1.0, .3, 1.0), 'pine', .03, True)
    for x in (-4.2, -1.4, 1.4, 4.2):
        box('Bench post', (x, .8, -2.3), (.2, 1.6, 1.4), 'pine', .02)
        box('Bench post', (x, 1.65, -3.2), (.2, 3.3, .8), 'pine', .02)
    box('Heater guard', (3.9, 1.3, 2.4), (2.2, 2.6, 1.8), 'pine', .03, True)
    for i in range(14):
        ell('Hot stone', (3.9 + rng.uniform(-.7, .7), 2.7 + rng.uniform(0, .5), 2.4 + rng.uniform(-.5, .5)), (.3, .22, .28), 'ember' if i % 3 == 0 else 'char')
    cyl('Water bucket', (-4.0, 1.95, -2.3), .35, .7, 'pine')
    for i in range(10):
        box('Wall slat', (-W / 2 + .6 + i * 1.08, H / 2, -D / 2 + .42), (.06, H - .4, .04), 'oak', .01)
    save(8.4, [11.4, 8.4])

if want('towel_cart'):
    start('towel_cart')
    for y in (.6, 2.0, 3.4):
        box('Cart shelf', (0, y, 0), (3.8, .1, 2.0), 'chrome', .02)
    for x in (-1.85, 1.85):
        for z in (-.95, .95):
            cyl('Cart post', (x, 1.8, z), .05, 3.4, 'chrome')
            ell('Caster', (x, .15, z), (.15, .15, .15), 'black')
    for y in (.65, 2.05):
        for i in range(6):
            box('Folded towel', (-1.4 + (i % 3) * 1.4, y + .2 + (i // 3) * .4, -.4 + (i % 2) * .8), (1.2, .38, .7), 'towel' if i % 2 else 'paint_blue', .12)
    collision((0, 1.75, 0), (3.9, 3.5, 2.1))
    save(3.5, [3.9, 2.1])

if want('tea_station'):
    start('tea_station')
    box('Tea cabinet', (0, 1.6, 0), (6.0, 3.2, 2.2), 'rosewood', .05, True)
    box('Tea top', (0, 3.3, 0), (6.2, .2, 2.4), 'marble', .03)
    for x in (-2.0, 0.0, 2.0):
        box('Cabinet door', (x, 1.6, 1.12), (1.8, 2.6, .05), 'oak', .02)
    cyl('Water urn', (-2.2, 4.4, -.3), .55, 2.0, 'chrome'); cyl('Urn tap', (-2.2, 3.8, .3), .06, .3, 'black')
    cyl('Teapot', (-.5, 3.7, .2), .4, .6, 'jade'); rod('Teapot spout', (-.1, 3.7, .2), (.25, 3.95, .2), .07, 'jade', 6)
    for i in range(5):
        cyl('Tea cup', (.4 + i * .35, 3.52, .5), .13, .22, 'paint_white')
    cyl('Fruit plate', (1.8, 3.45, -.3), .7, .1, 'paint_white')
    for i in range(6):
        ell('Fruit', (1.8 + .35 * math.cos(i), 3.65, -.3 + .35 * math.sin(i)), (.2, .18, .2), ['orange', 'leaf', 'paint_red'][i % 3])
    save(3.4, [6.2, 2.4])

if want('massage_chair'):
    start('massage_chair')
    box('Chair base', (0, .9, .4), (3.0, 1.8, 3.2), 'black', .2, True)
    box('Chair seat', (0, 2.0, .4), (2.4, .4, 2.6), 'leather', .2, True)
    box_r('Chair back', (0, 3.7, -1.3), (2.8, 3.6, 1.0), 'black', rx=-18, solid=True)
    for x in (-1.45, 1.45):
        box('Arm pod', (x, 2.5, .3), (.6, 1.2, 2.8), 'leather', .25)
    box_r('Leg pod', (0, 1.0, 2.3), (2.0, 1.6, .9), 'black', rx=20)
    box('Control', (1.75, 2.9, 1.4), (.3, .2, .5), 'screen', .04)
    save(2.2, [3.2, 4.2])

if want('bath_supply_stand'):
    start('bath_supply_stand')
    # 速递 drop-off, same tier positions as the park prize stand (route in the layout):
    # wooden tub 1.0 -> basin crate 2.0 -> laundry hamper 3.0 -> towel counter 4.0.
    cyl('Wooden tub', (-4.2, .5, 2.4), 1.0, 1.0, 'pine', True, r2=1.1)
    for y in (.25, .8):
        ring('Tub hoop', (-4.2, y, 2.4), 1.02 + y * .08, .05, 'gold')
    box('Basin crate', (-3.6, 1.0, 0), (2.0, 2.0, 2.0), 'pine', .05, True)
    for i in range(3):
        cyl('Stacked basin', (-3.6, 2.05 + i * .02, 0), .7 - i * .05, .05, 'paint_red')
    box('Laundry hamper', (-1.3, 1.5, -.4), (2.2, 3.0, 2.2), 'sisal', .08, True)
    box('Towel counter', (2.0, 2.0, -1.4), (4.4, 4.0, 3.0), 'rosewood', .05, True)
    box('Counter top', (2.0, 4.05, -1.4), (4.6, .1, 3.2), 'marble', .02)
    for x in (-.2, 4.2):
        cyl('Shelf post', (x, 4.75, -3.1), .14, 9.5, 'rosewood', True)
    box('Towel shelf back', (2.0, 7.0, -3.05), (4.4, 6.0, .2), 'pine', .04, True)
    for r in range(3):
        box('Shelf', (2.0, 5.6 + r * 1.6, -2.75), (4.4, .1, .6), 'pine', .02)
        for i in range(4):
            box('Rolled towel', (.6 + i * 1.0, 5.9 + r * 1.6, -2.75), (.8, .5, .5), 'towel' if (i + r) % 2 else 'paint_blue', .2)
    save(4.0, [9.8, 6.8])

if want('bath_screen'):
    start('bath_screen')
    # Three-panel folding screen (屏风): rosewood frames, linen panels painted with bamboo.
    for i, (x, yaw) in enumerate(((-2.1, 20), (0, -20), (2.1, 20))):
        box_y('Screen frame', (x, 3.2, 0), (2.2, 6.4, .16), 'rosewood', yaw, bevel=.04)
        box_y('Screen panel', (x, 3.4, 0), (1.9, 5.4, .2), 'linen', yaw, bevel=.01)
        q = math.radians(yaw)
        for j in range(3):
            bx, bz = x + (-.5 + j * .5) * math.cos(q), -(-.5 + j * .5) * math.sin(q)
            rod('Painted bamboo', (bx, 1.3, bz), (bx, 5.6, bz), .05, 'leaf', 6)
    collision((0, 3.2, 0), (6.4, 6.4, .7))
    save(None, [6.6, .9])

if want('bath_drain'):
    start('bath_drain')
    cyl('Drain ring', (0, .02, 0), .45, .04, 'gold')
    for i in range(5):
        box('Drain slot', (-.24 + i * .12, .045, 0), (.05, .01, .6), 'black', 0)
    save(None, [1.0, 1.0])

if want('bath_stool'):
    start('bath_stool')
    # Low plastic bath stool with a basin on the floor beside it.
    box('Stool seat', (0, 1.1, 0), (1.4, .2, 1.1), 'paint_red', .1, True)
    for x in (-.55, .55):
        box('Stool leg', (x, .5, 0), (.18, 1.0, 1.0), 'paint_red', .06, True)
    cyl('Basin', (1.4, .3, .2), .6, .6, 'paint_blue', r2=.72)
    save(1.2, [2.6, 1.4])

if want('bamboo_pot'):
    start('bamboo_pot')
    cyl('Bamboo planter', (0, .9, 0), .85, 1.8, 'jade', True, r2=.95)
    cyl('Planter pebbles', (0, 1.76, 0), .88, .06, 'ceramic')
    # V106: real canes (Polyfork), a clump of five
    for x, z, yaw, s in ((.0, .08, 0, 1.95), (.5, -.34, 75, 1.65), (-.52, -.3, 150, 1.8), (.36, .5, 215, 1.5), (-.4, .46, 300, 1.6)):
        pf('bamboo-stalk-e4d362', (x, 1.7, z), (1.1, s, 1.1), yaw, clear=.3)   # slim: tall, not fat
    collision((0, 3.7, 0), (1.4, 7.4, 1.4))
    save(None, [1.9, 1.9])

if want('frog_fountain'):
    start('frog_fountain')
    # Rock plinth in the middle of the main pool. The laughing 奶蛙 statue on top is the real
    # character model (builder special 'naifrog_statue', scale 1.6 at (0, 2.4, -.3)).
    cyl('Rock plinth', (0, 1.2, 0), 1.6, 2.4, 'concrete', True, r2=1.3)
    for i in range(7):
        a = i * .9
        ell('Rock', (1.3 * math.cos(a), .7 + (i % 3) * .3, 1.3 * math.sin(a)), (.7, .5, .6), 'concrete', lumpy=.04)
    # V68: the frozen water arc is gone; the statue pours a particle stream instead (naifrog_statue.gd).
    save(2.4, [3.4, 3.4])
