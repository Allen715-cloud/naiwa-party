# ============================================================ 奶蛙游乐园 (park) — V37
# 56 x 68 (was 40 x 52). Every model is park-specific (tools/mapkit_park_v37.py + the park-only
# legacy rides). North = guardian end, south = entrance and 123 start line.
#   south      entrance gate, ticket booths, balloon / ice-cream carts
#   south-west pirate ship (swings) with its queue rail
#   west       bumper cars (press E to drive one round the rink; it blows up after 4 crashes)
#   north-west ferris wheel with its queue
#   north-east playground: slide tower with stairs, three trampolines, sandpit
#   east       carousel;  south-east  spinning teacups
#   centre     snack kiosk, picnic tables, hedge garden, two 套圈 prize booths (速递 drop-offs)
new('naifrog_park', 'park', 22)
m()['size'] = [28, 34]


def prize_route(x, z, angle=0):
    pts = []
    for a, y, b in [(-4.2, 1.0, 2.4), (-3.6, 2.0, 0.0), (-1.3, 3.0, -0.4), (1.0, 4.0, -1.2), (3.0, 4.0, -1.6)]:
        xx, zz = local(x, z, angle, a, b)
        pts.append([round(xx, 3), y, round(zz, 3)])
    route(pts)


# Entrance plaza
item('park_gate', 0, 32.85)
item('ticket_booth', -12.0, 30.4, angle=180); item('ticket_booth', 12.0, 30.4, angle=180)
item('balloon_cart', -4.8, 25.0, angle=10); item('ice_cream_cart', 5.5, 24.0, angle=-20)
item('flower_bed', -19.5, 30.5); item('flower_bed', 20.5, 31.0)
box('Entrance paving', [0, .02, 28.5], [20, .04, 10], 'concrete', False)
# Pirate ship (south-west): boat swings along z; boarding deck faces east, queue in front.
item('pirate_ship', -20.5, 20.0, angle=90)
item('queue_rail', -10.0, 21.0, angle=90)
item('park_bench', -6.0, 29.0, angle=180)
# Bumper cars (west)
item('bumper_cars', -18.5, -5.0, angle=90)
item('trash_bin', -13.0, 9.0); item('park_bench', -7.5, -1.5, angle=-90)
# Ferris wheel (north-west) and its queue
item('wheel', -15.0, -27.5, scale=2.0)
item('queue_rail', -15.0, -20.5)
item('trash_bin', -6.5, -21.5)
# Playground (north-east): slide tower (stairs face north, the chute runs out south), trampolines, sandpit
box('Sandpit', [14.5, .03, -24.5], [15, .06, 17], 'sand', False)
item('park_slide', 22.5, -21.0, angle=-90)
item('trampoline', 14.0, -30.0); item('trampoline', 14.0, -23.5); item('trampoline', 9.0, -27.0)
item('park_bench', 6.0, -20.0, angle=90)
# Carousel (east) and teacups (south-east)
item('carousel', 18.0, -1.0, scale=1.9)
item('teacups', 16.5, 17.5)
item('park_bench', 26.5, 7.0, angle=-90); item('trash_bin', 9.0, 6.5)
# Centre: snack street, picnic area, hedge garden, prize booths
item('snack_kiosk', -6.0, -12.0, angle=90)
item('picnic_table', -0.5, -7.0); item('picnic_table', 5.5, -4.5, angle=30); item('picnic_table', 1.0, -15.5, angle=-20)
item('prize_stand', 10.5, -14.0); prize_route(10.5, -14.0)
item('prize_stand', -6.5, 10.5, angle=90); prize_route(-6.5, 10.5, 90)
item('hedge', 2.5, 3.0, angle=0); item('hedge', 2.5, 10.0, angle=0); item('hedge', -1.6, 6.5, angle=90)
item('fence', 6.5, 12.5, angle=90)
item('popcorn_cart', 3.0, 17.0, angle=-20); item('popcorn_cart', 8.5, 1.5, angle=15)
item('flower_bed', -1.0, 21.0); item('flower_bed', 0.5, -22.0)
for x, z, a in [(-26.0, 29.5, 90), (26.2, -12.0, 90), (-25.5, -20.5, 90), (25.5, 30.5, 90)]:
    item('planter', x, z, angle=a)
    m()['special'].append(dict(kind='tree', pos=[x, 2.35, z], scale=.8))
for x, z in [(-8.5, 27.0), (8.5, 27.0), (-1.5, 15.5), (3.5, -11.0), (-3.0, -24.5), (24.0, 8.0), (-25.5, 9.0), (16.5, 28.5)]:
    item('park_lamp', x, z)
    light([x, 9.3, z], 'ffe6c0', 1.1, 13, shadow=(x, z) in [(-1.5, 15.5), (3.5, -11.0)])
for x, z in [(-18.5, -5.0), (16.5, 17.5), (18.0, -1.0), (-20.5, 20.0), (-15.0, -27.5), (14.0, -24.0)]:
    light([x, 11.0, z], 'ffd9a8', 1.0, 16)
shot('overview', [46, 44, 52], [0, 3, 0]); shot('slide', [9, 5.5, -9], [22.5, 4, -21]); shot('teacups', [3, 6, 8], [16.5, 2, 17.5])
shot('pirate', [-5, 6, 9], [-20.5, 5, 20]); shot('bumper', [-9, 8, -20], [-18.5, 1, -5]); shot('entrance', [0, 4.5, 16], [0, 6, 33])
shot('wheel_scale', [-5, 3, -14], [-15, 10, -27.5]); shot('centre', [-14, 4, -2], [4, 3, 2])
