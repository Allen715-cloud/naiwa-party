extends SceneTree
## V125: what the published pack really contains (seats + the V124 model checks). Against the release pack, from a
## folder that is not the project:  Godot --headless --main-pack <奶蛙派对.pck> -s <abs path>/tests/release_check_v125.gd
var bad=0
func check(label:String,ok:bool):
	print(("ok   " if ok else "FAIL ")+label)
	if not ok:bad+=1
func _initialize():
	for path in ["res://assets/models/naifrog.glb","res://assets/models/naifrog_viewarm.glb","res://assets/models/maodie.glb","res://scripts/frog_human.gd","res://scripts/bumper_cars.gd"]:
		check("in the pack: "+path,ResourceLoader.exists(path))
	var frog=load("res://assets/models/naifrog.glb").instantiate()
	var sk:Skeleton3D=frog.find_children("*","Skeleton3D",true,false)[0]
	for bone in ["Hips","FootL","IndexL1","LidUpL"]:check("奶蛙 skeleton has "+bone,sk.find_bone(bone)>=0)
	frog.free()
	# the 车车爆 cars: cushion markers, the new wheel (R .44 + tube), the seat markers still there
	for key in ["hatch","suv","hatch80","pickup70","ranger"]:
		var car=load("res://assets/models/rally/car_%s.glb"%key).instantiate()
		var ok=true
		for n in ["SeatDriver","SeatPassenger","Sunroof","CushionDriver","CushionPassenger","SteeringWheel"]:ok=ok and car.find_child(n,true,false)!=null
		var w=car.find_child("SteeringWheel",true,false)
		var r=(w.get_aabb().size.x*.5-.075) if w is MeshInstance3D else -1.0
		var cd=car.find_child("CushionDriver",true,false);var sd=car.find_child("SeatDriver",true,false)
		check("car %s: markers, wheel radius %.2f, cushion %.2f over the seat marker"%[key,r,(cd.position.y-sd.position.y) if cd and sd else 99.0],ok and absf(r-.44)<.02 and cd!=null and cd.position.y-sd.position.y<=.56)
		car.free()
	# the park's bumper cars: the new ring wheel stands up to ~2.8 (the old disc wheel topped out at ~1.8)
	var park=load("res://scenes/maps/naifrog_park.tscn").instantiate();var cars=0;var tall=0
	for n in park.find_children("*","Node3D",true,false):
		if not n.has_meta("bumper_car"):continue
		cars+=1;var top=-9.0
		for mi in n.find_children("*","MeshInstance3D",true,false):
			var box:AABB=mi.get_aabb();top=maxf(top,(n.global_transform.affine_inverse()*mi.global_transform*(box.position+box.size)).y if mi.is_inside_tree() else box.end.y)
		if top>2.6:tall+=1
	check("bumper cars: %d, with the new wheel %d"%[cars,tall],cars>=4 and tall==cars)
	park.free()
	var src=FileAccess.get_file_as_string("res://scripts/ui.gd")
	check("version label says V125",src.contains("\"V125  ·") or src.is_empty())
	if src.is_empty():print("     (scripts are compiled in the pack: label checked in the running game instead)")
	print("RELEASE_CHECK_V125 %d failures"%bad)
	quit()
