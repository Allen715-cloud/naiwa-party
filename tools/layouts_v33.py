"""V33 editable map assembly. 4 game units = 1 real metre (see tools/mapkit_v33.py).

Every placed piece is an independent module; gameplay markers, routes and interactive
facilities keep the V29 contracts so the movement / interaction tests still apply.
Design rules for the chase:
  * every open area forms a loop (no dead-end corridors);
  * line-of-sight breakers (tarps, shelves, stacks) every ~6-8 units along lanes;
  * a table you can run under, and a stool -> seat -> table step you can jump up;
  * clutter sits on supports (floor, shelf, counter) and never interpenetrates.
"""
import json, math, random
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
random.seed(3312)
maps = {}
m = None


def new(key, theme, height=12):
    global m
    m = dict(theme=theme, height=height, modules=[], boxes=[], lights=[], spots=[], routes=[], special=[], shots=[])
    maps[key] = m


def item(key, x, z, y=0, angle=0, scale=1, name=None, **extra):
    d = dict(key=key, pos=[round(x, 3), round(y, 3), round(z, 3)], angle=angle, scale=scale, name=name or key, **extra)
    m['modules'].append(d)
    return d


def box(name, p, s, mat='plaster', solid=True, angle=0):
    m['boxes'].append(dict(name=name, pos=p, size=s, mat=mat, solid=solid, angle=angle))


def light(p, color='ffd5a3', energy=1.7, range=12, shadow=False):
    m['lights'].append(dict(pos=p, color=color, energy=energy, range=range, shadow=shadow))


def spot(p, at, color='ffd9a8', energy=4.0, range=10, angle=42, shadow=True):
    """Work light aimed at a surface (food, counters, a lane)."""
    m['spots'].append(dict(pos=p, at=at, color=color, energy=energy, range=range, angle=angle, shadow=shadow))


def route(points, kind='delivery'):
    m['routes'].append(dict(kind=kind, points=points))


def shot(name, p, at):
    m['shots'].append(dict(name=name, pos=p, at=at))


def local(x, z, angle, a, b):
    q = math.radians(angle)
    return x + a * math.cos(q) + b * math.sin(q), z - a * math.sin(q) + b * math.cos(q)


def cluster_table(x, z, angle=0, chairs=True):
    item('dining_table', x, z, angle=angle)
    item('table_setting', x, z, y=3, angle=angle, support_top=3, zone='table')
    for a, b, rot in [(-1.5, 2.5, 180), (1.35, 2.65, 190), (-1.1, -2.55, 0)]:
        xx, zz = local(x, z, angle, a, b)
        item('chair' if chairs else 'stool', xx, zz, angle=angle + rot)
    xx, zz = local(x, z, angle, -3.6, 1.7)
    item('step_stool', xx, zz, angle=angle + 8)


def destination_stack(x, z, angle=0):
    points = []
    for key, a, b, top in [('crate', -2.9, 2.9, .95), ('crate_double', -2.8, .8, 1.9), ('crate_triple', -.6, .8, 2.85), ('low_cabinet', 2.0, -1.7, 3.5)]:
        xx, zz = local(x, z, angle, a, b)
        item(key, xx, zz, angle=angle)
        points.append([xx, top, zz])
    ex, ez = local(x, z, angle, .7, -.7)
    points.insert(3, [ex, 3.5, ez])
    route(points)


def frog_badge(x, y, z, scale=1, angle=0):
    m['special'].append(dict(kind='frog_badge', pos=[x, y, z], scale=scale, angle=angle))


def litter(x, z, n=3, spread=1.5):
    for i in range(n):
        item('paper_pile', x + random.uniform(-spread, spread), z + random.uniform(-spread, spread), angle=random.uniform(0, 360))


# ============================================================ 小白客厅 (home)
new('xiaobai_living_room', 'home', 12)
item('sofa', -12, -10, angle=90); item('sofa', -4, -18, angle=0)
item('coffee_table', -6, -9, angle=12); item('book_stack', -7, -8, y=1.55, angle=12)
item('step_stool', -10, -6); item('stool', -11, -8)
cluster_table(7, 11, -12)
item('tv', 16, -10, angle=-90); item('low_cabinet', 16, -3, angle=-90)
route([[13.1, .95, 4.0], [14.6, 1.9, 2.8], [16, 2.85, 1.0], [16, 3.5, -.8], [14.1, 4.55, -3.8], [16.3, 5.65, -4.8], [14.1, 6.75, -6.5], [15.8, 7.35, -7.5]], 'climb')
item('crate', 13.1, 4); item('crate_double', 14.6, 2.8); item('crate_triple', 16, 1)
for i in range(3):
    xx = 14.1 if i % 2 == 0 else 16.3
    zz = [-3.8, -4.8, -6.5][i]
    box('Wall shelf', [xx, 4.43 + i * 1.1, zz], [1.8, .24, 1.6], 'wood')
    box('Shelf bracket', [xx, 4.1 + i * 1.1, zz - .72], [1.5, .65, .10], 'iron')
box('Shelf upright', [13.3, 3.6, -5.52], [.12, 7.2, .12], 'wood')
box('Shelf upright', [17.1, 3.6, -5.52], [.12, 7.2, .12], 'wood')
item('bookcase', -17, 5, angle=90, name='PaperParkour')
points = []
spots = [(-1.70, .75), (1.70, .75), (1.70, -.75), (-1.70, -.75)]  # matches the V34 bookcase
for i in range(7):
    x, z = local(-17, 5, 90, *spots[i % 4])
    points.append([x, .60 + i * 1.18, z])
route(points, 'paper')
m['special'].append(dict(kind='marker', name='PaperSpawn', pos=points[-1]))
item('fridge', 17, 18, angle=-90, scale=1.35, name='Refrigerator')
m['special'].append(dict(kind='marker', name='FridgeAnchor', pos=[17, 0, 18], angle=-90, scale=1.35))
m['special'].append(dict(kind='marker', name='TVSwitch', pos=[13.9, 1.4, -9]))
destination_stack(-16, 17, 90); item('planter', -15, -19, angle=35)
table_delivery = []
for a, b, y in [(-3.6, 1.7, .95), (-1.5, 2.5, 1.8), (-1.5, 1.1, 3.0), (0, 0, 3.0)]:
    xx, zz = local(7, 11, -12, a, b)
    table_delivery.append([xx, y, zz])
route(table_delivery)
item('bench', -5, 16, angle=22); item('book_stack', -7, 15); item('stool', -6, 13)
item('crate', 2, 1, angle=12); item('crate_double', -.2, -1, angle=-8)
item('divider', 3, -2, angle=-18); item('planter', 8, -17, angle=0)
box('Living rug', [-7, .018, -10], [13, .036, 10], 'cloth', False)
item('cushion', -6, -3, angle=15); item('book_stack', -4, -2, angle=-15)
box('Kitchen return', [13.5, 4.3, 7.2], [5.8, 8.6, .28], 'plaster')
box('Door lintel', [8.5, 7.7, 7.2], [4.2, 1.8, .28], 'cream')
item('coffee_table', 2, 4, angle=18); item('book_stack', 1.3, 4, y=1.55, angle=18)
# V33 clutter: toys and parcels make hiding spots and short cover between rooms.
item('toy_pile', -9, 1, angle=25); item('cardboard_box', -1, 9, angle=-20); item('box_stack', 4, -12, angle=10)
item('jar_shelf', 11, 21.5, angle=180); item('laundry_basket', -12, 12, angle=0); item('cable_spool', 10, -21, angle=90)
litter(-2, 6, 2); litter(9, -8, 2)
for x, z in [(-10, -10), (9, -9), (-6, 13), (12, 16)]:
    light([x, 10.8, z], 'ffd9ad', 1.45, 15, shadow=True)
light([-14, 3.5, 6], 'ffb873', .9, 7)          # reading lamp glow by the bookcase
shot('overview', [28, 29, 33], [0, 2, 0]); shot('cat_scale', [3, 1.6, 16], [7, 2.3, 10]); shot('paper_shelves', [-10, 5, 9], [-17, 5, 5])
shot('under_table', [2, .9, 15], [8, 1.4, 10])

# ============================================================ 曼巴烧烤摊 (market)
new('cat_night_market', 'market', 14)


def stall(x, z, a, variant):
    """Back (wall side): stock — sacks, ice chest, gas. Then prep counter + grill on the
    work line, an open staff aisle, and the serving counter facing the customer lane."""
    item('booth_canopy', x, z, angle=a, name='Stall_%d' % variant)
    for key, u, v, top in [('prep_counter', -3.0, -1.1, 3.5), ('grill', 3, -1.1, 3.455), ('serving_counter', .2, 3.15, 3.25)]:
        xx, zz = local(x, z, a, u, v)
        item(key, xx, zz, angle=a, name='%s_%d' % (key, variant))
        if key == 'prep_counter':
            px, pz = local(xx, zz, a, -.9, .1); item('prep_board', px, pz, y=top, angle=a, support_top=top, zone='prep')
            px, pz = local(xx, zz, a, 1.55, .25); item('food_' + str(variant), px, pz, y=top, angle=a, support_top=top, zone='prep', variant=variant, raw=True)
        elif key == 'grill':
            item('food_' + str(variant), xx, zz, y=top, angle=a, support_top=top, zone='cook', variant=variant)
        else:
            px, pz = local(xx, zz, a, -.75, .1); item('food_' + str(variant), px, pz, y=top, angle=a, support_top=top, zone='serve', variant=variant)
            px, pz = local(xx, zz, a, 1.35, -.2); item('plate_stack', px, pz, y=top, angle=a, support_top=top, zone='serve')
            px, pz = local(xx, zz, a, 1.55, .85); item('condiment_rack', px, pz, y=top, angle=a, support_top=top, zone='serve')
    # Stock behind the work line, against the wall.
    # Gaps of >= 1 unit between stock keep the service alley behind the stalls passable.
    for key, u, v, ang in [('sack_pile', -4.8, -4.75, 0), ('ice_chest', -0.6, -4.95, 0), ('gas_tank', 4.9, -5.15, 0), ('bucket', 2.9, -5.05, 0)]:
        xx, zz = local(x, z, a, u, v); item(key, xx, zz, angle=a + ang)
    xx, zz = local(x, z, a, 4.4, 3.6); item('waste_bin', xx, zz)
    xx, zz = local(x, z, a, -5.3, 2.9); item('stool_stack', xx, zz, angle=a + 12)
    # Lanterns under the canopy, work lights over the grill and the serving counter.
    for u in (-3.5, 3.5):
        xx, zz = local(x, z, a, u, 1.2); item('hanging_lantern', xx, zz, y=8.2, angle=a)
        light([xx, 7.6, zz], 'ff7a4a', .55, 5.5)
    gx, gz = local(x, z, a, 3, -1.1); hx, hz = local(x, z, a, 3, -.3)
    spot([hx, 8.6, hz], [gx, 3.5, gz], 'ffd09a', 5.0, 9, 40)
    sx, sz = local(x, z, a, .2, 3.15); tx, tz = local(x, z, a, .2, 2.4)
    spot([tx, 8.6, tz], [sx, 3.3, sz], 'ffe2bd', 4.2, 9, 46)
    px, pz = local(x, z, a, -3.0, -1.1); qx, qz = local(x, z, a, -3.0, -.4)
    spot([qx, 8.6, qz], [px, 3.5, pz], 'fff0d6', 3.2, 9, 40, shadow=False)


for args in [(-13.8, -13, 90, 0), (-13.8, 3, 90, 1), (13.8, -12, -90, 2), (13.8, 4, -90, 3), (-9.5, 19.0, 180, 4), (9.5, 19.0, 180, 5)]:
    stall(*args)
# Central eating floor: two loops around table islands, broken up by tarps and umbrellas.
for args in [(-3.5, -13, 12), (3.5, -5, -15), (-4, 3.5, 21), (3, 9.5, -8)]:
    cluster_table(*args, chairs=False)
item('umbrella', -1.5, -1.0, angle=15); item('umbrella', -3, 11.8, angle=3)
item('tarp_screen', 5.5, -15.5, angle=78); item('tarp_screen', -6.2, -4.5, angle=-70); item('tarp_screen', 6.5, 4.5, angle=95)
item('stool_stack', -.5, -18.5, angle=20); item('stool_stack', 2.4, 16.2, angle=-15)
item('waste_bin', -7.5, 10.5); item('cardboard_box', 5.5, -21.5, angle=12); item('box_stack', -6.5, -20.8, angle=-8)
item('tea_cooler', 17.6, -20.8, angle=-90, scale=1.25)
destination_stack(-10.6, -23.4, 0); destination_stack(10.2, -22.5, 0)
for z in [-18, -7, 5, 14]:
    m['special'].append(dict(kind='festoon', a=[-19, 10.5, z - 2], b=[19, 10.5, z + 2]))
for x, z in [(-8, -18), (8, -18), (-8, -7), (8, -7), (-8, 5), (8, 5), (0, 14)]:
    light([x, 9.6, z], 'ffd59a', .9, 11)
for x, z in [(-19.5, -13), (-19.5, 3), (19.5, -12), (19.5, 4)]:
    box('Service shutter', [x, 4.1, z], [.13, 3.5, 4.2], 'weathered_metal')
for x, z in [(-19.4, -21), (19.4, 13)]:
    item('pipe', x, z)
for x, z, a in [(-1, -9.5, 90), (9, 7.5, 0), (-4, 16.5, 0)]:
    item('drain', x, z, angle=a)
litter(0, -9, 3, 2.5); litter(-1, 7, 2, 2)
shot('overview', [27, 31, 33], [0, 2, 0]); shot('chase_lane', [0, 1.7, 21], [1, 3, -4]); shot('food_workflow', [-9, 7, -12], [-15, 3, -13]); shot('table_scale', [3, 1.6, 0], [3.5, 2.5, -5])
shot('stall_front', [-6.5, 2.4, -9.5], [-14, 3.4, -13]); shot('service_alley', [-17.5, 1.4, -4], [-18, 1.4, -20])

# ============================================================ 通宵网吧 (cafe)
new('night_cafe', 'cafe', 12)
for x, z, a in [(-11, -15, 0), (-5.5, -15, 0), (5.5, -17, 180), (11, -17, 180), (-13, -3, 90), (-13, 3, 90), (-3, -3, 0), (2.5, -3, 0), (11, 3, -90), (11, 9, -90), (-8, 14, 180), (-2.5, 14, 180)]:
    item('computer_desk', x, z, angle=a)
    xx, zz = local(x, z, a, 0, 3.15); item('office_chair', xx, zz, angle=a + 180 + random.uniform(-15, 15))
    xx, zz = local(x, z, a, -3.25, 2.7); item('step_stool', xx, zz, angle=a)
for x, z, a in [(-8.2, -18, 0), (8.2, -13.8, 0), (-16, 0, 90), (-.3, -6, 0), (14.2, 6, 90), (-5.2, 17.1, 0)]:
    item('divider', x, z, angle=a)
item('serving_counter', 13, 17, angle=12); item('tea_cooler', 17, 19, angle=-90, scale=1.2)
item('sofa', -15, 19, angle=0); item('coffee_table', -13, 15, angle=20)
item('locker', 18, -14, angle=-90); item('locker', 18, -9, angle=-90)
destination_stack(14, -21, 180); destination_stack(-17, -10.5, 90)
item('box_stack', 2.5, 21.5, angle=-12); item('cable_spool', -17.5, -21, angle=90); item('cardboard_box', 5, 9.5, angle=30)
item('stool_stack', 17.5, -3, angle=10); litter(0, 2, 3, 2.5); litter(-9, 8, 2)
for x, z in [(-8, -15), (8, -15), (-8, 0), (8, 5), (-8, 17), (12, 18)]:
    light([x, 10.4, z], 'cfe3dc', .9, 13, shadow=True)
for x in [-15, -5, 5, 15]:
    box('Ceiling conduit', [x, 11.5, 0], [.10, .1, 49], 'iron', False)
box('Reception return', [5.5, 2.5, 18.5], [.22, 5, 7], 'wood')
for x, z in [(-18, -18), (17, 15)]:
    item('waste_bin', x, z)
shot('overview', [27, 29, 32], [0, 2, 0]); shot('computer_scale', [-6, 1.65, -9], [-8, 3.5, -15]); shot('crossing', [4, 1.7, 16], [-2, 3, -3])

# ============================================================ 奶蛙洗浴中心 (bath)
new('frog_bathhouse', 'bath', 14)
for i, (x, z, w, d) in enumerate([(-10, -12, 12, 9), (10, -3, 12, 10), (-7, 9, 11, 10)]):
    m['special'].append(dict(kind='pool', pos=[x, 0, z], size=[w, d]))
    frog_badge(x, 5.8, -25.65, 1.0)
    item('bench', x, z + d / 2 + 2.7, angle=0)
    item('step_stool', x - 3.5, z + d / 2 + 2.6)
for x, z, a in [(0, -17, 90), (-1, -2, 90), (0, 14, 90), (12, 11, 0)]:
    box('Privacy wall', [x, 2.55, z], [6.5, 5.1, .24], 'tile', True, a)
    item('bench', x + 1.2, z - 2.0, angle=a)
for z in [-16, -11, -6]:
    item('locker', 18, z, angle=-90)
for z in [-10, -4, 2, 8]:
    item('shower_column', -19.3, z, angle=90); item('drain', -17.6, z, angle=90)
for z in [-6, 0]:
    item('linen_rack', -17, z, angle=90)
item('low_cabinet', 15, 17, angle=-90); item('linen_rack', 17, 11, angle=-90)
destination_stack(-15, 18, 90); destination_stack(13, -21, 180)
item('pipe', -18, -21); item('pipe', -16.8, -21)
box('Equipment enclosure', [-17, 3.1, -22], [5.8, 6.2, 3.0], 'steel')
item('laundry_basket', 4, 20.5); item('mop_bucket', -5, -21.5, angle=30); item('bucket', 2.5, -10); item('bucket', 1.5, -10.8)
item('laundry_basket', 17.5, 4.5); item('box_stack', 9, 21, angle=8)
for x, z in [(-10, -13), (11, -5), (-8, 9), (12, 16)]:
    light([x, 11.5, z], 'e2f0dc', 1.25, 15, shadow=True)
box('Spa wet wall', [-19.71, 2.6, 0], [.12, 5.2, 51], 'tile', False)
box('Spa wet wall', [19.71, 2.6, 0], [.12, 5.2, 51], 'tile', False)
for z in [-25.71, 25.71]:
    box('Spa wet wall', [0, 2.6, z], [39.4, 5.2, .12], 'tile', False)
shot('overview', [28, 32, 34], [0, 2, 0]); shot('pool_scale', [-1, 1.6, 18], [-7, 2.0, 9]); shot('wet_route', [6, 2, -12], [12, 1, -3])

# ============================================================ 奶蛙游乐园 (park)
new('naifrog_park', 'park', 22)
item('wheel', -10, -12, scale=1.7, angle=0)
item('carousel', 10, 10, scale=1.5, angle=0)
item('slide', 10, -12, scale=1.2, angle=0)
item('ticket_booth', -14, 16, angle=10); item('ticket_booth', -8, 16, angle=-10)
frog_badge(-14, 7.4, 18.1, .85, 10)
item('bench', -8, 2, angle=20); item('bench', 0, 7, angle=-50)
for x, z, a in [(-15, 6, 90), (0, -4, 25), (3, 18, 90), (17, -3, 90), (-3, -24, -15)]:
    item('planter', x, z, angle=a)
item('crate', -12, -8); item('crate_double', -10, -8); item('bench', -8, -7)
destination_stack(0, -20, 0); destination_stack(15, 3, -90)
for x, z in [(-17, 15), (0, 15), (17, 15), (-17, -5), (17, -18)]:
    box('Lamp post', [x, 5, z], [.13, 10, .13], 'iron')
    item('hanging_lantern', x + .7, z, y=9.0)
    light([x, 9.6, z], 'ffe0b0', 1.25, 14, shadow=(x, z) == (0, 15))
for x, z, a in [(2, 1, 25), (-7, 10, -15)]:
    cluster_table(x, z, a)
for x, z in [(-17, -23), (16, 20), (-17, 0), (17, 6)]:
    item('planter', x, z, angle=90)
    m['special'].append(dict(kind='tree', pos=[x, 2.35, z], scale=.75))
for z in [-22, -6, 10, 23]:
    box('Park border', [-19.65, 1.0, z], [.12, 2, 4], 'teal', False)
item('box_stack', -4, 21.5, angle=6); item('cardboard_box', 6.5, 21, angle=-25); item('stool_stack', 6.5, -2.5, angle=30)
item('bucket', -15.5, 12); item('sack_pile', 17, -10, angle=90); litter(2, -8, 3, 3); litter(-3, 12, 2)
shot('overview', [30, 29, 35], [0, 4, 0]); shot('wheel_scale', [-3, 1.7, -3], [-10, 7, -12]); shot('rides', [5, 1.7, 21], [10, 4, 10])

# ============================================================ 电玩城 (arcade)
new('arcade', 'arcade', 16)
for x, z, a in [(-15, -17, 25), (-9, -18, 0), (10, -17, -18), (15, -12, -90), (-16, 0, 90), (-15, 7, 80), (13, 14, 180), (7, 16, 180)]:
    item('cabinet', x, z, angle=a)
    xx, zz = local(x, z, a, 0, 3.7); item('stool', xx, zz, angle=a)
    xx, zz = local(x, z, a, -1.7, 3.5); item('step_stool', xx, zz, angle=a)
item('claw', -5, -7, angle=18); item('claw', 14, 0, angle=-90)
item('hockey', -4, 6, angle=14, name='LaunchTable'); item('hockey', 6, -8, angle=-12)
item('dance', -11, 17, angle=15); item('prize', 17, 20, angle=-90); item('prize', 17, -21, angle=-90)
item('serving_counter', 1, 18, angle=-12); item('tea_cooler', -18, 20, angle=90)
for a in [-3, 3]:
    x, z = local(-4, 6, 14, a, 0); item('launch', x, z, y=3.80, angle=14)
item('crate', -10, 9); item('crate_double', -8.5, 7.5); item('crate_triple', -8, 5)
destination_stack(-16, -9, 90); destination_stack(14, 8, -90)
item('box_stack', 3, -21.5, angle=4); item('cable_spool', -1, 22, angle=0); item('cardboard_box', 8.5, 7.5, angle=-18)
item('stool_stack', -18, -4, angle=15); litter(1, -1, 3, 3); litter(9, 18, 2)
for x, z, c in [(-10, -14, 'b8dde2'), (10, -12, 'ffd9b0'), (-10, 9, 'bad9e1'), (10, 12, 'ffdcb5'), (0, 0, 'dfe2d2')]:
    light([x, 13, z], c, 1.35, 16, shadow=(x, z) == (0, 0))
for x in [-17, 17]:
    box('Wall light rail', [x, 7, 0], [.13, .16, 47], 'teal', False)
for z in [-23, 23]:
    box('Acoustic panel', [0, 7.2, z], [12, 4, .20], 'cloth', False)
    for x in range(-5, 6):
        box('Acoustic rib', [x, 7.2, z + .14], [.065, 4, .08], 'wood', False)
shot('overview', [29, 33, 34], [0, 3, 0]); shot('giant_machines', [-1, 1.7, 18], [-8, 4.5, 7]); shot('launchers', [-2, 6, 13], [-4, 4, 6])

# ============================================================ 攀登顶峰 (summit)
new('climbing_summit', 'summit', 38)
paths = []
for lane, xbase in enumerate([-12, 0, 12]):
    points = []
    for i in range(29):
        y = .6 + i * 1.10; z = 20 - i * 1.45; x = xbase + math.sin(i * .85 + lane) * 1.45
        entry = item('padded_deck', x, z, y=y, angle=0, name='Lane%dLanding%02d' % (lane, i))
        if i in [6, 15, 23]:
            entry['moving'] = dict(travel=[.55, 0, .12], period=3.6 + lane * .15, phase=lane * .7)
        if i in [21, 27]:
            entry['sink'] = 2
        points.append([x, y, z])
        for dx in [-1.90, 1.90]:
            box('Frame upright', [x + dx, y / 2, z], [.18, y, .18], 'rust')
            box('Foot plate', [x + dx, .04, z], [.60, .08, .60], 'steel')
        box('Landing bearer', [x, y - .39, z], [3.94, .14, .34], 'rust')
    route(points, 'tide'); paths.append(points)
for i in [5, 11, 17, 23, 28]:
    for gap in range(2):
        p = paths[gap][i]; q = paths[gap + 1][i]
        for t in [.2, .4, .6, .8]:
            item('padded_deck', p[0] * (1 - t) + q[0] * t, p[2], y=p[1], name='Transfer')
        box('Transfer bearer', [(p[0] + q[0]) / 2, p[1] - .39, p[2]], [q[0] - p[0], .14, .34], 'rust')
    m['special'].append(dict(kind='sweeper', pos=[-6 if i % 2 else 6, paths[0][i][1], paths[0][i][2]], speed=(1 if i % 2 else -1) * (1.7 + i * .006)))
for x in [-15, -5, 5, 15]:
    item('foam_drum', x, 23, float_platform=True)
for x in [-19.2, 19.2]:
    for y in [5, 15, 25]:
        box('Climbing wall', [x, y, -2], [.25, 9, 39], 'foam')
        for j in range(16):
            z = -20 + j * 2.35
            for dy in [-3.5, -1.2, 1.2, 3.5]:
                box('Climbing hold', [x + (.22 if x < 0 else -.22), y + dy, z], [.34, .22, .42], 'orange', False)
for x in [-12, 0, 12]:
    for z in [-17, 0, 17]:
        light([x, 35, z], 'e2e9df', 1.8, 28, shadow=(x, z) == (0, 0))
for i in [0, 2]:
    route(paths[i][:8])
shot('overview', [34, 40, 43], [0, 15, 0]); shot('start_scale', [5, 1.7, 23], [0, 12, 2]); shot('upper_transfers', [18, 29, 3], [0, 26, -12])

path = ROOT / 'tools/map_layouts_v33.json'
path.write_text(json.dumps(maps, ensure_ascii=False, indent=2), encoding='utf-8')
print('LAYOUTS_V33', len(maps), sum(len(x['modules']) for x in maps.values()), sum(len(x['boxes']) for x in maps.values()))
