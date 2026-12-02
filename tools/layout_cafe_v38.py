# ============================================================ 通宵网吧 (cafe) — V38
# 40 x 52. A real 网吧 built from the net cafe set (tools/mapkit_netcafe_v38.py) plus the
# cafe-only lockers and vending machine. No partition walls: furniture makes the zones.
#   south      glass entrance, 收银吧台 with snacks and a drinks chiller (drinkable), vending
#   hall       back-to-back PC rows (crouch under the desks from one row to the next)
#   east wall  two 包间 private rooms (walk in, hide)
#   north-east 电竞区 stage;  north-west 网管室 (server racks, spare-hardware shelf = 速递)
new('night_cafe', 'cafe', 12)


def supply_route(x, z, angle=0):
    pts = []
    for a, y, b in [(-4.2, 1.0, 2.4), (-3.6, 2.0, 0.0), (-1.3, 3.0, -0.4), (1.0, 4.0, -1.2), (3.0, 4.0, -1.6)]:
        xx, zz = local(x, z, angle, a, b)
        pts.append([round(xx, 3), y, round(zz, 3)])
    route(pts)


def pc_pair(x, z0, n):
    """Two seats back to back: north seat faces south, south seat faces north."""
    item('pc_station', x, z0 - 1.33, angle=180); item('gaming_chair', x + .3, z0 - 4.6, angle=10)
    item('pc_station', x, z0 + 1.33, angle=0); item('gaming_chair', x + .3, z0 + 4.6, angle=170)


# Entrance and cashier (south)
box('Glass doors', [0, 4.2, 25.86], [6.4, 8.4, .06], 'glass', False)
box('Door frame', [0, 8.6, 25.8], [7.0, .4, .2], 'black', False)
box('Door mat', [0, .02, 23.5], [7, .04, 3], 'carpet', False)
item('netcafe_counter', -11.0, 19.8, angle=0)
item('water_dispenser', -4.5, 18.0)
item('snack_shelf', -16.7, 24.9, angle=180); item('drink_fridge', -11.0, 24.6, angle=180)
item('rollup_banner', 8.5, 24.6, angle=180); item('netcafe_bin', 5.5, 21.0)
# 速递 drop-off B: spare stock behind the counter.
item('hardware_stack', -11.5, 15.0, angle=180); supply_route(-11.5, 15.0, 180)
# Hall: back-to-back PC rows (west block of 4, east block of 3), centre aisle with cover.
for z0 in (-11.0, 3.0):
    for i, x in enumerate((-14.4, -11.2, -8.0, -4.8)):
        pc_pair(x, z0, i)
    for i, x in enumerate((4.8, 8.0, 11.2)):
        pc_pair(x, z0, i)
item('ac_unit', 0.0, -4.0, angle=0); item('ac_unit', -0.6, 9.5, angle=180)
item('rollup_banner', -1.8, -15.5, angle=0); item('netcafe_bin', -2.4, 13.2)
# West wall: bag lockers; east wall: two private rooms (doors face the hall).
item('locker', -18.6, -2.0, angle=90); item('locker', -18.6, 1.7, angle=90)
item('private_booth', 16.6, 18.0, angle=-90); item('private_booth', 16.6, 9.6, angle=-90)
item('vending_machine', 18.4, 1.8, angle=-90)
# North: esports stage (east) and the netadmin corner (west, 速递 drop-off A).
item('esports_stage', 11.2, -22.6, angle=0)
item('hardware_stack', -9.6, -22.5, angle=0); supply_route(-9.6, -22.5, 0)
item('server_rack', -18.4, -24.4, angle=90); item('server_rack', -18.4, -21.8, angle=90)
item('ac_unit', 18.8, -14.0, angle=-90)
for x, z in [(-9.6, -10), (8.0, -10), (-9.6, 2), (8.0, 2), (0, -20), (-11, 20), (16, 13.8)]:
    light([x, 10.4, z], 'b9d4e6', 1.15, 14, shadow=(x, z) in [(-9.6, -10), (8.0, 2)])
for x, z, c in [(11.6, -21.0, 'ff5fd0'), (-16.5, -14.0, '5fffa0'), (16.0, 18.0, 'b07bff'), (16.0, 9.6, '5fd8ff'), (-11.0, 22.5, 'ffd27a')]:
    light([x, 5.0, z], c, 1.2, 9)
spot([11.6, 10.0, -14.0], [11.6, 5.0, -24.0], 'ffe2f6', 2.0, 16, 40, shadow=False)
shot('overview', [27, 29, 32], [0, 2, 0]); shot('pc_rows', [-2.6, 3.6, 14.5], [-10, 2.5, -8]); shot('under_desk', [-6.4, 1.0, 10.0], [-6.4, 1.3, -1.0])
shot('counter', [-3.5, 3.5, 23.5], [-11, 3.5, 19.8]); shot('booth', [10.5, 3.5, 16.5], [17, 2.5, 20.5]); shot('esports', [-1, 4.5, -14], [11.2, 4, -23.5])
shot('netadmin', [-5, 3.2, -14], [-14, 3, -21])
