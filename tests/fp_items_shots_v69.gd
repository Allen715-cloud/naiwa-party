extends SceneTree
## V69: first-person views of every held item (bomb, rifle hip / aim, snowball, small / large parcel, drink),
## for both characters. Run windowed; --tag= suffixes the file names (before / after).
var game
var p
var tag=""
func _initialize():run.call_deferred()
func shot(name):
	for i in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v69/fp_%s%s.png"%[name,tag])
func frames(n:=8):
	for i in n:
		game.elapsed+=1.0/60;game._process(1.0/60);game.ui.hide();await process_frame
func setup(map_name:String,mode:int):
	game.mode=mode;game.load_map(map_name);game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();game.party.reset()
	game.phase="playing";game.third_person=false;game.aiming=false;game.aim_blend=0;game.bombs.clear()
	p.alive=true;p.finished=false;p.carry_kind=0;p.attack_left=0;p.velocity=Vector3.ZERO;p.grounded=true;p.laugh_left=0
	await process_frame
func place(pos:Vector3,yaw:float):
	p.position=pos;p.yaw=yaw;game.camera_yaw=yaw;game.camera_pitch=-.12
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="):tag=a.substr(6)
	DirAccess.make_dir_recursive_absolute("res://captures/v69")
	root.size=Vector2i(960,600)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28775;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.step_volume=0
	game.apply_graphics(2);p=game.local_player()
	for ch in ["naifrog","maodie"]:
		p.set_character(ch)
		await setup("小超市",1);place(Vector3(0,0,30),0);game.bombs[p.pid]=12.0;await frames();await shot("%s_bomb"%ch)
		await setup("小超市",2);place(Vector3(0,0,30),0);p.ammo=5;await frames();await shot("%s_rifle"%ch)
		game.aiming=true;game.aim_blend=1.0;await frames();await shot("%s_rifle_aim"%ch);game.aiming=false;game.aim_blend=0
		await setup("快递分拣中心",5);place(Vector3(-30,0,20),0)
		game.party.packages={0:{"p":p.position,"carrier":p.pid,"large":false,"wait":0.0,"lock":0.0,"last":0}};p.carry_kind=1;await frames();await shot("%s_parcel"%ch)
		game.party.packages={0:{"p":p.position,"carrier":p.pid,"large":true,"wait":0.0,"lock":0.0,"last":0}};p.carry_kind=2;await frames();await shot("%s_parcel_large"%ch)
		game.party.packages={};p.carry_kind=0
		await setup("雪地冰场",7);place(Vector3(0,game.party.ice.layer_tops.max() if not game.party.ice.layer_tops.is_empty() else 6.0,0),0);game.party.ice.start_at=-1;await frames();await shot("%s_snowball"%ch)
		await setup("小超市",3);place(Vector3(0,0,30),0);game.attractions.drinks[p.pid]=game.elapsed-.8;await frames();await shot("%s_drink"%ch);game.attractions.drinks[p.pid]=game.elapsed-.05;await frames();await shot("%s_drink_mid"%ch);game.attractions.drinks.clear()
	print("FP_SHOTS_DONE");quit()
