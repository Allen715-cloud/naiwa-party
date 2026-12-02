# ============================================================ V58 underworld shrine set (木头人 map: 彼岸参道)
# exec'd by tools/mapkit_v33.py. A night shrine approach in the underworld: small vermilion torii for the
# 千本鸟居 corridors, a great torii, stone lanterns, red spider lilies, stepping stones and rocks for the
# Sanzu shallows, grave markers, a ferry boat, paper money, hanging lanterns and the half-sunken hall.
# Statues and paper effigies wear the 孙笑川 meme faces the user supplied (assets/reference/face_*.png):
# the stone statue only borrows the portrait's face and a plain stand-collar coat - no medals, sash,
# epaulettes, sword or any imperial / militarist emblem, anywhere in this set.

REF = R / 'assets/reference'


def photo_mat(name, file):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(str(REF / file), check_existing=True)
    bsdf = nt.nodes.get('Principled BSDF')
    nt.links.new(tex.outputs[0], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = .7
    return m


def face_plate(name, file, c, r, uvr, seg=18, extent=(.78, .8)):
    """Photo face wrapped onto the front (+z) of an ellipsoid head at c with radii r.
    uvr = (u0, v0, u1, v1) - the face's box in the image, v measured from the bottom."""
    verts, faces, uvs = [], [], []
    for j in range(seg + 1):
        for i in range(seg + 1):
            u, v = i / seg, j / seg
            px, py = (u - .5) * 2 * extent[0] * r[0], (v - .5) * 2 * extent[1] * r[1]
            k = 1 - (px / r[0]) ** 2 - (py / r[1]) ** 2
            pz = r[2] * math.sqrt(max(k, 0.0)) + .025
            verts.append(point((c[0] + px, c[1] + py, c[2] + pz)))
            uvs.append((uvr[0] + u * (uvr[2] - uvr[0]), uvr[1] + v * (uvr[3] - uvr[1])))
    for j in range(seg):
        for i in range(seg):
            a = j * (seg + 1) + i
            faces.append((a, a + 1, a + seg + 2, a + seg + 1))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    lay = me.uv_layers.new(name='UVMap')
    for poly in me.polygons:
        for li in poly.loop_indices:
            lay.data[li].uv = uvs[me.loops[li].vertex_index]
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(photo_mat('Photo_' + file.split('.')[0], file))
    for f in me.polygons:
        f.use_smooth = True
    return o


def head(c, r, file, uvr, hair='black', hair_cap=True):
    ell('Head', c, r, 'cream' if hair != 'stone_grey' else 'stone_grey', seg=20)
    if hair_cap:
        ell('Hair', (c[0], c[1] + r[1] * .28, c[2] - r[2] * .12), (r[0] * 1.03, r[1] * .78, r[2] * .98), hair, seg=20)
    face_plate('Face', file, c, r, uvr)


# ------------------------------------------------------------------ meme figures
if want('sun_statue'):
    start('sun_statue')
    # Roadside stone statue (stands in for a 地藏): plain stand-collar coat carved in stone, red bib,
    # hands folded, on a plinth with stacked pebbles. Face: the supplied portrait (black and white).
    box('Plinth', (0, .4, 0), (2.2, .8, 2.0), 'stone_grey', .08, True)
    box('Plinth top', (0, .86, 0), (1.9, .12, 1.7), 'stone_grey', .04)
    cyl('Coat', (0, 2.0, 0), .78, 2.2, 'stone_grey', True, verts=20, r2=.62)
    ell('Shoulders', (0, 3.05, 0), (.86, .34, .62), 'stone_grey', seg=16)
    cyl('Stand collar', (0, 3.32, 0), .36, .3, 'stone_grey', verts=16)
    for y in (1.6, 2.1, 2.6):
        cyl('Coat button', (0, y, .66 - (y - 1.6) * .05), .06, .05, 'stone_grey', verts=8).rotation_euler.x = math.pi / 2
    o = box('Bib', (0, 2.55, .5), (1.05, .9, .08), 'paint_red', .03)
    o.rotation_euler.x = math.radians(-14)
    rod('Bib tie', (-.4, 3.0, .38), (.4, 3.0, .38), .03, 'paint_red', 6)
    ell('Folded hands', (0, 2.05, .7), (.42, .22, .2), 'stone_grey', seg=12)
    head((0, 3.95, .02), (.55, .66, .52), 'face_portrait.png', (.11, .03, .9, .86), hair='stone_grey')
    for x, z, n in ((-.75, .65, 3), (.78, .62, 2)):
        for k in range(n):
            ell('Pebble', (x, .98 + k * .16, z), (.2 - k * .04, .08, .16 - k * .03), 'stone_grey', seg=8)
    cyl('Offering cup', (.6, 1.0, -.55), .12, .16, 'ceramic', verts=12)
    collision((0, 2.3, 0), (1.7, 2.9, 1.5))
    save(None, [2.2, 2.0])

if want('paper_suit'):
    start('paper_suit')
    # Paper effigy (纸扎人) in a black paper suit and white shirt, green face from the supplied meme,
    # stiff on a bamboo frame stuck in a paper base.
    box('Paper base', (0, .25, 0), (1.8, .5, 1.4), 'paper', .02, True)
    rod('Bamboo stake', (0, .5, -.2), (0, 3.0, -.2), .06, 'sisal', 6)
    for x in (-.32, .32):
        box('Paper trouser', (x, 1.45, 0), (.5, 1.9, .55), 'black', .01)
    box('Paper jacket', (0, 3.3, 0), (1.5, 1.9, .8), 'black', .01)
    box('Shirt front', (0, 3.7, .41), (.42, 1.1, .02), 'paper', 0)
    for s in (-1, 1):
        o = box('Lapel', (s * .3, 3.8, .42), (.28, 1.0, .03), 'black', 0)
        o.rotation_euler.y = s * math.radians(-12)
        box('Paper sleeve', (s * .92, 3.2, 0), (.36, 1.6, .5), 'black', .01)
        box('Paper hand', (s * .92, 2.3, .02), (.3, .34, .3), 'cream', .01)
    box('Shirt collar', (0, 4.28, .32), (.64, .18, .3), 'paper', .01)
    box('Paper neck', (0, 4.45, 0), (.4, .3, .4), 'cream', .01)
    head((0, 5.15, .02), (.62, .74, .56), 'face_suit.png', (.09, .03, .93, .87))
    for x, c in ((-.85, 'paint_red'), (.85, 'paint_red')):
        box('Paper flower', (x, 4.2, .45), (.22, .22, .04), c, 0)
    collision((0, 3.2, 0), (2.0, 5.4, 1.0))
    save(None, [2.2, 1.6])

if want('paper_robe'):
    start('paper_robe')
    # Paper effigy seated on a paper stool in a blue burial robe with a square embroidered patch,
    # black skullcap; face from the supplied meme.
    box('Paper stool', (0, .75, -.15), (1.6, 1.5, 1.4), 'rosewood', .03, True)
    box('Stool trim', (0, 1.48, -.15), (1.7, .08, 1.5), 'gold', .01)
    box('Robe skirt', (0, 1.0, .25), (1.8, 2.0, 1.3), 'paint_blue', .02)
    box('Robe lap', (0, 1.7, .55), (1.7, .4, 1.3), 'paint_blue', .02)
    box('Robe body', (0, 2.85, -.1), (1.9, 1.9, 1.0), 'paint_blue', .02)
    box('Patch', (0, 2.8, .41), (.95, .95, .03), 'black', 0)
    box('Patch border', (0, 2.8, .43), (.85, .85, .01), 'gold', 0)
    box('Patch field', (0, 2.8, .44), (.72, .72, .01), 'paint_blue', 0)
    for i, (x, y, k) in enumerate(((-.12, 2.95, 'paint_white'), (.16, 2.7, 'paint_white'), (0, 2.62, 'teal'), (-.2, 2.62, 'gold'))):
        ell('Patch stitch', (x, y, .46), (.14, .07, .02), k, seg=8)
    for s in (-1, 1):
        box('Robe sleeve', (s * 1.0, 2.6, .25), (.45, .5, 1.3), 'paint_blue', .02)
        box('Paper hand', (s * .7, 1.95, .95), (.28, .2, .34), 'cream', .01)
        box('Paper shoe', (s * .35, .12, .85), (.4, .24, .6), 'black', .01)
    box('Robe collar', (0, 3.82, .05), (.8, .14, .7), 'black', .01)
    head((0, 4.5, .05), (.58, .68, .52), 'face_robe.png', (.27, .33, .87, .82), hair_cap=False)
    cyl('Skullcap', (0, 4.95, .0), .6, .45, 'black', verts=18, r2=.35)
    ell('Cap knot', (0, 5.22, 0), (.12, .08, .12), 'paint_red', seg=8)
    collision((0, 2.6, .1), (2.2, 5.2, 1.6))
    save(None, [2.4, 2.0])

# ------------------------------------------------------------------ shrine pieces
def torii(W, H, pr, key='lacquer'):
    for s in (-1, 1):
        cyl('Torii pillar', (s * W / 2, H / 2, 0), pr, H, key, True, verts=16, r2=pr * .9)
        cyl('Pillar foot', (s * W / 2, .35, 0), pr * 1.12, .7, 'black', verts=16)
    box('Nuki', (0, H * .78, 0), (W + pr * 4, pr * .9, pr * 1.0), key, .03)
    box('Shimaki', (0, H * .95, 0), (W + pr * 4.8, pr * .8, pr * 1.3), key, .03)
    # Kasagi: lintel turning up at both ends, black cap.
    box('Kasagi', (0, H + pr * .55, 0), (W + pr * 5.6, pr * .9, pr * 1.6), key, .04)
    box('Kasagi cap', (0, H + pr * 1.1, 0), (W + pr * 6.2, pr * .35, pr * 1.8), 'black', .03)
    for s in (-1, 1):
        o = box('Kasagi tip', (s * (W / 2 + pr * 3.1), H + pr * .9, 0), (pr * 1.6, pr * .9, pr * 1.6), 'black', .03)
        o.rotation_euler.y = s * math.radians(-16)
    box('Gakuzuka', (0, H * .865, 0), (pr * .8, H * .13, pr * .7), key, .02)


if want('torii_small'):
    start('torii_small')
    # One of the 千本鸟居: 2.4 m tall, 1.6 m between the pillars (players run through and hide behind pillars).
    torii(6.4, 9.6, .32)
    save(None, [8.6, .9])

if want('torii_great'):
    start('torii_great')
    # The great torii before the hall, 4 m tall; a blank black plaque with a gold frame.
    torii(13.0, 16.0, .7)
    box('Plaque', (0, 13.85, .5), (2.4, 3.0, .2), 'black', .03)
    box('Plaque frame', (0, 13.85, .62), (2.0, 2.6, .04), 'gold', 0)
    save(None, [18.0, 2.0])

if want('stone_lantern'):
    start('stone_lantern')
    # 石灯笼, 1.6 m: base, post, fire box with glowing windows, hipped cap, finial.
    cyl('Lantern foot', (0, .25, 0), .9, .5, 'stone_grey', verts=6)
    cyl('Lantern post', (0, 1.9, 0), .38, 2.8, 'stone_grey', verts=8)
    cyl('Lantern deck', (0, 3.45, 0), .85, .3, 'stone_grey', verts=6)
    box('Fire box', (0, 4.2, 0), (1.1, 1.2, 1.1), 'stone_grey', .03)
    for a in range(4):
        o = box('Fire window', (math.sin(a * math.pi / 2) * .56, 4.25, math.cos(a * math.pi / 2) * .56), (.5, .6, .04), 'lantern', 0)
        o.rotation_euler.z = a * math.pi / 2
    cyl('Lantern cap', (0, 5.15, 0), 1.2, .7, 'stone_grey', verts=6, r2=.15)
    ell('Finial', (0, 5.7, 0), (.22, .3, .22), 'stone_grey', seg=10)
    ell('Moss', (.3, 3.62, .3), (.4, .08, .35), 'leaf', seg=8)
    collision((0, 2.9, 0), (1.3, 5.8, 1.3))
    save(None, [1.9, 1.9])

if want('lily_patch'):
    start('lily_patch')
    # 彼岸花 (red spider lilies): bare green stems, curled red petals and long stamens, 3 x 3.
    r = random.Random(5801)
    for k in range(13):
        x, z = r.uniform(-1.3, 1.3), r.uniform(-1.3, 1.3)
        h = r.uniform(1.2, 2.0)
        rod('Lily stem', (x, 0, z), (x + r.uniform(-.1, .1), h, z + r.uniform(-.1, .1)), .035, 'leaf', 5)
        for i in range(6):
            a = i * math.pi / 3 + r.uniform(-.2, .2)
            rod('Lily petal', (x, h, z), (x + math.cos(a) * .32, h + .14, z + math.sin(a) * .32), .045, 'chili', 5)
            rod('Lily stamen', (x, h + .02, z), (x + math.cos(a + .3) * .42, h + .42, z + math.sin(a + .3) * .42), .012, 'chili', 4)
    save(None, [3.0, 3.0])

for key, rr, sq in (('step_stone', 1.15, 1.0), ('step_stone_b', .95, 1.35)):
    if want(key):
        start(key)
        # Stepping stone across the shallows: origin at the river bed, top 1.4 above it.
        ell('Stone', (0, .7, 0), (rr, .72, rr * sq), 'stone_grey', lumpy=.05, seg=14)
        ell('Wet top', (0, 1.36, 0), (rr * .82, .06, rr * sq * .82), 'stone_grey', seg=12)
        collisions.append({'shape': 'cylinder', 'pos': [0, .7, 0], 'radius': rr * .92, 'height': 1.4, 'surface': 'tile'})
        save(1.4, [rr * 2, rr * 2 * sq])

if want('river_rock'):
    start('river_rock')
    # Big rock standing in the shallows (cover), origin at the bed, about 4.2 tall.
    ell('Rock', (0, 1.8, 0), (1.6, 2.4, 1.3), 'stone_grey', lumpy=.1, seg=16)
    ell('Rock', (.9, 1.0, .6), (1.0, 1.3, .9), 'stone_grey', lumpy=.08, seg=12)
    ell('Moss', (-.3, 3.9, .1), (.9, .25, .7), 'leaf', lumpy=.05, seg=10)
    collision((0, 2.0, 0), (2.8, 4.0, 2.2))
    save(None, [3.4, 2.8])

if want('grave_markers'):
    start('grave_markers')
    # Old grave stones with wooden 卒塔婆 planks behind them (no writing, just brush marks).
    for x, h in ((-1.6, 2.4), (0, 3.0), (1.6, 2.2)):
        box('Grave base', (x, .25, 0), (1.3, .5, 1.1), 'stone_grey', .05)
        box('Grave stone', (x, .5 + h / 2, 0), (.8, h, .7), 'stone_grey', .06)
        box('Grave cap', (x, .55 + h, 0), (.9, .12, .8), 'stone_grey', .04)
    for i in range(7):
        x = -2.4 + i * .8
        o = box('Sotoba', (x, 2.4, -.9), (.28, 4.8 - (i % 3) * .5, .06), 'pine', .01)
        o.rotation_euler.y = math.radians((i % 3 - 1) * 4)
        for k in range(3):
            box('Brush mark', (x, 3.3 - k * .5, -.86), (.12, .3, .01), 'black', 0)
    collision((0, 1.6, -.1), (4.4, 3.2, 1.6))
    save(None, [4.8, 2.0])

if want('ferry_boat'):
    start('ferry_boat')
    # Sanzu ferry moored by the start: long low wooden boat with a pole and a lantern.
    box('Hull', (0, .5, 0), (2.4, 1.0, 9.0), 'wood', .2, True)
    for s in (-1, 1):
        box('Gunwale', (s * 1.15, 1.05, 0), (.2, .2, 8.6), 'rosewood', .04)
    o = box('Bow', (0, .8, -4.9), (1.6, 1.2, 1.4), 'wood', .2)
    o.rotation_euler.x = math.radians(25)
    for z in (-2.5, 0, 2.5):
        box('Thwart', (0, .95, z), (2.2, .12, .5), 'rosewood', .02)
    rod('Pole', (.6, .8, 3.0), (.9, 8.0, 3.6), .07, 'pine', 6)
    rod('Lantern pole', (-.8, 1.0, -3.8), (-.8, 3.6, -3.8), .05, 'black', 6)
    ell('Boat lantern', (-.8, 3.2, -3.8), (.3, .42, .3), 'lantern', seg=10)
    collision((0, .55, 0), (2.4, 1.1, 9.4))
    save(None, [2.6, 10.2])

if want('lantern_pole'):
    start('lantern_pole')
    # Wooden pole with two red paper lanterns (提灯), 2 m.
    rod('Pole', (0, 0, 0), (0, 8.2, 0), .12, 'rosewood', 8)
    rod('Arm', (0, 7.8, 0), (1.2, 7.8, 0), .06, 'rosewood', 6)
    rod('Arm', (0, 7.8, 0), (-1.2, 7.8, 0), .06, 'rosewood', 6)
    for x in (-1.1, 1.1):
        rod('Cord', (x, 7.8, 0), (x, 7.3, 0), .02, 'black', 4)
        ell('Paper lantern', (x, 6.7, 0), (.42, .62, .42), 'lantern', seg=12)
        cyl('Lantern rim', (x, 7.28, 0), .25, .1, 'black', verts=10)
        cyl('Lantern rim', (x, 6.1, 0), .25, .1, 'black', verts=10)
    collisions.append({'shape': 'cylinder', 'pos': [0, 4.1, 0], 'radius': .2, 'height': 8.2, 'surface': 'wood'})
    save(None, [2.8, .6])

if want('paper_money'):
    start('paper_money')
    # Scattered paper money (纸钱) on the ground: square sheets with a square hole.
    r = random.Random(5802)
    for k in range(26):
        x, z = r.uniform(-2.4, 2.4), r.uniform(-2.4, 2.4)
        a = r.uniform(0, 90)
        box('Paper money', (x, .012 + k * .001, z), (.5, .01, .5), 'paper', 0, rot=a)
        box('Money hole', (x, .02 + k * .001, z), (.14, .005, .14), 'black', 0, rot=a)
    save(None, [5.0, 5.0])

if want('stone_fence'):
    start('stone_fence')
    # 玉垣: low stone fence, 8 long, round-topped posts and two rails.
    for i in range(5):
        x = -4 + i * 2
        box('Fence post', (x, 1.3, 0), (.4, 2.6, .4), 'stone_grey', .05)
        ell('Post top', (x, 2.65, 0), (.24, .14, .24), 'stone_grey', seg=8)
    for y in (.7, 2.0):
        box('Fence rail', (0, y, 0), (8.0, .3, .25), 'stone_grey', .04)
    collision((0, 1.3, 0), (8.0, 2.6, .4))
    save(None, [8.0, .5])

if want('shrine_hall'):
    start('shrine_hall')
    # Half-sunken hall on a stone platform (top 3.2), steps down to the front (+z) at z = 6.
    # The guardian's seat (main.gd plinth) stands at the back, at (0, 3.2, -1); the hall front is open,
    # the bamboo blind rolled up so the guardian can watch the whole approach.
    W, D, top = 22.0, 12.0, 3.2
    box('Platform', (0, top / 2, 0), (W, top, D), 'stone_grey', .1, True)
    for i in range(int(W / 2.2)):
        box('Platform joint', (-W / 2 + 1.1 + i * 2.2, top / 2, D / 2 + .01), (.05, top, .02), 'black', 0)
    for k in range(4):
        h = .8 * (k + 1)
        box('Shrine step', (0, h / 2, D / 2 + 3.2 - .8 * k - .4), (8.0, h, .8), 'stone_grey', .04, True)
    hall_y = top
    for x in (-8, -4, 4, 8):
        for z in (-4.6, 3.6):
            cyl('Hall pillar', (x, hall_y + 4.2, z), .38, 8.4, 'lacquer', True, verts=12)
    box('Hall floor', (0, hall_y + .15, -.5), (17.6, .3, 9.6), 'rosewood', .02)
    box('Back wall', (0, hall_y + 4.3, -4.8), (17.6, 8.4, .3), 'rosewood', .02, True)
    for s in (-1, 1):
        box('Side wall', (s * 8.65, hall_y + 4.3, -.5), (.3, 8.4, 8.4), 'rosewood', .02, True)
        box('Lattice', (s * 8.82, hall_y + 5.4, -.5), (.06, 3.0, 6.0), 'lacquer', 0)
    box('Head beam', (0, hall_y + 8.5, 3.6), (18.4, .6, .6), 'lacquer', .03)
    # Roof: two broad slopes, deep eaves, a black ridge with upturned ends.
    for s in (-1, 1):
        o = box('Roof slope', (0, hall_y + 10.8, s * 3.4 - .5), (22.0, .5, 8.6), 'black', .05)
        o.rotation_euler.x = math.radians(-s * 28)
        o = box('Eave edge', (0, hall_y + 8.9, s * 7.0 - .5), (22.4, .3, .5), 'lacquer', .03)
    box('Ridge', (0, hall_y + 12.9, -.5), (22.4, .7, .9), 'black', .05)
    for s in (-1, 1):
        o = box('Ridge horn', (s * 11.2, hall_y + 13.4, -.5), (.8, 1.4, .9), 'black', .05)
        o.rotation_euler.y = s * math.radians(20)
    # Rolled-up bamboo blind, the straw rope with paper streamers, lanterns, offering box.
    cyl('Rolled blind', (0, hall_y + 7.9, 3.75), .35, 15.0, 'sisal', verts=14).rotation_euler.y = math.pi / 2
    for x in (-6.5, -2.2, 2.2, 6.5):
        rod('Blind cord', (x, hall_y + 8.3, 3.85), (x, hall_y + 7.5, 3.85), .03, 'paint_red', 4)
    # Shimenawa: a twisted straw rope (two strands) sagging across the front.
    for i in range(40):
        t = i / 39
        x = -8 + 16 * t
        y = hall_y + 7.4 - math.sin(t * math.pi) * .9
        for k in (0, 1):
            a = t * 30 + k * math.pi
            ell('Shimenawa', (x, y + math.sin(a) * .1, 4.2 + math.cos(a) * .1), (.32, .2, .2), 'sisal', seg=8)
    for x in (-5.5, -1.8, 1.8, 5.5):
        for k in range(4):
            o = box('Shide', (x + (k % 2) * .12, hall_y + 6.1 - k * .32, 4.35), (.3, .3, .02), 'paper', 0)
            o.rotation_euler.y = math.radians(8 if k % 2 else -8)
    for x in (-7.2, 7.2):
        rod('Lantern cord', (x, hall_y + 8.2, 3.9), (x, hall_y + 7.2, 3.9), .02, 'black', 4)
        ell('Hall lantern', (x, hall_y + 6.4, 3.9), (.6, .9, .6), 'lantern', seg=12)
    box('Offering box', (0, hall_y + .9, 2.8), (3.2, 1.2, 1.4), 'rosewood', .04, True)
    for i in range(6):
        box('Box slat', (-1.3 + i * .52, hall_y + 1.52, 2.8), (.2, .04, 1.2), 'black', 0)
    # Seat dais behind the guardian (its plinth is the game's own collider).
    box('Dais', (0, hall_y + .55, -1.6), (6.2, .5, 3.6), 'lacquer', .03)
    box('Dais rug', (0, hall_y + .81, -1.6), (5.6, .02, 3.0), 'chili', 0)
    box('Back screen', (0, hall_y + 4.6, -4.55), (7.0, 5.6, .12), 'gold', .02)
    save(None, [W + 1.0, D + 7.0])
