# ============================================================ 攀登顶峰 (island) — V41 奶蛙峰
# A steep rock peak in a lagoon (72 x 88) with a laughing 奶蛙 statue on the summit (48.6). One long course
# spirals three times round the peak: 25 wooden stations joined by 24 trap sections. The rock
# faces are too steep to walk, so the course is the way up. V41: taller (3 laps), faster traps,
# no bumper domes, and four new traps — swinging log rams, backward conveyor ramps, vanishing
# neon tiles and gusting wind fans.
new('climbing_summit', 'island', 40)
m()['size'] = [36, 44]
m()['floor_y'] = -2.2
FY = -2.2
CX, CZ = 0.0, -8.0
SECTIONS = [
    # lap 1 (widest)
    ('pillars', 2.2), ('sweeper_ramp', 1.8), ('shuttle', 1.4), ('ladder', 4.0), ('spinner', 1.2), ('discs', 2.4), ('ram_bridge', 1.2), ('sink', 1.0),
    # lap 2
    ('conveyor', 2.2), ('spinner', 1.0), ('swing', 1.2), ('blink', 1.6), ('crates', 3.6), ('fan_beam', 1.2), ('rocks', 2.4), ('double', 2.0),
    # lap 3 (narrowest, highest)
    ('ladder', 3.6), ('ram_bridge', 1.0), ('shuttle', 1.4), ('blink', 1.6), ('beam', 1.4), ('conveyor', 2.0), ('sink', 1.2), ('ladder', 3.6)]
N = len(SECTIONS)
P, Y = [], [0.6]
for k in range(N + 1):
    th = math.radians(90 + 45 * k); R = 24 - .35 * k
    P.append((CX + R * math.cos(th), CZ + R * math.sin(th)))
for _, rise in SECTIONS:
    Y.append(round(Y[-1] + rise, 2))
SUMMIT = round(Y[N] + 1.8, 2)
pts = []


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
    return math.degrees(math.atan2(u[0], u[1]))


def yaw_x(u):
    return math.degrees(math.atan2(-u[1], u[0]))


def slab(name, a, ya, b, yb, width, mat, thick=.4):
    (u, L) = unit(a, b)
    pitch = math.degrees(math.atan2(yb - ya, L))
    cy = (ya + yb) / 2 - thick / 2 * math.cos(math.radians(pitch))
    box(name, [round((a[0] + b[0]) / 2, 3), round(cy, 3), round((a[1] + b[1]) / 2, 3)], [width, thick, round(math.hypot(L, yb - ya) + .02, 3)], mat, True)
    m()['boxes'][-1]['rot'] = [-pitch, yaw_z(u), 0]


def sweeper_at(x, y, z, speed, post=True):
    m()['special'].append(dict(kind='sweeper', pos=[round(x, 3), round(y, 3), round(z, 3)], speed=speed))
    if post:
        box('Sweeper post', [round(x, 3), (FY + y) / 2, round(z, 3)], [.35, y - FY, .35], 'iron', False)


def hop_platforms(centres, heights, u, half):
    for (cx, cz), h in zip(centres, heights):
        add(cx - u[0] * (half - .5), h, cz - u[1] * (half - .5))
        add(cx + u[0] * (half - .5), h, cz + u[1] * (half - .5))


def spaced(G, half, extra=.8):
    """Platform centres along a gap G with equal gaps (never overlapping, gaps >= ~0.8)."""
    count = max(1, int((G - extra) // (2 * half + extra)))
    gap = (G - 2 * half * count) / (count + 1)
    return [gap * (j + 1) + half * (2 * j + 1) for j in range(count)]


def ramp_points(a2, ya, b2, yb):
    span = math.dist(a2, b2); (u, _) = unit(a2, b2)
    for j in range(1, 60):
        s = min(span - 1.3, j * 1.4)
        c = at(a2, u, s); add(c[0], ya + (yb - ya) * s / span, c[1])
        if s >= span - 1.3:
            break


# ---- ground: beach, wading shelves, the peak
box('Beach', [0, FY / 2, 30.8], [60, -FY, 22.4], 'sand')
for x in (-31.5, 31.5):
    box('Wading shelf', [x, FY + .55, 31.0], [3, 1.1, 22], 'sand')
box('Wading shelf', [0, FY + .55, 42.9], [66, 1.1, 1.8], 'sand')
item('island_peak', CX, CZ, y=0)
# The laughing 奶蛙 statue (real character model, about 7 tall) faces the beach from the plateau.
m()['special'].append(dict(kind='naifrog_statue', pos=[CX, SUMMIT, CZ - 2.5], scale=3.2))
for x, z, k in [(-20, 36, 'palm_tree'), (19, 37, 'palm_tree'), (-26, 24, 'palm_tree'), (25, 25, 'palm_tree'), (-12, 39, 'beach_umbrella'), (12, 39, 'beach_umbrella_green'), (-18, 30, 'beach_umbrella_green'), (18.5, 30.5, 'beach_umbrella')]:
    item(k, x, z)
for x, z in [(-34.2, 22.0), (-34.2, 33.0), (34.2, 22.5), (34.2, 33.5)]:
    item('swim_ring', x, z, y=-.25, float_platform=True)
# ---- stations (lap 1 on stilts, laps 2-3 hang off the rock on braces)
for k in range(N + 1):
    u_in = (0, -1) if k == 0 else unit(P[k - 1], P[k])[0]
    u_out = unit(P[k], P[k + 1])[0] if k < N else u_in
    out = unit((CX, CZ), P[k])[0]
    if k <= 8:
        b = (u_in[0] + u_out[0], u_in[1] + u_out[1]); bl = math.hypot(*b); yaw = yaw_z((b[0] / bl, b[1] / bl)); kind = 'wood_deck'
    else:
        yaw = yaw_z(out); kind = 'wood_deck_bracket'
    if k > 0 and SECTIONS[k - 1][0] == 'ladder':
        yaw = yaw_z(u_in)
        lo = Y[k - 1] - 2.0
        box('Ladder tower', [round(P[k][0], 3), round((lo + Y[k] - .5) / 2, 3), round(P[k][1], 3)], [4.4, round(Y[k] - .5 - lo, 3), 4.4], 'stone_grey', True, angle=yaw)
        kind = 'wood_deck'
    item(kind, P[k][0], P[k][1], y=Y[k], angle=round(yaw, 2), name='Station%02d' % k)
    nrm = (-u_out[1], u_out[0])
    item('pennant' if k % 2 else 'pennant_yellow', P[k][0] + nrm[0] * 1.9 - u_out[0] * 1.9, P[k][1] + nrm[1] * 1.9 - u_out[1] * 1.9, y=Y[k])
# ---- route: beach -> station 0
add(0, 0, 27.0); walk_to(0, 0, 20.6); add(0, Y[0], 18.4); walk_to(P[0][0], Y[0], P[0][1])
# ---- trap sections
for k, (kind, rise) in enumerate(SECTIONS):
    p0, p1 = P[k], P[k + 1]; ya, yb = Y[k], Y[k + 1]
    u, L = unit(p0, p1); nrm = (-u[1], u[0])
    inward = (CX - (p0[0] + p1[0]) / 2) * nrm[0] + (CZ - (p0[1] + p1[1]) / 2) * nrm[1] > 0   # +nrm points at the peak
    G = L - 6.6
    A, B = at(p0, u, 3.3), at(p1, u, -3.3)
    e = at(p0, u, 1.7); walk_to(e[0], ya, e[1])
    a2, b2 = at(p0, u, 2.0), at(p1, u, -2.0)
    span = math.dist(a2, b2)
    surf = lambda s: ya + (yb - ya) * s / span
    if kind in ('pillars', 'rocks', 'blink'):
        half = {'pillars': 1.2, 'rocks': 1.4, 'blink': 1.2}[kind]
        cs, hs = [], []
        for j, s in enumerate(spaced(G, half)):
            c = at(A, u, s); cs.append(c); hs.append(round(ya + (yb - ya) * (j + 1) / (len(spaced(G, half)) + 1), 2))
            extra = {}
            if kind == 'blink':
                extra['blink'] = [3.4, 2.3, round(j * 1.15 + k * .4, 2)]
            elif j % 2 == 1 or kind == 'rocks':
                extra['moving'] = dict(travel=[0, .95, 0], period=round(1.8 + j * .25, 2), phase=round(k * .7 + j, 2))
            key = {'pillars': 'rock_pillar', 'rocks': 'float_rock', 'blink': 'blink_tile'}[kind]
            item(key, c[0], c[1], y=hs[-1], angle=round(yaw_z(u), 2), name='%sStep%02d_%d' % (kind.title(), k, j), **extra)
        hop_platforms(cs, hs, u, half)
    elif kind in ('sweeper_ramp', 'double', 'beam'):
        slab('Ramp %s %d' % (kind, k), a2, ya, b2, yb, .9 if kind == 'beam' else 2.8, 'paint_red' if kind == 'beam' else 'oak')
        if kind in ('sweeper_ramp', 'beam'):
            c = at(a2, u, span / 2, nrm, 2.3); sweeper_at(c[0], surf(span / 2) - .2, c[1], 2.7 if k % 2 else -2.7)
        else:
            for j, s in enumerate((span * .33, span * .7)):
                c = at(a2, u, s, nrm, 2.3 if j == 0 else -2.3); sweeper_at(c[0], surf(s) - .2, c[1], 2.8 if j == 0 else -3.0)
        ramp_points(a2, ya, b2, yb)
    elif kind == 'ram_bridge':
        # Swinging log rams cross the bridge sideways at chest height.
        slab('Ramp ram bridge %d' % k, a2, ya, b2, yb, 2.6, 'oak')
        rams = [.5] if span < 10 else [.33, .7]
        for j, f in enumerate(rams):
            c = at(a2, u, span * f)
            m()['special'].append(dict(kind='pendulum', pos=[round(c[0], 3), round(surf(span * f) + 6.0, 3), round(c[1], 3)], angle=round(yaw_x(nrm), 2),
                                       amplitude=.95, length=5.0, period=2.3 + j * .4, phase=j * 1.6))
        ramp_points(a2, ya, b2, yb)
    elif kind == 'conveyor':
        # A belt running back down the ramp: stop and you ride back to the start.
        slab('Ramp conveyor %d' % k, a2, ya, b2, yb, 2.8, 'rubber')
        for j in range(int(span // 1.4)):
            s = .7 + j * 1.4
            c = at(a2, u, s); h = surf(s) + .02
            for side in (-1, 1):
                q = at(c, u, -.25, nrm, side * .5)
                box('Belt chevron', [round(q[0], 3), round(h, 3), round(q[1], 3)], [.12, .02, .8], 'yellow', False, angle=round(yaw_z(u) + side * 50, 1))
        m()['special'].append(dict(kind='conveyor', a=[round(a2[0], 3), ya, round(a2[1], 3)], b=[round(b2[0], 3), yb, round(b2[1], 3)], half_width=1.4, speed=2.8))
        ramp_points(a2, ya, b2, yb)
    elif kind == 'fan_beam':
        # Narrow beam; fans on the peak side gust players off towards the sea.
        slab('Ramp fan beam %d' % k, a2, ya, b2, yb, 1.3, 'oak')
        side = 1 if inward else -1
        for j, f in enumerate((.3, .72)):
            c = at(a2, u, span * f, nrm, side * 3.4)
            blow = (-nrm[0] * side, -nrm[1] * side)
            m()['special'].append(dict(kind='fan', pos=[round(c[0], 3), round(surf(span * f) + .6, 3), round(c[1], 3)], angle=round(yaw_z(blow), 2),
                                       zone=[2.3, 7.0], period=3.6, gust=1.5, phase=j * 1.8, strength=9.0))
        ramp_points(a2, ya, b2, yb)
    elif kind == 'shuttle':
        offs = spaced(G, 1.5, 1.1)
        cs, hs = [], []
        for j, s in enumerate(offs):
            c = at(A, u, s); cs.append(c); hs.append(round(ya + (yb - ya) * (j + 1) / (len(offs) + 1), 2))
            item('raft_platform', c[0], c[1], y=hs[-1], angle=round(yaw_z(u), 2), name='Shuttle%02d_%d' % (k, j),
                 moving=dict(travel=[round(nrm[0] * 2.6, 3), 0, round(nrm[1] * 2.6, 3)], period=round(2.2 + j * .3, 2), phase=j * 1.7))
        hop_platforms(cs, hs, u, 1.5)
    elif kind == 'ladder':
        face = at(p1, u, -2.2)
        slab('Ramp ladder bridge %d' % k, a2, ya, at(face, u, .1), ya, 2.4, 'oak')
        item('wood_ladder', face[0], face[1], y=ya, angle=round(yaw_z((-u[0], -u[1])), 2))
        base = at(face, u, -1.5); walk_to(base[0], ya, base[1])
        top = at(face, u, 1.0); add(top[0], yb, top[1])
    elif kind in ('spinner', 'swing'):
        mid = ((A[0] + B[0]) / 2, (A[1] + B[1]) / 2); hm = round((ya + yb) / 2, 2)
        half, room = (2.7, 1.4) if kind == 'spinner' else (1.6, 1.8)
        item('spin_disc' if kind == 'spinner' else 'swing_bridge', mid[0], mid[1], y=hm, angle=round(yaw_x(u), 2), name='%s%02d' % (kind.title(), k))
        bridged = G / 2 - (half - .3) > room
        if bridged:
            slab('Ramp %s in %d' % (kind, k), a2, ya, at(mid, u, -(half + 1.1)), ya, 2.4, 'oak')
            slab('Ramp %s out %d' % (kind, k), at(mid, u, half + 1.1), yb, b2, yb, 2.4, 'oak')
            c = at(mid, u, -(half + 1.5)); walk_to(c[0], ya, c[1])
        r = 2.0 if kind == 'spinner' else 1.0
        c = at(mid, u, -r); add(c[0], hm, c[1]); c = at(mid, u, r); add(c[0], hm, c[1])
        if bridged:
            c = at(mid, u, half + 1.5); add(c[0], yb, c[1])
    elif kind == 'discs':
        cs, hs = [], []
        offs = spaced(G, 2.0, .9)
        for j, s in enumerate(offs):
            c = at(A, u, s); cs.append(c); hs.append(round(ya + (yb - ya) * (j + 1) / (len(offs) + 1), 2))
            item('stilt_disc', c[0], c[1], y=hs[-1], name='Disc%02d_%d' % (k, j))
        mid = len(cs) // 2
        sweeper_at(cs[mid][0], hs[mid], cs[mid][1], 2.6, post=False)
        for j, (c, h) in enumerate(zip(cs, hs)):
            if j == mid:
                for s, t in ((-1.4, 1.0), (0, 1.5), (1.4, 1.0)):
                    q = at(c, u, s, nrm, t); add(q[0], h, q[1])
            else:
                for s in (-1.3, 1.3):
                    q = at(c, u, s); add(q[0], h, q[1])
    elif kind == 'sink':
        offs = spaced(G, 1.0, .6)
        for j, s in enumerate(offs):
            c = at(A, u, s); h = round(ya + (yb - ya) * (j + 1) / (len(offs) + 1), 2)
            item('sink_plank', c[0], c[1], y=h, angle=round(yaw_z(u), 2), name='Sink%02d_%d' % (k, j), sink=1)
            add(c[0], h, c[1])
    elif kind == 'crates':
        bpos = at(p1, u, -3.0 - .95); apos = at(bpos, u, -1.95)
        slab('Ramp crate bridge %d' % k, a2, ya, at(bpos, u, .9), ya, 2.6, 'oak')
        item('beach_crate', apos[0], apos[1], y=ya, angle=round(yaw_z(u), 2))
        item('beach_crate', bpos[0], bpos[1], y=ya, angle=round(yaw_z(u), 2)); item('beach_crate', bpos[0], bpos[1], y=round(ya + 1.8, 2), angle=round(yaw_z(u), 2))
        c = at(apos, u, -1.6); walk_to(c[0], ya, c[1])
        add(apos[0], ya + 1.8, apos[1]); add(bpos[0], ya + 3.6, bpos[1])
    if kind != 'ladder':
        e = at(p1, u, -1.7); add(e[0], yb, e[1])
    walk_to(p1[0], yb, p1[1])
# ---- summit: a short ramp from the last station up onto the plateau
toward, dist = unit(P[N], (CX, CZ))
rim = dist - 9.0
a2, b2 = at(P[N], toward, 2.0), at(P[N], toward, rim + .8)
slab('Ramp summit', a2, Y[N], b2, SUMMIT, 2.8, 'oak')
c = at(P[N], toward, 1.7); add(c[0], Y[N], c[1])
ramp_points(a2, Y[N], b2, SUMMIT)
for s in (rim + 1.2, rim + 2.8):
    q = at(P[N], toward, s); add(q[0], SUMMIT, q[1])
route(pts, 'tide')
m()['summit_height'] = SUMMIT
m()['station_heights'] = Y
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
shot('overview', [70, 70, 78], [0, 18, -8]); shot('beach', [0, 3.2, 34], [0, 16, -8]); shot('first_turn', [-28, 9, 24], [-17, 5, 3])
shot('lap2', [-34, 26, -14], [-18, 18, -20]); shot('lap3', [30, 46, 8], [14, 38, -12]); shot('summit_top', [14, 58, 12], [0, 50, -8])
