# ============================================================ 雪地冰场 (除除冰 map) — V55
# 60 x 60, outdoors in a snowy valley. Three layers of 10 x 10 ice tiles (3.6 units, 90 cm a side)
# float above a frozen lake at 22 / 13 / 4; ice_mode.gd cracks a tile two seconds after it is
# stepped on or hit by a snowball. Below the bottom layer is the lake: falling under 1.5 is out.
# Snowbanks ring the lake with pines, a cabin, a snowman, rocks, a fence and lamps.
new('ice_field', 'winter', 64)
HX = HZ = 30
TOPS = [22.0, 13.0, 4.0]
TILE, COUNT = 3.6, 10
m()['size'] = [HX, HZ]
m()['start_y'] = TOPS[0]
m()['special'].append(dict(kind='ice_field', layers=TOPS, tile=TILE, count=COUNT, thick=.6, fall_y=TOPS[-1] - 2.5))
FIELD = TILE * COUNT / 2          # 18: the ice spans -18..18
BANK = FIELD + 4.2                # snowbanks start 4.2 out from the ice
# Snowbanks round the lake (top 1.0; anyone who lands on them is already out).
W = HX - .3
for x, z, sx, sz in [(0, (BANK + W) / 2, 2 * W, W - BANK), (0, -(BANK + W) / 2, 2 * W, W - BANK),
                     ((BANK + W) / 2, 0, W - BANK, 2 * BANK), (-(BANK + W) / 2, 0, W - BANK, 2 * BANK)]:
    box('Snow bank', [x, .5, z], [sx, 1.0, sz], 'snow')
    box('Bank rim', [x, 1.02, z], [sx - .4, .04, sz - .4], 'snow', False)
# Frozen pillars at the corners of the ice, rising past the top layer.
for sx in (-1, 1):
    for sz in (-1, 1):
        item('ice_pillar', sx * (FIELD + 2.2), sz * (FIELD + 2.2))
# Decor on the banks (y = 1).
Y = 1.0
for x, z in [(-26.5, -26.5), (-20.5, -27.0), (-12.0, -27.2), (6.0, -27.0), (14.5, -26.8), (26.6, -20.0),
             (27.0, -6.0), (26.8, 9.0), (26.4, 26.6), (-27.0, 15.0), (-26.8, 2.0), (-27.0, -12.0), (-8.0, 27.2), (-1.5, 27.0)]:
    item('snow_pine', x, z, y=Y)
item('log_cabin', 8.0, 26.0, y=Y, angle=180, scale=.6)
item('snowman', -18.0, 25.6, y=Y, angle=160)
item('snowman', 25.6, -12.5, y=Y, angle=-100)
for x, z, a in [(-24.0, 22.0, 30), (24.8, 2.0, 80), (-3.0, -25.6, 0), (-24.6, -4.0, 100), (9.0, -25.0, 200)]:
    item('snow_rock', x, z, y=Y, angle=a)
for x, z, a in [(-12.0, 25.4, 0), (25.4, 16.0, 90), (-25.4, -20.0, 90), (20.0, -25.4, 0)]:
    item('winter_fence', x, z, y=Y, angle=a)
for x, z in [(-27.5, 18.5), (23.5, -23.5), (-23.5, -23.5)]:
    item('winter_lamp', x, z, y=Y)
item('sled', -9.0, 24.0, y=Y, angle=25)
for x, z, a in [(0.0, 24.5, 0), (24.5, -2.0, 90), (-24.5, 8.0, 90), (-6.0, -24.6, 0)]:
    item('snow_drift', x, z, y=Y, angle=a)
light([0, 34, 0], 'e8f2ff', .8, 40)
light([0, 8, 0], '9fc8ff', .6, 26)
shot('overview', [40, 46, 52], [0, 10, 0]); shot('top_layer', [0, 25.0, 16], [0, 21, -10])
shot('under', [12, 9.5, 14], [0, 4, -6]); shot('banks', [-12, 26, -12], [16, 4, 22])
