# ============================================================ 小白客厅 — V63 rebuild (传传爆 / 抢夺帽子)
# 48 x 64 (12 x 16 m), ceiling 16. Planned like a real Chinese flat's public space instead of the old
# empty hall with a 123 lane: balcony, living room, 博古架 divider, open kitchen, dining, 玄关.
#   north   balcony behind glass sliding doors (two open doors = a loop): washer, laundry, drying rack
#   living  L-sofa facing the CRT (remote on the coffee table: the TV and its V63 耄耋 egg), armchair;
#           zig-zag wall cat cubes up both ends of a wall catwalk over the TV (up, along, down)
#   east    the 博古架 (moon-gate shelf) against the wall - 耄耋's 手纸 egg, unchanged
#           (same shelf, tea stool, spiral and PaperSpawn, just moved)
#   west    open kitchen: counters (crouch under the wall cabinets), hob + range hood, island with bar
#           stools, the fridge (E opens it); dining table, chairs, sideboard
#   south   玄关: front door, shoe cabinet, 玄关柜 with a slat screen, parcels; cat corner with the cat
#           tree and a crouch-only cat tunnel; a work-from-home desk and staggered bookcase; a bookshelf;
#           a robot vacuum you can ride crossing the middle of the room
import json as _json, math as _math
new('xiaobai_living_room', 'home', 16)
HX, HZ = 24, 32
m()['size'] = [HX, HZ]
m()['wall_mat'] = 'paint_white'          # light modern walls (the V36 room had dark wallpaper)
m()['ambient'] = ['d8cdb8', .36]
F = .05
GZ = -24.8                       # balcony glass line
DOORS = [(-15.0, -10.0), (6.0, 11.0)]

# ------------------------------------------------------------------ balcony and its glass sliding doors
box('Balcony tiles', [0, .012, -28.4], [47.6, .02, 6.7], 'tile', False)
edges = [-23.8] + [v for d in DOORS for v in d] + [23.8]
for i in range(0, len(edges), 2):
    a, b = edges[i], edges[i + 1]
    box('Balcony glass', [(a + b) / 2, 8.0, GZ], [b - a, 16.0, .12], 'glass')
    n = max(1, int(round((b - a) / 3.0)))
    for k in range(n + 1):
        box('Glass mullion', [a + k * (b - a) / n, 8.0, GZ], [.16, 16.0, .2], 'iron', False)
for a, b in DOORS:
    box('Door transom', [(a + b) / 2, 12.8, GZ], [b - a, 6.4, .12], 'glass')
    box('Door head', [(a + b) / 2, 9.6, GZ], [b - a, .25, .25], 'iron', False)
    box('Door track', [(a + b) / 2, .03, GZ], [b - a, .06, .3], 'iron', False)
    box('Slid-open leaf', [b + 2.3, 4.8, GZ + .2], [4.8, 9.4, .06], 'glass', False)
    box('Leaf frame', [b + .1, 4.8, GZ + .2], [.12, 9.4, .12], 'iron', False)
for x in (-12, 0, 12):
    item('home_window', x, -31.72, y=7.6, angle=0)
for x in (-17.0, -8.0, 4.0, 13.0):
    item('curtain', x, -24.3, angle=0)
item('washing_machine', -21.0, -29.9)
item('home_laundry', -17.8, -30.3)
item('clothes_rack', -2.0, -28.4, angle=0)
item('balcony_cabinet', 21.4, -30.6)
item('cat_bed', 10.5, -30.3)                # the cat bed in the sun on the balcony
for x, z in ((16.0, -30.0), (2.5, -30.4), (-9.0, -30.0)):
    item('home_plant', x, z)

# ------------------------------------------------------------------ living room
item('tv', 22.45, -13.0, angle=-90)
box('TV feature wall', [23.74, 4.9, -13.0], [.06, 9.4, 9.2], 'marble', False)
box('Feature wall trim', [23.72, 9.7, -13.0], [.08, .2, 9.4], 'gold', False)
m()['special'].append(dict(kind='marker', name='TVSwitch', pos=[14.5, 2.6, -10.2]))   # the remote, at the table's corner
item('home_sofa', 8.0, -13.0, angle=90)
item('home_coffee_table', 15.6, -12.5, angle=90)
item('home_armchair', 15.2, -20.6, angle=0)
item('floor_lamp', 4.0, -21.6); item('home_side_table', 4.2, -5.6)
item('home_plant', 18.6, -18.6); item('home_plant', 18.4, -1.4)
box('Living rug', [13.5, .02, -12.5], [15.0, .04, 13.0], 'velvet', False)
# Wall cat cubes spiralling up at both ends of a catwalk that runs over the TV (top cube 9.1, catwalk 10.4).
item('wall_cat_steps', 23.8, -22.0, angle=-90)
item('wall_cat_steps_l', 23.8, -4.0, angle=-90)
box('Wall catwalk', [23.0, 10.1, -13.0], [1.6, .6, 14.0], 'oak')
box('Catwalk mat', [23.0, 10.415, -13.0], [1.4, .03, 13.8], 'sisal', False)
for z in (-19.0, -15.0, -11.0, -7.0):
    box('Catwalk bracket', [23.6, 9.4, z], [.3, .9, .12], 'iron', False)

# ------------------------------------------------------------------ the 博古架 and 耄耋's 手纸 spiral (unchanged, moved)
# Against the east wall (back to the wall, front to the room); the shelf, stool, spiral and paper keep
# their positions relative to the shelf. Module at angle -90 maps local (a, b) to (SX - b, SZ + a).
SX, SZ = 21.15, 11.0
item('moon_shelf', SX, SZ, angle=-90, name='PaperParkour')
item('tea_stool', SX - 3.6, SZ)
loc = lambda a, y, b: [round(SX - b, 3), y, round(SZ + a, 3)]
pts = [[SX - 3.6, 1.2, SZ], loc(0, 2.2, 1.3)]
for a, y, b in [(-2.2, 3.7, 1.3), (2.2, 5.2, 1.3), (2.2, 6.7, -1.3), (-2.2, 8.2, -1.3), (-2.2, 9.7, 1.3), (2.2, 11.2, 1.3)]:
    pts.append(loc(a, y, b))
route(pts, 'paper')
m()['special'].append(dict(kind='marker', name='PaperSpawn', pos=pts[-1]))

# ------------------------------------------------------------------ open kitchen
for z, k in ((-21.0, 'plain'), (-15.0, 'hob'), (-9.0, 'sink')):
    item('kitchen_counter_' + k, -22.6, z, angle=90)
for z in (-21.0, -9.0):
    item('wall_cabinet', -23.1, z, y=6.4, angle=90)
# The fridge shell's front is its local -x (furniture.gd's door is local +z): shell 180, door anchor 90.
item('fridge', -21.8, -2.6, angle=180, scale=1.35, name='Refrigerator')
m()['special'].append(dict(kind='marker', name='FridgeAnchor', pos=[-21.8, 0, -2.6], angle=90, scale=1.35))
item('kitchen_island', -13.0, -15.0, angle=90)
for z in (-18.0, -15.0, -12.0):
    item('bar_stool', -9.9, z)
box('Kitchen tiles', [-17.5, .014, -15.0], [12.6, .02, 18.6], 'tile', False)

# ------------------------------------------------------------------ dining
item('home_dining_table', -13.5, 5.5)
item('home_tableware', -13.5, 5.5, y=3.0, support_top=3.0, zone='table')
item('home_dining_chair', -13.5, 1.8, angle=0); item('home_dining_chair', -12.4, 9.6, angle=200)
item('home_dining_chair', -17.4, 6.2, angle=-90)
item('sideboard', -22.55, 4.6, angle=90)
box('Dining rug', [-13.5, .02, 5.5], [9.0, .04, 9.0], 'linen', False)

# ------------------------------------------------------------------ entrance (玄关)
item('home_door', 12.0, 31.6, angle=180)
item('entry_cabinet', 12.0, 24.5)
item('shoe_cabinet', 19.8, 30.9, angle=180); item('coat_rack', 6.0, 30.6)
item('home_parcel', 3.2, 27.2, angle=20)
box('Entrance runner', [12.0, .02, 28.2], [5.0, .04, 6.2], 'sisal', False)

# ------------------------------------------------------------------ south-west cat corner, reading corner, the middle
item('cat_tree', -16.5, 28.5)
item('cat_corner', -22.9, 29.0, angle=90)
# Work-from-home corner on the west wall: desk, swivel chair, the staggered bookcase (climbable to 7.7).
item('home_desk', -22.35, 14.5, angle=90); item('home_office_chair', -18.9, 14.5, angle=-90)
item('bookcase', -22.05, 22.6, angle=90)
item('cat_tunnel', -11.0, 23.2)
# Two bookshelves side by side against the south wall: a book wall behind the reading chair.
item('divider_shelf', -6.6, 30.95, angle=180); item('divider_shelf', -0.4, 30.95, angle=180)
item('home_armchair', 1.0, 22.0, angle=200); item('floor_lamp', -1.5, 25.0)
item('wall_art', 23.72, 22.0, y=9.0, angle=-90)
item('clothes_rack', 13.0, 15.5, angle=15)
item('home_pouf', 7.0, 3.0); item('home_pouf', -2.0, 7.5)
item('home_plant', 3.0, 18.0); item('home_plant', -18.6, 10.6)
# 扫地机器人 crossing the room (ride it).
item('robot_vacuum', 4.0, 11.5, moving=dict(travel=[8.5, 0, 0], period=14.0, phase=0.0))

# ------------------------------------------------------------------ light: daylight from the balcony, warm lamps inside
for x in (-12, 0, 12):
    spot([x, 10.5, -31.0], [x, 0, -16], 'dfe9ff', 2.4, 22, 45, shadow=False)
spot([12.0, 13.0, SZ], [SX, 7.0, SZ], 'ffe2c0', 2.4, 14, 40, shadow=False)
for x, z in ((13.0, -12.5), (-13.0, -15.0), (-13.5, 5.5), (4.0, 12.0), (12.0, 27.0), (-14.0, 26.0)):
    item('ceiling_lamp', x, z, y=16.0)
    light([x, 7.9, z], 'ffd9ad', 1.3, 15, shadow=(x, z) in [(13.0, -12.5), (-13.5, 5.5)])   # under 8: no extra fixture drawn
light([0, 7.9, -28.4], 'eaf2ff', 1.2, 20)
for x in (-16.0, 0.0, 16.0):
    light([x, 7.9, -20.5], 'f4f0e6', 1.0, 16)
light([12.0, 7.9, -1.0], 'ffe6c4', .9, 15); light([-6.0, 7.9, 24.0], 'ffe6c4', .9, 15)

m()['bomb_spawns'] = [[-8, 0, -22], [1.5, 0, -23.5], [14, 0, -5.5], [-8.5, 0, -3], [-18, 0, 12.5], [-2, 0, 14.5], [7, 0, 21],
                      [15, 0, 21], [-12, 0, 20], [7, 0, -27.5], [-13, 0, -28], [17, 0, -27.5]]

# ------------------------------------------------------------------ bot navigation: a 5-unit grid kept clear of furniture
_sizes = _json.loads((ROOT / 'tools/module_sizes_v35.json').read_text(encoding='utf-8'))
_rects = [(-21.8, -2.6, 2.2, 2.2, 0)]            # the legacy fridge has no size entry
for d in m()['modules']:
    s = _sizes.get(d['key'])
    if not s or d['pos'][1] > 2.5 or d.get('support_top') or s['col_max'][0] - s['col_min'][0] <= 0:
        continue
    lo, hi, sc = s['col_min'], s['col_max'], d.get('scale', 1)
    cx, cz = (lo[0] + hi[0]) / 2 * sc, (lo[2] + hi[2]) / 2 * sc
    q = _math.radians(d['angle'])
    _rects.append((d['pos'][0] + cx * _math.cos(q) + cz * _math.sin(q), d['pos'][2] - cx * _math.sin(q) + cz * _math.cos(q),
                   (hi[0] - lo[0]) / 2 * sc, (hi[2] - lo[2]) / 2 * sc, d['angle']))
for b in m()['boxes']:
    if b.get('solid', True) and b['pos'][1] - b['size'][1] / 2 < 2.5:
        _rects.append((b['pos'][0], b['pos'][2], b['size'][0] / 2, b['size'][2] / 2, 0))


def _clear(x, z, pad=1.0):
    for cx, cz, hx, hz, a in _rects:
        q = _math.radians(a)
        dx, dz = x - cx, z - cz
        lx, lz = dx * _math.cos(q) - dz * _math.sin(q), dx * _math.sin(q) + dz * _math.cos(q)
        if abs(lx) < hx + pad and abs(lz) < hz + pad:
            return False
    return abs(x) < HX - 1.2 and abs(z) < HZ - 1.2 and not (abs(z - 11.5) < 1.8 and -6.5 < x < 14.5)


nodes = [[x, F, z] for x in range(-21, 22, 5) for z in range(-30, 31, 5) if _clear(x, z)]
nodes += [[x, F, z] for x, z in ((-12.5, -26.6), (-12.5, -22.6), (8.5, -26.6), (8.5, -22.6), (2.5, -12.0), (-7.5, -2.0), (-7.5, -22.0),
                                 (2.5, -2.0), (2.5, -22.5), (20.8, -24.0), (20.8, -2.0), (-18.0, -12.0), (-6.5, 28.0), (17.0, 27.5), (7.0, 27.5))
          if _clear(x, z, .7)]
route(nodes, 'navnode')
# Wall cat cubes up, the catwalk over the TV, and the cubes down the other end (spots as in the kit:
# left-front, right-front, right-back, left-back; module at angle -90 maps local (x, z) to (23.8 - z, z0 + x)).
CAT_SPOTS = [(-1.0, 2.35), (1.0, 2.35), (1.0, .8), (-1.0, .8)]
steps_n = [[round(23.8 - CAT_SPOTS[k % 4][1], 2), round(1.3 * (k + 1), 2), -22.0 + CAT_SPOTS[k % 4][0]] for k in range(7)]
steps_s = [[round(23.8 - CAT_SPOTS[k % 4][1], 2), round(1.3 * (k + 1), 2), -4.0 - CAT_SPOTS[k % 4][0]] for k in range(7)]
walk = [[19.9, 0, -23.0]] + steps_n + [[23.0, 10.4, -18.8], [23.0, 10.4, -13.0], [23.0, 10.4, -7.2]] + steps_s[::-1] + [[19.9, 0, -4.0]]
route(walk, 'climb')                                   # real jumps, checked by maps_physics_v35
route([[x, y + F, z] for x, y, z in walk], 'navstairs')
shot('overview', [38, 44, 52], [0, 2, 0]); shot('living', [0, 7, 2], [19, 4, -15]); shot('kitchen', [-4, 8, -1], [-21, 4, -17])
shot('moon_shelf', [9, 7, 11], [21, 7, 11]); shot('balcony', [-2, 6, -19], [-12, 3, -30]); shot('entry', [3, 6, 14], [14, 4, 29])
shot('catwalk', [8, 12, 0], [23, 9, -15]); shot('dining', [-1, 7, 15], [-15, 3, 4]); shot('cat_corner', [-5, 5, 19], [-18, 3, 28])
shot('tv', [12, 4.5, -12.5], [22, 5, -13])
