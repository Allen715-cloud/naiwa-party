# ============================================================ 攀登顶峰 (island) — V73 奶蛙峰
# A steep rock peak in a lagoon with a laughing 奶蛙 statue on the summit (48.6). One long course spirals
# round the peak: 25 wooden stations joined by 24 trap sections (same order and climb as V41).
# V73 rework (冲冲榜 feedback):
#   * every hop trap has real gaps: no single sprint jump clears a platform (skip >= reach + margin),
#     each hop is still an easy jump; leftover length becomes plain approach ramps at the stations;
#     each section's arc is as long as its trap needs (sections no longer all 45 degrees);
#   * the two-sweeper ramp spaces its sweepers (shorter bars, a safe pocket between them); the
#     spinning disc and the swing sit 2.6 / 3.0 from both landings, so you have to ride them;
#     pillars bob higher, rafts swing wider and out of step, floating rocks drift;
#   * no pennants and no deck corner posts; supports (stilts, posts) reach the sea bed only where
#     nothing walkable is below them; V75: and only near the water (POST_MAX) - higher pieces float,
#     the braces into the rock are gone;
#   * the lagoon is shallow (sea bed 1.2 below the beach) with sand slopes up onto the beach, so a
#     fall into the sea means wading back to the start.
new('climbing_summit', 'island', 40)
m()['size'] = [36, 44]
FY = -1.2
m()['floor_y'] = FY
CX, CZ = 0.0, -8.0
TOP = 48.6
SECTIONS = [
    # lap 1 (widest)
    ('pillars', 2.2), ('sweeper_ramp', 1.8), ('shuttle', 1.4), ('ladder', 4.0), ('spinner', 1.2), ('discs', 2.4), ('ram_bridge', 1.2), ('sink', 1.0),
    # lap 2
    ('conveyor', 2.2), ('spinner', 1.0), ('swing', 1.2), ('blink', 1.6), ('crates', 3.6), ('fan_beam', 1.2), ('rocks', 2.4), ('double', 2.0),
    # lap 3 (narrowest, highest)
    ('ladder', 3.6), ('ram_bridge', 1.0), ('shuttle', 1.4), ('blink', 1.6), ('beam', 1.4), ('conveyor', 2.0), ('sink', 1.2), ('ladder', 3.6)]
N = len(SECTIONS)
# Hop traps: module, width along the course, gap, count. Gaps are set so that skipping a platform
# (2 gaps + 1 width) is beyond a sprint jump, while one gap is a comfortable jump.
HOPS = {'pillars': ('rock_pillar', 2.4, 3.0, 2), 'rocks': ('float_rock', 2.8, 2.9, 2), 'blink': ('blink_tile', 2.4, 3.1, 2),
        'shuttle': ('raft_platform', 3.0, 2.9, 2), 'sink': ('sink_plank', 2.0, 3.3, 2), 'discs': ('stilt_disc', 4.0, 2.5, 2)}
RIDES = {'spinner': (2.7, 2.6), 'swing': (1.6, 3.0)}   # half length, gap to each landing
DOUBLE_SPAN = 17.0


def reach(dy):
    """Widest gap (edge to edge) a sprint jump clears landing dy higher (player.gd: sprint 7 x 1.12 in
    the air, jump 10 up, gravity 23), plus about a body radius of take-off and landing slack."""
    t = (10 + math.sqrt(max(0.0, 100 - 46 * dy))) / 23
    return 7.84 * t + 1.0


def need(kind):
    """Free length (between the two station decks) a section needs."""
    if kind in HOPS:
        _, w, g, n = HOPS[kind]
        return n * w + (n + 1) * g
    if kind in RIDES:
        half, g = RIDES[kind]
        return 2 * half + 2 * g + .8
    if kind == 'double':
        return DOUBLE_SPAN - .4
    return 8.0


P, Y, R = [], [0.6], []
th = 90.0
for k in range(N + 1):
    r = 25.0 - .26 * k; R.append(r)
    P.append((CX + r * math.cos(math.radians(th)), CZ + r * math.sin(math.radians(th))))
    if k < N:
        want_len = need(SECTIONS[k][0]) + 4.4 + .5
        th += max(40.0, math.degrees(2 * math.asin(min(.98, want_len / (2 * (r - .13))))))
for _, rise in SECTIONS:
    Y.append(round(Y[-1] + rise, 2))
SUMMIT = round(Y[N] + 1.8, 2)
pts = []
FOOT = []      # walkable footprints (x, z, radius, top y): supports may not stand in them
SUPPORTS = []  # vertical supports / rods (sampled points) for the lint
REPORT = []


def rad(y):
    """Radius of the rock peak at height y (island_peak: r 16 at -2.2 to r 9 at the summit)."""
    return 16.0 - 7.0 * (y + 2.2) / (TOP + 2.2)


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


def slab(name, a, ya, b, yb, width, mat, thick=.4, walk=True):
    (u, L) = unit(a, b)
    pitch = math.degrees(math.atan2(yb - ya, L))
    cy = (ya + yb) / 2 - thick / 2 * math.cos(math.radians(pitch))
    box(name, [round((a[0] + b[0]) / 2, 3), round(cy, 3), round((a[1] + b[1]) / 2, 3)], [width, thick, round(math.hypot(L, yb - ya) + .02, 3)], mat, True)
    m()['boxes'][-1]['rot'] = [-pitch, yaw_z(u), 0]
    if walk:
        for i in range(int(L // .8) + 1):
            s = min(L, i * .8); c = at(a, u, s); FOOT.append((c[0], c[1], width / 2 + .3, ya + (yb - ya) * s / L))


def rod(name, a, b, t, mat):
    """A thin straight member from a to b (3D points), no collision."""
    h = math.dist((a[0], a[2]), (b[0], b[2]))
    u = ((b[0] - a[0]) / h, (b[2] - a[2]) / h) if h > 1e-6 else (0.0, 1.0)
    pitch = math.degrees(math.atan2(b[1] - a[1], h))
    box(name, [round((a[0] + b[0]) / 2, 3), round((a[1] + b[1]) / 2, 3), round((a[2] + b[2]) / 2, 3)], [t, t, round(math.dist(a, b), 3)], mat, False)
    m()['boxes'][-1]['rot'] = [-pitch, yaw_z(u), 0]
    for i in range(9):
        f = i / 8; SUPPORTS.append((name, a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f))


def walk_under(x, z, top, r=.3):
    """Is anything walkable below `top` near a vertical support at (x, z)?"""
    return any(fy < top - .6 and math.hypot(x - fx, z - fz) < fr + r + .6 for fx, fz, fr, fy in FOOT)


POST_MAX = 9.0   # V75: posts only where they are short (near the water); higher pieces float - the long
                 # stilts and the braces into the rock cluttered the view (user)


def support(name, x, z, top, t=.3, mat='wood'):
    """Hold something up from `top`: a post down to the sea bed when it is short and nothing walkable is below
    it, otherwise nothing (V75: the braces into the rock face are gone)."""
    if top - FY > POST_MAX:
        return 'none'
    if not walk_under(x, z, top, t):
        box(name, [round(x, 3), round((top + FY - .3) / 2, 3), round(z, 3)], [t, round(top - FY + .3, 3), t], mat, False)
        for i in range(9):
            SUPPORTS.append((name, x, FY + (top - FY) * i / 8, z))
        return 'post'
    return 'none'


def sweeper_at(x, y, z, speed, post=True, length=9.0):
    m()['special'].append(dict(kind='sweeper', pos=[round(x, 3), round(y, 3), round(z, 3)], speed=speed, length=length))
    FOOT.append((x, z, length / 2 + .3, y))   # nothing may stand where the bar sweeps
    if post:
        support('Sweeper post', x, z, y, .35, 'iron')


def hop_platforms(centres, heights, u, half):
    for (cx, cz), h in zip(centres, heights):
        add(cx - u[0] * (half - .5), h, cz - u[1] * (half - .5))
        add(cx + u[0] * (half - .5), h, cz + u[1] * (half - .5))


def ramp_points(a2, ya, b2, yb):
    span = math.dist(a2, b2); (u, _) = unit(a2, b2)
    for j in range(1, 60):
        s = min(span - 1.3, j * 1.4)
        c = at(a2, u, s); add(c[0], ya + (yb - ya) * s / span, c[1])
        if s >= span - 1.3:
            break


def landings(k, p0, p1, u, L, ya, yb, total, g_min):
    """Approach / exit for a gap trap: the trap (total long, outer gaps g_min) sits centred between
    the decks; spare length becomes plain ramps at each deck. Returns where the trap's first gap
    starts (from p0) and the outer gap actually used."""
    spare = (L - 4.4) - total
    assert spare > -1e-6, (k, SECTIONS[k][0], L, total)
    if spare < .8:
        return 2.2, g_min + spare / 2
    s_in, s_out = 2.2 + spare / 2, L - 2.2 - spare / 2
    slab('Ramp approach %d' % k, at(p0, u, 2.0), ya, at(p0, u, s_in), ya, 2.6, 'oak')
    slab('Ramp exit %d' % k, at(p0, u, s_out), yb, at(p1, u, -2.0), yb, 2.6, 'oak')
    e = at(p0, u, s_in - .6); walk_to(e[0], ya, e[1])
    return s_in, g_min


# ---- ground: beach with sand slopes down into the shallow lagoon, the peak
box('Beach', [0, FY / 2, 30.8], [60, -FY, 22.4], 'sand')
slab('Shore slope', (0, 19.62), 0.0, (0, 15.4), FY, 60, 'sand', .8, walk=False)
for s in (-1, 1):
    slab('Shore slope', (s * 29.98, 30.8), 0.0, (s * 34.2, 30.8), FY, 22.4, 'sand', .8, walk=False)
item('island_peak', CX, CZ, y=0)
# The laughing 奶蛙 statue (real character model, about 7 tall) faces the beach from the plateau.
m()['special'].append(dict(kind='naifrog_statue', pos=[CX, SUMMIT, CZ - 2.5], scale=3.2))
for x, z, k in [(-20, 36, 'palm_tree'), (19, 37, 'palm_tree'), (-26, 24, 'palm_tree'), (25, 25, 'palm_tree'), (-12, 39, 'beach_umbrella'), (12, 39, 'beach_umbrella_green'), (-18, 30, 'beach_umbrella_green'), (18.5, 30.5, 'beach_umbrella')]:
    item(k, x, z)
for x, z in [(-34.6, 21.0), (-34.6, 40.0), (34.6, 21.5), (34.6, 40.5)]:
    item('swim_ring', x, z, y=-.25, float_platform=True)
for k in range(N + 1):
    FOOT.append((P[k][0], P[k][1], 3.2, Y[k]))
# ---- route: beach -> station 0
add(0, 0, 27.0); walk_to(0, 0, 20.6); add(0, Y[0], 18.4); walk_to(P[0][0], Y[0], P[0][1])
# ---- trap sections
for k, (kind, rise) in enumerate(SECTIONS):
    p0, p1 = P[k], P[k + 1]; ya, yb = Y[k], Y[k + 1]
    u, L = unit(p0, p1); nrm = (-u[1], u[0])
    inward = (CX - (p0[0] + p1[0]) / 2) * nrm[0] + (CZ - (p0[1] + p1[1]) / 2) * nrm[1] > 0   # +nrm points at the peak
    e = at(p0, u, 1.7); walk_to(e[0], ya, e[1])
    a2, b2 = at(p0, u, 2.0), at(p1, u, -2.0)
    span = math.dist(a2, b2)
    surf = lambda s: ya + (yb - ya) * s / span
    note = ''
    if kind in HOPS:
        key, w, g, n = HOPS[kind]
        s0, g_out = landings(k, p0, p1, u, L, ya, yb, n * w + (n + 1) * g, g)
        cs, hs = [], []
        for j in range(n):
            s = s0 + g_out + w / 2 + j * (w + g)
            c = at(p0, u, s); cs.append(c); hs.append(round(ya + (yb - ya) * (j + 1) / (n + 1), 2))
            extra, drift = {}, 0.0
            if kind == 'blink':
                extra['blink'] = [3.4, 2.3, round(j * 1.7 + k * .4, 2)]
            elif kind == 'pillars':
                # Every pillar bobs 1.3 up and down, out of step: time the jump for when it is low.
                extra['moving'] = dict(travel=[0, 1.3, 0], period=round(2.4 + j * .5, 2), phase=round(k * .7 + j * 1.9, 2))
            elif kind == 'rocks':
                drift = 1.3
                extra['moving'] = dict(travel=[round(nrm[0] * 1.3, 3), .8, round(nrm[1] * 1.3, 3)], period=round(2.6 + j * .4, 2), phase=round(k * .7 + j * 2.2, 2))
            elif kind == 'shuttle':
                # Rafts swing 3.6 to each side, opposite each other: only lined up now and then.
                drift = 3.6
                extra['moving'] = dict(travel=[round(nrm[0] * 3.6, 3), 0, round(nrm[1] * 3.6, 3)], period=round(2.8 + j * .4, 2), phase=round(j * math.pi, 3))
            elif kind == 'sink':
                extra['sink'] = 1
            if kind == 'discs':
                item(key, c[0], c[1], y=hs[-1], name='Disc%02d_%d' % (k, j))
                support('Disc stilt', c[0], c[1], hs[-1] - 2.5, .4, 'iron')
            else:
                item(key, c[0], c[1], y=hs[-1], angle=round(yaw_z(u), 2), name='%sStep%02d_%d' % (kind.title(), k, j), **extra)
            for f in (-1, -.5, 0, .5, 1):   # wherever it drifts to
                FOOT.append((c[0] + nrm[0] * drift * f, c[1] + nrm[1] * drift * f, w * .72, hs[-1] + (1.3 if kind == 'pillars' else .8 if kind == 'rocks' else 0)))
        if kind == 'discs':
            mid = len(cs) - 1
            sweeper_at(cs[mid][0], hs[mid], cs[mid][1], 2.6, post=False, length=6.0)
            for j, (c, h) in enumerate(zip(cs, hs)):
                if j == mid:
                    for s, t in ((-1.4, 1.0), (0, 1.5), (1.4, 1.0)):
                        q = at(c, u, s, nrm, t); add(q[0], h, q[1])
                else:
                    for s in (-1.3, 1.3):
                        q = at(c, u, s); add(q[0], h, q[1])
        elif kind == 'sink':
            for c, h in zip(cs, hs):
                add(c[0], h, c[1])
        else:
            hop_platforms(cs, hs, u, w / 2)
        if s0 > 2.2:
            e = at(p0, u, L - s0 + .6); add(e[0], yb, e[1])
        skip = 2 * g + w; gaps = [round(g_out, 2)] + [g] * (n - 1) + [round(g_out, 2)]
        dy2 = (yb - ya) * 2 / (n + 1)
        note = 'gaps %s, skip %.1f vs reach %.1f' % (gaps, skip, reach(dy2))
        REPORT.append((k, kind, round(L, 1), skip > reach(dy2) + .3 and max(gaps) < reach((yb - ya) / (n + 1)) - 1.5, note))
    elif kind in RIDES:
        half, g = RIDES[kind]
        s0, g_out = landings(k, p0, p1, u, L, ya, yb, 2 * half + 2 * g, g)
        mid = at(p0, u, s0 + g_out + half); hm = round((ya + yb) / 2, 2)
        item('spin_disc' if kind == 'spinner' else 'swing_bridge', mid[0], mid[1], y=hm, angle=round(yaw_x(u), 2), name='%s%02d' % (kind.title(), k))
        if kind == 'spinner':
            support('Spinner stilt', mid[0], mid[1], hm - 3.2, .45, 'iron')
        FOOT.append((mid[0], mid[1], half + (2.6 if kind == 'swing' else .3), hm))
        r = 2.0 if kind == 'spinner' else 1.0
        c = at(mid, u, -r); add(c[0], hm, c[1]); c = at(mid, u, r); add(c[0], hm, c[1])
        if s0 > 2.2:
            e = at(p0, u, L - s0 + .6); add(e[0], yb, e[1])
        skip = 2 * half + 2 * g_out
        note = 'landing gaps %.2f, in->out %.1f vs reach %.1f' % (g_out, skip, reach(yb - ya))
        REPORT.append((k, kind, round(L, 1), skip > reach(yb - ya) + .3, note))
    elif kind in ('sweeper_ramp', 'double', 'beam'):
        slab('Ramp %s %d' % (kind, k), a2, ya, b2, yb, .9 if kind == 'beam' else 2.8, 'paint_red' if kind == 'beam' else 'oak')
        if kind in ('sweeper_ramp', 'beam'):
            c = at(a2, u, span / 2, nrm, 2.3); sweeper_at(c[0], surf(span / 2) - .2, c[1], 2.7 if k % 2 else -2.7)
        else:
            # Two sweepers a quarter in from each end, on opposite sides, with 7.6 bars: each covers the
            # ramp's full width, and there is a safe pocket between their sweeps.
            for j, f in enumerate((.25, .75)):
                c = at(a2, u, span * f, nrm, 2.2 if j == 0 else -2.2); sweeper_at(c[0], surf(span * f) - .2, c[1], 2.6 if j == 0 else -2.8, length=7.6)
            zone = math.sqrt(3.8 ** 2 - 2.2 ** 2)
            note = 'sweepers %.1f apart, safe pocket %.1f' % (span * .5, span * .5 - 2 * zone)
            REPORT.append((k, kind, round(L, 1), span * .5 - 2 * zone >= 2.0, note))
        ramp_points(a2, ya, b2, yb)
    elif kind == 'ram_bridge':
        # Swinging log rams cross the bridge sideways at chest height.
        slab('Ramp ram bridge %d' % k, a2, ya, b2, yb, 2.6, 'oak')
        rams = [.5] if span < 10 else [.33, .7]
        for j, f in enumerate(rams):
            c = at(a2, u, span * f)
            for t in range(-5, 6):
                q = at(c, u, 0, nrm, t); FOOT.append((q[0], q[1], .9, surf(span * f)))   # the ram's swing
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
    elif kind == 'ladder':
        face = at(p1, u, -2.2)
        slab('Ramp ladder bridge %d' % k, a2, ya, at(face, u, .1), ya, 2.4, 'oak')
        item('wood_ladder%02d' % round((yb - ya) * 10), face[0], face[1], y=ya, angle=round(yaw_z((-u[0], -u[1])), 2))
        base = at(face, u, -1.5); walk_to(base[0], ya, base[1])
        top = at(face, u, 1.0); add(top[0], yb, top[1])
    elif kind == 'crates':
        bpos = at(p1, u, -3.0 - .95); apos = at(bpos, u, -1.95)
        slab('Ramp crate bridge %d' % k, a2, ya, at(bpos, u, .9), ya, 2.6, 'oak')
        item('beach_crate', apos[0], apos[1], y=ya, angle=round(yaw_z(u), 2))
        item('beach_crate', bpos[0], bpos[1], y=ya, angle=round(yaw_z(u), 2)); item('beach_crate', bpos[0], bpos[1], y=round(ya + 1.8, 2), angle=round(yaw_z(u), 2))
        FOOT.append((apos[0], apos[1], 1.5, ya + 1.8)); FOOT.append((bpos[0], bpos[1], 1.5, ya + 3.6))
        c = at(apos, u, -1.6); walk_to(c[0], ya, c[1])
        add(apos[0], ya + 1.8, apos[1]); add(bpos[0], ya + 3.6, bpos[1])
    if kind != 'ladder':
        e = at(p1, u, -1.7); add(e[0], yb, e[1])
    walk_to(p1[0], yb, p1[1])
    if not note:
        REPORT.append((k, kind, round(L, 1), True, ''))
# ---- summit: a short ramp from the last station up onto the plateau
toward, dist = unit(P[N], (CX, CZ))
rim = dist - 9.0
# The ramp is at full height just before the rim, then a flat landing laps onto the plateau (V73: the old
# ramp met the rim 0.17 low, a lip you could only jump - unnoticed while arriving meant spectating).
a2, b2 = at(P[N], toward, 2.0), at(P[N], toward, rim - .3)
slab('Ramp summit', a2, Y[N], b2, SUMMIT + .04, 2.8, 'oak')
slab('Ramp summit landing', at(P[N], toward, rim - .5), SUMMIT + .04, at(P[N], toward, rim + 1.4), SUMMIT + .04, 2.8, 'oak', .3)
c = at(P[N], toward, 1.7); add(c[0], Y[N], c[1])
ramp_points(a2, Y[N], b2, SUMMIT)
for s in (rim + 1.2, rim + 2.8):
    q = at(P[N], toward, s); add(q[0], SUMMIT, q[1])
for a, b in zip(pts, pts[1:]):
    d = math.dist((a[0], a[2]), (b[0], b[2]))
    for i in range(int(d // .8) + 1):
        f = min(1.0, i * .8 / d) if d > 0 else 0
        FOOT.append((a[0] + (b[0] - a[0]) * f, a[2] + (b[2] - a[2]) * f, 1.5, a[1] + (b[1] - a[1]) * f))
# ---- stations: decks on stilts where nothing walkable is below them, otherwise braced into the rock
for k in range(N + 1):
    u_in = (0, -1) if k == 0 else unit(P[k - 1], P[k])[0]
    u_out = unit(P[k], P[k + 1])[0] if k < N else u_in
    out = unit((CX, CZ), P[k])[0]
    b = (u_in[0] + u_out[0], u_in[1] + u_out[1]); bl = math.hypot(*b); yaw = yaw_z((b[0] / bl, b[1] / bl)) if k else 0.0
    if k > 0 and SECTIONS[k - 1][0] == 'ladder':
        yaw = yaw_z(u_in)
        lo = Y[k - 1] - 2.0
        box('Ladder tower', [round(P[k][0], 3), round((lo + Y[k] - .5) / 2, 3), round(P[k][1], 3)], [4.4, round(Y[k] - .5 - lo, 3), 4.4], 'stone_grey', True, angle=yaw)
        item('wood_deck', P[k][0], P[k][1], y=Y[k], angle=round(yaw, 2), name='Station%02d' % k)
        support('Tower stilt', P[k][0], P[k][1], lo, 1.2, 'stone_grey')
        continue
    yr = math.radians(yaw)
    legs = [(P[k][0] + math.cos(yr) * x + math.sin(yr) * z, P[k][1] - math.sin(yr) * x + math.cos(yr) * z) for x in (-1.9, 1.9) for z in (-1.9, 1.9)]
    # V75: low stations stand on stilts; the rest are plain floating decks (no brackets, braces or long stilts).
    item('wood_deck', P[k][0], P[k][1], y=Y[k], angle=round(yaw, 2), name='Station%02d' % k)
    if Y[k] - .7 - FY <= POST_MAX and not any(walk_under(x, z, Y[k] - .7, .2) for x, z in legs):
        for x, z in legs:
            support('Stilt', x, z, Y[k] - .7, .3, 'wood')
route(pts, 'tide')
m()['summit_height'] = SUMMIT
m()['station_heights'] = Y
# ---- lint: every trap passes its gap rule, and no support stands in anyone's way
for k, kind, L, ok, note in REPORT:
    print('SUMMIT_V73 %s %02d %-12s L %.1f %s' % ('ok ' if ok else 'BAD', k, kind, L, note))
blocked = []
for name, x, y, z in SUPPORTS:
    for fx, fz, fr, fy in FOOT:
        if fy + .05 < y < fy + 2.8 and math.hypot(x - fx, z - fz) < fr - .2:
            blocked.append((name, round(x, 1), round(y, 1), round(z, 1)))
            break
print('SUMMIT_V73 supports %d sampled, %d in a walkway %s; total arc %.0f deg, rock clearance %.1f' % (
    len(SUPPORTS), len(blocked), blocked[:6], th - 90, min(R[k] * math.cos(math.radians(22)) - rad(Y[k]) for k in range(N + 1))))
# ---- sweeper rest angles (the arms keep turning in play): keep the static pose off the route
for s in m()['special']:
    if s['kind'] != 'sweeper':
        continue
    sx, sy, sz = s['pos']; best = None; reach_arm = s.get('length', 9.0) / 2 + .4
    for a in range(0, 180, 15):
        ux, uz = math.sin(math.radians(a)), math.cos(math.radians(a)); dmin = 99
        for p in pts:
            dx, dz = p[0] - sx, p[2] - sz
            if abs(p[1] - sy) > 3.5 or math.hypot(dx, dz) > reach_arm:
                continue
            dmin = min(dmin, abs(dx * uz - dz * ux))
        if best is None or dmin > best[0]:
            best = (dmin, a)
    s['angle'] = best[1]
shot('overview', [70, 70, 78], [0, 18, -8]); shot('beach', [0, 3.2, 34], [0, 16, -8]); shot('first_turn', [-28, 9, 24], [-17, 5, 3])
shot('lap2', [-34, 26, -14], [-18, 18, -20]); shot('lap3', [30, 46, 8], [14, 38, -12]); shot('summit_top', [14, 58, 12], [0, 50, -8])
