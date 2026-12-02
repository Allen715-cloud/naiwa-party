# ============================================================ 冰湖广场 (除除冰 map) — V56
# 84 x 84, outdoors on a frozen lake. One big octagonal layer of ice tiles (18 x 18 of 3.6 units with
# the corners bevelled off, 260 tiles) 1.5 m above the lake; ice_mode.gd cracks tiles in waves that
# give way 2.5 s later. Below 3.5 is out. Snowbanks with a pine wood, two cabins, snowmen, fences
# and a ring of lamps all round.
new('ice_plaza', 'winter', 64)
HX = HZ = 42
TOP = 6.0
TILE, COUNT, CUT = 3.6, 18, 4
m()['size'] = [HX, HZ]
m()['start_y'] = TOP
m()['mural_horizon'] = 10.0
m()['special'].append(dict(kind='ice_field', layers=[TOP], tile=TILE, count=COUNT, cut=CUT, thick=.6, fall_y=TOP - 2.5))
FIELD = TILE * COUNT / 2          # 32.4
BANK = FIELD + 3.6                # 36: snowbanks start here
W = HX - .3
for x, z, sx, sz in [(0, (BANK + W) / 2, 2 * W, W - BANK), (0, -(BANK + W) / 2, 2 * W, W - BANK),
                     ((BANK + W) / 2, 0, W - BANK, 2 * BANK), (-(BANK + W) / 2, 0, W - BANK, 2 * BANK)]:
    box('Snow bank', [x, .5, z], [sx, 1.0, sz], 'snow')
    box('Bank rim', [x, 1.02, z], [sx - .4, .04, sz - .4], 'snow', False)
# The bevelled corners of the ice leave open lake; snow drifts and rocks sit out there on the banks.
Y = 1.0
for x, z in [(-38.5, -38.5), (-30.0, -39.0), (-18.0, -39.2), (-6.0, -39.0), (8.0, -39.2), (22.0, -38.8), (38.6, -30.0),
             (39.0, -16.0), (38.8, 2.0), (39.0, 30.0), (38.4, 38.6), (-39.0, 24.0), (-38.8, 8.0), (-39.0, -10.0), (-39.0, -24.0),
             (-26.0, 39.2), (-12.0, 39.0), (30.0, 39.0)]:
    item('snow_pine', x, z, y=Y)
item('log_cabin', 8.0, 38.6, y=Y, angle=180, scale=.55)
item('log_cabin', -38.6, 38.0, y=Y, angle=135, scale=.5)
item('snowman', -32.0, 37.6, y=Y, angle=160)
item('snowman', 37.6, -22.0, y=Y, angle=-100)
item('snowman', 20.0, -37.6, y=Y, angle=20)
for x, z, a in [(-37.6, 16.0, 30), (37.4, 10.0, 80), (5.0, -38.6, 0), (-36.8, -32.0, 100), (14.0, -37.4, 200), (34.0, 36.6, 45)]:
    item('snow_rock', x, z, y=Y, angle=a)
for x, z, a in [(-18.0, 37.2, 0), (37.2, 20.0, 90), (-37.2, -18.0, 90), (28.0, -37.2, 0), (20.0, 37.2, 0)]:
    item('winter_fence', x, z, y=Y, angle=a)
for x, z in [(-36.8, 0.0), (36.8, 0.0), (0.0, 36.8), (0.0, -36.8), (-36.8, -36.8), (36.8, -36.8), (36.8, 36.8), (-26.0, -36.8)]:
    item('winter_lamp', x, z, y=Y)
item('sled', -6.0, 38.0, y=Y, angle=25); item('sled', 38.0, -6.0, y=Y, angle=-70)
for x, z, a in [(-24.0, -38.0, 0), (38.0, 26.0, 90), (-38.0, -4.0, 90), (26.0, -38.4, 0), (-30.0, 30.0, 45), (30.0, -30.0, 45)]:
    item('snow_drift', x, z, y=Y, angle=a)
light([0, 30, 0], 'e8f2ff', .9, 60)
light([0, 2, 0], '9fc8ff', .7, 40)
shot('overview', [56, 52, 64], [0, 4, 0]); shot('field_eye', [0, 9.0, 26], [0, 6, -10])
shot('corner', [-30, 12, -30], [0, 5, 0]); shot('banks', [-20, 14, 20], [30, 2, 38])
