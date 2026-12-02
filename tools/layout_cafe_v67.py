# ============================================================ 通宵网吧 — V67 rebuild (谁是狙神)
# 56 x 72 (14 x 18 m), ceiling 12, a real all-night 网咖 floor planned for the team shooter instead of the old
# open hall: two ends, three lanes, lots of cover, no line of sight from spawn to spawn.
#   south   lobby (red team): glass entrance, the cashier counter with snacks, the drinks fridge
#           (drinkable), waiting sofas; a partition with three doorways into the hall
#   middle  the PC hall: three blocks of back-to-back PC rows each side of a centre aisle with columns
#           (crouch under the desks to cross a row)
#   west    the 包间 corridor: four private rooms off a narrow corridor, a door half way into the hall
#   east    the smoking room (glass, one door), the toilets corridor with vending machines and sofas,
#           two doorways into the hall
#   north   the 电竞区 (blue team): stage and big screen, two five-seat team desks, the server corner;
#           a partition with three doorways, mirroring the lobby
import json as _json, math as _math
new('night_cafe', 'cafe', 12)
HX, HZ = 28, 36
m()['size'] = [HX, HZ]
F = .05
WH = 12.0


def wall(name, x0, z0, x1, z1, gaps=(), mat='paint_dark', h=WH):
    horiz = abs(z1 - z0) < 1e-6
    a, b = (x0, x1) if horiz else (z0, z1)
    edges = [a] + [v for g in gaps for v in g] + [b]
    for i in range(0, len(edges), 2):
        s, e = edges[i], edges[i + 1]
        if e - s < .05:
            continue
        if horiz:
            box(name, [(s + e) / 2, h / 2, z0], [e - s, h, .3], mat)
        else:
            box(name, [x0, h / 2, (s + e) / 2], [.3, h, e - s], mat)


# ------------------------------------------------------------------ partitions: lobby | hall | esports, corridor | hall | east lane
for z in (22.5, -22.5):
    wall('Partition', -16.85, z, 16.85, z, gaps=[(-10.0, -6.0), (-2.0, 2.0), (6.0, 10.0)])
wall('Corridor wall', -17.0, -22.65, -17.0, 22.65, gaps=[(-3.0, 3.0)])
wall('East partition', 17.0, -22.65, 17.0, 22.65, gaps=[(-14.0, -10.0), (10.0, 14.0)])
for x0, x1, z in ((-16.85, 16.85, 22.35), (-16.85, 16.85, -22.35)):
    box('Partition neon', [0, 9.0, z], [x1 - x0, .12, .06], 'neon_cyan', False)

# ------------------------------------------------------------------ south: the lobby (red)
box('Glass doors', [8.0, 4.2, 35.76], [7.0, 8.4, .06], 'glass', False)
box('Door frame', [8.0, 8.6, 35.7], [7.6, .4, .2], 'black', False)
box('Door mat', [8.0, .02, 33.6], [7.0, .04, 3.0], 'carpet', False)
item('netcafe_counter', -6.0, 29.0)
item('snack_shelf', -6.0, 23.6)
item('drink_fridge', -17.5, 34.6, angle=180)
item('water_dispenser', -21.5, 34.8)
item('cafe_sofa', 14.5, 34.4, angle=180); item('cafe_sofa', 21.5, 34.4, angle=180)
item('rollup_banner', 2.5, 34.8, angle=180); item('netcafe_bin', -1.5, 34.6)
item('cafe_plant', -26.2, 24.6); item('cafe_plant', 26.2, 24.6)

# ------------------------------------------------------------------ the PC hall
r_chairs = (-8, 6, -4, 10, 0, -10, 5, -6, 8, -3, 4, -9)
k = 0
for z0 in (14.0, 0.0, -14.0):
    for x in (-12.8, -9.6, -6.4, 6.4, 9.6, 12.8):
        item('pc_station', x, z0 - 1.33, angle=180); item('gaming_chair', x + .3, z0 - 4.6, angle=r_chairs[k % 12])
        item('pc_station', x, z0 + 1.33, angle=0); item('gaming_chair', x + .3, z0 + 4.6, angle=180 + r_chairs[(k + 5) % 12])
        k += 1
for z in (7.0, 0.0, -7.0):
    item('cafe_column', 0.0, z)
box('Hall carpet', [0, .015, 0], [33.4, .02, 44.6], 'carpet', False)

# ------------------------------------------------------------------ west: the private-room corridor
for z in (-15.0, -6.0, 6.0, 15.0):
    item('private_booth', -24.6, z, angle=90)
box('Corridor runner', [-19.2, .02, 0], [3.6, .03, 44.6], 'carpet', False)
# Two roll-up banners across the corridor, staggered, so it isn't one long sniper line.
item('rollup_banner', -20.2, 10.5); item('rollup_banner', -18.35, -10.5)
for z in (-19.5, -10.5, -1.5, 10.5, 19.5):
    light([-19.2, 7.5, z], 'b07bff', .9, 8)

# ------------------------------------------------------------------ east: smoking room, toilets corridor, lounge
for x0, z0, x1, z1, gaps in ((20.15, 3.0, 27.8, 3.0, ()), (20.15, 13.0, 27.8, 13.0, ()), (20.0, 2.85, 20.0, 13.15, [(6.0, 9.0)])):
    wall('Smoking glass', x0, z0, x1, z1, gaps=gaps, mat='glass', h=9.0)
box('Smoking room sign', [20.0, 9.4, 7.5], [.1, .6, 3.0], 'neon_green', False)
item('ashtray_stand', 22.6, 5.6); item('ashtray_stand', 22.6, 10.8)
item('air_purifier', 26.8, 4.4)
item('cafe_sofa', 26.3, 9.0, angle=-90)
for z, c in ((-3.0, 'paint_blue'), (-7.0, 'paint_pink')):
    box('Toilet door', [27.74, 3.8, z], [.08, 7.6, 3.0], 'oak', False)
    box('Toilet sign', [27.70, 8.4, z], [.06, .9, .9], c, False)
box('Toilet corridor floor', [23.5, .02, -5.0], [8.4, .03, 8.0], 'tile', False)
item('vending_machine', 26.4, -15.0, angle=-90); item('vending_machine', 26.4, -19.0, angle=-90)
item('cafe_sofa', 21.0, -3.0, angle=90)
item('cafe_plant', 20.0, -11.5); item('netcafe_bin', 19.0, 18.5); item('cafe_plant', 25.6, 18.5)

# ------------------------------------------------------------------ north: the esports area (blue)
item('esports_stage', 0.0, -32.75)
item('esports_desk5', -14.0, -27.5); item('esports_desk5', 14.0, -27.5)
item('server_rack', -26.6, -33.6, angle=90); item('server_rack', -26.6, -31.0, angle=90)
item('locker', 26.6, -33.0, angle=-90); item('locker', 26.6, -29.2, angle=-90)
item('cafe_plant', -26.2, -24.8); item('cafe_plant', 26.2, -24.8)

# ------------------------------------------------------------------ light: dim blue panels, screen glow, RGB
for x in (-10.0, 10.0):
    for z in (-14.0, 0.0, 14.0):
        light([x, 10.6, z], 'b9d4e6', 1.0, 14, shadow=(x, z) in [(-10.0, 0.0), (10.0, 14.0)])
for x, z, c in [(0.0, 28.0, 'ffd27a'), (-14.0, 30.0, 'ffd27a'), (16.0, 30.0, 'ff9fd8'), (23.5, 8.0, 'a8ffcf'), (23.5, -6.0, 'dfe9ff'),
                (23.5, -16.0, '5fd8ff'), (0.0, -28.0, 'ff5fd0'), (-14.0, -27.0, '5fffe1'), (14.0, -27.0, 'ffb04f'), (-24.0, -32.0, '5fffa0'),
                (0.0, 0.0, '9a7bff')]:
    light([x, 6.0, z], c, 1.2, 11)
spot([0.0, 10.5, -22.0], [0.0, 5.0, -33.0], 'ffe2f6', 2.0, 16, 40, shadow=False)

m()['bomb_spawns'] = [[-12, 0, 31], [12, 0, 31], [-19, 0, 18], [19, 0, 16], [0, 0, 3.5], [-15, 0, 7], [15, 0, -7], [-19, 0, -18], [19, 0, -12],
                      [-12, 0, -32], [12, 0, -32], [0, 0, -20]]

# ------------------------------------------------------------------ bot navigation
_sizes = _json.loads((ROOT / 'tools/module_sizes_v35.json').read_text(encoding='utf-8'))
_rects = []
for d in m()['modules']:
    s = _sizes.get(d['key'])
    if not s or s['col_max'][0] - s['col_min'][0] <= 0:
        continue
    lo, hi, sc = s['col_min'], s['col_max'], d.get('scale', 1)
    cx, cz = (lo[0] + hi[0]) / 2 * sc, (lo[2] + hi[2]) / 2 * sc
    q = _math.radians(d['angle'])
    _rects.append((d['pos'][0] + cx * _math.cos(q) + cz * _math.sin(q), d['pos'][2] - cx * _math.sin(q) + cz * _math.cos(q),
                   (hi[0] - lo[0]) / 2 * sc, (hi[2] - lo[2]) / 2 * sc, d['angle']))
for b in m()['boxes']:
    if b.get('solid', True):
        _rects.append((b['pos'][0], b['pos'][2], b['size'][0] / 2, b['size'][2] / 2, 0))


def _clear(x, z, pad=1.0):
    for cx, cz, hx, hz, a in _rects:
        q = _math.radians(a)
        dx, dz = x - cx, z - cz
        lx, lz = dx * _math.cos(q) - dz * _math.sin(q), dx * _math.sin(q) + dz * _math.cos(q)
        if abs(lx) < hx + pad and abs(lz) < hz + pad:
            return False
    return abs(x) < HX - 1.2 and abs(z) < HZ - 1.2


nodes = [[x, F, z] for x in range(-25, 26, 5) for z in range(-33, 34, 5) if _clear(x, z)]
nodes += [[x, F, z] for x, z in ((-19.2, -20.0), (-20.3, -10.5), (-19.2, 0.0), (-18.3, 10.5), (-19.2, 20.0), (-14.0, 0.0), (-24.6, -15.0), (-24.6, -6.0),
                                 (-24.6, 6.0), (-24.6, 15.0), (18.5, -20.0), (18.5, -12.0), (18.5, 0.0), (18.5, 12.0), (18.5, 20.0), (14.0, -12.0),
                                 (14.0, 12.0), (23.5, 8.0), (23.5, -6.0), (23.5, -12.0), (-8.0, 22.5), (0.0, 22.5), (8.0, 22.5), (-8.0, -22.5),
                                 (0.0, -22.5), (8.0, -22.5), (0.0, 18.0), (0.0, -18.0), (-15.6, 7.0), (15.6, -7.0), (-15.6, -7.0), (15.6, 7.0),
                                 (2.9, 0.0), (-2.9, 0.0), (-3.0, 10.5), (3.0, -10.5), (18.5, 7.5), (20.6, 7.5), (15.6, 12.0), (15.6, -12.0), (-15.6, 12.0), (-15.6, -12.0),
                                 (15.6, 20.6), (-15.6, 20.6), (15.6, -20.6), (-15.6, -20.6))
          if _clear(x, z, .6)]
route(nodes, 'navnode')

shot('overview', [44, 50, 60], [0, 2, 0]); shot('lobby', [14, 6, 32], [-8, 3, 26]); shot('hall', [0, 6, 21], [0, 3, -12])
shot('rows', [-4.8, 3.5, 7.0], [-14, 3, 7.0]); shot('corridor', [-19.2, 4, 22], [-19.2, 3, -12]); shot('booth', [-19, 4, 9], [-26, 2.5, 6])
shot('smoking', [18.5, 5, 0], [24, 3, 9]); shot('toilets', [18.5, 5, -19], [24, 3, -5]); shot('esports', [0, 6, -20], [0, 5, -34])
shot('team_desk', [-4, 5, -21], [-14, 3, -27])
