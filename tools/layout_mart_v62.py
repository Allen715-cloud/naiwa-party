# ============================================================ 小超市 — V62 rebuild (传传爆 / 谁是狙神 / 抢夺帽子)
# 56 x 72 (14 x 18 m), ceiling 18 (4.5 m). Planned like a real 社区超市 instead of the old lane-and-steps
# store: front end with doors, lockers and checkouts (red team, 谁是狙神), two blocks of short gondolas
# with staggered aisles (no straight sightline end to end), fresh food, freezers and a stockroom at the
# back (blue team). The gondola tops (7.3) are a second running layer: aisles are 5 wide, so a sprint
# jump crosses from top to top; rolling stock ladders lead up, the checkout belts carry you along.
#   z 28 .. 36    entrance / exit doors with anti-theft gates, bag lockers, nested carts, kiddie ride
#   z 19 .. 28    four checkout counters (belts move), rice-sack promo stack, service desk + cigarettes
#   z 14 .. 19    front power aisle
#   z  1 .. 14    front block: six gondolas (aisles at x 0, +-8.2, +-16.4), wall shelves
#   z -5 .. 1     cross aisle
#   z -18 .. -5   back block: five gondolas (aisles at x +-4.1, +-12.3, +-21.6), drinks coolers on the walls
#   z -24 .. -18  back aisle
#   z -36 .. -24  produce island, bulk bins, chest freezer; deli counter, seafood tanks, glass-door freezers
#                 on the back wall; stockroom (NW) with racking, two strip-curtain doorways
new('mini_mart', 'store', 18)
HX, HZ = 28, 36
m()['size'] = [HX, HZ]
F, TY = .05, 7.35          # floor / gondola-top nav heights
ZF, ZB = 7.8, -11.4        # front / back gondola block centres (gondolas run along z, 13.2 long)
FRONT_X = (-20.5, -12.3, -4.1, 4.1, 12.3, 20.5)
BACK_X = (-16.4, -8.2, 0.0, 8.2, 16.4)


def wall_with_gaps(x0, z0, x1, z1, gaps, h=18.0, door_h=9.4, mat='plaster'):
    """Full-height partition with doorways (lintel over each gap)."""
    horiz = abs(z1 - z0) < 1e-6
    a, b = (x0, x1) if horiz else (z0, z1)
    edges = [a] + [v for g in gaps for v in g] + [b]
    for i in range(len(edges) - 1):
        s, e = edges[i], edges[i + 1]
        is_gap = i % 2 == 1
        y0 = door_h if is_gap else 0.0
        c, L, hh = (s + e) / 2, e - s, h - y0
        if L < .05:
            continue
        if horiz:
            box('Stockroom wall', [c, y0 + hh / 2, z0], [L, hh, .3], mat)
        else:
            box('Stockroom wall', [x0, y0 + hh / 2, c], [.3, hh, L], mat)


# ------------------------------------------------------------------ front: doors, gates, lockers, carts
for s in (-1, 1):
    item('store_door', s * 17.0, 35.6, angle=180)
    for dx in (-3.4, 3.4):
        item('eas_gate', s * 17.0 + dx, 32.4)
item('bag_lockers', 0, 34.8, angle=180)
item('cart_row', -9.0, 34.7)
# V77: three carts to push (E from behind): two in the front power aisle, one in the cross aisle.
for i, (x, z, a) in enumerate(((-6.0, 16.8, 0), (6.5, 17.2, 180), (-2.0, -1.8, 0))):
    item('push_cart', x, z, angle=a, name='ShoppingCart%d' % i)
item('kids_ride', 9.0, 33.7, angle=180)
for x in (-25.0, 25.0):
    box('Shop window', [x, 8.0, 35.76], [5.0, 6.0, .06], 'screen', False)
    box('Window frame', [x, 8.0, 35.74], [5.4, 6.4, .04], 'steel', False)

# ------------------------------------------------------------------ checkouts (customer side faces west; belts run toward the exit)
for x in (-14.0, -5.0, 4.0, 13.0):
    item('checkout_counter', x, 23.5, angle=-90)
    a = local(x, 23.5, -90, 1.1, .2); b = local(x, 23.5, -90, -3.9, .2)
    m()['special'].append(dict(kind='conveyor', a=[a[0], 3.72, a[1]], b=[b[0], 3.72, b[1]], half_width=.8, speed=2.6))
for x in (-11.7, 10.1):
    item('basket_tower', x, 20.2); item('basket_stack', x, 21.6)
item('rice_stack', -22.0, 23.0)
item('service_desk', 22.5, 25.5, angle=-90)
item('cig_cabinet', 27.2, 25.5, angle=-90)
item('oil_stack', 24.6, 17.6)
item('can_pyramid', -26.0, 30.2)

# ------------------------------------------------------------------ front block
for x, k in zip(FRONT_X, ('daily', 'grain', 'noodles', 'snacks', 'drinks', 'daily')):
    item('mart_gondola_' + k, x, ZF, angle=90)
item('mart_wall_shelf', -26.9, ZF, angle=90); item('mart_wall_shelf', 26.9, ZF, angle=-90)

# ------------------------------------------------------------------ back block
for x, k in zip(BACK_X, ('snacks', 'noodles', 'grain', 'drinks', 'daily')):
    item('mart_gondola_' + k, x, ZB, angle=90)
for z in (-8.0, -14.0):
    item('store_cooler', -26.4, z, angle=90); item('store_cooler', 26.4, z, angle=-90)

# Stock ladders on four end caps (two per block, facing opposite ways); overstock on some other tops.
for x, z, a in ((-12.3, ZF - 6.6, 180), (12.3, ZF + 6.6, 0), (-8.2, ZB - 6.6, 180), (8.2, ZB + 6.6, 0)):
    item('stock_ladder', x, z, angle=a)
for x, z in ((-20.5, 4.5), (-4.1, 5.0), (4.1, 10.5), (20.5, 11.0), (0.0, -11.4), (16.4, -14.0), (-16.4, -8.5)):
    item('top_cartons', x, z, y=7.3, angle=90)

# ------------------------------------------------------------------ fresh food and freezers (back)
item('produce_island', -6.0, -26.2)
item('bulk_bins', 5.0, -26.2)
item('chest_freezer', 16.5, -26.2)
item('deli_counter', -3.0, -34.2)
item('fish_tank', 8.5, -34.4)
item('door_freezer', 18.0, -34.4); item('door_freezer', 24.2, -34.4)
item('store_bin', -11.2, -34.4)
box('Fresh wall band', [7.0, 10.5, -35.76], [41.0, 2.4, .06], 'leaf', False)
box('Freezer wall band', [21.1, 9.2, -35.74], [12.4, .9, .06], 'paint_blue', False)

# ------------------------------------------------------------------ stockroom (NW): racking, cartons, pallet truck
wall_with_gaps(-14.0, -35.8, -14.0, -25.0, [(-32.0, -27.6)])
wall_with_gaps(-27.8, -25.0, -14.15, -25.0, [(-21.0, -16.6)])
item('strip_curtain', -14.0, -29.8, angle=90)
item('strip_curtain', -18.8, -25.0)
item('mart_rack', -21.0, -33.8)
item('box_steps', -25.25, -30.6, angle=180)
item('mart_pallet_jack', -25.0, -27.5)
box('Stockroom floor', [-20.9, .012, -30.4], [13.6, .02, 10.6], 'concrete', False)

# ------------------------------------------------------------------ signs, banners
for x, k in ((-16.4, 'daily'), (-8.2, 'snacks'), (0.0, 'drinks'), (8.2, 'snacks'), (16.4, 'daily')):
    item('aisle_sign_' + k, x, ZF, y=13.2)
for x, k in ((-21.6, 'drinks'), (-12.3, 'snacks'), (-4.1, 'daily'), (4.1, 'snacks'), (12.3, 'drinks'), (21.6, 'drinks')):
    item('aisle_sign_' + k, x, ZB, y=13.2)
for x in (-6.0, 14.0):
    item('aisle_sign_fresh', x, -30.0, y=13.2)
# Department boards and colour bands along the walls.
for s, k in ((-1, 'paint_red'), (1, 'paint_blue')):
    box('Wall band', [s * 27.76, 10.4, ZF], [.06, 1.8, 12.4], k, False)
    box('Department board', [s * 27.74, 12.6, ZF], [.08, 2.2, 6.0], 'paint_white', False)
    box('Wall band', [s * 27.76, 10.4, -11.0], [.06, 1.8, 12.4], 'teal', False)
    box('Department board', [s * 27.74, 12.6, -11.0], [.08, 2.2, 6.0], 'paint_white', False)
box('Front band', [0, 13.0, 35.76], [55.0, 1.4, .06], 'paint_red', False)
for z in (16.6, -1.8):
    box('Promo banner', [0, 15.2, z], [24.0, 1.6, .1], 'paint_red', False)
    box('Promo banner text', [0, 15.2, z], [18.0, .7, .14], 'yellow', False)

# ------------------------------------------------------------------ light: bright ceiling panels
for x in (-16.0, 0.0, 16.0):
    for z in (-30.0, -19.0, -9.0, 1.0, 11.0, 21.0, 31.0):
        light([x, 16.6, z], 'f2f6ff', 1.0, 16, shadow=(x, z) in [(0.0, 1.0), (0.0, -19.0)])

m()['bomb_spawns'] = [[-16, 0, 31], [0, 0, 31], [15, 0, 31], [-9.3, 0, 23.5], [7.6, 0, 23.5], [-16.4, 0, 16.6], [16.4, 0, 16.6],
                      [0, 0, -1.8], [-24, 0, -1.8], [24, 0, -1.8], [-12, 0, -30.5], [16, 0, -30.5]]

# ------------------------------------------------------------------ bot navigation
nodes = []
for x in (-24, -16, 0, 15, 24):
    nodes.append([x, F, 31])
for x, z in ((-26, 22), (-18.5, 27), (-9.3, 23.5), (-0.8, 23.5), (7.6, 23.5), (17.6, 23.5), (25.3, 25.5), (25.3, 20.5), (20, 20.8), (-24.05, 17.0),
             (-21, 29.6), (-10, 29.8), (-1, 29.8), (8, 29.8), (17, 29.8), (24, 29.8)):
    nodes.append([x, F, z])
for x in (-21, -16.4, -8.2, 0, 8.2, 16.4, 20):
    nodes.append([x, F, 16.6])
for z in (4.0, 11.5):
    for x in (-24.05, -16.4, -8.2, 0, 8.2, 16.4, 24.05):
        nodes.append([x, F, z])
for x in (-24, -16.4, -8.2, 0, 8.2, 16.4, 24):
    nodes.append([x, F, -1.8])
    nodes.append([x, F, -21.0])
for z in (-8.0, -15.0):
    for x in (-21.5, -12.3, -4.1, 4.1, 12.3, 21.5):
        nodes.append([x, F, z])
for x in (-12.1, -0.4, 10.75, 24):
    nodes.append([x, F, -26.2])
for x in (-12, -5, 2, 9, 16, 24):
    nodes.append([x, F, -30.5])
for x, z in ((-18.8, -23.5), (-18.8, -27.5), (-16.5, -29.8), (-20.0, -30.8)):
    nodes.append([x, F, z])
route(nodes, 'navnode')
# Stock ladders up to the gondola tops (along each top the waypoints link themselves), and a drop off the far end.
for x, foot, top0, top1, drop, land in ((-12.3, -1.8, 3.5, 12.5, 13.6, 16.6), (12.3, 16.6, 12.0, 3.0, 2.0, -1.8),
                                        (-8.2, -21.0, -15.5, -6.0, -5.2, -1.8), (8.2, -1.8, -7.5, -16.5, -17.6, -21.0)):
    route([[x, F, foot], [x, TY, top0]], 'navlink')
    route([[x, TY, top0], [x, TY, top1], [x, TY, drop]], 'navlink')
    route([[x, TY, drop], [x, F, land]], 'navoneway')

shot('overview', [40, 46, 56], [0, 2, 0]); shot('entrance', [0, 6, 32.5], [0, 4, 14]); shot('checkout', [-25, 9, 31], [4, 3, 21])
shot('aisle', [0, 4.2, 17.5], [0, 4, 0]); shot('tops', [-14, 12.5, 18.5], [0, 7, 3]); shot('cross', [-26, 9, -1.8], [10, 4, -2])
shot('fresh', [18, 9, -19.5], [0, 3, -33]); shot('stockroom', [-15.2, 10, -26], [-24, 4, -34]); shot('back_aisle', [24, 7, -21], [-10, 4, -21])
shot('service', [13, 8, 17.5], [25, 4, 26])
