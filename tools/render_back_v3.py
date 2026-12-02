import bpy,pathlib
R=pathlib.Path(__file__).resolve().parents[1]
exec((R/'tools/build_art_v2.py').read_text(encoding='utf-8').split('\nargs=sys.argv')[0])
bpy.ops.wm.open_mainfile(filepath=str(R/'art_source/maodie.blend'))
lighting(); bpy.context.scene.cycles.samples=24
area('Back softbox',(2,3.5,4),(1,.83,.65),250,3,(0,0,1))
area('Soft fill',(-3,-2,2),(.7,.8,1),70,3,(0,0,1))
camera((-1.8,5,1.9),(0,0,.84),55)
cube('Ground',(0,0,-.08),(100,100,.1),mat('Backdrop',(.04,.06,.055)))
render('maodie_back')
