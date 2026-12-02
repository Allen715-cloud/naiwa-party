# ============================================================ V39 island set (攀登顶峰)
# exec'd by tools/mapkit_v33.py. A sandstone island fortress in a lagoon: ramps, ladders,
# palms, umbrellas, bumper domes, stepping pillars, octagon platforms on posts, swim rings.
# Every fortress tier rises 5.4 units; the tide reaches 29.2 at the end of the round.


def prism(name, verts2d, z0, z1, key):
    """Extrude a convex polygon given in the game x-y plane between z0 and z1."""
    me = bpy.data.meshes.new(name)
    n = len(verts2d)
    verts = [point((x, y, z0)) for x, y in verts2d] + [point((x, y, z1)) for x, y in verts2d]
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    me.from_pydata(verts, [], faces)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    _subdivide(o, .8)
    return finish(o, name, key)


def fan(name, centre, r, drop, sectors, keys):
    """Striped umbrella canopy: alternating coloured sectors from the apex down to the rim."""
    cx, cy, cz = centre
    for k, key in enumerate(keys):
        me = bpy.data.meshes.new(name)
        verts, faces = [point((cx, cy, cz))], []
        for i in range(sectors):
            if i % len(keys) != k:
                continue
            a0, a1 = 2 * math.pi * i / sectors, 2 * math.pi * (i + 1) / sectors
            base = len(verts)
            verts += [point((cx + r * math.cos(a0), cy - drop, cz + r * math.sin(a0))), point((cx + r * math.cos(a1), cy - drop, cz + r * math.sin(a1)))]
            faces.append((0, base, base + 1))
        me.from_pydata(verts, [], faces); me.update()
        o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
        for f in o.data.polygons:
            f.use_smooth = True
        finish(o, name, key)


if want('stone_ramp'):
    start('stone_ramp')
    # 25 degree ramp, low end at x -5.8 (floor), high end at x +5.8 (+5.4): lay it against a tier face.
    run, rise, w = 11.6, 5.4, 2.8
    prism('Ramp fill', [(-5.8, 0), (5.8, 0), (5.8, rise)], -w / 2, w / 2, 'sandstone')
    ang = math.degrees(math.atan2(rise, run)); L = math.hypot(run, rise)
    nx, ny = -math.sin(math.radians(ang)), math.cos(math.radians(ang))
    box_r('Ramp deck', (nx * .08, rise / 2 + ny * .08, 0), (L, .16, w), 'stone_grey', rz=ang)
    # Exact wedge collision: no slab poking into the ground, nothing to walk under.
    pts = []
    for z in (-w / 2, w / 2):
        pts += [[-5.8, 0, z], [5.8, 0, z], [5.8, rise, z]]
    collisions.append({'shape': 'convex', 'points': pts, 'surface': 'tile'})
    save(rise, [run, w + .6])

for LADDER_KEY, LADDER_H in (('wood_ladder', 5.4), ('wood_ladder40', 4.0), ('wood_ladder36', 3.6)):
    if not want(LADDER_KEY):
        continue
    start(LADDER_KEY)
    # One rise of ladder on a face at local z = 0; climb from +z (attractions.gd 'ladder'). V85: built to the
    # height of the platform it climbs to (the 冲冲榜 ladders rise 4.0 / 3.6 but were all a 6.2 tier ladder with
    # grab hoops, so they stood far above their decks): rails end flush with the deck, the top rung just under it.
    for x in (-.55, .55):
        box('Ladder rail', (x, LADDER_H / 2, .18), (.14, LADDER_H, .14), 'oak', .03)
    n_rungs = int((LADDER_H - .35 - .2) / .45) + 1
    for i in range(n_rungs):
        rod('Ladder rung', (-.55, .35 + i * .45, .18), (.55, .35 + i * .45, .18), .05, 'oak', 6)
    extra_nodes.append({'name': 'LadderZone', 'pos': [0, 0, .55], 'meta': {'ladder': True, 'ladder_half': [.8, round((LADDER_H + .5) / 2, 3), .65]}})
    save(None, [1.4, .5])

if want('palm_tree'):
    start('palm_tree')
    pf('palm-tree-a307da', (0, 0, 0), 2.0, 40)   # V106
    collision((0, 3.0, 0), (.9, 6.0, .9))
    save(None, [1.2, 1.2])

if want('beach_umbrella'):
    start('beach_umbrella')
    rod('Umbrella pole', (0, 0, 0), (0, 4.4, 0), .05, 'paint_white', 6)
    fan('Canopy', (0, 4.7, 0), 1.9, .8, 12, ['paint_white', 'paint_blue'])
    ell('Umbrella tip', (0, 4.75, 0), (.08, .1, .08), 'paint_white', seg=8)
    save(None, [3.8, 3.8])

if want('beach_umbrella_green'):
    start('beach_umbrella_green')
    rod('Umbrella pole', (0, 0, 0), (0, 4.4, 0), .05, 'paint_white', 6)
    fan('Canopy', (0, 4.7, 0), 1.9, .8, 12, ['paint_white', 'neon_green' if False else 'leaf'])
    ell('Umbrella tip', (0, 4.75, 0), (.08, .1, .08), 'paint_white', seg=8)
    save(None, [3.8, 3.8])

if want('bumper_dome'):
    start('bumper_dome')
    ell('Dome', (0, 0, 0), (1.05, .95, 1.05), 'paint_red', seg=20)
    for y in (.35, .7):
        ring('Dome seam', (0, y, 0), math.sqrt(max(.01, 1.05 ** 2 * (1 - (y / .95) ** 2))), .025, 'lacquer')
    for i in range(4):
        q = i * math.pi / 4
        o = ring('Dome meridian', (0, 0, 0), 1.0, .025, 'lacquer'); o.rotation_euler = (math.pi / 2, 0, q)
    collisions.append({'shape': 'cylinder', 'pos': [0, .4, 0], 'radius': .8, 'height': .8, 'surface': 'tile'})
    save(.84, [2.1, 2.1])

if want('mushroom_umbrella'):
    start('mushroom_umbrella')
    # Big parasol you can stand on (canopy 3.6 up); reach it from a crate.
    cyl('Parasol pole', (0, 1.7, 0), .22, 3.4, 'iron', True)
    cyl('Parasol top', (0, 3.43, 0), 2.6, .34, 'oak', True, verts=12)
    cyl('Parasol rim', (0, 3.2, 0), 2.62, .14, 'paint_red', verts=12)
    for i in range(6):
        q = i * math.pi / 3
        rod('Parasol strut', (0, 2.4, 0), (2.2 * math.cos(q), 3.25, 2.2 * math.sin(q)), .04, 'iron', 4)
    save(3.6, [5.2, 5.2])

if want('sea_pillar'):
    start('sea_pillar')
    box('Pillar', (0, 3.8, 0), (2.4, 7.6, 2.4), 'sandstone', .08, True, chip=.01)
    box('Pillar cap', (0, 7.75, 0), (2.5, .3, 2.5), 'sand', .1, True)
    box('Wet line', (0, 1.4, 0), (2.44, .5, 2.44), 'paint_white', .02)
    save(8.0, [2.5, 2.5])

if want('octagon_platform'):
    start('octagon_platform')
    # Wooden octagon on a post; its top is 10 above the origin (place it at y = top - 10).
    cyl('Octagon deck', (0, 9.75, 0), 2.7, .5, 'oak', True, verts=8)
    cyl('Octagon trim', (0, 9.5, 0), 2.74, .1, 'wood', verts=8)
    cyl('Octagon post', (0, 4.75, 0), .32, 9.5, 'iron', True)
    for i in range(8):
        q = i * math.pi / 4 + math.pi / 8
        box_y('Plank seam', (1.4 * math.cos(q), 10.005, 1.4 * math.sin(q)), (2.6, .01, .04), 'wood', -math.degrees(q), bevel=0)
    save(10.0, [5.4, 5.4])

if want('beach_crate'):
    start('beach_crate')
    box('Crate', (0, .9, 0), (1.8, 1.8, 1.8), 'oak', .05, True, chip=.01)
    for y in (.15, 1.65):
        box('Crate band', (0, y, 0), (1.84, .16, 1.84), 'wood', .02)
    box_r('Crate brace', (0, .9, .91), (2.2, .16, .04), 'wood', rz=45)
    box_r('Crate brace', (0, .9, -.91), (2.2, .16, .04), 'wood', rz=-45)
    save(1.8, [1.9, 1.9])

if want('fortress_door'):
    start('fortress_door')
    box('Door frame', (0, 1.9, .06), (2.8, 3.8, .12), 'stone_grey', .03)
    for x in (-.6, .6):
        box('Door leaf', (x, 1.75, .14), (1.12, 3.3, .08), 'mustard', .03)
        for y in (.9, 1.9, 2.9):
            box('Door plank line', (x, y, .19), (1.0, .05, .02), 'wood', 0)
    save(None, [2.8, .3])

if want('fortress_window'):
    start('fortress_window')
    box('Window recess', (0, 1.2, .04), (1.8, 1.8, .08), 'black', .01)
    box('Window sill', (0, .25, .2), (2.2, .2, .4), 'stone_grey', .03)
    box('Window lintel', (0, 2.2, .14), (2.2, .3, .28), 'stone_grey', .03)
    save(None, [2.2, .5])

if want('swim_ring'):
    start('swim_ring')
    # Inflatable ring in the lagoon: a float platform (top .84) that rises with the tide.
    ring('Ring tube', (0, .5, 0), 1.0, .34, 'paint_red')
    for i in range(4):
        q = i * math.pi / 2
        o = ring('Ring stripe', (math.cos(q) * 1.0, .5, math.sin(q) * 1.0), .345, .03, 'paint_white'); o.rotation_euler = (0, math.pi / 2, q)
    cyl('Ring deck', (0, .78, 0), .7, .12, 'paint_white')
    collision((0, .42, 0), (2.0, .84, 2.0))
    save(.84, [2.7, 2.7])

if want('low_brick_wall'):
    start('low_brick_wall')
    box('Wall', (0, 1.2, 0), (6.0, 2.4, .7), 'brick', .04, True, chip=.01)
    box('Wall cap', (0, 2.48, 0), (6.1, .16, .85), 'sandstone', .04)
    save(2.5, [6.1, .9])

if want('island_flag'):
    start('island_flag')
    cyl('Flag pole', (0, 4.0, 0), .1, 8.0, 'chrome', True)
    box('Flag', (1.0, 7.2, 0), (2.0, 1.2, .05), 'paint_red', .01)
    ell('Pole ball', (0, 8.1, 0), (.2, .2, .2), 'gold', seg=10)
    save(None, [2.2, .4])
