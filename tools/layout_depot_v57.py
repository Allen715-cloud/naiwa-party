# ============================================================ 快递分拣中心 (速递 map) — V57
# 80 x 104 room (20 x 26 m). North: a 1.2 m loading dock behind which five box trucks back onto
# roll-up doors (x = -32 / -16 / 0 / 16 / 32). scripts/depot.gd opens the doors the teams use
# (1 team: the middle one; 2: the inner pair; 3: outer pair + middle; 4: all but the middle), paints
# those trucks in the team colours (red / yellow / blue / green, left to right) and lays a guide line
# in each colour from the team's spawn pad to its truck. Delivering = walking into your own truck.
#   z -36 .. -26   dock (top 4.8), reached by a ramp in front of every door and stairs at x = +-24
#   z -11.6 .. -2.3  cross aisle, a forklift drives along it
#   z -2.3 .. 20.5   centre: the loop conveyor (small parcels ride it); racks either side (large parcels
#                  on the bottom pallets), a forklift in each rack aisle
#   z 20.5 .. 52   packing benches, spawn pads; mezzanines in the south corners: west by stairs (office),
#                  east by the freight lift; a sorting chute slides from each one down into the rack aisle
new('depot', 'depot', 32)
HX, HZ = 40, 52
m()['size'] = [HX, HZ]
WALL_Z, DOCK_FRONT, DH = -36.0, -26.0, 4.8
DOCKS = [-32.0, -16.0, 0.0, 16.0, 32.0]
MZ = 10.0  # mezzanine deck top

# ------------------------------------------------------------------ dock wall, dock, doors, trucks
box('Dock wall', [0, DH / 2, WALL_Z], [79.6, DH, .4], 'corrugated')
# Outside, under the trucks: solid yard up to the bed floors (nobody can get there).
box('Truck yard', [0, 2.15, (WALL_Z - .2 - 51.8) / 2], [79.6, 4.3, 51.8 + WALL_Z - .2], 'concrete')
box('Dock wall', [0, 24.4, WALL_Z], [79.6, 15.2, .4], 'corrugated')
edges = [-39.8] + [v for x in DOCKS for v in (x - 5, x + 5)] + [39.8]
for i in range(0, len(edges), 2):
    x0, x1 = edges[i], edges[i + 1]
    box('Dock wall pier', [(x0 + x1) / 2, DH + 6, WALL_Z], [x1 - x0, 12, .4], 'corrugated')
box('Dock', [0, DH / 2, (WALL_Z + .2 + DOCK_FRONT) / 2], [79.6, DH, DOCK_FRONT - WALL_Z - .2], 'concrete')
for k, x in enumerate(DOCKS):
    item('dock_edge16', x, DOCK_FRONT)
    item('dock_door', x, WALL_Z + .1, name='DockFrame%d' % k)
    item('roll_door', x, WALL_Z + .35, y=DH + 12, name='DockDoor%d' % k)
    item('box_truck', x, WALL_Z - .25, y=DH, name='Truck%d' % k)
    item('dock_ramp', x, DOCK_FRONT + 7.2, name='DockRamp%d' % k)
    for s in (-1, 1):
        item('safety_bollard', x + s * 4.3, DOCK_FRONT + 14.4 + .7)
for x in (-24.0, 24.0):
    item('dock_stairs', x, DOCK_FRONT + 4.8)
# Wall numbers sit on the signs (depot.gd); a yellow band runs under them along the dock wall.
box('Dock wall band', [0, DH + 18.4, WALL_Z + .22], [79.2, .5, .04], 'yellow', False)

# ------------------------------------------------------------------ cross aisle markings
for z in (-11.0, -3.0):
    box('Aisle line', [0, .012, z], [78.0, .02, .3], 'yellow', False)
for x in DOCKS:
    for i in range(5):
        box('Zebra', [x - 2.4 + i * 1.2, .014, -7.0], [.6, .02, 7.0], 'paint_white', False)

# ------------------------------------------------------------------ loop conveyor
ZN, ZS, XC = -0.6, 18.8, 13.7       # corner centres
for x in (-8.0, 0.0, 8.0):
    item('conveyor_8', x, ZN)
    item('conveyor_8', x, ZS)
for z in (ZN + 5.7, ZN + 13.7):
    item('conveyor_8', -XC, z, angle=90)
    item('conveyor_8', XC, z, angle=90)
for x in (-XC, XC):
    for z in (ZN, ZS):
        item('conveyor_corner', x, z)
route([[-XC, 1.85, ZN], [XC, 1.85, ZN], [XC, 1.85, ZS], [-XC, 1.85, ZS], [-XC, 1.85, ZN]], 'belt')
item('scan_arch', 0.0, ZN)
item('scan_arch', 0.0, ZS)
item('infeed_chute', -XC, 4.0, angle=180, name='Infeed')
m()['special'].append(dict(kind='marker', name='BeltInfeed', pos=[-XC, 1.85, 4.0]))
item('sort_cubbies', 2.0, 11.0)
item('parcel_cage', 7.6, 5.4, angle=8); item('parcel_cage', -4.0, 15.0, angle=-6)
item('pallet_jack', 8.5, 14.5)

# ------------------------------------------------------------------ racks and their aisles
for s in (-1, 1):
    item('pallet_rack', s * 37.4, 10.0, angle=90)
    item('pallet_rack', s * 22.5, 10.0, angle=90)
    for x in (s * 34.9, s * 25.0):
        box('Aisle line', [x, .012, 9.0], [.2, .02, 22.0], 'yellow', False)
# Large parcels wait on the bottom pallets, by the aisle / corridor face of the rack (symmetric).
LARGE = [(-35.8, 15.4), (-24.1, 4.6), (-20.9, 15.4), (35.8, 15.4), (24.1, 4.6), (20.9, 15.4)]

# Forklifts (scripts/depot.gd drives them to and fro between the route ends; placed here at the start).
for i, (a, b, ang) in enumerate((((-20.0, 0, -7.0), (20.0, 0, -7.0), -90), ((-29.5, 0, -4.0), (-29.5, 0, 10.0), 180), ((29.5, 0, 10.0), (29.5, 0, -4.0), 0))):
    route([list(a), list(b)], 'forklift')
    item('forklift', a[0], a[2], angle=ang, name='Forklift%d' % i)

# ------------------------------------------------------------------ mezzanines, chute, stairs, lift
for s in (-1, 1):
    x0 = 24.0 if s < 0 else 24.4
    cx = s * (x0 + 39.8) / 2
    box('Mezzanine deck', [cx, MZ - .25, 41.9], [39.8 - x0, .5, 19.6], 'iron')
    box('Deck edge', [cx, MZ - .55, 32.0], [39.8 - x0, .1, .1], 'yellow', False)
    for z in (32.4, 41.9, 51.4):
        box('Mezz column', [s * (x0 + .3), (MZ - .5) / 2, z], [.5, MZ - .5, .5], 'paint_blue')
    item('sort_chute', s * 30.0, 25.5, angle=180, name='Chute%d' % (0 if s < 0 else 1))
# Railings (solid panels where a module length doesn't fit).
def rail_box(x0, z0, x1, z1):
    if abs(z1 - z0) < 1e-6:
        box('Mezz rail', [(x0 + x1) / 2, MZ + 2.2, z0], [abs(x1 - x0), 4.4, .2], 'yellow')
    else:
        box('Mezz rail', [x0, MZ + 2.2, (z0 + z1) / 2], [.2, 4.4, abs(z1 - z0)], 'yellow')
# West mezzanine: north edge (chute gap x -32.1 .. -27.9), east edge down to the stair landing.
item('mezz_rail8', -35.9, 32.1, y=MZ); rail_box(-27.7, 32.1, -24.3, 32.1)
for z in (36.25, 44.25):
    item('mezz_rail8', -24.15, z, y=MZ, angle=90)
box('Stair landing', [-21.8, MZ - .25, 49.9], [4.4, .5, 3.8], 'iron')
item('steel_stairs10', -21.8, 40.8, angle=180)
rail_box(-19.5, 48.2, -19.5, 51.7)
item('site_office', -32.0, 43.0, y=MZ, angle=90)
# East mezzanine: north edge (chute gap x 27.9 .. 32.1), west edge broken by the lift gate.
rail_box(24.6, 32.1, 27.7, 32.1); item('mezz_rail8', 35.9, 32.1, y=MZ)
rail_box(24.55, 32.3, 24.55, 38.4); rail_box(24.55, 45.6, 24.55, 51.7)
item('lift_shaft', 20.6, 42.0, name='LiftShaft')
item('lift_car', 20.6, 42.0, name='FreightLift')
item('lift_gate', 24.6, 42.0, y=MZ, angle=90, name='LiftGateTop')
item('lift_gate', 16.6, 42.0, angle=90, name='LiftGateBottom')
LARGE += [(-31.0, 34.6, MZ), (33.0, 40.0, MZ)]
for x, z, a in ((36.0, 47.0, 0), (28.5, 49.5, 10)):
    item('parcel_cage', x, z, y=MZ, angle=a)
item('pallet_stack', 35.6, 36.4, y=MZ)
item('carton_pile', 31.0, 45.0, y=MZ)
# Under the mezzanines: cages and pallets, still open to run through.
item('parcel_cage', -36.8, 49.0); item('pallet_stack', -36.4, 38.0, angle=90)
item('parcel_cage', 36.8, 49.0); item('carton_pile_b', 36.0, 38.4, angle=-90)

# ------------------------------------------------------------------ south: packing, spawn pads
for x in (-7.0, 7.0):
    item('packing_table', x, 25.8)
item('trash_compactor', -12.0, 48.8); item('carton_pile_b', 12.0, 48.6, angle=180)
item('pallet_jack', -4.0, 47.8, angle=80)
for z in (-20.0, 4.0, 28.0):
    item('wall_fan', -39.6, z, y=22.0, angle=90); item('wall_fan', 39.6, z, y=22.0, angle=-90)

for i, (x, z, *y) in enumerate(LARGE):
    m()['special'].append(dict(kind='marker', name='LargeSpot%d' % i, pos=[x, y[0] + .02 if y else .62, z]))

# ------------------------------------------------------------------ guide routes (team colour lines)
J = {0: (-18.6, 32.6), 1: (-17.0, 30.6), 2: (-17.0, 30.6), 3: (17.0, 30.6), 4: (18.6, 32.6)}
JX = {0: -18.6, 1: -17.0, 2: -17.0, 3: 17.0, 4: 18.6}
for k, x in enumerate(DOCKS):
    cx, cz = J[k]
    zc = -5.5 if k in (0, 4) else -4.5
    route([[cx, 0, cz], [cx, 0, zc], [x, 0, zc], [x, 0, DOCK_FRONT + 14.4], [x, DH, DOCK_FRONT], [x, DH, WALL_Z], [x, DH, WALL_Z - 5.0]], 'guide%d' % k)

# ------------------------------------------------------------------ bot navigation
F, D = .05, DH + .05
nodes = []
for x in (-37.0, -32.0, -24.0, -18.0, -16.0, -8.0, 0.0, 8.0, 16.0, 18.0, 24.0, 32.0, 37.0):
    nodes.append([x, F, -7.0])
for s in (-1, 1):
    for z in (-3.0, 4.6, 10.0, 15.4, 17.4):
        nodes.append([s * 29.5, F, z])
    for z in (-3.0, 4.6, 10.0, 15.4, 22.0):
        nodes.append([s * 17.9, F, z])
    nodes += [[s * 36.0, F, 21.5], [s * 36.0, F, 28.0], [s * 26.0, F, 22.0], [s * 25.0, F, 29.0],
              [s * 31.0, F, 36.0], [s * 30.0, F, 46.0], [s * 22.0, F, 30.0]]
for x in (-14.0, -6.0, 0.0, 6.0, 14.0):
    nodes += [[x, F, 22.4], [x, F, 31.0], [x, F, 40.0], [x, F, 45.0]]
for x in (-37.0, -32.0, -24.0, -16.0, -8.0, 0.0, 8.0, 16.0, 24.0, 32.0, 37.0):
    nodes.append([x, D, -29.5])
for x in DOCKS:
    nodes.append([x, D, -41.0])
nodes += [[-26.0, MZ + .05, 34.6], [-31.0, MZ + .05, 34.6], [-36.0, MZ + .05, 34.6], [-25.6, MZ + .05, 46.0], [-25.5, MZ + .05, 50.3], [-21.8, MZ + .05, 50.0],
          [28.0, MZ + .05, 34.6], [33.0, MZ + .05, 40.0]]
route(nodes, 'navnode')
for x in DOCKS:
    route([[x, F, -10.6], [x, D, -27.5]], 'navlink')          # up / down each ramp
    route([[x, F, -10.6], [x, F, -7.0]], 'navlink')
for x in (-24.0, 24.0):
    route([[x, F, -14.6], [x, 2.45, -19.6], [x, D, -27.5], [x, D, -29.5]], 'navstairs')
    route([[x, F, -14.6], [x, F, -7.0]], 'navlink')
# West stairs: foot, three treads, landing.
route([[-21.8, F, 31.6], [-21.8, 2.55, 36.3], [-21.8, 6.3, 41.7], [-21.8, 10.05, 47.1], [-21.8, MZ + .05, 50.0]], 'navstairs')
# Chutes are one way, top to bottom.
for s in (-1, 1):
    route([[s * 30.0, MZ + .05, 33.2], [s * 30.0, F, 17.6]], 'navoneway')
    route([[s * 30.0, MZ + .05, 33.2], [s * (31.0 if s < 0 else 28.0), MZ + .05, 34.6]], 'navlink')

# ------------------------------------------------------------------ light and ceiling
for x in (-26.0, 0.0, 26.0):
    for z in (-30.0, -13.0, 4.0, 21.0, 38.0):
        light([x, 29.0, z], 'f2f6ff', 1.05, 30, shadow=(x, z) in [(0.0, 4.0), (0.0, 21.0)])
for x in (-31.0, 31.0):
    light([x, 8.6, 42.0], 'fff1dc', .7, 13)
# V118: the skylights are real openings now, built with the roof in build_maps_v33.gd (no glowing panels).
box('Floor seam', [0, .011, 21.0], [79.0, .02, .08], 'iron', False)
box('Floor seam', [0, .011, 35.0], [79.0, .02, .08], 'iron', False)
shot('overview', [52, 46, 66], [0, 2, 0]); shot('dock', [0, 9, -6], [0, 6, -36])
shot('trucks', [-16, 7.5, -27], [-16, 6, -46]); shot('belt', [-22, 7, -6], [0, 2, 9])
shot('racks', [-29.5, 4, -8], [-29.5, 3, 20]); shot('mezzanine', [0, 16, 30], [-30, 9, 40])
shot('spawn', [0, 6, 50], [0, 3, 20]); shot('lift', [8, 6, 36], [21, 6, 42])
shot('zone', [-16, 10, -31], [-16, 4.8, -41]); shot('player_eye', [-13.5, 2.4, 44], [-13.5, 2.0, 20])
