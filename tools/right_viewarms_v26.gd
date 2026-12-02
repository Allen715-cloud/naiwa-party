extends SceneTree
func _initialize():run.call_deferred()
func own(n,r):
    for c in n.get_children():c.owner=r;own(c,r)
func run():
    for character in ["maodie","naifrog"]:
        var source=load("res://assets/models/"+character+"_viewarms_v25"+(".glb" if character=="maodie" else ".scn")).instantiate();root.add_child(source)
        var triangles=0
        for node in source.find_children("*","MeshInstance3D",true,false):
            var result=ArrayMesh.new()
            for s in node.mesh.get_surface_count():
                var a=node.mesh.surface_get_arrays(s);var old=a[Mesh.ARRAY_INDEX]
                if old==null or old.is_empty():old=PackedInt32Array(range(a[0].size()))
                var indices=PackedInt32Array()
                for i in range(0,old.size(),3):
                    if a[0][old[i]].x>0 and a[0][old[i+1]].x>0 and a[0][old[i+2]].x>0:indices.append_array(PackedInt32Array([old[i],old[i+1],old[i+2]]))
                if indices.is_empty():continue
                a[Mesh.ARRAY_INDEX]=indices;result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);result.surface_set_material(result.get_surface_count()-1,node.get_active_material(s));triangles+=indices.size()/3
            if result.get_surface_count()==0:node.queue_free()
            else:node.mesh=result
        await process_frame
        source.set_meta("view_arm","right_only");own(source,source)
        var packed=PackedScene.new();assert(packed.pack(source)==OK)
        assert(ResourceSaver.save(packed,"res://assets/models/"+character+"_right_viewarm_v26.scn")==OK)
        print("RIGHT_VIEWARM_OK ",character," ",triangles);source.free()
    quit()
