extends SceneTree
## V48 UI walk-through: drives a hosted game through every screen and saves a screenshot of each.
## Run windowed: Godot --path HaqiParty -s res://tests/ui_v48.gd
## Writes res://captures/ui_v48/*.png and ui_v48.json (what each screen showed, plus checks).
var game
var out="res://captures/ui_v48/"
var report={"shots":[],"checks":{}}
func _initialize():run.call_deferred()
func wait(seconds:float):
	await create_timer(seconds).timeout
func shot(name:String):
	await process_frame;await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+name+".png");report.shots.append(name);print("UI_SHOT ",name)
	# Map names are only for development; none may reach the screen (玻璃桥 is also a mode name).
	var leaked=_map_names_in(_visible_text(game.ui.root))
	if not leaked.is_empty():print("UI_MAP_NAME ",name," ",leaked)
	report.checks["no_map_name_"+name]=leaked.is_empty()
func _map_names_in(text:String)->Array:
	return Array(game.Maps.NAMES).filter(func(n):return n!="玻璃桥" and text.contains(n))
func check(name:String,ok:bool):
	report.checks[name]=ok;print("UI_CHECK ",name," ",ok)
func run():
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1440,900);root.content_scale_size=Vector2i(1440,900)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28357;game.step_volume=0;game.hiss_volume=0
	await wait(1.5);await shot("01_menu")
	game.ui.toggle_card(game.ui.host_card);await wait(.4);await shot("02_menu_host")
	game.ui.open_settings();await wait(.2);await shot("03_settings");game.ui.settings_layer.hide()
	game.ui.name_input.text="测试房主"
	game.host_game(7);await wait(.6);await shot("04_lobby")
	game.start_match();await wait(.5)
	check("select_phase",game.phase=="select")
	await shot("05_select")
	game.ui.pick_card("naifrog");await wait(.6);await shot("06_select_frog")
	check("pick_applied",game.local_player().character_id=="naifrog" and not game.local_player().locked)
	game.ui.lock_in();await wait(.3)
	check("lock_applied",game.local_player().locked)
	# Bots lock within 7.5 s; then the timer drops to READY_TIME.
	var t=0.0
	while game.phase=="select" and not game.players.values().all(func(p):return p.locked) and t<10:
		await wait(.25);t+=.25
	await wait(.3);await shot("07_select_ready")
	check("all_locked_short_timer",game.phase=="select" and game.phase_time<=game.READY_TIME+.01)
	var characters={}
	for p in game.players.values():characters[p.character_id]=characters.get(p.character_id,0)+1
	report.characters=characters
	while game.phase=="select":await wait(.1)
	check("select_to_loading",game.phase=="loading" and game.round_number==1)
	check("character_kept",game.local_player().character_id=="naifrog")
	# One loading card per mode.
	for m in game.Rules.MODE_NAMES.size():
		game.round_modes=[m,m,m,m,m,m,m,m];game.round_maps=game.Maps.schedule(game.round_modes,game.rng);game.round_number=mini(m,7)
		game._next_round();await wait(.7)
		check("loading_%d_no_map_name"%m,not _visible_text(game.ui.cover).replace(game.ui.cover_title.text,"").contains(game.map_name))
		await shot("08_loading_%d"%m)
	game._begin_round();await wait(2.0);await shot("09_hud")
	Input.action_press("scoreboard");await wait(.3);await shot("10_scoreboard");Input.action_release("scoreboard")
	game.toggle_pause();await wait(.2);await shot("11_pause");game.toggle_pause()
	for p in game.players.values():p.score=game.rng.randi_range(0,60)
	game._end_round("时间到");await wait(3.0);await shot("12_results")
	game._set_phase("ended",0);await wait(.4);await shot("13_final")
	check("no_map_name_in_texts",_map_names_in(JSON.stringify(game.ui.CHARACTERS)+JSON.stringify(game.Rules.BRIEFS)+JSON.stringify(game.Rules.MODE_NAMES)).is_empty())
	FileAccess.open(out+"ui_v48.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	var failed=report.checks.values().count(false)
	print("UI_V48_COMPLETE failed=",failed)
	game.leave_game();game.free();await process_frame;quit(1 if failed>0 else 0)
func _visible_text(n:Node)->String:
	var s=""
	for c in n.find_children("*","Label",true,false)+n.find_children("*","Button",true,false):
		if c.is_visible_in_tree():s+=c.text+"\n"
	return s
