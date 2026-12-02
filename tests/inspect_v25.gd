extends SceneTree
func _initialize():
    for actor in ["maodie","naifrog"]:
        var n=load("res://assets/models/"+actor+".glb").instantiate();root.add_child(n)
        var sk=n.find_children("*","Skeleton3D",true,false)[0]
        print("ACTOR ",actor," skeleton=",sk.get_path())
        for i in sk.get_bone_count():print(sk.get_bone_name(i)," ",sk.get_bone_global_rest(i))
        for m in n.find_children("*","MeshInstance3D",true,false):
            print("MESH ",m.name," ",m.transform," aabb=",m.get_aabb()," skin=",m.skin!=null)
            if m.skin:
                for i in m.skin.get_bind_count():print("bind ",i," ",m.skin.get_bind_name(i)," bone=",m.skin.get_bind_bone(i))
            if m.name in [&"CatSculpt",&"FrogSculpt"]:
                for s in m.mesh.get_surface_count():
                    var a=m.mesh.surface_get_arrays(s);print("surface ",s," vertices ",a[0].size()," bones ",a[10].size() if a[10] else 0)
        n.free()
    var map=load("res://scenes/maps/cat_night_market.tscn").instantiate();root.add_child(map)
    for branch in ["Architecture","Furniture","Dressing"]:
        for n in map.get_node(branch).get_children():
            print(branch,"/",n.name," p=",n.position," key=",n.get_meta("module_key","")," path=",n.scene_file_path)
            if str(n.get_meta("module_key","")).begins_with("street_kitchen"):
                for c in n.find_children("*","MeshInstance3D",true,false):print("  ",c.name," ",c.position," ",c.get_aabb())
    map.free();quit()
