"""Contained display-shelf parkour, wall cat shelves and notched rifle sights."""
import bpy,math,pathlib
R=pathlib.Path(__file__).resolve().parents[1]
exec((R/'tools/build_art.py').read_text(encoding='utf-8').split('\nclear()\n')[0])
clear()
wood=mat('Walnut shelf',(.25,.14,.07),.62);brass=mat('Shelf brass',(.32,.23,.12),.55,.5);paper=mat('Book cream',(.6,.56,.44),.94)
# Local X faces into the room, local Y runs along the wall (Godot Z is -Y).
cube('Shelf base-col',(0,0,.18),(2.7,10.2,.36),wood,.055)
for x in [-1.27,1.27]:
    for y in [-5,5]:cube('Shelf upright-col',(x,y,3.75),(.16,.18,7.5),wood,.04)
for y in [-5,5]:cube('Shelf top crosspiece',(0,y,7.48),(2.7,.18,.16),wood,.03)
cube('Shelf rear crown',(1.27,0,7.48),(.16,10.2,.16),wood,.03)
# Circular rear frame lies in YZ. It remains within the rectangular furniture footprint.
pts=[]
for i in range(65):
    a=i*math.tau/64;pts.append((1.27,math.cos(a)*3.65,3.85+math.sin(a)*3.65))
line('Moon frame',pts,.10,wood)
for i,(z,h) in enumerate([(-3.9,.9),(-1.8,1.95),(.3,3.0),(2.4,4.05),(4.5,5.1)]):
    y=-z
    cube(f'Interior shelf {i}-col',(-.12,y,h-.10),(2.38,1.30,.20),wood,.035)
    # Upright subdivision rises only to the shelf; it does not obstruct the landing.
    cube(f'Shelf divider {i}',(.92,y+.55,h*.5),(.15,.12,h),wood,.025)
    for dy in [-.43,.43]:
        cube('Shelf support bracket',(.12,y+dy,h-.25),(2.25,.09,.12),brass,.015)
    cube('Shelf back rail',(1.22,y,h+.18),(.13,1.35,.12),wood,.02)
for i in range(7):cube('Low display book',(0,-.6+i*.25,.71),(.55,.18,.7),paper,.01)
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/paper_shelf_v8.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/modules/paper_shelf_v8.glb'),export_format='GLB',export_apply=True)
clear()
wood=mat('Walnut wall perch',(.25,.14,.07),.62);brass=mat('Perch brackets',(.28,.21,.12),.6,.45)
for i,(y,h) in enumerate([(0,4.4),(2.1,5.5),(4.2,6.6)]):
    cube(f'Wall perch {i}-col',(0,y,h-.09),(1.7,1.40,.18),wood,.035)
    for dy in [-.45,.45]:
        cube('Bracket',(-.08,y+dy,h-.30),(1.65,.10,.22),brass,.02)
        cube('Wall plate',(-.9,y+dy,h-.45),(.12,.25,.80),brass,.015)
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/cat_wall_perches_v8.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/modules/cat_wall_perches_v8.glb'),export_format='GLB',export_apply=True)
bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/rifle.blend'))
for n in ['RearSight','FrontSight']:
    o=bpy.data.objects.get(n)
    if o:bpy.data.objects.remove(o,do_unlink=True)
steel=mat('Sight matte steel',(.03,.034,.036),.82,.4)
cube('RearSightBase',(0,.04,.156),(.088,.07,.022),steel,.004)
for side in [-1,1]:cube('RearSightEar',(side*.036,.04,.186),(.018,.07,.038),steel,.002)
cube('FrontSight',(0,1.08,.166),(.014,.035,.068),steel,.001)
bpy.ops.wm.save_as_mainfile(filepath=str(R/'art_source/rifle_v8.blend'))
bpy.ops.export_scene.gltf(filepath=str(R/'assets/models/rifle.glb'),export_format='GLB',export_apply=True)
print('ART_V8_OK')
