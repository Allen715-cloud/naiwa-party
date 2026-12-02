"""Eight closed, textured anatomical pieces per actor, for persistent death remains."""
import bpy,bmesh
from pathlib import Path
R=Path(__file__).resolve().parents[1]
for actor in ['maodie','naifrog']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(R/'assets/models'/f'{actor}.glb'))
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and not any(s in o.name for s in ['Laugh','Closed','Fur','Whisker'])]
    for o in meshes:
        bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
        bpy.ops.object.convert(target='MESH')
        world=o.matrix_world.copy();o.parent=None;o.matrix_world=world
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes:o.select_set(True)
    bpy.context.view_layer.objects.active=max(meshes,key=lambda o:len(o.data.vertices))
    bpy.ops.object.join();source=bpy.context.object
    lo=min(v.co.z for v in source.data.vertices);hi=max(v.co.z for v in source.data.vertices);height=hi-lo
    width=max(abs(v.co.x) for v in source.data.vertices);xc=width*.62
    low=lo+height*.32;neck=lo+height*.73
    # Half-spaces are (axis, coordinate, keep side); the regions partition the skin.
    middle=[(2,low,1),(2,neck,-1)]
    core=middle+[(0,-xc,1),(0,xc,-1)]
    regions=[('Head',[(2,neck,1)]),('LeftFoot',[(2,low,-1),(0,0,-1)]),('RightFoot',[(2,low,-1),(0,0,1)]),('LeftArm',middle+[(0,-xc,-1)]),('RightArm',middle+[(0,xc,1)]),('Belly',core+[(1,0,-1)]),('BackLeft',core+[(1,0,1),(0,0,-1)]),('BackRight',core+[(1,0,1),(0,0,1)])]
    cap=bpy.data.materials.new('Solid interior');cap.diffuse_color=(.42,.30,.15,1) if actor=='maodie' else (.67,.48,.12,1);cap.use_nodes=True
    cap.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=cap.diffuse_color
    cap.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.9
    source.data.materials.append(cap);cap_id=len(source.data.materials)-1
    pieces=[]
    for name,cuts in regions:
        bm=bmesh.new();bm.from_mesh(source.data)
        for axis,position,side in cuts:
            point=[0,0,0];point[axis]=position;normal=[0,0,0];normal[axis]=side
            result=bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=.0001,plane_co=point,plane_no=normal,clear_inner=True,clear_outer=False)
            edges=[e for e in result['geom_cut'] if isinstance(e,bmesh.types.BMEdge) and e.is_boundary]
            if edges:
                filled=bmesh.ops.holes_fill(bm,edges=edges,sides=0)
                for f in filled['faces']:f.material_index=cap_id;f.smooth=False
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        me=bpy.data.meshes.new('Closed '+name);bm.to_mesh(me);bm.free()
        assert len(me.polygons)>0,(actor,name)
        for mat in source.data.materials:me.materials.append(mat)
        obj=bpy.data.objects.new('Remains_'+name,me);bpy.context.collection.objects.link(obj)
        bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
        bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS');pieces.append(obj)
    bpy.ops.object.select_all(action='DESELECT')
    for o in pieces:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(R/'assets/models'/f'{actor}_remains.glb'),export_format='GLB',use_selection=True,export_apply=True)
    print('BODY_REMAINS',actor,len(pieces),height,width)
exec(compile((R/'tools/fix_remains_colors_v15.py').read_text(encoding='utf-8'),str(R/'tools/fix_remains_colors_v15.py'),'exec'))
