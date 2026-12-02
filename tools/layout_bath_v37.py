# ============================================================ 奶蛙洗浴中心 (bath) — V37
# 52 x 62 (was 40 x 52). A Chinese 洗浴中心 built from the bath set (tools/mapkit_bath_v37.py)
# plus the bath-only V33 pieces (shower columns, wash basins, linen rack, laundry, mop bucket).
#   south      entrance (noren curtain), reception desk, slipper racks; 123 start line
#   centre     main warm pool with the laughing 奶蛙 fountain; hot pool (west), cold plunge (east)
#   west wall  shower stalls with stools;  north-west  scrub room (crouch under the beds)
#   north-east 汗蒸房 sauna (walk in, hide on the benches);  east  locker room
#   south-east rest lounge: recliners, massage chairs, tea station
new('frog_bathhouse', 'bath', 14)
m()['size'] = [26, 31]


def supply_route(x, z, angle=0):
    pts = []
    for a, y, b in [(-4.2, 1.0, 2.4), (-3.6, 2.0, 0.0), (-1.3, 3.0, -0.4), (1.0, 4.0, -1.2), (3.0, 4.0, -1.6)]:
        xx, zz = local(x, z, angle, a, b)
        pts.append([round(xx, 3), y, round(zz, 3)])
    route(pts)


# Pools (special: tiled bed, 1.3 coping, entry steps at both short ends) and the fountain.
for x, z, w, d in [(0, -6, 16, 10), (-13, 10, 9, 7), (12, 10, 7, 6)]:
    m()['special'].append(dict(kind='pool', pos=[x, 0, z], size=[w, d]))
item('frog_fountain', 0, -6.0, y=.18)
m()['special'].append(dict(kind='naifrog_statue', pos=[0, 2.58, -6.3], scale=1.6))
# Entrance and reception (south)
item('bath_reception', -13.5, 28.1, angle=180)
item('slipper_rack', 12.5, 29.6, angle=180); item('slipper_rack', 19.0, 29.6, angle=180)
item('bamboo_pot', -7.0, 29.8); item('bamboo_pot', 8.6, 29.6)
for x in (-2.4, -.8, .8, 2.4):
    box('Noren curtain', [x, 6.6, 30.82], [1.5, 2.8, .05], 'paint_blue', False)
box('Doorway', [0, 4.2, 30.86], [6.6, 8.4, .04], 'black', False)
box('Door frame', [0, 8.6, 30.8], [7.2, .5, .2], 'rosewood', False)
box('Entrance mat', [0, .02, 27.5], [8, .04, 4], 'sisal', False)
# Showers along the west wall: stalls with tiled partitions, drains and stools.
for z in (-16, -12, -8, -4):
    item('shower_column', -25.3, z, angle=90); item('bath_drain', -23.4, z)
    item('bath_stool', -22.4, z + .6, angle=90)
for z in (-18, -14, -10, -6, -2):
    box('Shower partition', [-24.2, 2.55, z], [3.2, 5.1, .24], 'tile')
item('wash_basin', -24.8, 3.0, angle=90); item('wash_basin', -24.8, 8.2, angle=90)
# Scrub room (north-west): beds to crouch under, half-height wall with two openings.
for z in (-28.2, -24.2):
    item('scrub_bed', -17.0, z)
box('Scrub room wall', [-11.2, 2.55, -24.8], [.24, 5.1, 7.0], 'tile')
item('mop_bucket', -24.5, -27.5, angle=30); item('laundry_basket', -24.6, -21.6)
# Sauna (north-east), door faces the hall.
item('sauna_room', 18.5, -24.5, angle=-90)
light([18.5, 6.0, -24.5], 'ff9a5a', 1.3, 9, shadow=False)
# Locker room (east): wall bank, a back-to-back island, benches between.
for z in (-14.0, -7.9, -1.8):
    item('bath_locker', 24.7, z, angle=-90)
item('bath_locker', 15.5, -8.0, angle=-90); item('bath_locker', 17.45, -8.0, angle=90)
item('bath_bench', 21.2, -8.0, angle=90); item('bath_bench', 11.6, -8.0, angle=90)
item('linen_rack', 13.0, -16.0, angle=0); item('towel_cart', 21.5, 5.8)
item('bath_supply_stand', 15.8, 1.2); supply_route(15.8, 1.2)
# Rest lounge (south-east)
for x in (9.0, 12.5, 16.0, 19.5):
    item('lounge_recliner', x, 19.0, angle=180)
item('tea_station', 24.7, 10.5, angle=-90)
item('massage_chair', 23.2, 17.0, angle=-90); item('massage_chair', 23.2, 21.5, angle=-90)
item('bath_screen', 4.6, 18.0, angle=90)
# Hot-pool side (south-west): second drop-off, towel cart, stools.
item('bath_supply_stand', -21.0, 19.5, angle=90); supply_route(-21.0, 19.5, 90)
item('towel_cart', -6.0, 18.0, angle=90)
# Middle of the hall (123 lane cover)
item('bamboo_pot', 3.8, 3.0); item('bamboo_pot', -11.0, 1.0)
item('bath_stool', 11.5, -3.6); item('bath_stool', -10.5, -10.5, angle=40); item('laundry_basket', 5.5, 23.5)
item('bath_screen', 0.5, -17.5, angle=0); item('bamboo_pot', -7.0, -21.0); item('bamboo_pot', 7.5, -20.0)
item('bath_drain', 0, 4.0); item('bath_drain', -13, 15.5); item('bath_drain', 12, 15)
# Tiled wet walls
box('Spa wet wall', [-25.71, 2.6, 0], [.12, 5.2, 61], 'tile', False)
box('Spa wet wall', [25.71, 2.6, 0], [.12, 5.2, 61], 'tile', False)
for z in [-30.71, 30.71]:
    box('Spa wet wall', [0, 2.6, z], [51.4, 5.2, .12], 'tile', False)
for x in (-13, 0, 13):
    for z in (-20, -6, 8, 22):
        light([x, 12.6, z], 'd9ecdc', 1.1, 16, shadow=(x, z) in [(0, -6), (13, -6)])
spot([0, 12.0, 4], [0, 1, -6], 'fff1d8', 2.0, 18, 40, shadow=False)
shot('overview', [44, 44, 52], [0, 2, 0]); shot('pool_scale', [-3, 2.4, 6], [0, 2.5, -6]); shot('sauna', [7.5, 4.0, -27.5], [18.5, 3, -24.5])
shot('locker_room', [9, 3.0, -1], [22, 3, -11]); shot('lounge', [3, 3.5, 10], [16, 2, 20]); shot('scrub_room', [-7, 2.6, -16], [-17, 1.5, -26])
shot('entrance', [0, 4, 14], [-13.5, 3, 28])
