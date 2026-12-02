extends SceneTree
## V75 map details: the supermarket's produce / deli / bulk / freezer goods as pictures, the BBQ street's beer
## bottles, steel stair and empty road, the race peak without its long stilts and braces. Run windowed.
var game
func _initialize():run.call_deferred()
func shot(name):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v75/%s.png"%name)
func view(node:Node3D,offset:Vector3,look:Vector3,name:String):
	game.camera.global_position=node.to_global(offset);game.camera.look_at(node.to_global(look));await shot(name)
func run():
	root.size=Vector2i(1440,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v75"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28530;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.phase="playing";game.apply_graphics(2);game.camera.fov=70
	for prop in game.redlight_props:prop.visible=false
	game.guardian.visible=false;game.local_player().position=Vector3(0,-30,0)
	game.mode=3;game.load_map("小超市");game.attractions.refresh();await process_frame
	var f=game.room.get_node("Furniture")
	await view(f.get_node("produce_island"),Vector3(0,6.5,7.5),Vector3(0,1.6,0),"mart_produce")
	await view(f.get_node("deli_counter"),Vector3(1.5,6.2,6.0),Vector3(0,2.6,0),"mart_deli")
	await view(f.get_node("bulk_bins"),Vector3(0,5.6,6.0),Vector3(0,2.6,0),"mart_bulk")
	await view(f.get_node("door_freezer"),Vector3(1,4.5,6.5),Vector3(0,3.8,0),"mart_freezer")
	await view(f.get_node("fish_tank"),Vector3(1,4.6,6.0),Vector3(0,3.8,0),"mart_fish")
	game.load_map("曼巴烧烤摊");game.attractions.refresh();await process_frame
	f=game.room.get_node("Furniture")
	await view(f.get_node("folding_table"),Vector3(2.2,5.0,3.4),Vector3(0,3.2,0),"bbq_table")
	await view(f.get_node("skewer_fridge"),Vector3(1,4.5,6.0),Vector3(0,3.8,0),"bbq_fridge")
	await view(f.get_node("iron_stair"),Vector3(9,6,4),Vector3(0,4,-2),"bbq_stair")
	await view(f.get_node("iron_stair"),Vector3(-7,3,10),Vector3(0,5,-4),"bbq_stair_front")
	game.camera.global_position=Vector3(-24,5,17);game.camera.look_at(Vector3(10,2,11));await shot("bbq_road")
	game.mode=4;game.load_map("攀登顶峰");game.attractions.refresh();game.arena_features.refresh();game.party.map_changed();await process_frame
	game.camera.global_position=Vector3(6,1.6,22);game.camera.look_at(Vector3(0,20,-8));await shot("peak_from_sea")
	game.camera.fov=55;game.camera.global_position=Vector3(-58,30,-30);game.camera.look_at(Vector3(0,18,-8));await shot("peak_west")
	game.camera.global_position=Vector3(52,40,-46);game.camera.look_at(Vector3(0,24,-8));await shot("peak_east")
	print("DETAIL_SHOTS_V75_DONE");quit()
