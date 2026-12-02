extends SceneTree
func _initialize():
    for path in ["maodie_viewarms_v25.glb","naifrog.glb","maodie.glb"]:
        var n=load("res://assets/models/"+path).instantiate()
        for m in n.find_children("*","MeshInstance3D",true,false):
            if m.name not in [&"CatSculptArms",&"Body",&"CatSculpt"]:continue
            var material=m.get_active_material(0)
            print(path," ",material.resource_path," ",material.resource_name," colour=",material.vertex_color_use_as_albedo," srgb=",material.vertex_color_is_srgb," color=",m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0] if m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]!=null else "none")
        n.free()
    quit()
