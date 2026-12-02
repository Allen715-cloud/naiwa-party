@tool
extends EditorScenePostImport
func _post_import(scene):
    for n in scene.find_children("*","MeshInstance3D",true,false):
        for s in n.mesh.get_surface_count():
            var colours=n.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]
            var material=n.get_active_material(s)
            if material is BaseMaterial3D and colours!=null and not colours.is_empty():
                material.vertex_color_use_as_albedo=true;material.vertex_color_is_srgb=false
                if material.resource_name.begins_with("V18 official fur"):material.vertex_color_is_srgb=true
    return scene
