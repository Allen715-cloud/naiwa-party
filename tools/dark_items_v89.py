"""V89: hand-held items for the new dark mode (and the new bolt-action rifle for 谁是狙神 too).
Run: blender -b --factory-startup -P tools/dark_items_v89.py [-- key ...]
Writes assets/models/dark/<key>.glb (rifle -> assets/models/rifle_v89.glb).

Everything is written in Godot space (x right, y up, -z forward) and converted here: Blender (x, -z, y).
Conventions the game code relies on (scripts/dark_mode.gd, cat_feedback.gd):
  guns (pistol, rifle, bazooka)   origin at the right hand's grip, barrel toward -z
  swung things (stick, hammer, dagger, guitar)   origin at the right hand's grip, the business end toward +y
  palm things (rock, c4, popsicle, betel)   origin where the hand holds them, +y up
Sizes are game units (4 = 1 m); the cat is 2.64 tall, so these are a cat's props.
"""
import bpy, bmesh, math, random, sys
from pathlib import Path
from mathutils import Matrix, Vector

R = Path(__file__).resolve().parents[1]
OUT = R / 'assets/models/dark'
OUT.mkdir(parents=True, exist_ok=True)
ONLY = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []


MATS = {}


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()   # the reset deletes the materials too


def mat(key, color, metal=0.0, rough=.6, emit=0.0):
    if key in MATS:
        return MATS[key]
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    b = m.node_tree.nodes.get('Principled BSDF')
    c = tuple(int(color[i:i + 2], 16) / 255 for i in (0, 2, 4))
    lin = tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)
    b.inputs['Base Color'].default_value = (*lin, 1)
    b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rough
    if emit > 0:
        b.inputs['Emission Color'].default_value = (*lin, 1)
        b.inputs['Emission Strength'].default_value = emit
    MATS[key] = m
    return m


def B(v):
    return Vector((v[0], -v[2], v[1]))


AXIS = {'y': Matrix.Identity(4), 'z': Matrix.Rotation(math.pi / 2, 4, 'X'), 'x': Matrix.Rotation(math.pi / 2, 4, 'Y')}


def place(o, pos, axis='y', rx=0.0, ry=0.0, rz=0.0):
    """Godot-space placement: base axis, then tilts (degrees) about Godot x, y, z."""
    tilt = Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Rotation(math.radians(ry), 4, 'Z') @ Matrix.Rotation(math.radians(-rz), 4, 'Y')
    o.matrix_world = Matrix.Translation(B(pos)) @ tilt @ AXIS[axis]
    return o


def finish(o, m, bevel=0.0, smooth=False):
    o.data.materials.append(m)
    if bevel > 0:
        mod = o.modifiers.new('Bevel', 'BEVEL')
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = 'ANGLE'
    if smooth:
        for poly in o.data.polygons:
            poly.use_smooth = True
    return o


def box(name, pos, size, m, bevel=0.0, rx=0.0, ry=0.0, rz=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.name = name
    o.scale = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(scale=True)
    place(o, pos, 'y', rx, ry, rz)
    return finish(o, m, bevel)


def cyl(name, pos, r, depth, m, axis='y', verts=16, r2=None, rx=0.0, ry=0.0, rz=0.0, smooth=True):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth)
    o = bpy.context.object
    o.name = name
    place(o, pos, axis, rx, ry, rz)
    return finish(o, m, smooth=smooth)


def sphere(name, pos, r, m, scale=(1, 1, 1), seg=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(6, seg // 2), radius=r)
    o = bpy.context.object
    o.name = name
    o.scale = (scale[0], scale[2], scale[1])
    bpy.ops.object.transform_apply(scale=True)
    place(o, pos)
    return finish(o, m, smooth=True)


def torus(name, pos, major, minor, m, axis='y', rx=0.0):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=24, minor_segments=8)
    o = bpy.context.object
    o.name = name
    place(o, pos, axis, rx)
    return finish(o, m, smooth=True)


def export(key, path=None):
    path = path or OUT / (key + '.glb')
    bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', export_apply=True)
    print('DARK_ITEM', key, path.name, flush=True)


def want(k):
    return not ONLY or k in ONLY


STEEL = lambda: mat('steel', '2c3036', .65, .35)
DARK = lambda: mat('dark_steel', '1b1d21', .55, .4)
BRASS = lambda: mat('brass', 'b8933f', .8, .3)
BLACK = lambda: mat('rubber', '161616', 0, .85)

# ---------------------------------------------------------------- pistol (length .42)
if want('pistol'):
    clear()
    box('Slide', (0, .10, -.10), (.085, .085, .40), STEEL(), .008)
    for z in (.02, .045, .07):
        box('Serration', (0, .105, z), (.089, .06, .008), DARK())
    box('Frame', (0, .035, -.09), (.078, .05, .32), DARK(), .006)
    box('Rail', (0, .006, -.18), (.05, .02, .12), DARK())
    cyl('Muzzle', (0, .10, -.305), .022, .02, mat('bore', '050505', 0, .9), 'z')
    box('Grip', (0, -.085, .045), (.074, .22, .105), mat('grip_wood', '4a3324', 0, .8), .012, rx=-14)
    box('Grip panel', (.039, -.085, .045), (.006, .16, .07), mat('grip_dark', '2e2018', 0, .9), rx=-14)
    box('Grip panel', (-.039, -.085, .045), (.006, .16, .07), mat('grip_dark', '2e2018', 0, .9), rx=-14)
    torus('Trigger guard', (0, -.015, -.065), .04, .007, DARK(), 'x')
    box('Trigger', (0, -.01, -.06), (.014, .04, .014), DARK(), rx=10)
    box('Hammer', (0, .11, .11), (.02, .04, .03), DARK(), rx=-25)
    box('Rear sight', (0, .152, .07), (.045, .02, .02), DARK())
    box('Front sight', (0, .150, -.275), (.012, .018, .02), DARK())
    sphere('Sight dot', (0, .162, -.275), .006, mat('sight_dot', 'f2d64b', 0, .4, 1.5))
    export('pistol')

# ---------------------------------------------------------------- bolt-action rifle (length ~1.38)
if want('rifle'):
    clear()
    wood = mat('walnut', '6e4026', 0, .55)
    box('Stock', (0, -.035, .30), (.074, .13, .50), wood, .02)
    box('Stock butt', (0, -.07, .50), (.08, .20, .12), wood, .02)
    box('Cheek rest', (0, .035, .33), (.07, .04, .22), wood, .015)
    box('Butt pad', (0, -.07, .566), (.084, .205, .022), BLACK(), .006)
    box('Wrist', (0, -.07, .07), (.066, .15, .085), wood, .015, rx=-20)
    box('Forestock', (0, .005, -.30), (.074, .08, .58), wood, .015)
    box('Forestock tip', (0, .015, -.60), (.06, .055, .04), BLACK(), .01)
    cyl('Receiver', (0, .07, -.05), .036, .30, STEEL(), 'z', 20)
    cyl('Barrel', (0, .075, -.53), .019, .62, DARK(), 'z', 16)
    cyl('Muzzle', (0, .075, -.84), .024, .03, DARK(), 'z', 16)
    cyl('Bolt', (0, .075, .07), .026, .10, STEEL(), 'z', 16)
    cyl('Bolt handle', (.065, .07, .07), .011, .10, STEEL(), 'x', 10, rz=-25)
    sphere('Bolt knob', (.112, .048, .07), .024, STEEL())
    cyl('Scope tube', (0, .158, -.07), .022, .38, mat('scope', '121417', .4, .45), 'z', 20)
    cyl('Scope bell', (0, .158, -.30), .022, .09, mat('scope', '121417', .4, .45), 'z', 20, r2=.036)
    cyl('Scope eye', (0, .158, .145), .030, .06, mat('scope', '121417', .4, .45), 'z', 20)
    cyl('Scope lens', (0, .158, -.347), .032, .006, mat('lens', '2d5a8c', .3, .1, .6), 'z', 20)
    cyl('Turret', (0, .19, -.07), .015, .04, mat('scope', '121417', .4, .45), 'y', 12)
    cyl('Turret side', (.035, .158, -.07), .013, .035, mat('scope', '121417', .4, .45), 'x', 12)
    for z in (-.17, .04):
        box('Scope ring', (0, .118, z), (.034, .05, .03), DARK())
    torus('Trigger guard', (0, -.035, -.02), .045, .007, DARK(), 'x')
    box('Trigger', (0, -.03, -.015), (.012, .045, .012), DARK(), rx=12)
    box('Magazine plate', (0, -.04, -.10), (.05, .012, .09), DARK())
    torus('Sling swivel', (0, -.045, -.46), .016, .004, STEEL(), 'x')
    torus('Sling swivel', (0, -.15, .40), .016, .004, STEEL(), 'x')
    export('rifle', R / 'assets/models/rifle_v89.glb')

# ---------------------------------------------------------------- bazooka (length ~1.6, carried on the shoulder)
if want('bazooka'):
    clear()
    olive = mat('olive', '4f5d36', .1, .7)
    cyl('Tube', (0, .16, -.20), .085, 1.5, olive, 'z', 24)
    cyl('Front bell', (0, .16, -1.0), .085, .10, olive, 'z', 24, r2=.11)
    cyl('Rear flare', (0, .16, .60), .085, .14, BLACK(), 'z', 24, r2=.12)
    for z, k in ((-.75, mat('band_yellow', 'c9a227', 0, .5)), (-.15, DARK()), (.35, DARK())):
        cyl('Band', (0, .16, z), .09, .05, k, 'z', 24)
    cyl('Warhead', (0, .16, -1.06), .07, .07, mat('warhead', '6b7a3e', .2, .5), 'z', 20)
    cyl('Warhead nose', (0, .16, -1.17), .07, .16, mat('warhead_tip', '9c8b3a', .4, .4), 'z', 20, r2=.01)
    box('Grip', (0, -.04, 0), (.05, .17, .065), BLACK(), .01, rx=-12)
    box('Grip mount', (0, .06, 0), (.05, .06, .09), DARK())
    box('Trigger', (0, .0, -.05), (.012, .05, .012), DARK())
    box('Front grip', (0, -.02, -.45), (.05, .15, .055), BLACK(), .01)
    box('Front mount', (0, .065, -.45), (.05, .05, .08), DARK())
    box('Sight', (-.07, .27, -.30), (.012, .07, .07), DARK())
    box('Sight post', (-.07, .27, -.62), (.01, .05, .01), DARK())
    box('Shoulder rest', (0, .07, .36), (.07, .07, .18), BLACK(), .01)
    export('bazooka')

# ---------------------------------------------------------------- acoustic guitar, held by the neck upside down (length ~1.58)
if want('guitar'):
    clear()
    rose = mat('rosewood', '3a2316', 0, .6)
    top = mat('spruce', 'd8a55c', 0, .45)
    sides = mat('mahogany', '6e3a1e', 0, .5)
    box('Headstock', (0, -.12, 0), (.11, .20, .03), rose, .01)
    for i in range(3):
        for s in (-1, 1):
            cyl('Tuner', (s * .07, -.06 - i * .055, 0), .012, .04, mat('chrome', 'd5d9de', .9, .2), 'x', 10)
    box('Nut', (0, -.015, .006), (.072, .012, .02), mat('bone', 'efe6cf', 0, .5))
    box('Neck', (0, .30, 0), (.074, .62, .036), sides, .008)
    box('Fretboard', (0, .30, .02), (.07, .62, .008), rose)
    for i in range(1, 12):
        box('Fret', (0, .02 + i * .052, .025), (.07, .004, .004), mat('chrome', 'd5d9de', .9, .2))
    for y in (.2, .3, .4, .5):
        sphere('Inlay', (0, y, .026), .007, mat('pearl', 'f3eee2', .2, .3))
    cyl('Upper bout', (0, .80, 0), .205, .12, sides, 'z', 32)
    cyl('Lower bout', (0, 1.09, 0), .265, .12, sides, 'z', 32)
    cyl('Waist', (0, .95, 0), .19, .12, sides, 'z', 32)
    cyl('Top upper', (0, .80, .061), .200, .004, top, 'z', 32)
    cyl('Top lower', (0, 1.09, .061), .26, .004, top, 'z', 32)
    cyl('Top waist', (0, .95, .061), .185, .004, top, 'z', 32)
    cyl('Sound hole', (0, .86, .064), .065, .004, mat('hole', '120b06', 0, .9), 'z', 24)
    torus('Rosette', (0, .86, .064), .075, .006, mat('pearl', 'f3eee2', .2, .3), 'z')
    box('Bridge', (0, 1.15, .068), (.17, .035, .012), rose, .004)
    box('Pickguard', (-.10, .95, .064), (.08, .14, .003), mat('pickguard', '2a1810', 0, .4), rz=20)
    for i in range(6):
        x = -.025 + i * .01
        box('String', (x, .565, .045), (.0025, 1.16, .0025), mat('string', 'c9ccd1', .9, .25))
    cyl('End pin', (0, 1.356, 0), .012, .02, mat('bone', 'efe6cf', 0, .5), 'y', 10)
    export('guitar')

# ---------------------------------------------------------------- sledgehammer (length ~1.5)
if want('hammer'):
    clear()
    cyl('Handle', (0, .55, 0), .036, 1.36, mat('ash', 'a8743f', 0, .6), 'y', 14)
    cyl('Grip wrap', (0, -.02, 0), .042, .30, BLACK(), 'y', 14)
    cyl('Knob', (0, -.17, 0), .046, .03, BLACK(), 'y', 14)
    cyl('Collar', (0, 1.12, 0), .046, .07, STEEL(), 'y', 14)
    box('Head', (0, 1.25, 0), (.19, .19, .46), mat('hammer_head', '4e555c', .7, .35), .025)
    for s in (-1, 1):
        cyl('Face', (0, 1.25, s * .235), .092, .03, mat('hammer_face', '8a9198', .8, .3), 'z', 20)
    export('hammer')

# ---------------------------------------------------------------- dagger (length ~.6)
if want('dagger'):
    clear()
    cyl('Grip', (0, 0, 0), .028, .18, mat('leather', '4a2e1f', 0, .8), 'y', 12)
    for y in (-.06, 0, .06):
        torus('Grip ring', (0, y, 0), .029, .006, BRASS(), 'y')
    sphere('Pommel', (0, -.115, 0), .038, BRASS())
    box('Guard', (0, .10, 0), (.20, .028, .04), BRASS(), .008)
    bm = bmesh.new()
    pts = [(-.034, .115, 0), (0, .115, .009), (.034, .115, 0), (0, .115, -.009), (0, .50, 0)]
    vs = [bm.verts.new(B(p)) for p in pts]
    for a, b, c in ((0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (0, 3, 2), (0, 2, 1)):
        bm.faces.new((vs[a], vs[b], vs[c]))
    me = bpy.data.meshes.new('Blade')
    bm.to_mesh(me)
    blade = bpy.data.objects.new('Blade', me)
    bpy.context.collection.objects.link(blade)
    blade.data.materials.append(mat('blade', 'c9ced3', .85, .22))
    box('Fuller', (0, .24, .006), (.006, .18, .004), mat('fuller', '8d949b', .8, .3))
    export('dagger')

# ---------------------------------------------------------------- stick (a bent branch, ~1.35)
if want('stick'):
    clear()
    bark = mat('bark', '74502f', 0, .9)
    cyl('Branch', (0, .25, 0), .042, .62, bark, 'y', 10)
    cyl('Branch', (.03, .78, 0), .037, .50, bark, 'y', 10, r2=.034, rz=-7)
    cyl('Branch', (.035, 1.20, 0), .033, .38, bark, 'y', 10, r2=.026, rz=6)
    cyl('Cut end', (.022, 1.39, 0), .026, .01, mat('heartwood', 'c89a62', 0, .7), 'y', 10, rz=6)
    cyl('Cut end', (0, -.065, 0), .042, .01, mat('heartwood', 'c89a62', 0, .7), 'y', 10)
    for y, s in ((.35, 1), (.70, -1), (1.05, 1)):
        sphere('Knot', (s * .035, y, .01), .022, mat('knot', '553820', 0, .9), (1, 1.4, 1), 8)
    cyl('Twig', (-.07, .95, 0), .012, .20, bark, 'y', 6, r2=.006, rz=40)
    export('stick')

# ---------------------------------------------------------------- rock (a fist-sized stone)
if want('rock'):
    clear()
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=.16)
    o = bpy.context.object
    o.name = 'Rock'
    rnd = random.Random(89)
    for v in o.data.vertices:
        v.co *= rnd.uniform(.84, 1.12)
    o.scale = (1.15, .95, .85)
    bpy.ops.object.transform_apply(scale=True)
    finish(o, mat('stone', '7d7a74', 0, .95))
    export('rock')

# ---------------------------------------------------------------- C4 (three charges, tape, a timer with a red display)
if want('c4'):
    clear()
    for x in (-.095, 0, .095):
        box('Charge', (x, 0, 0), (.09, .07, .30), mat('charge', 'c4b087', 0, .8), .008)
    for z in (-.09, .09):
        box('Tape', (0, 0, z), (.30, .075, .035), mat('tape', '1e1f1e', 0, .6))
    box('Timer', (0, .06, 0), (.16, .05, .11), mat('timer', '2c2f33', .3, .5), .006)
    box('C4Led', (0, .087, .005), (.11, .004, .05), mat('led_red', 'ff2a1a', 0, .4, 3.0))
    for x, k in ((-.07, mat('wire_red', 'c4271f', 0, .5)), (.07, mat('wire_blue', '2f5fc4', 0, .5))):
        torus('Wire', (x, .05, .07), .035, .006, k, 'x')
    export('c4')

# ---------------------------------------------------------------- chocolate popsicle
if want('popsicle'):
    clear()
    box('Stick', (0, .0, 0), (.05, .24, .012), mat('pop_stick', 'd9b77e', 0, .8), .004)
    box('Bar', (0, .29, 0), (.16, .32, .065), mat('chocolate', '4a2717', 0, .35), .035)
    for i, (x, y) in enumerate(((-.04, .36), (.03, .25), (.05, .40), (-.03, .18), (.0, .31))):
        sphere('Nut bit', (x, y, .034), .012, mat('nut', 'b98d55', 0, .7), (1, 1, .5), 8)
    export('popsicle')

# ---------------------------------------------------------------- a pack of betel nut (a small pillow pouch, no text)
if want('betel'):
    clear()
    box('Pouch', (0, 0, 0), (.22, .30, .06), mat('pouch', '1f4d2b', .2, .45), .028)
    box('Crimp', (0, .16, 0), (.22, .035, .03), mat('pouch_dark', '163a20', .2, .5), .006)
    box('Band', (0, .06, .0), (.225, .07, .064), mat('gold_band', 'c9a43a', .6, .35))
    sphere('Nut picture', (0, -.045, .031), .05, mat('nut_pic', '6b4a2a', 0, .6), (1, 1.25, .12), 12)
    sphere('Leaf picture', (.045, -.02, .031), .03, mat('leaf_pic', '5fa04a', 0, .6), (1.6, .7, .1), 10)
    export('betel')
print('DARK_ITEMS_DONE', flush=True)
