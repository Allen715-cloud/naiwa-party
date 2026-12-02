# ============================================================ V38 net cafe set (通宵网吧)
# exec'd by tools/mapkit_v33.py (uses box_r / box_y / frog_face from the park set).
# Monitor faces named 'ScreenGlass' keep their own mesh so attractions.gd can animate them.


def pc_on_desk(x, z, yaw=0.0, number=0):
    """24-inch monitor + keyboard + mouse + headset; monitor near the back edge, facing +z."""
    q = math.radians(yaw)
    at = lambda a, b: (x + a * math.cos(q) + b * math.sin(q), z - a * math.sin(q) + b * math.cos(q))
    bx, bz = at(0, -.75); box_y('Monitor stand', (bx, 3.2, bz), (.5, .4, .6), 'black', yaw)
    bx, bz = at(0, -.85); box_y('Monitor neck', (bx, 3.7, bz), (.16, .9, .12), 'black', yaw)
    bx, bz = at(0, -.8); box_y('Monitor', (bx, 4.5, bz), (2.2, 1.35, .14), 'black', yaw, bevel=.04)
    bx, bz = at(0, -.72); o = box_y('ScreenGlass', (bx, 4.52, bz), (2.04, 1.2, .02), 'screen', yaw, bevel=0)
    bx, bz = at(.95, -.73); ell('Power light', (bx, 3.88, bz), (.03, .03, .03), 'neon_cyan', seg=6)
    bx, bz = at(-.1, .25); box_y('Keyboard', (bx, 3.05, bz), (1.5, .08, .5), 'black', yaw, bevel=.02)
    bx, bz = at(-.1, .25); box_y('Key glow', (bx, 3.1, bz), (1.4, .01, .4), ['neon_cyan', 'neon_pink', 'neon_purple'][number % 3], yaw, bevel=0)
    bx, bz = at(1.05, .3); ell('Mouse', (bx, 3.06, bz), (.12, .06, .18), 'black', seg=8)
    # V47 gaming headset hanging on its stand (was a bare ring): headband over the hook, two ear
    # cups with leather cushions and a lit ring, a mic boom on the left cup.
    glow = ['neon_cyan', 'neon_pink', 'neon_purple'][number % 3]
    sa, sb = -.9, -.3
    bx, bz = at(sa, sb); cyl('Headset stand base', (bx, 3.03, bz), .2, .06, 'black')
    rod('Headset stand post', (bx, 3.05, bz), (bx, 3.9, bz), .035, 'chrome', 8)
    band = []
    for i in range(9):
        t = math.pi * i / 8
        band.append(at(sa + .3 * math.cos(t), sb) + (3.62 + .3 * math.sin(t),))
    for p0, p1 in zip(band, band[1:]):
        rod('Headband', (p0[0], p0[2], p0[1]), (p1[0], p1[2], p1[1]), .045, 'black', 8)
    for s in (-1, 1):
        o0, o1, o2 = at(sa + s * .25, sb), at(sa + s * .36, sb), at(sa + s * .39, sb)
        rod('Ear cushion', (o0[0], 3.42, o0[1]), (o1[0], 3.42, o1[1]), .19, 'leather', 16)
        rod('Ear cup', (o1[0], 3.42, o1[1]), (o2[0], 3.42, o2[1]), .17, 'black', 16)
        o3 = at(sa + s * .395, sb); rod('Cup light', (o2[0], 3.42, o2[1]), (o3[0], 3.42, o3[1]), .12, glow, 16)
        y0 = at(sa + s * .3, sb); rod('Yoke', (y0[0], 3.63, y0[1]), (y0[0], 3.5, y0[1]), .03, 'chrome', 6)
    m0, m1 = at(sa - .38, sb + .05), at(sa - .3, sb + .42)
    rod('Mic boom', (m0[0], 3.36, m0[1]), (m1[0], 3.22, m1[1]), .02, 'black', 6)
    ell('Mic', (m1[0], 3.22, m1[1]), (.05, .05, .07), 'black', seg=8)


if want('pc_station'):
    start('pc_station')
    # One seat of a 网吧 row: 80 cm desk (top 75 cm), open underneath (crouch through), tower on
    # the desk, a frosted privacy panel along the back edge (above the desk only).
    box('Desk top', (0, 2.94, 0), (3.2, .12, 2.4), 'black', .03, True)
    box('Desk edge', (0, 2.94, 1.2), (3.2, .14, .06), 'neon_cyan', 0)
    for x in (-1.55, 1.55):
        box('Side panel', (x, 1.44, 0), (.1, 2.88, 2.4), 'black', .02, True)
    box('Cable tray', (0, 2.6, -.9), (2.8, .3, .4), 'iron', .02)
    pc_on_desk(-.25, 0, 0, 0)
    box('PC tower', (1.05, 3.9, -.5), (.75, 1.8, 1.6), 'black', .05, True)
    box('Tower window', (.66, 3.95, -.5), (.02, 1.4, 1.3), 'glass', 0)
    box('RGB strip', (.66, 3.95, .32), (.03, 1.5, .05), 'neon_pink', 0)
    box('Privacy panel', (0, 3.75, -1.17), (3.2, 1.5, .06), 'glass', .01)
    collision((-.25, 3.7, -.9), (2.3, 1.5, .5))
    box('Seat number', (-.25, 5.35, -.8), (.5, .3, .05), 'neon_yellow', .01)
    cyl('Cup noodles', (-1.2, 3.25, .55), .22, .4, 'paint_white', r2=.26)
    cyl('Energy drink', (-1.35, 3.2, .2), .1, .4, 'neon_green')
    save(3.0, [3.2, 2.5])

if want('gaming_chair'):
    start('gaming_chair')
    for i in range(5):
        a = i * 2 * math.pi / 5
        rod('Chair leg', (0, .3, 0), (1.0 * math.cos(a), .2, 1.0 * math.sin(a)), .07, 'black', 6)
        ell('Caster', (1.0 * math.cos(a), .12, 1.0 * math.sin(a)), (.12, .12, .12), 'black', seg=8)
    cyl('Gas lift', (0, 1.0, 0), .12, 1.4, 'chrome', True)
    box('Seat', (0, 1.75, 0), (2.0, .4, 2.0), 'black', .15, True)
    for x in (-.65, .65):
        box('Seat stripe', (x, 1.96, 0), (.18, .02, 1.9), 'paint_red', 0)
    box_r('Backrest', (0, 3.45, -1.0), (2.0, 3.0, .4), 'black', rx=-8, solid=True)
    box_r('Back stripe', (0, 3.45, -.79), (.5, 2.8, .02), 'paint_red', rx=-8)
    box_r('Head pillow', (0, 4.6, -.85), (.9, .4, .3), 'paint_red', rx=-8)
    for x in (-1.1, 1.1):
        box('Arm rest', (x, 2.5, .1), (.2, .12, 1.0), 'black', .05)
        box('Arm post', (x, 2.15, .1), (.12, .6, .12), 'black', .02)
    save(1.95, [2.2, 2.4])

if want('netcafe_counter'):
    start('netcafe_counter')
    # 收银吧台: 110 cm counter, two staff screens, member-card reader, snacks on display.
    box('Counter body', (0, 2.1, 0), (10.0, 4.2, 2.6), 'black', .06, True)
    box('Counter top', (0, 4.3, 0), (10.4, .2, 3.0), 'rosewood', .04)
    box('LED strip', (0, 3.9, 1.32), (10.0, .12, .04), 'neon_cyan', 0)
    box('Front logo', (0, 2.4, 1.32), (3.0, 1.2, .04), 'neon_purple', .01)
    for x in (-3.0, 2.6):
        box_y('Staff monitor', (x, 5.1, -.6), (2.0, 1.2, .12), 'black', 180, bevel=.03)
        box('Monitor stand', (x, 4.55, -.6), (.3, .5, .3), 'black', .02)
    box('Card reader', (1.0, 4.5, .9), (.5, .2, .4), 'black', .04); box('Card slot glow', (1.0, 4.62, .9), (.3, .02, .1), 'neon_green', 0)
    cyl('Service bell', (-1.0, 4.5, .9), .22, .15, 'chrome', r2=.05)
    for i in range(6):
        cyl('Noodle cup', (-4.4 + i * .5, 4.65, .8), .2, .5, ['paint_red', 'paint_white', 'mustard'][i % 3], r2=.24)
    save(4.4, [10.4, 3.0])

if want('snack_shelf'):
    start('snack_shelf')
    box('Shelf back', (0, 3.1, -.75), (6.0, 6.2, .1), 'chrome', .02)
    for x in (-2.95, 2.95):
        box('Shelf upright', (x, 3.1, 0), (.1, 6.2, 1.6), 'chrome', .02)
    for r, y in enumerate((.2, 1.75, 3.3, 4.85)):
        box('Shelf', (0, y, 0), (5.9, .08, 1.5), 'chrome', .02)
        for i in range(8):
            x = -2.5 + i * .72
            if r == 0:
                box('Drink case', (x, y + .5, .1), (.65, .9, 1.1), ['paint_red', 'neon_green', 'paint_blue'][i % 3], .04)
            elif r == 1:
                for j in range(2):
                    cyl('Noodle cup', (x, y + .25 + j * .45, .2), .25, .45, ['paint_red', 'mustard', 'paint_white'][(i + j) % 3], r2=.29)
            elif r == 2:
                box('Chip bag', (x, y + .55, .1), (.6, 1.0, .25), ['yellow', 'paint_blue', 'paint_red', 'neon_purple'][i % 4], .12)
            else:
                cyl('Cola bottle', (x, y + .45, .1), .15, .9, ['paint_red', 'bottle'][i % 2], r2=.08)
    collision((0, 3.1, 0), (6.0, 6.2, 1.6))
    save(None, [6.0, 1.6])

if want('drink_fridge'):
    start('drink_fridge')
    # Open-front drinks chiller; the lower bottles are drinkable (attractions.gd 'tea_bottle').
    box('Chiller back', (0, 3.6, -1.1), (5.0, 7.2, .2), 'paint_white', .03, True)
    for x in (-2.45, 2.45):
        box('Chiller side', (x, 3.6, 0), (.1, 7.2, 2.4), 'paint_white', .03, True)
    box('Chiller canopy', (0, 6.9, 0), (5.0, .6, 2.4), 'paint_white', .04, True)
    box('Chiller glow', (0, 6.55, .9), (4.6, .08, .3), 'neon_cyan', 0)
    box('Chiller base', (0, .5, -.1), (5.0, 1.0, 2.2), 'iron', .03, True)
    for y in (1.0, 2.3, 3.6, 4.9):
        box('Chiller shelf', (0, y + .03, -.1), (4.8, .06, 2.0), 'chrome', .01, True)
    colours = ['paint_red', 'neon_green', 'paint_blue', 'mustard']
    for r, y in enumerate((1.0, 2.3, 3.6, 4.9)):
        for i in range(6):
            x = -1.9 + i * .76
            if r < 2:
                extra_nodes.append({'name': 'Drink%d' % (r * 6 + i), 'pos': [x, y + .45, .55],
                                    'mesh': {'shape': 'cyl', 'r': .15, 'h': .82, 'mat': colours[(i + r) % 4]}, 'meta': {'tea_bottle': True}})
            else:
                cyl('Bottle', (x, y + .45, .2), .15, .82, colours[(i + r) % 4])
    box('Price strip', (0, 1.0, 1.0), (4.8, .2, .04), 'yellow', 0)
    save(None, [5.0, 2.4])

if want('water_dispenser'):
    start('water_dispenser')
    box('Dispenser body', (0, 2.0, 0), (1.4, 4.0, 1.4), 'paint_white', .08, True)
    for x, k in ((-.3, 'paint_red'), (.3, 'paint_blue')):
        box('Tap', (x, 3.0, .75), (.15, .3, .15), k, .03)
    cyl('Water jug', (0, 4.8, 0), .6, 1.6, 'water', True, r2=.5)
    box('Cup holder', (.85, 2.4, 0), (.3, 1.2, .3), 'chrome', .02)
    save(None, [1.6, 1.6])

if want('private_booth'):
    start('private_booth')
    # 包间: glass-fronted two-seat room (8 x 6.4), sofa and twin PCs; walk in through the door.
    W, D, H = 8.0, 6.4, 7.0
    box('Booth back', (0, H / 2, -D / 2 + .1), (W, H, .2), 'paint_dark' if False else 'black', .03, True)
    for x in (-W / 2 + .1, W / 2 - .1):
        box('Booth side', (x, H / 2, 0), (.2, H, D), 'black', .03, True)
    for x0, x1 in ((-W / 2, 1.3), (3.7, W / 2)):
        box('Glass front', ((x0 + x1) / 2, H / 2, D / 2 - .05), (x1 - x0, H, .1), 'glass', .01, True)
    box('Door header', (2.5, 6.4, D / 2 - .05), (2.4, 1.2, .1), 'black', .02, True)
    box('Room number', (2.5, 6.4, D / 2 + .03), (1.2, .5, .04), 'neon_pink', 0)
    box('Twin desk', (0, 2.94, -2.0), (7.0, .12, 2.2), 'rosewood', .03, True)
    for x in (-3.3, 3.3):
        box('Desk leg', (x, 1.44, -2.0), (.12, 2.88, 2.0), 'black', .02, True)
    for x in (-1.8, 1.8):
        pc_on_desk(x, -1.95, 0, 1)
    box('Sofa base', (-1.5, .9, 1.4), (4.6, 1.8, 2.0), 'leather', .2, True)
    box('Sofa back', (-1.5, 2.4, 2.35), (4.6, 2.2, .5), 'leather', .2, True)
    box('Neon strip', (0, 6.9, -2.9), (7.6, .06, .06), 'neon_purple', 0)
    save(1.8, [8.0, 6.4])

if want('esports_stage'):
    start('esports_stage')
    # 电竞区: 30 cm stage with four team seats facing a big screen; steps at both ends.
    box('Stage', (0, .6, 0), (12.0, 1.2, 6.0), 'carpet', .05, True)
    box('Stage edge glow', (0, 1.15, 3.01), (12.0, .08, .04), 'neon_pink', 0)
    box('Stage step', (-6.8, .3, 1.5), (1.6, .6, 3.0), 'black', .04, True)
    box('Screen wall', (0, 6.2, -2.8), (11.0, 8.0, .4), 'black', .05, True)
    box('ScreenGlass', (0, 6.6, -2.58), (10.4, 5.8, .02), 'screen', 0)
    box('Banner', (0, 10.6, -2.75), (11.0, 1.0, .3), 'neon_purple', .02)
    for i in range(4):
        x = -4.5 + i * 3.0
        box('Team desk', (x, 2.1, -.6), (2.4, .1, 1.6), 'black', .02, True)
        box('Team desk leg', (x, 1.65, -.6), (2.2, .9, .1), 'black', .01)
        box('Team monitor', (x, 2.9, -1.2), (1.8, 1.1, .1), 'black', .03)
        box('Team chair', (x, 2.1, .9), (1.4, 1.8, 1.2), 'paint_red' if i % 2 else 'paint_blue', .12, True)
    save(1.2, [13.6, 6.4])
if want('server_rack'):
    start('server_rack')
    box('Rack', (0, 4.0, 0), (2.4, 8.0, 2.4), 'black', .04, True)
    for i in range(10):
        y = 1.0 + i * .65
        box('Server unit', (0, y, 1.21), (2.2, .5, .02), 'iron', .01)
        for j in range(4):
            ell('LED', (-.8 + j * .2, y, 1.23), (.04, .04, .02), ['neon_green', 'neon_green', 'neon_yellow', 'neon_cyan'][(i + j) % 4], seg=6)
    box('Cable bundle', (.9, 4.0, 1.25), (.3, 7.0, .1), 'paint_blue', .05)
    save(None, [2.4, 2.4])

if want('hardware_stack'):
    start('hardware_stack')
    # 网管室 storage, the 速递 drop-off (same tiers as the park prize stand):
    # PC box 1.0 -> monitor boxes 2.0 -> tower boxes 3.0 -> steel shelf 4.0.
    box('PC box', (-4.2, .5, 2.4), (2.0, 1.0, 2.0), 'cardboard', .04, True)
    box('Monitor boxes', (-3.6, 1.0, 0), (2.0, 2.0, 2.0), 'cardboard', .04, True)
    box('Box label', (-3.6, 1.2, 1.01), (1.2, .6, .02), 'paint_white', 0)
    box('Tower boxes', (-1.3, 1.5, -.4), (2.2, 3.0, 2.2), 'cardboard', .04, True)
    box('Box tape', (-1.3, 1.5, -.4), (2.24, 3.04, .2), 'paint_blue', .01)
    box('Steel shelf', (2.0, 2.0, -1.4), (4.4, 4.0, 3.0), 'chrome', .04, True)
    for y in (1.3, 2.6):
        box('Shelf lip', (2.0, y, .12), (4.4, .1, .04), 'iron', 0)
        for i in range(3):
            box('Spare part', (.8 + i * 1.2, y + .35, -.6), (.9, .6, .9), ['black', 'cardboard', 'paint_blue'][i], .03)
    for x in (-.2, 4.2):
        cyl('Shelf post', (x, 4.75, -3.1), .1, 9.5, 'chrome', True)
    box('Upper shelf', (2.0, 7.2, -2.9), (4.4, .1, .8), 'chrome', .02, True)
    for i in range(4):
        box('Keyboard box', (.6 + i * 1.0, 7.6, -2.9), (.9, .8, .6), 'cardboard', .03)
    save(4.0, [9.8, 6.8])

if want('ac_unit'):
    start('ac_unit')
    box('AC cabinet', (0, 3.6, 0), (2.2, 7.2, 1.4), 'paint_white', .12, True)
    for i in range(8):
        box('Vent slat', (0, 5.2 + i * .18, .71), (1.8, .06, .02), 'iron', 0)
    box('AC display', (0, 4.2, .71), (.6, .3, .02), 'neon_cyan', 0)
    box('AC grille', (0, 1.6, .71), (1.8, 2.2, .02), 'iron', 0)
    save(None, [2.2, 1.4])

if want('rollup_banner'):
    start('rollup_banner')
    box('Banner base', (0, .15, 0), (2.4, .3, .7), 'chrome', .05, True)
    box('Banner', (0, 3.9, 0), (2.3, 7.2, .04), 'neon_purple', .01, True)
    box('Banner print', (0, 3.9, .03), (2.1, 6.8, .01), 'black', 0)
    for i, k in enumerate(['neon_cyan', 'neon_yellow', 'neon_pink']):
        box('Banner text', (0, 2.0 + i * .7, .04), (1.8, .35, .01), k, 0)
    save(None, [2.4, .8])

if want('netcafe_bin'):
    start('netcafe_bin')
    cyl('Bin', (0, .9, 0), .55, 1.8, 'black', True, r2=.6)
    cyl('Bin lid', (0, 1.85, 0), .62, .1, 'chrome')
    for i in range(3):
        cyl('Empty cup', (.2 * i - .2, 2.0 + i * .02, .1), .18, .3, 'paint_white', r2=.22)
    save(1.9, [1.3, 1.3])
