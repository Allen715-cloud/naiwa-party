# ============================================================ 攀登顶峰 (island) — V40 奶蛙峰
# A steep rock peak in a lagoon (72 x 88) with a jade 奶蛙 on the summit (36). One long course
# spirals twice round the peak: 17 wooden stations joined by 16 different trap sections, from
# the beach (south) to the summit. The rock faces are too steep to walk, so the course is the way.
#   1 bobbing rock pillars   2 sweeper ramp     3 shuttle rafts     4 ladder tower
#   5 spinning disc          6 stilt discs + sweeper                7 sinking planks
#   8 dome ramp              9 spinning disc    10 swinging bridge  11 crate stairs
#   12 balance beam + sweeper                   13 floating rocks   14 double-sweeper ramp
#   15 sinking planks        16 ladder tower, then a crate step to the summit
new('climbing_summit', 'island', 40)
m()['size'] = [36, 44]
m()['floor_y'] = -2.2
FY = -2.2
CX, CZ = 0.0, -8.0
# Wide traps (spinning discs, the swing) sit on the outer, wider turn; short ones high up.
SECTIONS = [('pillars', 2.4), ('sweeper_ramp', 1.8), ('shuttle', 1.4), ('ladder', 4.0), ('spinner', 1.2), ('discs', 2.6),
            ('sink', 1.0), ('domes', 2.4), ('spinner', 1.0), ('swing', 1.2), ('crates', 3.6), ('beam', 1.4), ('rocks', 2.4),
            ('double', 2.0), ('sink', 1.2), ('ladder', 3.6)]
N = len(SECTIONS)
P, Y = [], [0.6]
for k in range(N + 1):
    th = math.radians(90 + 45 * k); R = 22 - .55 * k
    P.append((CX + R * math.cos(th), CZ + R * math.sin(th)))
for _, rise in SECTIONS:
    Y.append(round(Y[-1] + rise, 2))
pts = []
sweepers = []


def add(x, y, z):
    pts.append([round(x, 3), round(y, 3), round(z, 3)])


def walk_to(x, y, z, step=1.6):
    a = pts[-1]
    d = math.dist((a[0], a[2]), (x, z)); n = max(1, math.ceil(d / step))
    for i in range(1, n + 1):
        t = i / n
        add(a[0] + (x - a[0]) * t, a[1] + (y - a[1]) * t, a[2] + (z - a[2]) * t)


def unit(a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]; L = math.hypot(dx, dz)
    return (dx / L, dz / L), L


def at(p, u, s, n=(0, 0), t=0.0):
    return (p[0] + u[0] * s + n[0] * t, p[1] + u[1] * s + n[1] * t)


def yaw_z(u):
    """Godot yaw that turns local +z onto u."""
    return math.degrees(math.atan2(u[0], u[1]))


def yaw_x(u):
    """Godot yaw that turns local +x onto u."""
    return math.degrees(math.atan2(-u[1], u[0]))


def slab(name, a, ya, b, yb, width, mat, thick=.4):
    """Straight slab whose top surface runs from a (height ya) to b (height yb)."""
    (u, L) = unit(a, b)
    pitch = math.degrees(math.atan2(yb - ya, L))
    cy = (ya + yb) / 2 - thick / 2 * math.cos(math.radians(pitch))
    mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    box(name, [round(mx, 3), round(cy, 3), round(mz, 3)], [width, thick, round(math.hypot(L, yb - ya) + .02, 3)], mat, True)
    m()['boxes'][-1]['rot'] = [-pitch, yaw_z(u), 0]


def sweeper_at(x, y, z, speed, post=True):
    m()['special'].append(dict(kind='sweeper', pos=[round(x, 3), round(y, 3), round(z, 3)], speed=speed))
    if post:
        box('Sweeper post', [round(x, 3), (FY + y) / 2, round(z, 3)], [.35, y - FY, .35], 'iron', False)


def hop_platforms(centres, heights, u, half):
    for (cx, cz), h in zip(centres, heights):
        add(cx - u[0] * (half - .5), h, cz - u[1] * (half - .5))
        add(cx + u[0] * (half - .5), h, cz + u[1] * (half - .5))


# ---- ground: beach, wading shelves, the peak
box('Beach', [0, FY / 2, 29.2], [60, -FY, 25.6], 'sand')
for x in (-31.5, 31.5):
    box('Wading shelf', [x, FY + .55, 30.0], [3, 1.1, 24], 'sand')
box('Wading shelf', [0, FY + .55, 42.9], [66, 1.1, 1.8], 'sand')
item('island_peak', CX, CZ, y=0)
for x, z, k in [(-20, 36, 'palm_tree'), (19, 37, 'palm_tree'), (-26, 24, 'palm_tree'), (25, 25, 'palm_tree'), (-12, 39, 'beach_umbrella'), (12, 39, 'beach_umbrella_green'), (-18, 30, 'beach_umbrella_green'), (18.5, 30.5, 'beach_umbrella')]:
    item(k, x, z)
for z in (18.6, 20.4):
    for x in (-6.0, -3.6, 3.6, 6.0):
        item('bumper_dome', x + (.6 if z > 19 else 0), z)
for x, z in [(-34.2, 20.0), (-34.2, 33.0), (34.2, 20.5), (34.2, 33.5)]:
    item('swim_ring', x, z, y=-.25, float_platform=True)
# ---- stations
for k in range(N + 1):
    if k == 0:
        u_in = (0, -1)
    else:
        u_in, _ = unit(P[k - 1], P[k])
    u_out = unit(P[k], P[k + 1])[0] if k < N else u_in
    b = (u_in[0] + u_out[0], u_in[1] + u_out[1]); bl = math.hypot(*b)
    yaw = yaw_z((b[0] / bl, b[1] / bl))
    if k > 0 and SECTIONS[k - 1][0] == 'ladder':
        yaw = yaw_z(u_in)      # the tower face must look straight at the incoming ladder bridge
        # A stone block under the station, from just below the ladder's foot (not from the sea bed:
        # the lower turn of the course passes underneath).
        lo = Y[k - 1] - 2.0
        box('Ladder tower', [round(P[k][0], 3), round((lo + Y[k] - .5) / 2, 3), round(P[k][1], 3)], [4.4, round(Y[k] - .5 - lo, 3), 4.4], 'stone_grey', True, angle=yaw)
    item('wood_deck', P[k][0], P[k][1], y=Y[k], angle=round(yaw, 2), name='Station%02d' % k)
    nrm = (-u_out[1], u_out[0])
    item('pennant' if k % 2 else 'pennant_yellow', P[k][0] + nrm[0] * 1.9 - u_out[0] * 1.9, P[k][1] + nrm[1] * 1.9 - u_out[1] * 1.9, y=Y[k])
# ---- route: beach -> station 0
add(0, 0, 27.0); walk_to(0, 0, 17.4); add(0, Y[0], 15.6); walk_to(P[0][0], Y[0], P[0][1])
# ---- trap sections
for k, (kind, rise) in enumerate(SECTIONS):
    p0, p1 = P[k], P[k + 1]; ya, yb = Y[k], Y[k + 1]
    u, L = unit(p0, p1); nrm = (-u[1], u[0])
    G = L - 6.6
    A, B = at(p0, u, 3.3), at(p1, u, -3.3)
    e = at(p0, u, 1.7); walk_to(e[0], ya, e[1])
    if kind in ('pillars', 'rocks'):
        half = 1.2 if kind == 'pillars' else 1.4
        mcount = max(1, int((G - .8) // (2 * half + .8)))
        gap = (G - 2 * half * mcount) / (mcount + 1)
        cs, hs = [], []
        for j in range(mcount):
            s = gap * (j + 1) + half * (2 * j + 1)
            c = at(A, u, s); cs.append(c); hs.append(round(ya + (yb - ya) * (j + 1) / (mcount + 1), 2))
            extra = {}
            if j % 2 == 1 or kind == 'rocks':
                extra['moving'] = dict(travel=[0, .7, 0], period=3.6 + j * .4, phase=k * .7 + j)
            item('rock_pillar' if kind == 'pillars' else 'float_rock', c[0], c[1], y=hs[-1], angle=round(yaw_z(u), 2), name='%sStep%02d_%d' % (kind.title(), k, j), **extra)
        hop_platforms(cs, hs, u, half)
    elif kind in ('sweeper_ramp', 'double', 'beam', 'domes'):
        a2, b2 = at(p0, u, 2.0), at(p1, u, -2.0)
        width = {'beam': .9, 'domes': 4.6}.get(kind, 2.8)
        slab('Ramp %s %d' % (kind, k), a2, ya, b2, yb, width, 'oak' if kind != 'beam' else 'paint_red')
        span = math.dist(a2, b2)
        surf = lambda s: ya + (yb - ya) * s / span
        if kind == 'domes':
            for j in range(4):
                s = 2.0 + (span - 4.0) * j / 3
                c = at(a2, u, s, nrm, 1.6 if j % 2 else -1.6)
                item('bumper_dome', c[0], c[1], y=round(surf(s), 2), name='RampDome%02d_%d' % (k, j))
        if kind in ('sweeper_ramp', 'beam'):
            s = span / 2; c = at(a2, u, s, nrm, 2.3)
            sweeper_at(c[0], surf(s) - .2, c[1], 1.7 if k % 2 else -1.7)
        if kind == 'double':
            for j, s in enumerate((span * .33, span * .7)):
                c = at(a2, u, s, nrm, 2.3 if j == 0 else -2.3)
                sweeper_at(c[0], surf(s) - .2, c[1], 1.8 if j == 0 else -2.0)
        for j in range(1, 40):
            s = min(span - 1.3, j * 1.4)
            c = at(a2, u, s); add(c[0], surf(s), c[1])
            if s >= span - 1.3:
                break
    elif kind == 'shuttle':
        fr = [.3, .7] if G < 11 else [.24, .5, .76]
        cs, hs = [], []
        for j, f in enumerate(fr):
            c = at(A, u, G * f); cs.append(c); hs.append(round(ya + (yb - ya) * (j + 1) / (len(fr) + 1), 2))
            item('raft_platform', c[0], c[1], y=hs[-1], angle=round(yaw_z(u), 2), name='Shuttle%02d_%d' % (k, j),
                 moving=dict(travel=[round(nrm[0] * 2.2, 3), 0, round(nrm[1] * 2.2, 3)], period=3.4 + j * .5, phase=j * 1.7))
        hop_platforms(cs, hs, u, 1.5)
    elif kind == 'ladder':
        face = at(p1, u, -2.2)
        a2 = at(p0, u, 2.0)
        slab('Ramp ladder bridge %d' % k, a2, ya, at(face, u, .1), ya, 2.4, 'oak')
        item('wood_ladder', face[0], face[1], y=ya, angle=round(yaw_z((-u[0], -u[1])), 2))
        base = at(face, u, -1.5); walk_to(base[0], ya, base[1])
        top = at(face, u, 1.0); add(top[0], yb, top[1])
    elif kind == 'spinner':
        mid = ((A[0] + B[0]) / 2, (A[1] + B[1]) / 2); hm = round((ya + yb) / 2, 2)
        item('spin_disc', mid[0], mid[1], y=hm, angle=round(yaw_x(u), 2), name='Spinner%02d' % k)
        if G / 2 - 2.6 > 1.4:
            slab('Ramp spinner in %d' % k, at(p0, u, 2.0), ya, at(mid, u, -3.8), ya, 2.4, 'oak')
            slab('Ramp spinner out %d' % k, at(mid, u, 3.8), yb, at(p1, u, -2.0), yb, 2.4, 'oak')
            c = at(mid, u, -4.2); walk_to(c[0], ya, c[1])
        c = at(mid, u, -2.0); add(c[0], hm, c[1]); c = at(mid, u, 2.0); add(c[0], hm, c[1])
        if G / 2 - 2.6 > 1.4:
            c = at(mid, u, 4.2); add(c[0], yb, c[1])
    elif kind == 'swing':
        mid = ((A[0] + B[0]) / 2, (A[1] + B[1]) / 2); hm = round((ya + yb) / 2, 2)
        item('swing_bridge', mid[0], mid[1], y=hm, angle=round(yaw_x(u), 2), name='Swing%02d' % k)
        if G / 2 - 1.5 > 1.8:
            slab('Ramp swing in %d' % k, at(p0, u, 2.0), ya, at(mid, u, -2.9), ya, 2.4, 'oak')
            slab('Ramp swing out %d' % k, at(mid, u, 2.9), yb, at(p1, u, -2.0), yb, 2.4, 'oak')
            c = at(mid, u, -3.2); walk_to(c[0], ya, c[1])
        c = at(mid, u, -1.0); add(c[0], hm, c[1]); c = at(mid, u, 1.0); add(c[0], hm, c[1])
        if G / 2 - 1.5 > 1.8:
            c = at(mid, u, 3.2); add(c[0], yb, c[1])
    elif kind == 'discs':
        mcount = max(1, int((G - .8) // 4.9))
        gap = (G - 4.0 * mcount) / (mcount + 1)
        cs, hs = [], []
        for j in range(mcount):
            s = gap * (j + 1) + 2.0 * (2 * j + 1)
            c = at(A, u, s); cs.append(c); hs.append(round(ya + (yb - ya) * (j + 1) / (mcount + 1), 2))
            item('stilt_disc', c[0], c[1], y=hs[-1], name='Disc%02d_%d' % (k, j))
        sweeper_at(cs[mcount // 2][0], hs[mcount // 2], cs[mcount // 2][1], 1.6, post=False)
        for j, (c, h) in enumerate(zip(cs, hs)):
            if j == mcount // 2:
                # Round the sweeper motor in the middle of this disc.
                for s, t in ((-1.4, 1.0), (0, 1.5), (1.4, 1.0)):
                    q = at(c, u, s, nrm, t); add(q[0], h, q[1])
            else:
                for s in (-1.3, 1.3):
                    q = at(c, u, s); add(q[0], h, q[1])
    elif kind == 'sink':
        mcount = max(2, int((G - 2.0) // 2.6) + 1)
        for j in range(mcount):
            s = 1.0 + (G - 2.0) * j / (mcount - 1)
            c = at(A, u, s); h = round(ya + (yb - ya) * (j + 1) / (mcount + 1), 2)
            item('sink_plank', c[0], c[1], y=h, angle=round(yaw_z(u), 2), name='Sink%02d_%d' % (k, j), sink=1)
            add(c[0], h, c[1])
    elif kind == 'crates':
        bpos = at(p1, u, -3.0 - .95); apos = at(bpos, u, -1.95)
        slab('Ramp crate bridge %d' % k, at(p0, u, 2.0), ya, at(bpos, u, .9), ya, 2.6, 'oak')
        item('beach_crate', apos[0], apos[1], y=ya, angle=round(yaw_z(u), 2))
        item('beach_crate', bpos[0], bpos[1], y=ya, angle=round(yaw_z(u), 2)); item('beach_crate', bpos[0], bpos[1], y=round(ya + 1.8, 2), angle=round(yaw_z(u), 2))
        c = at(apos, u, -1.6); walk_to(c[0], ya, c[1])
        add(apos[0], ya + 1.8, apos[1]); add(bpos[0], ya + 3.6, bpos[1])
    if kind != 'ladder':
        e = at(p1, u, -1.7); add(e[0], yb, e[1])
    walk_to(p1[0], yb, p1[1])
# ---- summit: a crate step on the last station, then the plateau
toward = unit(P[N], (CX, CZ))[0]
c = at(P[N], toward, 1.7); item('beach_crate', c[0], c[1], y=Y[N], angle=round(yaw_z(toward), 2))
add(c[0], Y[N] + 1.8, c[1])
for s in (5.0, 6.6, 8.6):
    q = at(P[N], toward, s); add(q[0], 36.0, q[1])
route(pts, 'tide')
# ---- sweeper rest angles (the arms keep turning in play): keep the static pose off the route
for s in m()['special']:
    if s['kind'] != 'sweeper':
        continue
    sx, sy, sz = s['pos']; best = None
    for a in range(0, 180, 15):
        ux, uz = math.sin(math.radians(a)), math.cos(math.radians(a)); dmin = 99
        for p in pts:
            dx, dz = p[0] - sx, p[2] - sz
            if abs(p[1] - sy) > 3.5 or math.hypot(dx, dz) > 4.9:
                continue
            dmin = min(dmin, abs(dx * uz - dz * ux))
        if best is None or dmin > best[0]:
            best = (dmin, a)
    s['angle'] = best[1]
shot('overview', [60, 58, 66], [0, 14, -8]); shot('beach', [0, 3.2, 34], [0, 12, -8]); shot('first_turn', [-26, 9, 22], [-16, 4, 2])
shot('ladder_spinner', [-30, 16, -10], [-18, 10, -22]); shot('high_course', [26, 34, 12], [12, 24, -14]); shot('summit_top', [12, 44, 12], [0, 37, -8])
