extends SceneTree
## Writes tools/module_sizes_v35.json (mesh and collision AABBs per module, rotated shapes
## included) for the layout lint. Run after build_maps_v33.gd has written scenes/modules/v33.
func _initialize():run.call_deferred()
func run():
	var d=DirAccess.open("res://scenes/modules/v33")
	var out={}
	for f in d.get_files():
		if not f.ends_with(".tscn"):continue
		var n=load("res://scenes/modules/v33/"+f).instantiate();get_root().add_child(n);n.transform=Transform3D.IDENTITY
		var box=AABB();var first=true
		for m in n.find_children("*","MeshInstance3D",true,false):
			if not m.is_visible_in_tree():continue
			var a=m.global_transform*m.get_aabb();box=a if first else box.merge(a);first=false
		var col=AABB();first=true
		for c in n.find_children("*","CollisionShape3D",true,false):
			var s=c.shape;var e=Vector3.ZERO
			if s is BoxShape3D:e=s.size/2
			elif s is CylinderShape3D:e=Vector3(s.radius,s.height/2,s.radius)
			elif s is ConvexPolygonShape3D:
				var ab=AABB(s.points[0],Vector3.ZERO)
				for q in s.points:ab=ab.expand(q)
				var a2=c.global_transform*ab;col=a2 if first else col.merge(a2);first=false;continue
			else:continue
			var a=c.global_transform*AABB(-e,e*2);col=a if first else col.merge(a);first=false
		out[f.get_basename()]={"mesh_min":[box.position.x,box.position.y,box.position.z],"mesh_max":[box.end.x,box.end.y,box.end.z],"col_min":[col.position.x,col.position.y,col.position.z],"col_max":[col.end.x,col.end.y,col.end.z]}
		n.free()
	FileAccess.open("res://tools/module_sizes_v35.json",FileAccess.WRITE).store_string(JSON.stringify(out,"  "))
	print("SIZES ",out.size());quit()
