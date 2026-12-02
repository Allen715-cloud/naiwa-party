extends SceneTree
## V126: the published pack has the lowered cart handle (red parts no higher than the child seat, ~3.15; the old
## handle reached ~3.8). Against the release pack, from a folder that is not the project:
##   Godot --headless --main-pack <奶蛙派对.pck> -s <abs path>/tests/release_check_v126.gd
var bad=0
func check(label:String,ok:bool):
	print(("ok   " if ok else "FAIL ")+label)
	if not ok:bad+=1
func _initialize():
	check("in the pack: frog_human.gd",ResourceLoader.exists("res://scripts/frog_human.gd"))
	check("in the pack: shopping_carts.gd",ResourceLoader.exists("res://scripts/shopping_carts.gd"))
	var map=load("res://scenes/maps/mini_mart.tscn").instantiate();var carts=0;var low=0
	for n in map.find_children("*","Node3D",true,false):
		if not n.has_meta("shopping_cart"):continue
		carts+=1;var top=-9.0
		for mi in n.find_children("*","MeshInstance3D",true,false):
			if "paint_red" in str(mi.name):top=maxf(top,mi.get_aabb().end.y)
		if top>0 and top<3.3:low+=1
	check("carts: %d, with the lowered handle %d"%[carts,low],carts>=3 and low==carts)
	map.free()
	var car=load("res://assets/models/rally/car_suv.glb").instantiate()
	check("V125 cars still there (CushionDriver)",car.find_child("CushionDriver",true,false)!=null);car.free()
	print("RELEASE_CHECK_V126 %d failures"%bad)
	quit()
