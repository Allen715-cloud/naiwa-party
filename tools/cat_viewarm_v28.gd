extends SceneTree
func _initialize():run.call_deferred()
func own(n,r):
    for c in n.get_children():c.owner=r;own(c,r)
func run():
    var source=load("res://assets/models/maodie.glb").instantiate();root.add_child(source)
    var triangles=0
    for node in source.find_children("*","MeshInstance3D",true,false):
        if not node.skin:node.queue_free();continue
        var result=ArrayMesh.new()
        for s in node.mesh.get_surface_count():
            var a=node.mesh.surface_get_arrays(s)
            if a[Mesh.ARRAY_BONES]==null:continue
            var stride=a[Mesh.ARRAY_BONES].size()/a[0].size()
            var keep=[]
            for v in a[0].size():
                var weight=0.0
                for k in stride:
                    var ix=v*stride+k;var name=node.skin.get_bind_name(a[Mesh.ARRAY_BONES][ix])
                    if name in ["UpperR","ForeR","HandR"]:weight+=a[Mesh.ARRAY_WEIGHTS][ix]
                keep.append(weight>.999)
            var old=a[Mesh.ARRAY_INDEX]
            if old==null or old.is_empty():old=PackedInt32Array(range(a[0].size()))
            var indices=PackedInt32Array()
            for i in range(0,old.size(),3):
                if keep[old[i]] and keep[old[i+1]] and keep[old[i+2]]:indices.append_array(PackedInt32Array([old[i],old[i+1],old[i+2]]))
            if indices.is_empty():continue
            # Morph shapes affect only the face, which is excluded here.
            for custom in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3]:a[custom]=null
            a[Mesh.ARRAY_INDEX]=indices;result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0)
            result.surface_set_material(result.get_surface_count()-1,node.get_active_material(s));triangles+=indices.size()/3
        if result.get_surface_count()==0:node.queue_free()
        else:node.mesh=result
    await process_frame
    source.set_meta("view_arm","right_only_exact_third_person_v28");own(source,source)
    var packed=PackedScene.new();assert(packed.pack(source)==OK)
    assert(ResourceSaver.save(packed,"res://assets/models/maodie_right_viewarm_v26.scn")==OK)
    print("CAT_IDENTICAL_RIGHT_ARM_V28 ",triangles);source.free();quit()
