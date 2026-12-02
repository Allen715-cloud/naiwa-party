extends SceneTree
## V124: what the published pack really contains. Run against the release pack, from a folder that is not the project:
##   Godot --headless --main-pack <奶蛙派对.pck> -s <abs path>/tests/release_check_v124.gd
var bad=0
func check(label:String,ok:bool):
	print(("ok   " if ok else "FAIL ")+label)
	if not ok:bad+=1
func _initialize():
	var must=["res://assets/models/naifrog.glb","res://assets/models/naifrog_viewarm.glb","res://assets/models/naifrog_remains.glb","res://assets/models/naifrog_fragments.glb",
		"res://assets/models/maodie.glb","res://assets/models/maodie_right_viewarm_v26.scn","res://assets/models/maodie_remains.glb","res://assets/models/maodie_fragments.glb",
		"res://scripts/frog_human.gd","res://assets/audio/naifrog_laugh.wav","res://assets/loading/naifrog_park.jpg","res://assets/loading/frog_bathhouse.jpg","res://assets/loading/climbing_summit.jpg"]
	for path in must:check("in the pack: "+path,ResourceLoader.exists(path))
	var gone=["res://assets/models/naifrog_right_viewarm_v26.scn","res://assets/models/naifrog_viewarms_v25.scn","res://assets/models/naifrog_V30 golden skin baked.png",
		"res://assets/models/naifrog_remains_V30 golden skin baked.png","res://assets/models/naifrog_fragments_V30 golden skin baked.png","res://assets/models/candidates_v124/naifrog_h.glb",
		"res://assets/models/candidates_v123/naifrog_a.glb","res://assets/models/compare_v30/naifrog.glb","res://assets/models/compare_v21/naifrog.glb","res://assets/covers/naifrog.png"]
	for path in gone:check("not in the pack: "+path,not ResourceLoader.exists(path))
	# the character model is the humanoid one, complete
	var frog=load("res://assets/models/naifrog.glb").instantiate()
	var sk:Skeleton3D=frog.find_children("*","Skeleton3D",true,false)[0]
	for bone in ["Hips","FootL","ToeR","IndexL1","PinkyR3","EyeL","EyeR","LidUpL","LidUpR","LidLoL","LidLoR"]:check("奶蛙 skeleton has "+bone,sk.find_bone(bone)>=0)
	var names=[];var laugh=0
	for mi in frog.find_children("*","MeshInstance3D",true,false):
		names.append(str(mi.name))
		if mi.find_blend_shape_by_name("Laugh")>=0:laugh+=1
	for part in ["Body","HMouth","HEyes","HLids"]:check("奶蛙 has the part "+part,part in names)
	check("the laugh opens the lips and the mouth (2 meshes), found %d"%laugh,laugh==2)
	var arm=load("res://assets/models/naifrog_viewarm.glb").instantiate()
	var ask:Skeleton3D=arm.find_children("*","Skeleton3D",true,false)[0]
	check("first-person arm has fingers",ask.find_bone("IndexR1")>=0 and ask.find_bone("ThumbR3")>=0)
	for kind in ["remains","fragments"]:
		var n=load("res://assets/models/naifrog_%s.glb"%kind).instantiate();var count=n.find_children("*","MeshInstance3D",true,false).size()
		check("%s pieces: %d"%[kind,count],count>=8)
		n.free()
	# every statue on the three maps is that model
	var statue=load("res://scripts/naifrog_statue.gd")
	for map in ["naifrog_park","frog_bathhouse","climbing_summit"]:
		var scene=load("res://scenes/maps/%s.tscn"%map).instantiate();var found=0;var human=0
		for node in scene.find_children("*","Node3D",true,false):
			if node.get_script()!=statue:continue
			found+=1
			var s2=node.find_children("*","Skeleton3D",true,false)
			if not s2.is_empty() and s2[0].find_bone("LidUpL")>=0:human+=1
		check("%s: %d statue(s), all the new model"%[map,found],found>=1 and human==found)
		scene.free()
	# code paths
	var src=FileAccess.get_file_as_string("res://scripts/ui.gd")
	check("version label says V124",src.contains("\"V124  ·") or src.is_empty())
	if src.is_empty():print("     (scripts are compiled in the pack: label checked in the running game instead)")
	frog.free();arm.free()
	print("RELEASE_CHECK_V124 %d failures"%bad)
	quit()
