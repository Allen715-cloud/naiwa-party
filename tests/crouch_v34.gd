extends SceneTree
## V34 size and crouch captures in 曼巴烧烤摊: both characters standing beside a dining
## table, then crouched underneath it; plus first-person eye height standing / crouched.
var game
var out="res://captures/v34_scale/"
func _initialize():run.call_deferred()
func shot(name,pos,target,fov=55.0):
	game.camera.position=pos;game.camera.look_at(target);game.camera.fov=fov
	for i in 10:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+name+".png");print("SAVED ",name)
func pose(p,crouch):
	p.crouching=crouch;p.apply_body();p.crouch_blend=1.0 if crouch else 0.0
	for i in 3:p.animate(.016,false,true,3,false,0)
	p.tag.hide();p.feedback.hide()
func measure(p)->float:
	var top=-99.0
	for m in p.visual.find_children("*","MeshInstance3D",true,false):
		var a=m.global_transform*m.get_aabb();top=maxf(top,a.end.y)
	return top-p.global_position.y
func run():
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1152,768);root.content_scale_size=root.size
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28344;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	game.load_map("曼巴烧烤摊");await physics_frame
	var table=null
	for n in game.room.get_node("Furniture").get_children():
		if str(n.get_meta("module_key",""))=="dining_table":table=n;break
	var cat=game.local_player();cat.set_character("maodie")
	var frog=game.Player.new();frog.pid=-7;frog.character_id="naifrog";frog.nickname="";frog.bot=true;game.players[-7]=frog;game.add_child(frog)
	var a=table.to_global(Vector3(-1.2,0,3.3));var b=table.to_global(Vector3(1.2,0,3.3))
	cat.position=a;frog.position=b
	for p in [cat,frog]:p.yaw=table.global_rotation.y;p.rotation.y=p.yaw;pose(p,false)
	print("HEIGHT cat ",snappedf(measure(cat)*25,.1),"cm frog ",snappedf(measure(frog)*25,.1),"cm table ",snappedf(table.to_global(Vector3(0,3,0)).y*25,.1),"cm")
	var eye=table.to_global(Vector3(5.5,2.2,7.2));var at=table.to_global(Vector3(0,1.6,1.8))
	await shot("01_standing_by_table",eye,at)
	cat.position=table.to_global(Vector3(-1.0,0,.2));frog.position=table.to_global(Vector3(1.2,0,-.3))
	for p in [cat,frog]:pose(p,true)
	print("CROUCH cat ",snappedf(measure(cat)*25,.1),"cm frog ",snappedf(measure(frog)*25,.1),"cm")
	await shot("02_crouched_under_table",table.to_global(Vector3(4.8,1.3,5.6)),table.to_global(Vector3(0,1.0,0)))
	await shot("03_crouched_side",table.to_global(Vector3(0,1.2,6.5)),table.to_global(Vector3(0,1.1,0)),62)
	# First-person eye height, standing and crouched (character hidden as in game).
	frog.hide();cat.hide()
	for c in [false,true]:
		cat.crouching=c;cat.crouch_blend=1.0 if c else 0.0
		var p=table.to_global(Vector3(0,0,5.0));game.camera.position=p+Vector3.UP*cat.eye_height()
		game.camera.rotation=Vector3(-.12,table.global_rotation.y,0);game.camera.fov=82
		for i in 10:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+("05_first_person_crouched.png" if c else "04_first_person_standing.png"))
	game.free();await process_frame;quit()
