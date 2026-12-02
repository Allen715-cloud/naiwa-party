# ============================================================ 奶蛙洗浴中心 — V60 rebuild (传传爆 / 抢夺帽子)
# 64 x 80 (16 x 20 m), two storeys: ground 0, first-floor deck 12 (3 m), ceiling 24. Planned from the
# theme - a big Chinese 洗浴中心 - for chase modes: rooms joined by several doors so every area loops,
# two grand staircases, a ring gallery round the pool hall and a water slide back down into the pool.
# Ground floor
#   z 20 .. 40   marble lobby (double height): glass doors, chandelier, reception, gold screen, sofas,
#                shoe racks, grand staircases up both side walls
#   z 6 .. 20    locker rooms west and east (each with doors to the lobby, the hall and the corridor),
#                central corridor
#   z -26 .. 6   bath hall: sunken main pool with the laughing 奶蛙 fountain under a two-storey void,
#                showers along the west wall, hot pool and swirl pool on the east side
#   z -40 .. -26 sauna (west, 3 doors), cold plunge (centre), scrub room (east, 3 doors)
# First floor (ring gallery round the void): rest hall with recliners and a TV wall (north), buffet
#   (west), foot massage (east), ping-pong and mahjong (south); the slide starts at the north rail.
new('frog_bathhouse', 'spa', 24)
HX, HZ = 32, 40
m()['size'] = [HX, HZ]
U = 12.0     # deck top
WH = 11.5    # ground-floor wall height (under the deck)
B = -1.5     # pool bed (V68: deeper - water 1.2 deep covers 耄耋's shoulders and neck, up to its chin)
F, UF, BF = .05, U + .05, B + .05
pools = [dict(name='MainPool', x0=-12, x1=12, z0=-18, z1=0, bed=B, water=-.3),
         dict(name='HotPool', x0=18, x1=29, z0=-24, z1=-14, bed=B, water=-.3, steam=True),
         dict(name='SwirlPool', x0=19, x1=28, z0=-8, z1=1, bed=B, water=-.3, swirl=2.2),
         dict(name='ColdPool', x0=-5, x1=5, z0=-38, z1=-30, bed=B, water=-.3)]
m()['pits'] = pools


def hwall(z, x0, x1, gaps=(), mat='spa_wall', h=WH, y0=0.0):
    edges = [x0] + [v for g in gaps for v in g] + [x1]
    for i in range(0, len(edges), 2):
        if edges[i + 1] - edges[i] > .05:
            box('Wall', [(edges[i] + edges[i + 1]) / 2, y0 + h / 2, z], [edges[i + 1] - edges[i], h, .3], mat)


def vwall(x, z0, z1, gaps=(), mat='spa_wall', h=WH, y0=0.0):
    edges = [z0] + [v for g in gaps for v in g] + [z1]
    for i in range(0, len(edges), 2):
        if edges[i + 1] - edges[i] > .05:
            box('Wall', [x, y0 + h / 2, (edges[i] + edges[i + 1]) / 2], [.3, h, edges[i + 1] - edges[i]], mat)


def rail(x0, z0, x1, z1, y=U, gaps=()):
    """Glass balustrade with a gold handrail and gold posts every 4."""
    horiz = abs(z1 - z0) < 1e-6
    a, b = (x0, x1) if horiz else (z0, z1)
    edges = [a] + [v for g in gaps for v in g] + [b]
    for i in range(0, len(edges), 2):
        s, e = edges[i], edges[i + 1]
        if e - s < .05:
            continue
        c, L = (s + e) / 2, e - s
        pos = (lambda t, yy: [t, yy, z0]) if horiz else (lambda t, yy: [x0, yy, t])
        size = (lambda w, hh, d: [w, hh, d]) if horiz else (lambda w, hh, d: [d, hh, w])
        box('Gallery glass', pos(c, y + 2.2), size(L, 4.4, .12), 'glass')
        box('Handrail', pos(c, y + 4.45), size(L + .1, .2, .26), 'gold', False)
        n = max(1, int(round(L / 4)))
        for k in range(n + 1):
            box('Rail post', pos(s + k * L / n, y + 2.2), size(.18, 4.4, .18), 'gold', False)


# ------------------------------------------------------------------ ground-floor walls
hwall(20.0, -31.8, 31.8, gaps=[(-22, -17), (-6, 6), (17, 22)])          # lobby | lockers + corridor
for x in (-6.0, 6.0):
    vwall(x, 6.15, 19.85, gaps=[(11, 15)])                             # corridor | locker rooms
hwall(6.0, -31.8, -6.15, gaps=[(-22, -17)]); hwall(6.0, 6.15, 31.8, gaps=[(17, 22)])
hwall(-26.0, -31.8, -7.85, gaps=[(-27, -23), (-15, -11)], mat='pine')    # sauna front
hwall(-26.0, 7.85, 31.8, gaps=[(11, 15), (23, 27)])                      # scrub room front
vwall(-8.0, -39.8, -26.15, gaps=[(-36, -32)], mat='pine'); vwall(8.0, -39.8, -26.15, gaps=[(-36, -32)])
for x, z in ((-31.82, -33.0), (-20.0, -39.82)):
    box('Sauna lining', [x, WH / 2, z], [.04, WH, 13.6] if x < -31 else [23.6, WH, .04], 'pine', False)

# ------------------------------------------------------------------ first-floor deck and balustrades
box('Deck', [0, U - .25, -32.9], [63.6, .5, 13.8], 'marble')
box('Deck', [-23.9, U - .25, -10.0], [15.8, .5, 32], 'marble')
box('Deck', [23.9, U - .25, -10.0], [15.8, .5, 32], 'marble')
box('Deck', [0, U - .25, 13.5], [63.6, .5, 15], 'marble')
box('Rest hall floor', [0, U + .012, -33.0], [63.4, .02, 13.4], 'floor_wood', False)
box('Game room carpet', [0, U + .012, 13.5], [30, .02, 13], 'carpet', False)
rail(-16.15, -26, -16.15, 6); rail(16.15, -26, 16.15, 6)
rail(-16, -26.15, 16, -26.15, gaps=[(-7.95, -4.05)])
rail(-16, 6.15, 16, 6.15)
rail(-26.4, 21.15, 26.4, 21.15)

# ------------------------------------------------------------------ lobby
box('Lobby marble', [0, .01, 30.0], [63.4, .02, 19.4], 'marble', False)
box('Lobby runner', [0, .022, 29.5], [5.0, .02, 19.0], 'paint_red', False)
item('entrance_doors', 0, 39.75, angle=180)
item('chandelier', 0, 30.0, y=24.0)
item('bath_reception', -14.0, 30.0, angle=90)
item('lobby_screen', -20.6, 30.0, angle=90)
for z in (26.0, 34.0):
    item('lobby_sofa', 17.2, z, angle=-90)
for x in (-12.0, 12.0):     # V82: one each side of the doors, clear of the staircases' new lower flights
    item('slipper_rack', x, 39.05, angle=180)
for x, z in ((-8.0, 23.0), (8.0, 23.0), (-8.0, 37.5), (8.0, 37.5)):
    item('bamboo_pot', x, z)
# V82: the staircases turn - a short lower flight faces the lobby from the corner landing (x 23.5 .. 26.5, z 35 ..
# 39.7, 2.12 up), then the long flight climbs along the side wall to the gallery (top at z 21).
item('grand_stair_turn_e', 29.0, 28.0)
item('grand_stair_turn_w', -29.0, 28.0)

# ------------------------------------------------------------------ locker rooms and corridor
for s in (-1, 1):
    for z in (10.0, 16.0):
        item('bath_locker', s * 30.85, z, angle=-90 * s)
        item('bath_locker', s * 14.45, z, angle=-90 * s)
        item('bath_locker', s * 12.5, z, angle=90 * s)
    item('bath_bench', s * 22.0, 13.0, angle=90)
item('towel_cart', 3.5, 9.0, angle=90)
item('bamboo_pot', -4.0, 18.2)

# ------------------------------------------------------------------ bath hall
item('frog_fountain', 0, -9.0, y=B)
m()['special'].append(dict(kind='naifrog_statue', pos=[0, B + 2.4, -9.3], scale=1.6, spout=dict(reach=3.4, water_y=-.3)))
# Ramps out of every pool (top end against the pool wall, 4.5 long; V68 one ramp in the swirl pool).
for x in (-7.0, 7.0):
    # V82: the north ramps sit at x +-9.5, clear of the water slide's drop at x -6 (their handrails are solid now
    # and riders landed on them)
    item('spa_ramp_deep', x * 9.5 / 7.0, -2.55, y=B)
    item('spa_ramp_deep', x, -15.45, y=B, angle=180)
item('spa_ramp_deep', 23.5, -16.55, y=B)
item('spa_ramp_deep', 23.5, -1.55, y=B)
item('spa_ramp_deep', 0, -32.55, y=B)
item('water_slide', -6.0, -16.9, name='WaterSlide')
for s in (-1, 1):
    for z in (-21.5, 3.5):
        item('spa_column_tall', s * 13.5, z)
    for z in (-20.0, -8.0, 3.0):
        item('spa_column', s * 16.6, z)
# Showers along the west wall.
for k in range(8):
    z = -24.0 + k * 4
    box('Shower partition', [-29.4, 2.55, z], [4.7, 5.1, .24], 'tile')
    if k < 7:
        item('shower_column', -31.55, z + 2, angle=90)
        item('bath_stool', -28.9, z + 2.4, angle=90)
        item('bath_drain', -29.6, z + 1.6)
item('towel_cart', -21.0, -24.2)
item('bath_stool', 14.8, -26.0 + 2.2, angle=10)
for x, z in ((-21.0, 3.8), (-21.0, -17.0), (15.2, -2.0)):
    item('bamboo_pot', x, z)
item('bath_screen', -21.0, -12.0, angle=90)

# ------------------------------------------------------------------ sauna, cold plunge, scrub room
for x in (-25.5, -14.5):
    item('sauna_bench', x, -37.4)
item('sauna_stove', -20.0, -30.5)
box('Sauna floor', [-19.9, .012, -33.0], [23.5, .02, 13.5], 'pine', False)
m()['special'].append(dict(kind='marker', name='SteamVent0', pos=[-20.0, 3.4, -30.5]))
m()['special'].append(dict(kind='marker', name='SteamVent1', pos=[0.0, 0.0, -34.0]))
item('laundry_basket', -6.4, -38.6)
for z in (-36.5, -31.5):
    item('scrub_bed', 20.0, z)
item('wash_basin', 30.8, -34.0, angle=-90)
item('mop_bucket', 10.0, -38.8, angle=30)

# ------------------------------------------------------------------ first floor
item('tv_wall', 0, -39.55, y=U)
for x in (-25.5, -21.0, -16.5, 16.5, 21.0, 25.5):
    item('lounge_recliner', x, -31.5, y=U, angle=180)
for x in (-9.0, -4.5, 0.0, 4.5, 9.0):
    item('lounge_recliner', x, -34.5, y=U, angle=180)
item('tea_station', 27.5, -38.6, y=U)
for z in (-18.0, -3.0):
    item('buffet_counter', -30.45, z, y=U, angle=90)
for z in (-20.0, -10.0, 0.0):
    item('buffet_table', -21.5, z, y=U)
for z in (-22.0, -16.0, -10.0, -4.0, 2.0):
    item('massage_chair', 29.3, z, y=U, angle=-90)
    item('foot_bath', 25.3, z, y=U, angle=-90)
item('pingpong_table', -10.0, 14.0, y=U)
item('mahjong_table', 10.0, 13.5, y=U)
for x, z in ((-24.0, 9.5), (24.0, 9.5), (0.0, 18.5)):
    item('bamboo_pot', x, z, y=U)

# ------------------------------------------------------------------ wall finishes: marble wainscot, gold trim, paintings, skylight
for x0, z0, x1, z1 in ((-31.78, 20.2, -31.78, 39.8), (31.78, 20.2, 31.78, 39.8), (-26.0, 39.78, -7.0, 39.78), (7.0, 39.78, 26.0, 39.78),
                       (-31.78, -25.8, -31.78, 5.8), (31.78, -25.8, 31.78, 5.8)):
    horiz = abs(z1 - z0) < 1e-6
    c, L = ((x0 + x1) / 2, x1 - x0) if horiz else ((z0 + z1) / 2, z1 - z0)
    pos = (lambda yy: [c, yy, z0]) if horiz else (lambda yy: [x0, yy, c])
    sz = (lambda hh: [L, hh, .04]) if horiz else (lambda hh: [.04, hh, L])
    box('Marble wainscot', pos(1.6), sz(3.2), 'marble', False)
    box('Gold trim', pos(3.25), sz(.14), 'gold', False)
# Lobby side of the lobby | lockers wall: marble wainscot, gold trim and a gold band over the corridor.
for x0, x1 in ((-26.0, -22.0), (-17.0, -6.0), (6.0, 17.0), (22.0, 26.0)):
    box('Marble wainscot', [(x0 + x1) / 2, 1.6, 20.17], [x1 - x0, 3.2, .04], 'marble', False)
    box('Gold trim', [(x0 + x1) / 2, 3.25, 20.17], [x1 - x0, .14, .04], 'gold', False)
box('Corridor arch', [0, 9.8, 20.18], [13.0, 1.2, .06], 'gold', False)
for x in (-6.6, 6.6):
    box('Arch pilaster', [x, 4.9, 20.18], [.6, 9.8, .06], 'marble', False)
for s in (-1, 1):
    box('Painting', [s * 31.74, 9.5, 30.0], [.06, 6.0, 9.0], 'poster', False)
    box('Painting frame', [s * 31.76, 9.5, 30.0], [.04, 6.6, 9.6], 'gold', False)
box('Skylight', [0, 23.85, -10.0], [28.0, .1, 28.0], 'lamp', False)
for k in range(5):
    box('Skylight beam', [-14.0 + k * 7.0, 23.75, -10.0], [.4, .3, 28.4], 'gold', False)
    box('Skylight beam', [0, 23.75, -24.0 + k * 7.0], [28.4, .3, .4], 'gold', False)

# ------------------------------------------------------------------ light
light([0, 18.0, 30.0], 'ffe2b0', 1.4, 26, shadow=True)
for x in (-20.0, 20.0):
    light([x, 22.0, 30.0], 'ffdcaa', .8, 18)
for x, z, c in ((-19, 13, 'fff0d8'), (19, 13, 'fff0d8'), (0, 13, 'fff0d8'), (-27, -10, 'eaf6f2'), (23, -19, 'ffcf9a'), (23, -3, 'eaf6f2'),
                (-20, -33, 'ff9a5a'), (20, -33, 'fff0d8'), (0, -34, 'bfe3ff')):
    light([x, 11.0, z], c, .9 if c != 'ff9a5a' else 1.2, 14)
light([0, 23.0, -18.0], 'eaf6f2', 1.2, 28, shadow=True); light([0, 23.0, -2.0], 'eaf6f2', 1.0, 24)
for x, z in ((-24, -10), (24, -10), (0, -33), (0, 13)):
    light([x, 23.0, z], 'fff0d8', .9, 22)

# ------------------------------------------------------------------ bot navigation
nodes = []
for x, z in ((-23.5, 23), (-9, 23), (0, 23), (9, 23), (23.5, 23), (-9, 37.5), (0, 37.5), (9, 37.5), (0, 30), (9, 30), (-21.0, 36.0), (21.0, 36.0)):
    nodes.append([x, F, z])
for s in (-1, 1):
    for x, z in ((19.5, 21.5), (19.5, 18.5), (25.5, 13), (19.5, 8), (19.5, 4.5), (9.3, 13), (9.3, 8), (9.3, 18.5), (4, 13)):
        nodes.append([s * x, F, z])
nodes += [[0, F, 18], [0, F, 9]]
for x, z in ((-22, 2), (-22, -10), (-22, -22), (0, 2.5), (-14.6, -9), (14.6, -9), (0, -21), (-9, -21), (9, -21), (15.5, -11), (23.5, -11),
             (30.6, -19), (30.4, -3), (23.5, 3.5), (23.5, -25), (15, 3.5), (-15, 3.5), (-20, -2), (-24, -24.6)):
    nodes.append([x, F, z])
for x, z in ((-25, -24), (-25, -28), (-13, -24), (-13, -28), (-20, -33.6), (-10.5, -34), (-6.5, -34), (-6.5, -28), (0, -27.5), (6.5, -28), (6.5, -34),
             (10.5, -34), (25, -24), (25, -28), (13, -24), (13, -28), (20, -34)):
    nodes.append([x, F, z])
for x, z in ((-6, -9), (6, -9), (0, -3), (0, -15)):
    nodes.append([x, BF, z])
for x, z in ((-24, -27.2), (-12, -27.2), (3, -27.2), (12, -27.2), (24, -27.2), (-14, -38.6), (14, -38.6), (0, -30),
             (-17.2, -22), (-17.2, -10), (-17.2, 2), (-27, -11), (-27, 4), (17.4, -22), (17.4, -10), (17.4, 2), (23, -10),
             (-20, 9), (-20, 18), (0, 9), (0, 18.8), (20, 9), (20, 18), (-25, 19.5), (25, 19.5)):
    nodes.append([x, UF, z])
route(nodes, 'navnode')
for s in (-1, 1):
    # Waypoints up each staircase (V82): lobby -> lower flight -> landing (2.12) -> upper flight (z 35 -> 21) -> gallery.
    route([[s * 21.5, F, 37.4], [s * 25.0, 1.15, 37.4], [s * 28.0, 2.17, 37.4], [s * 29, 2.17, 35.4], [s * 29, 5.7, 30.0],
           [s * 29, 9.0, 25.4], [s * 29, UF, 20.4], [s * 25, UF, 19.5]], 'navlink')
# Pool ramps: ground -> ramp foot on the bed.
for x in (-7.0, 7.0):
    route([[x * 9.5 / 7.0, F, 1.6], [x * 9.5 / 7.0, BF, -5.5]], 'navlink')
    route([[x, F, -19.6], [x, BF, -12.5]], 'navlink')
route([[23.5, F, 3.5], [23.5, BF, -4.5]], 'navlink')
route([[23.5, F, -11.0], [23.5, BF, -19.5]], 'navlink')
route([[0.0, F, -27.5], [0.0, BF, -35.5]], 'navlink')
route([[20.5, BF, -21.5], [26.5, BF, -21.5]], 'navlink'); route([[21.0, BF, -6.0], [26.0, BF, -6.0]], 'navlink'); route([[-3.0, BF, -36.8], [3.0, BF, -36.8]], 'navlink')
route([[-6.0, UF, -27.6], [-6.0, BF, -6.6]], 'navoneway')

shot('overview', [56, 60, 70], [0, 4, 0]); shot('lobby', [0, 7, 38], [0, 9, 20]); shot('stairs', [-16, 5, 37], [-29, 8, 26])
shot('pool_hall', [0, 9, 4.5], [0, 2, -16]); shot('gallery', [10.5, 16.5, 4], [-6, 13, -26]); shot('slide', [10, 14, -24], [-6, 5, -12])
shot('lockers', [-9.5, 3.5, 18], [-22, 3, 8]); shot('sauna', [-10, 4, -28.5], [-24, 3, -37]); shot('hot_pools', [12, 6, -2], [25, 0, -18])
shot('rest_hall', [0, 17, -26.6], [0, 15, -38]); shot('buffet', [-17, 16, 4], [-26, 13, -18]); shot('game_room', [0, 17, 20], [0, 13, 8])
