extends SceneTree
## V106: the Polyfork upgrades in place, lights up. Each spot finds its own camera: the longest clear line out from the
## prop within reach. Run windowed. Args: -- <tag> [<out dir>] -> <out dir, default res://captures/v106>/<tag>_<spot>.png.
## Also runs against an older pack (--main-pack) for "before": give a preferred direction so both match.
var game
const SPOTS=[   # map, name, target, reach, height above the target
	["奶蛙洗浴中心","bath",Vector3(-4.0,3.6,18.2),7.5,1.2],
	["曼巴烧烤摊","road_west",Vector3(-20.0,1.6,10.0),Vector3(-9.0,4.5,14.0),0.0],
	["曼巴烧烤摊","road_east",Vector3(20.5,1.6,10.0),Vector3(10.0,4.5,14.0),0.0],
	["曼巴烧烤摊","road_south",Vector3(14.0,1.6,18.6),Vector3(4.0,4.5,14.0),0.0],
	["小白客厅","home",Vector3(18.6,3.0,-18.6),8.0,1.5],
	["通宵网吧","cafe",Vector3(20.0,3.2,-11.5),9.0,2.0,"cafe_plant"],
	["奶蛙游乐园","park_hedge",Vector3(-7.0,2.0,19.2),9.0,2.0,"hedge"],
	["奶蛙游乐园","park_flowers",Vector3(22.0,1.0,41.5),8.0,3.0,"flower_bed"],
	["攀登顶峰","palm",Vector3(-20.0,6.0,36.0),15.0,1.0,"palm_tree"],
]
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await process_frame
func view_from(target:Vector3,reach:float,up:float)->Vector3:
	var best=target+Vector3(reach,up,0);var far=-1.0
	for i in 16:
		var dir=Vector3(cos(i*TAU/16),0,sin(i*TAU/16));var to=target+dir*reach+Vector3.UP*up
		var hit=game._ray(target+Vector3.UP*up+dir*2.4,to)
		var d=reach if hit.is_empty() else (target+Vector3.UP*up).distance_to(hit.position)-.6
		if d>far+.01:far=d;best=target+dir*d+Vector3.UP*up
	return best
func run():
	var a=OS.get_cmdline_user_args();var tag=a[0] if a.size()>0 else "after";var dir=a[1] if a.size()>1 else ProjectSettings.globalize_path("res://captures/v106")
	root.size=Vector2i(1280,720);DirAccess.make_dir_recursive_absolute(dir)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28705;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(0);await frames(3)
	var d=game.party.dark
	var cam=Camera3D.new();cam.fov=62;cam.far=200;root.add_child(cam)
	var map=""
	var n=0
	for s in SPOTS:
		if s[0]!=map:
			map=s[0]
			var modes:Array=load("res://scripts/map_catalog.gd").MODES_FOR.get(map,[9]);var md=4 if map=="攀登顶峰" else 9   # (the summit is 冲冲榜's own map)
			game.round_modes=[md,md,md,md,md,md,md,md];game.round_maps=[map,map,map,map,map,map,map,map];game.round_number=0
			game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
			await wait(3.3);d.lights_on=true;await frames(30);game.ui.visible=false
			print("MAP ",map," mode ",md," room ",game.room.scene_file_path if game.room else "none"," modes ",modes)
		for p in game.players.values():p.visible=false;p.position=Vector3(0,-40,0);p.target_pos=p.position
		await frames(3)
		var target:Vector3=s[2]
		if s.size()>5:
			# the real thing, wherever the layout put it (the nearest of its kind to the hint)
			var found=game.room.find_children("*"+str(s[5])+"*","Node3D",true,false);var bestd=1e9
			for q in found:
				var dd=q.global_position.distance_to(s[2])
				if dd<bestd:bestd=dd;target=q.global_position+Vector3.UP*s[2].y
			print("SPOT ",s[1]," ",found.size()," at ",target)
		cam.global_position=s[3] if s[3] is Vector3 else view_from(target,s[3],s[4]);cam.look_at(target,Vector3.UP);cam.current=true
		await frames(6);await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png"%[dir,tag,s[1]]);n+=1
		cam.current=false
	print("PF_SHOTS_DONE ",n);game.leave_game();game.free();await process_frame;quit()
