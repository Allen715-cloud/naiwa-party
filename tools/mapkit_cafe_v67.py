# ============================================================ V67 net cafe set, part 2 (通宵网吧 rebuild)
# exec'd by tools/mapkit_v33.py after the V38 net cafe set. Pieces for a real 网咖 floor: structural
# columns with cable trays and a lit ad box (no text), lounge sofas, 5-seat esports team desks, the
# smoking room's ashtray stand and air purifier, and big artificial plants.

if want('cafe_column'):
    start('cafe_column')
    box('Column', (0, 6.0, 0), (1.8, 12.0, 1.8), 'stone_grey', .04)
    box('Column trim', (0, .3, 0), (1.9, .6, 1.9), 'black', .02)
    for s in (-1, 1):
        box('Ad light box', (0, 6.5, s * .93), (1.4, 2.6, .08), 'screen', .02)
        box('Ad glow', (0, 6.5, s * .98), (1.2, 2.4, .02), 'neon_cyan' if s < 0 else 'neon_pink', 0)
    box('Cable tray', (0, 10.8, 0), (2.4, .3, .8), 'iron', .02)
    collision((0, 6.0, 0), (1.8, 12.0, 1.8))
    save(None, [1.9, 1.9])

if want('cafe_sofa'):
    start('cafe_sofa')
    # 网咖 lounge sofa (faces +z): seat 1.8, back 3.6, arms; a cushion and a phone left on it.
    box('Sofa base', (0, .9, .2), (6.0, 1.8, 2.6), 'leather', .2)
    box('Sofa back', (0, 2.6, -1.0), (6.0, 2.0, .7), 'leather', .2)
    for x in (-2.8, 2.8):
        box('Sofa arm', (x, 2.1, .2), (.6, 1.0, 2.6), 'leather', .15)
    box('Cushion', (-1.6, 2.2, -.4), (1.1, 1.0, .35), 'neon_purple', .15)
    box('Phone', (1.2, 1.85, .4), (.4, .05, .8), 'black', .01)
    collision((0, .9, .2), (6.0, 1.8, 2.6))
    collision((0, 2.6, -1.0), (6.0, 2.0, .7))
    save(1.8, [6.0, 3.0])

if want('esports_desk5'):
    start('esports_desk5')
    # Team desk: five PCs in a row (players sit on the +z side), RGB edge, a team banner stand (no text).
    L, D = 16.0, 2.6
    box('Desk top', (0, 2.95, 0), (L, .1, D), 'black', .02)
    box('RGB edge', (0, 2.88, D / 2 + .01), (L, .08, .02), 'neon_cyan', 0)
    for x in (-L / 2 + .3, -L / 4, 0, L / 4, L / 2 - .3):
        box('Desk leg', (x, 1.45, -.8), (.2, 2.9, .2), 'iron', .01)
    for i in range(5):
        x = -L / 2 + 1.6 + i * 3.2
        box('Monitor', (x, 4.2, -.6), (2.6, 1.5, .1), 'black', .02)
        box('ScreenGlass', (x, 4.2, -.54), (2.4, 1.3, .02), 'screen', 0)
        box('Monitor stand', (x, 3.3, -.7), (.2, .6, .2), 'iron', 0)
        box('Keyboard', (x, 3.03, .3), (1.6, .06, .5), 'iron', 0)
        box('Headset', (x + .9, 3.1, .5), (.4, .2, .4), 'neon_pink', 0)
    box('Tower PC', (L / 2 - 1.0, 1.4, -.6), (.8, 2.0, 1.6), 'black', .03)
    collision((0, 2.95, 0), (L, .1, D))
    collision((0, 4.2, -.6), (L - .4, 1.5, .2))
    for x in (-L / 2 + .3, L / 2 - .3):
        collision((x, 1.45, -.8), (.2, 2.9, .2))
    save(3.0, [L, D])

if want('ashtray_stand'):
    start('ashtray_stand')
    cyl('Stand base', (0, .1, 0), .5, .2, 'iron', verts=12)
    cyl('Stand pole', (0, 1.5, 0), .1, 2.8, 'chrome', verts=8)
    cyl('Ashtray', (0, 3.0, 0), .5, .25, 'chrome', verts=14)
    cyl('Ash', (0, 3.13, 0), .4, .02, 'char', verts=12)
    collision((0, 1.6, 0), (.6, 3.2, .6))
    save(None, [1.0, 1.0])

if want('air_purifier'):
    start('air_purifier')
    box('Purifier body', (0, 2.4, 0), (1.6, 4.8, 1.2), 'paint_white', .1)
    cyl('Purifier grille', (0, 4.7, 0), .55, .1, 'iron', verts=16)
    box('Purifier light', (0, 3.6, .61), (.8, .1, .02), 'neon_cyan', 0)
    collision((0, 2.4, 0), (1.6, 4.8, 1.2))
    save(None, [1.6, 1.2])

if want('cafe_plant'):
    start('cafe_plant')
    # Big artificial plant in a square pot (cover).
    box('Square pot', (0, 1.0, 0), (2.0, 2.0, 2.0), 'black', .06)
    pf('tropical-fern-bush-c70147', (0, 1.95, 0), 3.9, 30, center=True)   # V106
    collision((0, 1.0, 0), (2.0, 2.0, 2.0))
    save(None, [2.0, 2.0])
