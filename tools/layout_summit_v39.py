# ============================================================ 攀登顶峰 (island) — V39
# A sandstone island fortress in a shallow lagoon (64 x 80). Start on the beach (south), run
# the causeway between bumper domes, then climb six tiers (5.4 each) to the summit at 32.4 —
# above the highest tide (29.2). Three routes:
#   centre  four zigzag ramps against the tier faces, a ladder, a crate tower to the summit;
#   west    octagon platforms on posts over the lagoon (two with sweepers), ladder, crates, ladder;
#   east    stepping pillars in the water (two bob up and down), ladder, crates, ladder.
# Six red sweepers guard ramps and platforms; swim rings in the lagoon rise with the tide.
new('climbing_summit', 'island', 40)
m()['size'] = [32, 40]
m()['floor_y'] = -2.2
FY = -2.2
TIERS = [  # top, x half-width, north z, south z, material
    (5.4, 20, -36, -4, 'sandstone'), (10.8, 16, -36, -10, 'sandstone'), (16.2, 12, -36, -15, 'brick'),
    (21.6, 9, -36, -20, 'stone_grey'), (27.0, 6, -36, -24, 'stone_grey'), (32.4, 4, -36, -28, 'sandstone')]


def walk(pts, b, step=2.3):
    """Append points from the last point to b every <= step (straight line, linear height)."""
    a = pts[-1]
    d = math.dist((a[0], a[2]), (b[0], b[2]))
    n = max(1, math.ceil(d / step))
    for i in range(1, n + 1):
        t = i / n
        pts.append([round(a[0] + (b[0] - a[0]) * t, 3), round(a[1] + (b[1] - a[1]) * t, 3), round(a[2] + (b[2] - a[2]) * t, 3)])


def hop(pts, b):
    pts.append([round(b[0], 3), b[1], round(b[2], 3)])


def across(pts, c, r, nxt, y):
    """Cross a round platform at centre c: land on the near side, leave from the side facing nxt,
    going round the centre post (sweeper motor) when the chord would pass too close to it."""
    prev = pts[-1]
    din = (prev[0] - c[0], prev[2] - c[1]); dl = math.hypot(*din); din = (din[0] / dl, din[1] / dl)
    dout = (nxt[0] - c[0], nxt[1] - c[1]); dl = math.hypot(*dout); dout = (dout[0] / dl, dout[1] / dl)
    pin = (c[0] + din[0] * r, c[1] + din[1] * r); pout = (c[0] + dout[0] * r, c[1] + dout[1] * r)
    hop(pts, (pin[0], y, pin[1]))
    mx, mz = (pin[0] + pout[0]) / 2 - c[0], (pin[1] + pout[1]) / 2 - c[1]
    if math.hypot(mx, mz) < 1.3:
        side = (-(din[1] + dout[1]), din[0] + dout[0]) if math.hypot(din[0] + dout[0], din[1] + dout[1]) < .2 else (mx, mz)
        if math.hypot(*side) < 1e-3:
            side = (-din[1], din[0])
        sl = math.hypot(*side)
        hop(pts, (c[0] + side[0] / sl * r, y, c[1] + side[1] / sl * r))
    hop(pts, (pout[0], y, pout[1]))


# ---- ground: beach + causeway yard, wading shelves, fortress tiers
box('Beach', [0, (FY + 0) / 2, 16], [44, -FY, 40], 'sand')
for x in (-23.5, 23.5):
    box('Wading shelf', [x, FY + .55, 23], [3, 1.1, 26], 'sand')
box('Wading shelf', [0, FY + .55, 37.5], [50, 1.1, 3], 'sand')
lo = FY
for i, (top, hx, zn, zs, mat) in enumerate(TIERS):
    box('Tier%d' % (i + 1), [0, (lo + top) / 2, (zn + zs) / 2], [hx * 2, top - lo, zs - zn], mat)
    box('Tier coping', [0, top - .12, zs - .02], [hx * 2 + .3, .3, .5], 'stone_grey', False)
    for x in (-hx, hx):
        box('Tier coping', [x, top - .12, (zn + zs) / 2], [.5, .3, zs - zn], 'stone_grey', False)
    lo = top
# ---- beach and causeway dressing
for x, z, k in [(-16, 30, 'palm_tree'), (15, 31, 'palm_tree'), (-19.5, 13, 'palm_tree'), (19, 12, 'palm_tree'), (-9.5, 1.5, 'palm_tree'), (9.8, 2.0, 'palm_tree'),
                (-6, 30, 'beach_umbrella'), (6.5, 29, 'beach_umbrella_green'), (-13, 25, 'beach_umbrella_green'), (13.5, 24, 'beach_umbrella'), (3.2, 13.5, 'beach_umbrella_green'), (-3.6, 12.5, 'beach_umbrella')]:
    item(k, x, z)
for z in (4.0, 10.0):
    for x in (-7.6, 7.6):
        item('low_brick_wall', x, z, angle=90)
for z in (2.5, 5.5, 8.5):
    for x in (-5.6, -3.4, -1.2, 3.4, 5.6):
        item('bumper_dome', x + (.6 if z == 5.5 else 0), z)
item('beach_crate', -8.5, 26.0); item('beach_crate', 10.5, 16.0); item('beach_crate', -15.0, 6.0)
# ---- centre route: ramps R1..R4, ladder to T5, crate tower to the summit
item('stone_ramp', 6.8, -2.3, angle=0); item('stone_ramp', 6.0, -8.3, y=5.4, angle=180)
item('stone_ramp', 5.2, -13.3, y=10.8, angle=0); item('stone_ramp', 2.8, -18.3, y=16.2, angle=180)
item('wood_ladder', -3.0, -24.0, y=21.6, angle=0)
item('beach_crate', .7, -25.2, y=27.0); item('beach_crate', 2.6, -27.1, y=27.0); item('beach_crate', 2.6, -27.1, y=28.8)
c = [[0, 0, 20.0]]
walk(c, [1.1, 0, 11.5]); walk(c, [1.0, 0, .2]); walk(c, [1.0, 0, -2.3])
walk(c, [12.4, 5.31, -2.3], 1.5); hop(c, [12.6, 5.4, -4.5]); walk(c, [12.4, 5.4, -6.6]); hop(c, [11.8, 5.4, -8.3])
walk(c, [.4, 10.71, -8.3], 1.5); hop(c, [.2, 10.8, -10.5]); walk(c, [-1.2, 10.8, -12.0]); hop(c, [-.6, 10.8, -13.3])
walk(c, [10.8, 16.11, -13.3], 1.5); hop(c, [11.0, 16.2, -15.5]); walk(c, [9.6, 16.2, -17.0]); hop(c, [8.6, 16.2, -18.3])
walk(c, [-2.8, 21.51, -18.3], 1.5); hop(c, [-3.0, 21.6, -20.5]); walk(c, [-3.0, 21.6, -22.6])
TAIL = [[-3.0, 27.0, -24.9], [-1.2, 27.0, -25.2], [.7, 28.8, -25.2], [2.6, 30.6, -27.1], [2.4, 32.4, -29.0], [0.6, 32.4, -30.8]]
c += TAIL
route(c, 'tide')
# ---- west route: octagons over the lagoon, ladder T1->T2, crates T2->T3, ladder T3->T4
OCT = [((-24.8, 6.5), 1.5), ((-27.4, 1.6), 2.9), ((-26.0, -3.8), 4.3), ((-23.0, -8.6), 5.4)]
for i, ((x, z), top) in enumerate(OCT):
    extra = {}
    if i == 0:
        extra['moving'] = dict(travel=[0, 0, 1.2], period=4.4, phase=0.0)
    if i == 3:
        extra['moving'] = dict(travel=[0, 0, 1.0], period=5.2, phase=1.3)
    item('octagon_platform', x, z, y=top - 10.0, name='Octagon%d' % i, **extra)
for i in (1, 2):
    (x, z), top = OCT[i]
    m()['special'].append(dict(kind='sweeper', pos=[x, top, z], speed=1.5 if i == 1 else -1.7, angle=90))
w = [[-12.0, 0, 18.0]]
walk(w, [-21.0, 0, 8.0])
for i, ((x, z), top) in enumerate(OCT):
    nxt = OCT[i + 1][0] if i + 1 < len(OCT) else (-19.0, -8.6)
    across(w, (x, z), 2.0, nxt, top)
walk(w, [-19.0, 5.4, -8.6]); walk(w, [-17.8, 5.4, -12.6]); walk(w, [-17.8, 5.4, -14.0])
item('wood_ladder', -16.0, -14.0, y=5.4, angle=-90)
w.append([-14.8, 10.8, -14.0]); walk(w, [-14.6, 10.8, -15.6])
for k, (x, z) in enumerate([(-14.2, -17.2), (-14.2, -19.4), (-12.9, -21.6)]):
    for j in range(k + 1):
        item('beach_crate', x, z, y=10.8 + j * 1.8)
    w.append([x, 10.8 + (k + 1) * 1.8, z])
w.append([-11.0, 16.2, -22.0]); walk(w, [-10.6, 16.2, -26.0])
item('wood_ladder', -9.0, -26.0, y=16.2, angle=-90)
w.append([-7.8, 21.6, -26.0]); walk(w, [-7.5, 21.6, -22.4]); walk(w, [-3.0, 21.6, -22.6])
w += TAIL
route(w, 'tide')
# ---- east route: stepping pillars (two bob), ladder T1->T2, crates T2->T3, ladder T3->T4
PIL = [((24.6, 6.0), 1.4), ((26.8, 2.4), 2.8), ((25.6, -1.8), 4.2), ((23.2, -5.3), 5.4)]
for i, ((x, z), top) in enumerate(PIL):
    extra = {}
    if i in (1, 2):
        extra['moving'] = dict(travel=[0, .9, 0], period=4.0 + i * .6, phase=i * 1.1)
    item('sea_pillar', x, z, y=top - 8.0, name='Pillar%d' % i, **extra)
e = [[12.0, 0, 18.0]]
walk(e, [21.0, 0, 8.0])
for i, ((x, z), top) in enumerate(PIL):
    prev = e[-1]
    nxt = PIL[i + 1][0] if i + 1 < len(PIL) else (19.0, -5.4)
    d = (x - prev[0], z - prev[2]); dl = math.hypot(*d)
    hop(e, (x - d[0] / dl * .7, top, z - d[1] / dl * .7))
    d = (nxt[0] - x, nxt[1] - z); dl = math.hypot(*d)
    hop(e, (x + d[0] / dl * .7, top, z + d[1] / dl * .7))
hop(e, [19.0, 5.4, -5.4]); walk(e, [17.8, 5.4, -14.6]); walk(e, [17.8, 5.4, -16.0])
item('wood_ladder', 16.0, -16.0, y=5.4, angle=90)
e.append([14.8, 10.8, -16.0]); walk(e, [14.6, 10.8, -17.4])
for k, (x, z) in enumerate([(14.2, -19.2), (14.2, -21.4), (12.9, -23.6)]):
    for j in range(k + 1):
        item('beach_crate', x, z, y=10.8 + j * 1.8)
    e.append([x, 10.8 + (k + 1) * 1.8, z])
e.append([11.0, 16.2, -24.0]); walk(e, [10.6, 16.2, -30.0])
item('wood_ladder', 9.0, -30.0, y=16.2, angle=90)
e.append([7.8, 21.6, -30.0]); walk(e, [7.5, 21.6, -22.4]); walk(e, [-3.0, 21.6, -22.6])
e += TAIL
route(e, 'tide')
# ---- sweepers on the ramps' ledges and the T4 band
for x, y, z, s in [(5.0, 5.4, -6.6, 1.6), (-6.0, 10.8, -12.5, -1.8), (4.0, 16.2, -17.6, 1.9), (4.0, 21.6, -20.9, -2.0)]:
    m()['special'].append(dict(kind='sweeper', pos=[x, y, z], speed=s))
# ---- rest angle of every sweeper arm (direction (sin a, cos a)) chosen to stay clear of route points;
# in play the arms keep turning, this only fixes the pose the static checks see.
ALL = c + w + e
for s in m()['special']:
    if s['kind'] != 'sweeper':
        continue
    sx, sy, sz = s['pos']
    best = None
    for a in range(0, 180, 15):
        ux, uz = math.sin(math.radians(a)), math.cos(math.radians(a))
        dmin = 99
        for p in ALL:
            dx, dz = p[0] - sx, p[2] - sz
            if abs(p[1] - sy) > 3.5 or math.hypot(dx, dz) > 4.9:
                continue
            dmin = min(dmin, abs(dx * uz - dz * ux))
        if best is None or dmin > best[0]:
            best = (dmin, a)
    s['angle'] = best[1]
# ---- fortress dressing, summit
for x in (-14.0, -9.0):
    item('fortress_door', x, -4.0, angle=0)
for x, y, z in [(-12.0, 5.4 + 1.6, -10.0), (-7.0, 5.4 + 1.6, -10.0), (-9.0, 10.8 + 1.4, -15.0), (-4.5, 10.8 + 1.4, -15.0), (-6.5, 16.2 + 1.4, -20.0), (17.0, .0 + 1.6, -4.0)]:
    item('fortress_window', x, z, y=y, angle=0)
item('fortress_door', 3.5, -24.0, y=21.6, angle=0)
item('island_flag', -3.0, -35.0, y=32.4)
item('mushroom_umbrella', 1.6, -33.4, y=32.4); item('beach_crate', -1.6, -30.6, y=32.4)
item('mushroom_umbrella', -16.0, -7.0, y=5.4); item('beach_crate', -12.4, -6.0, y=5.4)
item('palm_tree', 18.0, -33.0, y=5.4); item('palm_tree', -18.6, -30.0, y=5.4); item('beach_umbrella', 13.5, -33.0, y=10.8)
# ---- swim rings in the lagoon (float up with the tide)
for x, z in [(-27.5, 16.0), (-27.0, 28.0), (27.5, 16.5), (27.0, 28.5)]:
    item('swim_ring', x, z, y=-.25, float_platform=True)
shot('overview', [58, 52, 62], [0, 12, -10]); shot('beach', [0, 3.2, 30], [0, 8, -12]); shot('fortress', [24, 12, 14], [0, 14, -18])
shot('lagoon_west', [-12, 7, 14], [-25, 3, -2]); shot('pillars', [13, 5, 12], [25, 3, 0]); shot('summit_top', [10, 36, -16], [0, 32, -32])
