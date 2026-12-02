extends SceneTree
func _initialize():
 var n=load("res://assets/models/naifrog.glb").instantiate();var mesh=n.find_child("Body",true,false);var m=mesh.mesh.surface_get_material(0)
 print("MAT ",m," vertex=",m.vertex_color_use_as_albedo," color=",m.albedo_color," arrays=",mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR].slice(0,4))
 n.free();quit()
