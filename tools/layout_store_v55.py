# ============================================================ 小超市 (mini mart) — V55
# 48 x 60 neighbourhood store (12 x 15 m at 4 units = 1 m). North = guardian end (coolers along
# the wall, the guardian between them), south = entrance doors and the 123 start line.
#   rows       three rows of double-sided gondola shelves across the lane (z 12 / 0 / -12), each
#              broken into two runs with a different gap, so the lane zig-zags and hides runners
#   west       snack wall, produce stand by the door, a water pallet that climbs to 3.6
#   east       checkout counter (cashier aisle behind it) reached by a basket staircase
#   north      open drinks coolers (lower bottles drinkable), two chest freezers, carton steps
# Delivery drop-offs: water pallet top, checkout counter top, freezer top (via cartons).
new('mini_mart', 'store', 12)
m()['size'] = [24, 30]

# Entrance (south wall) and the bits by the door.
item('store_door', 0, 29.6, angle=180)
item('produce_stand', -18.5, 21.5, angle=90)
item('shopping_cart', -15.0, 26.6, angle=0); item('shopping_cart', -11.2, 26.6, angle=8)
item('store_bin', 9.6, 28.2)
item('wet_floor_sign', 4.0, 17.0, angle=20)
# Checkout (east): customer side faces west; cashier aisle and back shelf along the east wall.
item('checkout_counter', 14.5, 19.5, angle=-90)
item('wall_snacks', 23.1, 18.5, angle=-90)
item('basket_stack', 11.6, 23.6); item('basket_tower', 11.6, 21.8)
route([[9.4, 0, 23.6], [11.6, 1.2, 23.6], [11.6, 2.4, 21.8], [14.0, 3.72, 21.8]])
# Shelf rows across the lane.
item('gondola_snacks', -12.0, 12.0); item('gondola_drinks', 8.0, 12.0)
item('gondola_daily', -7.0, 0.0); item('gondola_snacks', 13.0, 0.0)
item('gondola_drinks', -12.0, -12.0); item('gondola_daily', 8.0, -12.0)
item('wall_snacks', -23.1, -1.0, angle=90)
item('can_pyramid', -14.0, 6.0)
# North: coolers either side of the guardian, freezers, carton steps, water pallet.
for x in (-19.0, -12.6, 12.6, 19.0):
    item('store_cooler', x, -28.4)
item('chest_freezer', -8.0, -21.0); item('chest_freezer', 10.0, -21.0)
item('box_steps', 17.3, -21.0, angle=180)
route([[20.8, 0, -21.0], [18.6, 1.2, -21.0], [16.0, 2.4, -21.0], [13.0, 3.4, -21.0]])
item('water_pallet', -19.0, -20.0, angle=180)
route([[-14.2, 0, -20.0], [-16.6, 1.2, -20.0], [-19.0, 2.4, -20.0], [-21.4, 3.6, -20.0]])
# Hanging aisle signs over each run.
for x, z, k in [(-12, 12, 'paint_red'), (8, 12, 'paint_blue'), (-7, 0, 'teal'), (13, 0, 'paint_red'), (-12, -12, 'paint_blue'), (8, -12, 'teal')]:
    box('Aisle sign', [x, 9.6, z], [4.0, 1.3, .12], k, False)
    box('Sign hanger', [x, 10.9, z], [.06, 1.4, .06], 'chrome', False)
# Sale posters and a red band round the walls.
for z in (-18, -6, 6):
    box('Sale poster', [-23.76, 8.6, z], [.04, 2.0, 3.0], 'yellow', False)
for z in (-14, 4):
    box('Sale poster', [23.76, 8.6, z], [.04, 2.0, 3.0], 'paint_red', False)
# Bright, even shop lighting from ceiling panels.
for x in (-14, 0, 14):
    for z in (-22, -10, 2, 14, 25):
        light([x, 11.2, z], 'f2f6ff', 1.0, 15, shadow=(x, z) in [(0, 2), (0, -10)])
shot('overview', [40, 40, 50], [0, 2, 0]); shot('aisles', [-2, 4.5, 22], [-4, 3, -10])
shot('checkout', [3, 5.5, 22], [15, 3, 19]); shot('coolers', [0, 4.5, -14], [-12, 3.5, -28])
shot('freezers', [16, 6, -14], [6, 2, -22]); shot('entrance', [0, 5, 6], [0, 4, 30])
