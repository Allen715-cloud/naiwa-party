# ============================================================ 彼岸参道 (木头人 map) — V58
# 48 x 88 (12 x 22 m), outdoors at night in the underworld. South: the ferry landing where everyone
# starts (z = 41). North: the half-sunken hall where the guardian sits on its seat (y 3.2, z -39) and
# watches the whole approach; the finish line is at the foot of the hall's steps (z -28.4).
#   z 13 .. 33    two tunnels of small vermilion torii (hide behind the pillars), open strip between
#   z -6 .. 12    red spider-lily field: three staggered rows of cover - meme stone statues, meme paper
#                 effigies, stone lanterns, grave markers
#   z -22 .. -8   the shallows (Sanzu): wading is slow; two stepping-stone paths (a hop between stones,
#                 a miss only drops you into the water); big rocks in the water are cover
#   z -28 .. -22  the great torii, then the finish line; black pools either side of the hall, where
#                 tentacles rise whenever the guardian turns (scripts/shrine.gd - decoration only)
# No imperial or militarist emblems anywhere (chrysanthemum crests, rising-sun flags and the like).
new('yomi_shrine', 'yomi', 64)
HX, HZ = 24, 44
m()['size'] = [HX, HZ]
m()['guardian_y'] = 3.2
m()['guardian_z'] = -39.0
m()['finish_z'] = -28.4
m()['redlight_style'] = 'shrine'
m()['mural_horizon'] = 12.0
m()['river'] = dict(z0=-22.0, z1=-8.0, bed_y=-1.2, water_y=-.85, bank=2.4)
BED = -1.2

# ------------------------------------------------------------------ ferry landing (start)
box('Landing deck', [0, .02, 40.5], [22.0, .04, 6.0], 'wood', False)
for x in range(-10, 11, 2):
    box('Deck seam', [x, .045, 40.5], [.05, .01, 6.0], 'black', False)
box('Mooring water', [-18.5, .016, 37.0], [5.6, .02, 12.0], 'black_water', False)
item('ferry_boat', -18.5, 37.0)
for x in (-11.5, 11.5):
    item('lantern_pole', x, 43.0)
for x, z in ((4.0, 37.0), (-8.0, 34.0), (14.0, 26.0), (-15.0, 15.0), (7.0, 6.5), (-3.0, -4.5), (18.0, -25.5), (-12.0, -26.0)):
    item('paper_money', x, z, angle=(x * 37) % 90)

# ------------------------------------------------------------------ 千本鸟居 tunnels
for s in (-1, 1):
    for z in (32.0, 26.0, 20.0, 14.0):          # V68: four a side (was eight) - the start was a wall of red
        item('torii_small', s * 8.0, z)
    for z in (30.0, 22.0, 14.0):
        item('stone_lantern', s * 17.0, z)
    for z in (26.0, 18.0):
        item('lily_patch', s * 20.5, z)
for z in (34.0, 22.0, 9.0, -3.0, -26.0):
    item('lantern_pole', -21.8, z); item('lantern_pole', 21.8, z)

# ------------------------------------------------------------------ spider-lily field and its cover
rows = [(9.5, [('grave_markers', -18), ('stone_lantern', -10), ('sun_statue', -3), ('paper_suit', 4), ('stone_lantern', 11), ('sun_statue', 18)]),
        (3.5, [('paper_robe', -14), ('stone_lantern', -6.5), ('grave_markers', .5), ('paper_robe', 7.5), ('stone_lantern', 15), ('paper_suit', 21)]),
        (-2.5, [('stone_lantern', -20), ('sun_statue', -11), ('paper_suit', -3.5), ('sun_statue', 5), ('grave_markers', 12.5), ('stone_lantern', 20)])]
for z, row in rows:
    for key, x in row:
        item(key, x, z)
for x, z in ((-21, 13), (-14, 6.5), (-7.5, 12), (0.5, 6.5), (7.5, 12), (14, 6.5), (-17, .5), (-8.5, .5), (1.5, -.5), (9.5, .5), (17, 1), (-15, -5.5), (-7, -5.5), (2.5, -5.8), (9, -5.5), (16.5, -5.5)):
    item('lily_patch', x, z)

# ------------------------------------------------------------------ the shallows
for s in (-1, 1):
    for x, z in ((9.0, -11.6), (10.2, -15.2), (9.0, -18.8)):
        item('step_stone', s * x, z, y=BED)
for x, z, a in ((-3.0, -15.0, 20), (3.5, -12.5, -40), (2.0, -18.6, 110), (-17.0, -14.0, 70), (17.0, -16.0, -20), (-21.0, -19.0, 0), (21.0, -11.5, 45)):
    item('river_rock', x, z, y=BED, angle=a)

# ------------------------------------------------------------------ great torii, finish, the hall
item('torii_great', 0.0, -25.0)
for x in (-10.0, 10.0):
    item('stone_lantern', x, -25.6)
for x in (-20.0, -12.0, 12.0, 20.0):
    item('stone_fence', x, -30.2)
item('shrine_hall', 0.0, -38.0, name='ShrineHall')
for x in (-17.5, 17.5):
    box('Black pool', [x, .015, -37.0], [12.5, .02, 13.4], 'black_water', False)

# ------------------------------------------------------------------ light
light([0, 7.0, 39.0], 'ffb070', .9, 16)
for s in (-1, 1):
    for z in (28.0, 18.0):
        light([s * 8.0, 8.5, z], 'ff8a50', .9, 13)
light([-10, 6.0, 5.0], 'ff6a5a', .7, 15); light([10, 6.0, 2.0], 'ff6a5a', .7, 15)
light([0, 6.0, -15.0], '6fd6c8', .6, 18)
light([0, 9.0, -31.0], 'ffb070', 1.1, 16, shadow=True)
light([0, 10.0, -39.0], 'ffd9a0', .8, 10)
shot('overview', [34, 40, 50], [0, 0, -2]); shot('start_eye', [0, 2.4, 43], [0, 2.0, 20])
shot('torii', [8, 2.6, 34.5], [8, 3.0, 12]); shot('field', [-12, 6, 15], [4, 1.5, -2])
shot('figures', [0, 3.2, 14], [0, 2.2, 3]); shot('river', [-14, 5, -4], [4, -1, -18])
shot('shrine', [0, 6, -20], [0, 7, -40]); shot('guardian_view', [0, 8.3, -36.6], [0, 1, 20])
