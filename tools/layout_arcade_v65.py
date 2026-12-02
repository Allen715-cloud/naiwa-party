# ============================================================ 电玩城 — V65 rebuild (传传爆 / 谁是狙神 / 抢夺帽子)
# 56 x 72 (14 x 18 m), ceiling 16, planned like a real big-city 电玩城 instead of the old room of
# scattered machines - and every machine works (scripts/arcade.gd, press E at its button):
#   south   entrance: token machines (coins spill), 兑奖台 (plush prizes pop out), photo booths
#           (flash), coin pushers back to back (coins), an island of fighting cabinets (screens play)
#   west    two islands of claw machines back to back - the 娃娃机 aisles (prize balls fly out)
#   centre  the giant walk-in claw machine: the claw runs by itself, grabs someone inside and drops
#           them out of the prize chute; plush mounds inside to hide behind
#   east    racing simulators along the wall (seats jolt), the VR spinner (a ride)
#   north   sports corner: basketball lanes (balls roll down the lane), boxing machines (the bag
#           swings out), air hockey (the puck), dance stages (waves), whack-a-mole tables (moles
#           launch you)
#   all     neon jump pads, neon columns and benches as cover
# 谁是狙神: red at the entrance, blue at the sports corner.
import json as _json, math as _math
new('arcade', 'arcade', 16)
HX, HZ = 28, 36
m()['size'] = [HX, HZ]
F = .05

# ------------------------------------------------------------------ south: entrance
box('Entrance glass', [0, 4.8, 35.76], [10.0, 9.6, .06], 'glass', False)
box('Entrance arch', [0, 10.2, 35.7], [11.0, .8, .3], 'neon_pink', False)
for s in (-1, 1):
    box('Arch side', [s * 5.4, 5.0, 35.7], [.3, 10.0, .3], 'neon_cyan', False)
    item('token_machine', s * 8.0, 34.8, angle=180)
item('prize_counter', -21.5, 32.3, angle=180)
item('photo_booth', 15.5, 33.6, angle=180); item('photo_booth', 21.5, 33.6, angle=180)
item('coin_pusher', 0.0, 27.2); item('coin_pusher', 0.0, 22.8, angle=180)   # back to back, fronts outward
for x in (14.0, 16.8, 19.6):
    item('fight_cabinet', x, 25.0, angle=180); item('fight_cabinet', x, 27.4)
for x in (14.0, 19.6):
    item('arcade_stool', x, 21.6)

# ------------------------------------------------------------------ west: the claw machine aisles
for c in (-21.0, -10.5):
    for z in (6.0, 9.0, 12.0, 15.0, 18.0):
        item('claw_machine', c - 1.3, z, angle=-90); item('claw_machine', c + 1.3, z, angle=90)

# ------------------------------------------------------------------ centre: the giant claw machine
item('giant_crane', 6.0, 8.0)

# ------------------------------------------------------------------ east: racing and the VR spinner
for z in (3.5, 10.0, 16.5):
    item('racing_sim', 24.6, z, angle=-90)
item('vr_ride', 19.0, -8.0)

# ------------------------------------------------------------------ north: the sports corner
for x in (-24.5, -20.5, -16.5, -12.5):
    item('basketball_machine', x, -30.8)
item('boxing_machine', -7.5, -34.7); item('boxing_machine', -4.0, -34.7)
item('hockey_table', 3.0, -31.0); item('hockey_table', 3.0, -22.5)
item('dance_stage', 13.0, -31.0); item('dance_stage', 22.6, -31.0)
item('mole_table', -21.0, -17.5); item('mole_table', -12.5, -17.5)

# ------------------------------------------------------------------ cover and the jump pads
for x, z in ((-3.5, -4.0), (-24.0, -6.0), (10.2, -12.3)):   # V79: pads are wider (sloped rim), the third moved off the bench
    item('jump_pad', x, z)
for x, z in ((-6.0, 0.0), (-16.0, -8.0), (11.5, -18.0), (-3.0, 19.0), (14.0, 2.0)):
    item('neon_column', x, z)
for x, z, a in ((-12.0, -4.0, 0), (5.0, -14.0, 0), (-24.5, 23.5, 90)):
    item('arcade_bench', x, z, angle=a)
box('Carpet', [0, .02, 0], [55.4, .03, 71.4], 'carpet', False)
# Neon strips along the walls and over the aisles.
for s, c in ((-1, 'neon_pink'), (1, 'neon_cyan')):
    box('Wall neon', [s * 27.74, 11.0, 0], [.06, .2, 70.0], c, False)
    box('Wall neon', [s * 27.74, 2.2, 0], [.06, .12, 70.0], 'neon_purple', False)
for z, c in ((-24.0, 'neon_yellow'), (0.0, 'neon_pink'), (21.0, 'neon_cyan')):
    box('Ceiling neon', [0, 15.7, z], [52.0, .12, .2], c, False)

# ------------------------------------------------------------------ light: dark hall, machine glow
for x in (-16, 0, 16):
    for z in (-26, -12, 2, 16, 30):
        light([x, 14.5, z], 'c8c2e8', 1.0, 16, shadow=(x, z) in [(0, 2), (-16, 16)])
for x, z, c in [(-15.75, 12.0, 'ff4fd8'), (6.0, 8.0, 'ff7fd0'), (6.0, 8.0, '9a7bff'), (24.0, 10.0, '3fd7ff'), (16.8, 26.2, '6dff9a'),
                (-18.5, -29.0, 'ffb04f'), (17.8, -29.0, 'ff5fd0'), (3.0, -27.0, '4fffe1'), (-17.0, -17.5, 'ffd04f'), (19.0, -8.0, '9a7bff'),
                (-21.5, 30.5, 'ffd27a'), (18.5, 33.0, 'ff7fc8'), (0.0, 25.0, 'ffd04f')]:
    light([x, 6.5, z], c, 1.6, 12)

m()['bomb_spawns'] = [[-6, 0, 31], [6, 0, 31], [-16, 0, 26], [-15.75, 0, 12], [-25.3, 0, 12], [-5, 0, 12], [6, 0, 18], [24, 0, 24],
                      [20, 0, 6], [-6, 0, -26], [9, 0, -26.5], [-17, 0, -10]]

# ------------------------------------------------------------------ bot navigation: grid kept clear of machines, plus inside the giant claw machine
_sizes = _json.loads((ROOT / 'tools/module_sizes_v35.json').read_text(encoding='utf-8'))
_rects = []
for d in m()['modules']:
    s = _sizes.get(d['key'])
    if not s or d['pos'][1] > 2.5 or s['col_max'][0] - s['col_min'][0] <= 0:
        continue
    lo, hi, sc = s['col_min'], s['col_max'], d.get('scale', 1)
    cx, cz = (lo[0] + hi[0]) / 2 * sc, (lo[2] + hi[2]) / 2 * sc
    q = _math.radians(d['angle'])
    _rects.append((d['pos'][0] + cx * _math.cos(q) + cz * _math.sin(q), d['pos'][2] - cx * _math.sin(q) + cz * _math.cos(q),
                   (hi[0] - lo[0]) / 2 * sc, (hi[2] - lo[2]) / 2 * sc, d['angle']))
_rects.append((19.0, -8.0, 7.2, 7.2, 0))         # the VR ride (a composite, not in the size table)


def _clear(x, z, pad=1.0):
    for cx, cz, hx, hz, a in _rects:
        q = _math.radians(a)
        dx, dz = x - cx, z - cz
        lx, lz = dx * _math.cos(q) - dz * _math.sin(q), dx * _math.sin(q) + dz * _math.cos(q)
        if abs(lx) < hx + pad and abs(lz) < hz + pad:
            return False
    return abs(x) < HX - 1.2 and abs(z) < HZ - 1.2


nodes = [[x, F, z] for x in range(-25, 26, 5) for z in range(-33, 34, 5) if _clear(x, z)]
nodes += [[x, F, z] for x, z in ((-25.3, 4.0), (-25.3, 12.0), (-25.3, 20.5), (-15.75, 4.0), (-15.75, 12.0), (-15.75, 20.5), (-5.6, 4.0),
                                 (-5.6, 12.0), (-5.6, 20.5), (6.0, 16.5), (20.6, 3.5), (20.6, 10.0), (20.6, 16.5), (17.0, 21.0), (24.0, 26.0), (17.0, 30.3),
                                 (-1.5, -26.8), (9.6, -26.8), (18.6, -24.8), (-17, -22.6), (-8.5, -21.0), (-10.0, -30.0), (12.0, -4.0))
          if _clear(x, z, .7)]
nodes += [[6.0, F, 12.6], [3.0, F, 10.8], [8.6, F, 10.6], [6.0, F, 6.3], [2.6, F, 6.4]]    # inside the giant claw machine
route(nodes, 'navnode')

shot('overview', [44, 50, 60], [0, 2, 0]); shot('entrance', [0, 6, 33], [0, 4, 12]); shot('claw_aisles', [-15.75, 5, 23], [-15.75, 3, 4])
shot('giant_crane', [-2, 8, 20], [6, 4, 8]); shot('crane_inside', [6, 4, 14.5], [6, 2, 2]); shot('racing', [14, 5, 12], [24, 3, 10])
shot('sports', [-4, 7, -14], [-16, 4, -30]); shot('dance_hockey', [8, 6, -14], [14, 4, -30]); shot('moles', [-16.75, 8, -9], [-16.75, 3, -18])
shot('vr', [8, 7, 0], [19, 2, -8]); shot('fight_row', [8, 5, 20], [17, 4, 26])
