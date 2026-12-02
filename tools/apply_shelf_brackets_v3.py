import bpy,pathlib
R=pathlib.Path(__file__).resolve().parents[1]
exec((R/'tools/build_art_v2.py').read_text(encoding='utf-8').split('\nargs=sys.argv')[0])
bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/millennium_room.blend'))
for o in list(bpy.context.scene.objects):
    if o.name.startswith('V3ShelfMount'):bpy.data.objects.remove(o,do_unlink=True)
wood=bpy.data.materials['Walnut lacquer']
books=sorted([o for o in bpy.context.scene.objects if o.name.startswith('Book')],key=lambda o:o.name)
for i,o in enumerate(books):o.location.y=-4.1-i*.3; o.location.z=.735
for i in range(5):cube('V3ShelfMount',(19.47,-4-(-3.2+i*1.6),.6+i*1.05),(.62,.14,.4),wood,.015)
export('millennium_room')
