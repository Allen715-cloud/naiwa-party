extends SceneTree
## V125: numbers for the seated 奶蛙 poses - the rig's joints and how far the body's front reaches at each height
## (rest pose, skeleton space: +z forward), for placing a steering wheel the fists reach without touching the belly.
func _initialize():
	var m=load("res://assets/models/naifrog.glb").instantiate();root.add_child(m)
	var s:Skeleton3D=m.find_children("*","Skeleton3D",true,false)[0]
	for n in ["Hips","LegL","ShinL","FootL","UpperL","ForeL","HandL","Neck","Head"]:
		var i=s.find_bone(n)
		if i>=0:print(n," ",s.get_bone_global_rest(i).origin)
	var body:MeshInstance3D=m.find_child("Body",true,false)
	var a=body.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var bones:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var per=w.size()/v.size()
	var arm={}
	for n in ["UpperL","UpperR","ForeL","ForeR","HandL","HandR"]:arm[s.find_bone(n)]=true
	var rows={}
	for k in v.size():
		# skip skin that rides the arms (more than a third on an arm bone)
		var on_arm=0.0
		for j in per:
			if arm.has(bones[k*per+j]):on_arm+=w[k*per+j]
		if on_arm>.33:continue
		var q:Vector3=v[k];var band=int(floor(q.y*20.0))
		for col in [[0.0,.12,"mid"],[.22,.38,"x.3"]]:
			if absf(q.x)>=col[0] and absf(q.x)<col[1]:
				var key="%s %d"%[col[2],band]
				rows[key]=maxf(rows.get(key,-9.0),q.z)
	for b in range(14,42):
		print("y %.2f  front mid %.3f  front at x.3 %.3f"%[b/20.0,rows.get("mid %d"%b,-9.0),rows.get("x.3 %d"%b,-9.0)])
	quit()
