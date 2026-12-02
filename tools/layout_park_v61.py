# ============================================================ 奶蛙游乐园 — V61 rebuild (传传爆 / 谁是狙神 / 抢夺帽子)
# 72 x 88 (18 x 22 m), outdoors. Planned like a real theme park round a central lagoon, mirrored north /
# south so 谁是狙神 is fair (red team at the main gate, blue team at the frog castle).
#   centre  lagoon (wading is slow; ramps out at four corners), an island with the laughing 奶蛙 on the
#           fountain, four humped bridges, rocks in the water
#   south   main gate plaza, ticket booths, carts, a viewing terrace (rail toward the lagoon)
#   north   frog castle backdrop, viewing terrace, food court
#   west    bumper cars (drivable, explode after 4 crashes - kept as the user asked), mirror maze, pirate ship
#   east    ferris wheel, carousel, log-flume tower (stairs up, flume shoots you into the lagoon), teacups
#   strips  slide tower, prize stand, picnic tables, hedges, carts between the lands and the lagoon
new('naifrog_park', 'park', 22)
HX, HZ = 36, 44
m()['size'] = [HX, HZ]
B = -1.4
F, BF = .05, B + .05
m()['pits'] = [dict(name='Lagoon', x0=-15, x1=15, z0=-15, z1=15, bed=B, water=-.3, edge='sandstone', wall='stone_grey')]
m()['bomb_spawns'] = [[-12, 0, -18], [-4, 0, -18], [4, 0, -18], [12, 0, -18], [-12, 0, 18], [-4, 0, 18], [4, 0, 18], [12, 0, 18],
                      [-14, 0, -36], [14, 0, -36], [-14, 0, 36], [14, 0, 36]]

# ------------------------------------------------------------------ lagoon, island, bridges
box('Island', [0, -.7, 0], [10, 1.4, 10], 'grass')
box('Island rim', [0, .02, 0], [10.4, .04, 10.4], 'sandstone', False)
item('frog_fountain', 0, 0)
m()['special'].append(dict(kind='naifrog_statue', pos=[0, 2.4, -.3], scale=2.0, angle=45, spout=dict(reach=7.6, water_y=-.3)))  # V68: pours into the lagoon between two bridges
for x, z in ((-3.6, -3.6), (3.6, -3.6), (-3.6, 3.6), (3.6, 3.6)):
    item('flower_bed', x, z, angle=45 if x * z > 0 else -45, scale=.6)
item('arch_bridge', 0, -10.0); item('arch_bridge', 0, 10.0, angle=180)
item('arch_bridge', -10.0, 0, angle=90); item('arch_bridge', 10.0, 0, angle=90)
ROCKS = ((-12.3, -7.2, 20), (12.3, -7.2, 160), (-12.3, 7.2, 200), (12.3, 7.2, 340))
for x, z, a in ROCKS:
    item('lake_rock', x, z, y=B, angle=a, scale=1.2)
for s in (-1, 1):
    item('pool_ramp', s * 11.0, -12.6, y=B, angle=180)
    item('pool_ramp', s * 11.0, 12.6, y=B)

# ------------------------------------------------------------------ ground: lawns either side, a promenade round the lagoon, the avenues
for s in (-1, 1):
    box('Lawn', [s * 26.0, .012, 0], [19.6, .02, 70.0], 'grass', False)
    box('Promenade', [s * 16.6, .016, 0], [3.2, .02, 36.4], 'sandstone', False)
    box('Promenade', [0, .016, s * 16.6], [30.0, .02, 3.2], 'sandstone', False)
    box('Avenue', [0, .014, s * 24.5], [6.0, .02, 12.6], 'paint_red', False)

# ------------------------------------------------------------------ south: main gate plaza (red)
box('Entrance paving', [0, .02, 37.0], [30, .04, 13.6], 'concrete', False)
item('park_gate', 0, 43.0)
for s in (-1, 1):
    item('ticket_booth', s * 12.0, 40.5, angle=180)
    item('flower_bed', s * 22.0, 41.5)
item('park_terrace', 0, 33.5)
item('balloon_cart', -19.0, 36.0, angle=10); item('ice_cream_cart', 19.0, 35.5, angle=-20)
item('park_bench', -6.0, 28.2, angle=180); item('park_bench', 6.0, 28.2, angle=180)

# ------------------------------------------------------------------ north: frog castle (blue)
item('frog_castle', 0, -41.6)
item('park_terrace', 0, -33.5, angle=180)
item('snack_kiosk', -26.0, -40.4); item('picnic_table', -33.0, -36.4); item('picnic_table', -20.0, -36.5, angle=30)
# V80: one trampoline, on the lawn left of the flume tower's stairs (was two by the castle); V81: moved further
# left so it doesn't hug the stairs, still on the lawn clear of the promenade.
item('trampoline', 22.0, 7.5)

# ------------------------------------------------------------------ west land
item('bumper_cars', -26.0, -22.0, angle=90)
item('mirror_maze', -26.5, 4.0)
item('pirate_ship', -26.0, 26.0, angle=90)   # V80: no queue rails beside it (they read as stray fences)

# ------------------------------------------------------------------ east land
# V83: a bigger wheel (cabin radius 10.5, hub 16, 10 open cabins you can jump between). V85: back where the old
# wheel stood, broadside on to the park (running east-west, the hub's frog face toward the gate), pulled in from
# the east wall so the side cabins clear it; the frog carousel back beside the flume tower; the castle's two trash
# bins removed to give the wheel's legs room.
item('big_wheel', 22.5, -32.0, angle=180)
item('carousel', 25.0, -17.0, scale=1.9)
item('flume_tower', 30.5, -6.0, name='FlumeTower')
item('wood_stairs10', 30.5, 3.7)
item('log_flume', 19.0, -6.0, angle=-90, name='LogFlume')
item('teacups', 25.5, 24.5)

# ------------------------------------------------------------------ strips between the lands and the lagoon
item('park_slide', 0, -23.0)
item('prize_stand', -8.0, 23.5)
item('picnic_table', 10.5, 23.2); item('picnic_table', 14.0, 29.5)
item('hedge', -7.0, 19.2); item('hedge', 7.0, 19.2)
for x, z in ((-16.5, -16.5), (16.5, 16.5), (-16.5, 16.5), (16.5, -16.5), (-8.0, 29.8), (8.0, 29.8), (-8.0, -30.0), (8.0, -30.0), (-3.8, 16.8), (3.8, -16.8)):
    item('park_lamp', x, z)
for x, z, a in [(-33.5, 38.5, 90), (33.5, 38.5, 90), (-33.5, -8.0, 90), (34.0, 11.0, 90)]:
    item('planter', x, z, angle=a)
    m()['special'].append(dict(kind='tree', pos=[x, 2.35, z], scale=.8))

# ------------------------------------------------------------------ light (sunny day; lamps and rides)
for x, z in ((-16.5, -16.5), (16.5, 16.5), (-16.5, 16.5), (16.5, -16.5), (-3.8, 16.8), (3.8, -16.8)):
    light([x, 9.3, z], 'ffe6c0', 1.0, 14)
for x, z in ((-26.0, -22.0), (25.5, 24.5), (25.0, -17.0), (-26.0, 26.0), (22.5, -32.0), (-26.5, 4.0), (0, 0)):
    light([x, 11.0, z], 'ffd9a8', 1.0, 16, shadow=(x, z) == (0, 0))

# ------------------------------------------------------------------ bot navigation
nodes = []
for x in range(-33, 34, 6):
    for z in range(-42, 43, 6):
        if abs(x) < 16 and abs(z) < 16 or abs(x + 26.5) < 9 and abs(z - 4) < 9:
            continue
        if abs(x - 22.5) < 9.5 and abs(z + 32) < 5.5:     # V85: under the big wheel, where its cabins sweep low
            continue
        nodes.append([x, F, z])
for x, z in ((-3.6, 0), (3.6, 0), (0, -3.6), (0, 3.6)):
    nodes.append([x, F, z])
for x in (-10.0, -5.0, 0.0, 5.0, 10.0):
    for z in (-10.0, -5.0, 0.0, 5.0, 10.0):
        if abs(x) < 6.5 and abs(z) < 6.5 or any((x - rx) ** 2 + (z - rz) ** 2 < 3.4 ** 2 for rx, rz, _ in ROCKS):
            continue
        nodes.append([x, BF, z])
for dx in (-6, -2, 2, 6):
    for dz in (-6, -2, 2, 6):
        nodes.append([-26.5 + dx, F, 4.0 + dz])
route(nodes, 'navnode')
# Bridges (crown 1.4).
route([[0, F, -16.6], [0, 1.45, -10.0], [0, F, -3.6]], 'navlink'); route([[0, F, 16.6], [0, 1.45, 10.0], [0, F, 3.6]], 'navlink')
route([[-16.6, F, 0], [-10.0, 1.45, 0], [-3.6, F, 0]], 'navlink'); route([[16.6, F, 0], [10.0, 1.45, 0], [3.6, F, 0]], 'navlink')
# Lagoon ramps.
for s in (-1, 1):
    route([[s * 11.0, F, -17.2], [s * 11.0, BF, -9.8]], 'navlink')
    route([[s * 11.0, F, 17.2], [s * 11.0, BF, 9.8]], 'navlink')
# Terraces (two 1.2 steps at each end).
for zc in (33.5, -33.5):
    for s in (-1, 1):
        route([[s * 10.6, F, zc], [s * 8.8, 1.25, zc], [s * 7.6, 2.45, zc], [s * 4.0, 2.45, zc]], 'navstairs')
# Flume tower: stairs up, the flume down into the lagoon (one way).
route([[30.5, F, 12.6], [30.5, 2.5, 8.2], [30.5, 6.3, 2.8], [30.5, 10.05, -2.6], [30.5, 10.05, -6.0]], 'navstairs')
route([[29.0, 10.05, -6.0], [8.5, BF, -6.0]], 'navoneway')

shot('overview', [56, 62, 74], [0, 2, 0]); shot('gate_eye', [0, 2.6, 40], [0, 3, 10]); shot('lagoon', [-13, 10, 25], [0, 1, 0])
shot('castle', [11, 7, -15], [0, 7, -42]); shot('bumper', [-12, 9, -8], [-26, 1, -22]); shot('maze', [-16, 11, 14], [-26.5, 1, 4])
shot('flume', [12, 7, 6], [26, 6, -6]); shot('east', [8, 10, -6], [22.5, 13, -32]); shot('island', [8, 5, 8], [0, 3, 0])
shot('terrace_view', [0, 5.6, 33.0], [0, 3, -20])
