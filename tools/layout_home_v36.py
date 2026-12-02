# ============================================================ 小白客厅 (home) — V36
# A Chinese open-plan living/dining room (客餐厅): no partition walls; furniture defines
# the zones. Every model here is from the home set (tools/mapkit_v33.py, "V36 home set").
#   north wall  windows + floor-length curtains (hide behind them); the 123 guardian stands here
#   north-east  living room: L-sofa facing the CRT on the east wall, coffee table, armchair
#   north-west  cat corner: cat tree with a crouch-in house, litter box, cat bed
#   west wall   博古架 (moon-gate shelf) — 耄耋's 手纸 parkour
#   south-west  dining: square table to crouch under, sideboard, fridge
#   south       entrance: front door, shoe cabinet, coat rack, delivered parcels
new('xiaobai_living_room', 'home', 16)
for x in (-12, 0, 12):
    item('home_window', x, -25.72, y=7.6, angle=0)
for x in (-15.6, -8.4, -4.6, 4.6, 8.4, 15.6):
    item('curtain', x, -24.5, angle=0)
# Living room
item('tv', 17.0, -10, angle=-90)
# The TV is switched with the remote on the coffee table (marker just above it).
m()['special'].append(dict(kind='marker', name='TVSwitch', pos=[11.7, 2.8, -9.2]))
item('home_sofa', 3.5, -10, angle=90)
item('home_coffee_table', 11.0, -9.0, angle=90)
item('home_armchair', 11.0, -17.5, angle=0)
item('home_side_table', 6.4, -17.2); item('floor_lamp', 1.0, -16.5)
item('home_pouf', 7.8, -3.0)
item('home_plant', 17.6, -17.5); item('home_plant', 17.6, -2.4)
item('clothes_rack', 13.0, -22.4, angle=0)
item('wall_art', 19.72, -10, y=12.0, angle=-90)
box('Living rug', [8.5, .02, -10.5], [11, .04, 12], 'velvet', False)
# Cat corner: the cat tree doubles as a parcel drop-off (top platform).
item('cat_tree', -12.5, -16.5, angle=0)
route([[-14.9, 1.6, -16.5], [-12.5, 3.2, -16.5], [-10.1, 4.8, -16.5]])
item('cat_corner', -18.9, -19.0, angle=90); item('cat_bed', -7.0, -21.0)
# 博古架 as the room divider in front of the west wall (walkway and hiding space behind it);
# a tea stool in front is the first step of 耄耋's 手纸 spiral.
item('moon_shelf', -14.0, 1.5, angle=90, name='PaperParkour')
item('tea_stool', -10.4, 1.5)
loc = lambda a, y, b: [round(-14.0 + b, 3), y, round(1.5 - a, 3)]
pts = [[-10.4, 1.2, 1.5], loc(0, 2.2, 1.3)]
for a, y, b in [(-2.2, 3.7, 1.3), (2.2, 5.2, 1.3), (2.2, 6.7, -1.3), (-2.2, 8.2, -1.3), (-2.2, 9.7, 1.3), (2.2, 11.2, 1.3)]:
    pts.append(loc(a, y, b))
route(pts, 'paper')
m()['special'].append(dict(kind='marker', name='PaperSpawn', pos=pts[-1]))
item('divider_shelf', 19.0, 8.0, angle=-90)   # against the east wall
# Dining: table with four chairs and home cooking; sideboard with a chair pulled up to it
# (second parcel drop-off on the sideboard top); the fridge by the kitchen side.
item('home_dining_table', -9.5, 13.0)
item('home_tableware', -9.5, 13.0, y=3.0, support_top=3.0, zone='table')
# Two chairs, one tucked and one pushed back askew, so the east and west sides stay open:
# a crouch-only crawl lane runs under the table between the lane and the sideboard.
item('home_dining_chair', -9.5, 9.3, angle=0); item('home_dining_chair', -8.4, 17.6, angle=200)
item('sideboard', -18.65, 14.0, angle=90)
item('home_dining_chair', -15.6, 14.0, angle=-90)
route([[-15.6, 1.88, 14.0], [-17.9, 3.62, 14.0]])
# The fridge shell's front is its local -x (the opening door from furniture.gd is local +z),
# so the shell turns 180 while the door anchor turns 90: both face the room (+x).
item('fridge', -17.6, 22.0, angle=180, scale=1.35, name='Refrigerator')
m()['special'].append(dict(kind='marker', name='FridgeAnchor', pos=[-17.6, 0, 22.0], angle=90, scale=1.35))
box('Dining rug', [-9.5, .02, 13.0], [9, .04, 9], 'linen', False)
# Entrance
item('home_door', 0, 25.6, angle=180)
item('shoe_cabinet', 12.5, 24.9, angle=180); item('coat_rack', 17.5, 23.5)
item('home_parcel', 7.5, 20.5, angle=0); item('home_pouf', -11.0, 23.0)
box('Entrance runner', [0, .02, 21.0], [4.2, .04, 6.0], 'sisal', False)
# Middle of the room (the 123 lane): plants, parcels and a pouf break the guardian's view.
item('home_plant', 2.5, 8.0); item('home_parcel', -3.5, 15.0, angle=0)
item('home_pouf', -1.0, -2.0); item('home_plant', -2.5, -13.0)
item('clothes_rack', 6.5, 14.0, angle=15); item('home_plant', -1.5, -7.5)
# 飘窗 (bay-window seat) under the middle window; the 123 statue stands in front of it.
box('Bay window seat', [0, .9, -25.0], [5.8, 1.8, 1.6], 'rosewood', True)
box('Bay window cushion', [0, 1.92, -25.0], [5.4, .24, 1.4], 'linen', False)
for x, z in [(8.5, -10.5), (-9.5, 13.0), (0, 2), (0, 19)]:
    item('ceiling_lamp', x, z, y=16.0)
    light([x, 12.6, z], 'ffd9ad', 1.35, 15, shadow=(x, z) in [(8.5, -10.5), (-9.5, 13.0)])
light([1.0, 7.0, -16.5], 'ffc27f', 1.0, 8); light([6.4, 3.4, -17.2], 'ffc27f', .8, 6)
for x in (-12, 0, 12):
    spot([x, 10.5, -24.6], [x, 0, -14], 'dfe9ff', 2.2, 16, 45, shadow=False)
spot([-6.0, 13.0, 1.5], [-14.0, 7.0, 1.5], 'ffe2c0', 2.4, 14, 40, shadow=False)
shot('overview', [30, 32, 35], [0, 2, 0]); shot('cat_scale', [6, 2.3, 22], [-9.5, 2.3, 13]); shot('paper_shelves', [-3, 6, 1.5], [-14, 8, 1.5])
shot('under_table', [-4, 1.0, 19], [-9.5, 1.2, 13]); shot('living', [0, 3.0, 4], [13, 3, -12]); shot('cat_corner', [-5, 3.0, -8], [-14, 2.5, -19])
shot('entrance', [-3, 3.0, 11], [8, 3, 24])
