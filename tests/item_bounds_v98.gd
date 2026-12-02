extends SceneTree
## Bounding boxes of the mode 9 item models (local space), to place their grip points.
func _initialize():
	for k in ["tea","popsicle","betel","c4","rock","pistol"]:
		var n:Node3D=load(load("res://scripts/dark_mode.gd").MODELS[k]).instantiate();root.add_child(n)
		var box:=AABB();var first=true
		for mi:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
			var b:AABB=(n.global_transform.affine_inverse()*mi.global_transform)*mi.get_aabb()
			box=b if first else box.merge(b);first=false
		print("BOUNDS ",k," ",box.position," .. ",box.end)
	quit()
