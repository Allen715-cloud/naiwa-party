extends Node3D
## V30 model comparison captures. Current runtime model on the left, V30 rebuild on the right,
## both driven by the game's own Player / laugh_pose code under identical light and camera.
## Run: Godot --path HaqiParty res://tools/compare_v30.tscn
var game
var actors=[]
var labels=[]
var out_dir=""

func _ready():
	run.call_deferred()

func label(text,pos,size,colour=Color("e6e2d6")):
	var l=Label.new();l.text=text;l.position=pos;l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",colour)
	l.theme=game.ui.menu.theme;game.ui.add_child(l);labels.append(l);return l

func setup_pair(character):
	for p in actors:p.free()
	actors.clear();game.players.clear()
	var spread=1.05 if character=="naifrog" else .92
	for i in 2:
		var p=game.Player.new();p.pid=1 if i==0 else -1;p.character_id=character;p.nickname="";p.bot=true
		if i==1:p.model_path_override="res://assets/models/compare_v30/"+character+".glb"
		game.players[p.pid]=p;game.add_child(p);p.position=Vector3(-spread if i==0 else spread,0,0);p.yaw=PI;p.rotation.y=PI;p.tag.hide();actors.append(p)
	game.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	game.camera.size=3.0 if character=="naifrog" else 2.45
	var centre_y=1.08 if character=="naifrog" else .86
	game.camera.position=Vector3(0,centre_y+.25,8);game.camera.look_at(Vector3(0,centre_y,0))

func pose(angle,expression,frames=1):
	for f in frames:
		for p in actors:
			p.rotation.y=PI+angle;p.yaw=PI+angle;p.laugh_source=false;p.grounded=true;p.velocity=Vector3.ZERO
			p.laugh_left=12 if expression and p.character_id=="naifrog" else 0
			p.hiss_time=1.0 if expression and p.character_id=="maodie" else 0.0
			p.animate(.016,false,true,1,false,0);p.tag.hide()
		game.elapsed+=.016
		await get_tree().process_frame

func shot(name):
	for i in 6:await get_tree().process_frame
	RenderingServer.force_draw()
	var path=out_dir.path_join(name+".png")
	get_viewport().get_texture().get_image().save_png(path);print("SAVED ",path)

func run():
	get_window().size=Vector2i(1600,900)
	out_dir=ProjectSettings.globalize_path("res://").path_join("../角色新模型对比/画面").simplify_path()
	DirAccess.make_dir_recursive_absolute(out_dir)
	game=load("res://main.tscn").instantiate();add_child(game);game.set_process(false);game.set_process_unhandled_input(false);game.set_physics_process(false)
	game.phase="playing";game.mode=1;game.world.hide();game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.ui.skill_overlay.hide()
	var env=game.room.find_child("Environment",true,false)
	if env:env.environment=null
	var world=WorldEnvironment.new();var e=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(.085,.09,.096)
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("d8dade");e.ambient_light_energy=.55
	e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.ssao_enabled=true;e.ssao_intensity=1.0;world.environment=e;add_child(world)
	var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-42,-32,0);sun.light_energy=1.15;sun.light_color=Color("fff3e2");sun.shadow_enabled=true;add_child(sun)
	var fill=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-18,145,0);fill.light_energy=.45;fill.light_color=Color("dfeaf2");add_child(fill)
	var floor=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(60,60);floor.mesh=plane;var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(.13,.135,.14);mat.roughness=.9;floor.material_override=mat;floor.position.y=-.005;add_child(floor)
	var title=label("",Vector2(36,22),30)
	var left=label("",Vector2(0,92),26);var right=label("",Vector2(0,92),26,Color("ffd27a"))
	for l in [left,right]:l.custom_minimum_size.x=520;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label("同一游戏代码 · 同灯光 · 同镜头 · 同比例",Vector2(36,850),20,Color("9c9a93"))
	var views=[["front","正面",0.0],["three","四分之三",-PI/4],["side","侧面",-PI/2],["back","背面",PI]]
	for character in ["naifrog","maodie"]:
		setup_pair(character)
		var cname="奶蛙" if character=="naifrog" else "耄耋"
		left.text="现版本（游戏内）";right.text="V30 新模型"
		left.position.x=game.camera.unproject_position(actors[0].position).x-260
		right.position.x=game.camera.unproject_position(actors[1].position).x-260
		for v in views:
			title.text="%s · %s" % [cname,v[1]]
			await pose(v[2],false,3);await shot(character+"_"+v[0])
		var expr="捧腹大笑" if character=="naifrog" else "哈气"
		for v in [views[0],views[1]]:
			title.text="%s · %s · %s" % [cname,expr,v[1]]
			await pose(v[2],true,40);await shot(character+"_expr_"+v[0])
	get_tree().quit()
