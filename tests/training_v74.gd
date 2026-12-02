extends SceneTree
## V74 训练营: the menu entry opens a screen of the 7 shared maps as cover pictures (no map name anywhere on
## it or in the HUD), clicking one puts you alone on that map - no bots, no clock, no hats, the round never
## ends - and 离开训练营 goes back to the menu, after which a normal room still works. Run windowed.
const Maps=preload("res://scripts/map_catalog.gd")
var game
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("TRAINING ",("PASS " if ok else "FAIL "),label," ",data)
func frames(n):
	for i in n:await process_frame
func shot(name):
	await frames(3);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v74/%s.png"%name)
func texts(node:Node)->Array:
	var out=[]
	for c in node.find_children("*","",true,false):
		if (c is Label or c is Button) and c.is_visible_in_tree() and not str(c.text).is_empty():out.append(str(c.text))
	return out
func named(list:Array)->Array:
	return list.filter(func(t):return Maps.NAMES.any(func(n):return t.contains(n)))
func run():
	root.size=Vector2i(1440,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v74"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28520;game.step_volume=0
	await frames(5)
	var entry=game.ui.menu.find_children("*","Button",true,false).filter(func(b):return b.text=="训练营")
	check(entry.size()==1,"the main menu has a 训练营 entry")
	await shot("main_menu")
	entry[0].pressed.emit();await frames(4)
	var tiles=game.ui.training_layer.find_children("MapTile*","Button",true,false)
	var pics=[]
	for t in tiles:
		var r=t.find_children("*","TextureRect",true,false)
		if not r.is_empty() and r[0].texture:pics.append(r[0].texture.resource_path.get_file())
	var shown=texts(game.ui.training_layer)
	check(game.ui.training_layer.visible and tiles.size()==Maps.training_maps().size() and pics.size()==tiles.size() and tiles.all(func(t):return t.text.is_empty()) and named(shown).is_empty(),"训练营 shows the 7 shared maps and the 冲冲榜 / 速递 maps (V84) as cover pictures only - no map name on the screen","%d tiles %s; texts %s"%[tiles.size(),str(pics),str(shown)])
	await shot("training_menu")
	var maps=Maps.training_maps();var bad=[];var hud_named=[];var modes_ok=[]
	for i in maps.size():
		if game.phase!="menu":game.leave_game();await frames(2)
		game.ui.open_training();await frames(2)
		tiles[i].pressed.emit()
		var t0=game.elapsed
		while game.elapsed-t0<4.0:await physics_frame
		var p=game.local_player()
		var ok=game.training and game.phase=="playing" and game.map_name==maps[i] and game.players.size()==1 and p!=null and p.alive and game.party.hats.is_empty() and not game.ui.time_panel.visible and game.ui.mode_label.text=="训练营"
		if not ok:bad.append("%d: phase %s map ok %s players %d hats %d"%[i,game.phase,str(game.map_name==maps[i]),game.players.size(),game.party.hats.size()])
		hud_named.append_array(named(texts(game.ui.hud)+game.feed))
		if Maps.TRAINING_FIXED.has(maps[i]):
			# V84: the mode maps play in their own mode: the course (sea back to the beach) / the depot (parcels, a truck)
			var want=int(Maps.TRAINING_FIXED[maps[i]]);var ok_mode=game.mode==want
			if want==5:ok_mode=ok_mode and game.party.depot.active and not game.party.packages.is_empty()
			if want==10:ok_mode=ok_mode and game.party.rally.cars.size()==1 and game.party.rally.stage=="race"   # V108: one car for you, no countdown
			if want==4:
				p.position=Vector3(0,-1.5,30);await physics_frame;await physics_frame
				ok_mode=ok_mode and p.position.y>-.5
			modes_ok.append("%s mode %d ok %s"%[game.Maps.FILES[game.Maps.NAMES.find(maps[i])],game.mode,str(ok_mode)])
		if i==1:
			game.local_player().wish=Vector2.ZERO;await shot("training_hud")
	check(bad.is_empty(),"each cover puts you alone on that map: no bots, no hats, no clock",str(bad))
	check(hud_named.is_empty(),"no map name in the HUD or the feed while training",str(hud_named))
	check("高原赛道" not in Maps.training_maps() and 10 not in Maps.TRAINING_FIXED.values(),"V117: 车车爆 is not in 训练营")
	check(modes_ok.size()==Maps.TRAINING_FIXED.size() and modes_ok.all(func(s):return s.ends_with("true")),"the 冲冲榜 and 速递 maps train in their own mode (V117: 车车爆 is no longer in 训练营) (the sea takes you back to the beach; parcels and the truck are there; your own car)",str(modes_ok))
	# The round never ends: long past any round length, still playing.
	game.time_left=0.0;var t1=game.elapsed
	while game.elapsed-t1<2.0:await physics_frame
	check(game.phase=="playing" and game.training,"the training round does not end (no clock)","phase %s"%game.phase)
	game.toggle_pause();await frames(2)
	check(game.ui.pause_leave.text=="离开训练营" and game.ui.pause_note.text.contains("训练营"),"Esc → 离开训练营",game.ui.pause_leave.text)
	await shot("training_pause")
	game.ui.pause_leave.pressed.emit();await frames(3)
	check(game.phase=="menu" and not game.training and game.players.is_empty(),"离开训练营 returns to the menu")
	# A normal room afterwards is unaffected.
	game.host_game(2);await frames(3);game.fixed_mode=1;game.start_match();game._finish_select()
	var t2=game.elapsed
	while game.phase!="playing" and game.elapsed-t2<10:await physics_frame
	await frames(20)
	check(game.phase=="playing" and not game.training and game.players.size()==3 and game.time_left>60 and game.ui.time_panel.visible,"a normal room still works afterwards (bots, clock)","phase %s, time %.0f"%[game.phase,game.time_left])
	game.leave_game()
	var fails=results.filter(func(r):return not r.ok)
	FileAccess.open("res://captures/maps_v35/training_v74.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("TRAINING_V74 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
