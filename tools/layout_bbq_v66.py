# ============================================================ 曼巴烧烤摊 — V66 rebuild (传传爆 / 谁是狙神 / 抢夺帽子)
# 56 x 72 (14 x 18 m), outdoors at night. Planned like a real roadside 烧烤摊 instead of the old ring of
# market stalls: the BBQ shop with its roof terrace, the pavement seating, the road, and a street
# basketball court across it (the 曼巴 nod - no real person, no text, just the court).
#   north   the shop (z -36 .. -22): open front with the shutter up, kitchen counter, skewer fridges,
#           indoor tables, side doors into the west alley and the east passage (loops); roof terrace
#           (10.5) with tables and a rooftop grill, up the steel stair (east) or the ladder (front-west)
#   middle  pavement seating: charcoal grill carts smoking, folding tables with red stools, two big
#           market tables (crouch under), beer-crate steps, umbrellas, the iced-tea fridge (drinkable)
#   road    (z 8 .. 20) kerbs, lane marks, a zebra crossing, street lamps (V75: vehicles removed)
#   south   chain-link street court (z 20.5 .. 36) with two gates and open back corners, the hoop;
#           drinks vending machines beside it
# 谁是狙神: red on the court, blue in the shop.
import json as _json, math as _math
new('cat_night_market', 'market', 14)
HX, HZ = 28, 36
m()['size'] = [HX, HZ]
# V84: the street carries on past the map edge - a painted night-street backdrop (street_mural.gdshader) on the
# west, east and south walls; the brick wall behind the shop (north) stays.
m()['mural'] = 'street'
m()['mural_sides'] = ['W', 'E', 'S']
m()['mural_base'] = {'S': 5.2}   # V85: behind the court the old brick wall stays up to the painted awnings' top, the street above
F, TOP = .05, 10.5              # floor / roof-terrace nav heights


def wall_x(x, z0, z1, gaps=(), h=10.0, mat='paint_white'):
    edges = [z0] + [v for g in gaps for v in g] + [z1]
    for i in range(0, len(edges), 2):
        if edges[i + 1] - edges[i] > .05:
            box('Shop wall', [x, h / 2, (edges[i] + edges[i + 1]) / 2], [.3, h, edges[i + 1] - edges[i]], mat)


# ------------------------------------------------------------------ the shop and its roof terrace
wall_x(-22.0, -35.8, -22.0, gaps=[(-32.0, -28.0)])
wall_x(10.0, -35.8, -22.0, gaps=[(-29.0, -25.0)])
for x0, x1 in ((-21.85, -18.0), (2.0, 9.85)):
    box('Shop front', [(x0 + x1) / 2, 5.0, -22.0], [x1 - x0, 10.0, .3], 'paint_white')
box('Shop lintel', [-8.0, 9.3, -22.0], [20.0, 1.4, .3], 'paint_white')
box('Rolled shutter', [-8.0, 8.4, -21.75], [20.0, .5, .5], 'weathered_metal', False)
box('Shop sign', [-8.0, 9.35, -21.8], [19.0, 1.3, .12], 'neon_purple', False)
box('Sign stripe', [-8.0, 8.85, -21.72], [19.0, .2, .06], 'yellow', False)
for x in (-14.0, -2.0):
    box('Sign ball', [x, 9.4, -21.7], [1.1, 1.1, .08], 'orange', False)
box('Shop floor', [-6.0, .012, -29.0], [31.6, .02, 13.6], 'tile', False)
box('Roof deck', [-6.0, TOP - .25, -28.9], [32.3, .5, 13.8], 'concrete')
box('Terrace floor', [-6.0, TOP + .01, -29.0], [32.0, .02, 13.8], 'floor_wood', False)
box('Terrace rail', [-5.0, TOP + 1.5, -22.1], [29.8, 3.0, .15], 'glass')            # gap at the ladder (x -21.6 .. -19.6)
box('Terrace rail', [-21.85, TOP + 1.5, -28.9], [.15, 3.0, 13.8], 'glass')
box('Terrace rail', [10.0, TOP + 1.5, -27.0], [.15, 3.0, 10.0], 'glass')            # open at the stair landing (z -36 .. -32)
for x0, z0, x1, z1 in ((-20.1, -22.1, 9.9, -22.1), (-21.85, -36.0, -21.85, -22.0), (10.0, -32.0, 10.0, -22.0)):
    if abs(z1 - z0) < 1e-6:
        box('Rail top', [(x0 + x1) / 2, TOP + 3.05, z0], [x1 - x0, .12, .25], 'iron', False)
    else:
        box('Rail top', [x0, TOP + 3.05, (z0 + z1) / 2], [.25, .12, z1 - z0], 'iron', False)
item('iron_stair', 15.5, -26.0)                       # bottom at z -18, top (10.5) at z -34
box('Stair landing', [13.675, TOP - .25, -34.9], [7.05, .5, 1.8], 'iron')     # starts where the stair tops out (z -34)
item('iron_ladder', -20.6, -21.85)
# Inside: kitchen counter, skewer fridges, tables.
item('bbq_counter', -12.0, -34.5)
item('skewer_fridge', -3.5, -34.5); item('skewer_fridge', 1.5, -34.5)
for x, z in ((-16.0, -27.6), (-7.5, -27.6), (3.5, -28.4)):
    item('folding_table', x, z)
    for dx, dz in ((-2.6, 0), (2.6, 0), (0, 2.6)):
        item('plastic_stool', x + dx, z + dz)
m()['special'].append(dict(kind='marker', name='SteamVent0', pos=[-15.5, 4.6, -34.5]))
# On the roof: tables, a rooftop grill, an umbrella.
for x, z in ((-16.0, -30.0), (-6.5, -26.5)):
    item('folding_table', x, z, y=TOP)
    for dx, dz in ((-2.6, 0), (2.6, 0)):
        item('plastic_stool', x + dx, z + dz, y=TOP)
item('bbq_grill_cart', 2.0, -34.6, y=TOP)
m()['special'].append(dict(kind='marker', name='SteamVent1', pos=[2.0, TOP + 4.0, -34.6]))
item('umbrella', -11.0, -33.6, y=TOP)

# ------------------------------------------------------------------ west alley and east passage (behind the scenes)
item('waste_bin', -26.6, -34.4); item('gas_tank', -27.1, -30.5); item('gas_tank', -26.2, -30.9)
item('ice_chest', -26.6, -25.0, angle=90); item('sack_pile', -26.2, -21.0, angle=90)
item('bbq_ac_unit', 19.5, -35.1); item('bbq_ac_unit', 23.4, -35.1)
item('beer_crates', 26.0, -29.0, angle=90); item('waste_bin', 26.6, -23.5); item('pipe', 27.3, -32.0)

# ------------------------------------------------------------------ pavement seating
item('bbq_grill_cart', -12.0, -18.6); item('bbq_grill_cart', 0.0, -18.6)
for x in (-12.0, 0.0):
    m()['special'].append(dict(kind='marker', name='SteamVent%d' % (2 if x < 0 else 3), pos=[x, 4.4, -18.6]))
    light([x, 4.2, -17.6], 'ff7a3a', 1.2, 7)
item('tea_cooler', 6.6, -20.4, scale=1.25)
for x, z in ((-21.0, -11.0), (-12.0, -10.5), (7.0, -11.0), (15.5, -11.5), (-17.0, -1.5), (-7.5, -2.0), (11.0, -2.5)):
    item('folding_table', x, z)
    for dx, dz in ((-2.6, 0), (2.6, 0), (0, 2.6)):
        item('plastic_stool', x + dx, z + dz)
table_cluster(-1.5, -9.5, 0, chairs=False)              # big market tables with stools: crouch under, hop onto a stool
table_cluster(21.5, -1.0, 90, chairs=False)
item('beer_crates', -25.0, -15.8, angle=90); item('beer_crates', 10.6, -16.2); item('beer_crates', 25.6, -12.0, angle=90)
item('umbrella', -12.0, -6.0); item('umbrella', 2.5, -4.8)
item('stool_stack', -25.6, 2.0, angle=12); item('waste_bin', 25.8, 4.0); item('cardboard_box', 3.0, 3.4, angle=20)

# ------------------------------------------------------------------ the road
box('Road', [0, .014, 14.0], [55.4, .02, 11.6], 'char', False)
for z in (8.2, 19.8):
    box('Kerb', [0, .08, z], [55.4, .15, .4], 'concrete', False)
for x in range(-24, 25, 8):
    box('Lane mark', [x, .03, 14.0], [3.2, .02, .3], 'paint_white', False)
for k in range(7):
    box('Zebra stripe', [-3.0 + k * 1.0 + .0, .031, 14.0], [.55, .02, 10.6], 'paint_white', False)
# V75: the cargo tricycle and e-scooters were too crude (user) - removed rather than kept as blocks.
# V106: real ones (Polyfork), one of each, parked along the kerbs. Parallel, between the nav grid's rows (z 7 / 12 / 17 / 22): at a
# slant they cut bot routes; the crossing stays clear.
item('pf_moped', -20.0, 9.7, angle=4); item('pf_motorcycle', 14.0, 18.6, angle=177); item('pf_bicycle', 20.5, 9.7, angle=3)   # one of each, spread out (user)
for x in (-20.0, 0.0, 20.0):
    item('street_lamp', x, 6.9, angle=-90)
    light([x, 11.4, 9.5], 'ffd7a0', 1.6, 18, shadow=x == 0.0)
box('Manhole', [6.0, .03, 16.5], [1.6, .02, 1.6], 'iron', False)

# ------------------------------------------------------------------ the street court
box('Court', [0, .016, 28.2], [32.0, .02, 15.2], 'paint_blue', False)
for x0, z0, x1, z1 in ((-15.6, 21.0, 15.6, 21.0), (-15.6, 21.0, -15.6, 35.6), (15.6, 21.0, 15.6, 35.6), (-4.0, 27.5, 4.0, 27.5), (-4.0, 27.5, -4.0, 35.6), (4.0, 27.5, 4.0, 35.6)):
    if abs(z1 - z0) < 1e-6:
        box('Court line', [(x0 + x1) / 2, .028, z0], [x1 - x0, .02, .2], 'paint_white', False)
    else:
        box('Court line', [x0, .028, (z0 + z1) / 2], [.2, .02, z1 - z0], 'paint_white', False)
item('bball_hoop', 0.0, 33.6, angle=180)
for x in (-13.0, -3.0, 3.0, 13.0):
    item('chain_fence', x, 20.5)
for s in (-1, 1):
    for z in (23.5, 29.5):
        item('chain_fence', s * 16.2, z, angle=90)
item('drink_vending', 26.2, 25.0, angle=-90); item('drink_vending', 26.2, 30.0, angle=-90)
item('plastic_stool', 21.0, 27.5); item('plastic_stool', 21.0, 29.5); item('waste_bin', 20.0, 34.6)
item('beer_crates', -24.0, 32.6); item('waste_bin', -26.4, 34.8)

# ------------------------------------------------------------------ light and atmosphere
for z in (-14.0, -5.0, 2.0):
    m()['special'].append(dict(kind='festoon', a=[-26.0, 9.0, z - 2.0], b=[26.0, 9.0, z + 2.0]))
for x, z in ((-14.0, -28.0), (-2.0, -28.0), (6.0, -28.0)):
    light([x, 8.6, z], 'fff0d6', 1.0, 11)
for x, z in ((-12.0, -28.0), (2.0, -30.0)):
    light([x, TOP + 4.0, z], 'ffd59a', .9, 12)
for x, z in ((-8.0, -10.0), (8.0, -10.0), (-14.0, -2.0), (10.0, -2.0)):
    light([x, 9.0, z], 'ffd59a', 1.0, 12)
light([-8.0, 9.0, -20.5], 'b46bff', 1.2, 10)
for x, z in ((-8.0, 28.0), (8.0, 28.0), (0.0, 33.0)):
    light([x, 9.0, z], 'dfe9ff', .9, 14)

m()['bomb_spawns'] = [[-8, 0, 31], [8, 0, 31], [-20, 0, 28], [20, 0, 22], [-8, 0, 14], [6, 0, 14], [-24, 0, -5], [4, 0, -6], [24, 0, -6],
                      [-14, 0, -24.5], [-1, 0, -25], [14, 0, -20]]

# ------------------------------------------------------------------ bot navigation
_sizes = _json.loads((ROOT / 'tools/module_sizes_v35.json').read_text(encoding='utf-8'))
_rects = []
for d in m()['modules']:
    s = _sizes.get(d['key'])
    if not s or s['col_max'][0] - s['col_min'][0] <= 0 or d.get('support_top'):
        continue
    lo, hi, sc = s['col_min'], s['col_max'], d.get('scale', 1)
    cx, cz = (lo[0] + hi[0]) / 2 * sc, (lo[2] + hi[2]) / 2 * sc
    q = _math.radians(d['angle'])
    _rects.append((d['pos'][0] + cx * _math.cos(q) + cz * _math.sin(q), d['pos'][2] - cx * _math.sin(q) + cz * _math.cos(q),
                   (hi[0] - lo[0]) / 2 * sc, (hi[2] - lo[2]) / 2 * sc, d['angle'], d['pos'][1] + lo[1] * sc, d['pos'][1] + hi[1] * sc))
for b in m()['boxes']:
    if b.get('solid', True):
        _rects.append((b['pos'][0], b['pos'][2], b['size'][0] / 2, b['size'][2] / 2, 0, b['pos'][1] - b['size'][1] / 2, b['pos'][1] + b['size'][1] / 2))


def _clear(x, z, y=0.0, pad=1.0):
    for cx, cz, hx, hz, a, base, top in _rects:
        if base > y + 2.5 or top < y + .3:          # only what a body standing at y would bump into (not the deck under it)
            continue
        q = _math.radians(a)
        dx, dz = x - cx, z - cz
        lx, lz = dx * _math.cos(q) - dz * _math.sin(q), dx * _math.sin(q) + dz * _math.cos(q)
        if abs(lx) < hx + pad and abs(lz) < hz + pad:
            return False
    return abs(x) < HX - 1.2 and abs(z) < HZ - 1.2


nodes = [[x, F, z] for x in range(-25, 26, 5) for z in range(-33, 34, 5) if _clear(x, z)]
nodes += [[x, F, z] for x, z in ((-25.0, -29.0), (-25.0, -20.0), (12.0, -27.0), (12.0, -20.0), (-12.0, -23.6), (0.0, -23.6), (-8.0, 21.0),
                                 (8.0, 21.0), (-18.0, 34.0), (18.0, 34.0), (-17.5, 27.0), (17.5, 27.0), (15.5, -16.6)) if _clear(x, z, 0, .7)]
roof = [[x, TOP + F, z] for x in (-20.0, -15.0, -10.0, -5.0, 0.0, 5.0, 8.5) for z in (-34.0, -30.0, -26.0, -23.4) if _clear(x, z, TOP, .8)]
nodes += roof
route(nodes, 'navnode')
route([[15.5, F, -16.6], [15.5, 3.4, -23.2], [15.5, 7.0, -28.7], [15.5, TOP + F, -34.6], [12.0, TOP + F, -35.0], [8.5, TOP + F, -34.0]], 'navstairs')
route([[-20.6, F, -20.4], [-20.6, TOP + F, -23.4]], 'navlink')

shot('overview', [44, 52, 62], [0, 2, 0]); shot('shop_front', [-6, 5, -8], [-8, 5, -26]); shot('inside', [8, 5, -24.5], [-14, 3, -32])
shot('terrace', [8, TOP + 5, -22], [-14, TOP + 1, -32]); shot('stair', [22, 6, -14], [15.5, 5, -27]); shot('seating', [20, 7, 4], [-6, 2, -12])
shot('road', [-24, 5, 17], [10, 2, 11]); shot('court', [-10, 8, 18], [0, 4, 32]); shot('alley', [-25, 4, -16], [-25, 3, -34])
shot('grills', [-6, 4.5, -12], [-12, 3, -19])
