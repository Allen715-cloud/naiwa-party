extends SceneTree
## V70: picture of 除除冰 waves through a round (top view of the tile grid): grey = ice, dark = already gone,
## orange = the wave just picked. Writes captures/v70/melt_wave_<n>.png for t = .1, .4, .7, .9.
var game
var ice
func _initialize():run.call_deferred()
func draw(name:String,wave:Array):
	var cell=24;var n=ice.grid_count;var img=Image.create(n*cell,n*cell,false,Image.FORMAT_RGB8);img.fill(Color("1b2733"))
	for key in ice.tiles:
		var c:Vector2i=ice.tile_index[key];var col=Color("cfe3ef")
		if ice.broken.has(key):col=Color("3a4c5c")
		if key in wave:col=Color("ff8a2a")
		img.fill_rect(Rect2i(c.x*cell+1,c.y*cell+1,cell-2,cell-2),col)
	img.save_png("res://captures/v70/%s.png"%name)
func run():
	DirAccess.make_dir_recursive_absolute("res://captures/v70")
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28470;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.mode=8;game.load_map("冰湖广场");game.party.map_changed();game.party.reset();ice=game.party.ice
	game.local_player().alive=false
	game.duration=90.0;game.rng.seed=70;ice.start_at=0.0;ice.next_wave=0.0
	var marks=[.1,.4,.7,.9];var shown=0
	for f in 90*20:
		game.elapsed=f/20.0
		var before=ice.wave_log.size()
		ice.melt_waves()
		for key in ice.cracks.keys():
			if game.elapsed-float(ice.cracks[key])>=ice.crack_time():ice.cracks.erase(key);ice.broken[key]=true
		if ice.wave_log.size()>before and shown<marks.size() and ice.wave_log[-1].t>=marks[shown]:
			draw("melt_wave_%d"%shown,ice.wave_log[-1].keys);print("WAVE t=%.2f tiles=%d"%[ice.wave_log[-1].t,ice.wave_log[-1].keys.size()]);shown+=1
	print("MELT_PATTERN_DONE");game.free();await process_frame;quit()
