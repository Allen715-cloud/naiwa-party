extends SceneTree
## V85 冲冲榜: every ladder is as tall as the platform it climbs to (they were all one 6.2 tier ladder, standing
## up to 2.6 above their decks), and both characters still climb each one onto its deck.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("LADDERS85 ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:await physics_frame;p.simulate(1.0/60,true)
func reset(pos):
	p.alive=true;p.finished=false;p.position=pos+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.sprint=false;p.crouch_wish=false;p.crouching=false;p.apply_body();p.jump_queued=false;p.carry_kind=0;p.collision_layer=2;p.revive_grace=0
	await step(4)
func top_of(n:Node3D)->float:
	var y=-INF
	for m in n.find_children("*","MeshInstance3D",true,false):y=maxf(y,(m.global_transform*m.get_aabb()).end.y)
	return y
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28385;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.party.set_process(false);game.vfx.set_process(false);p=game.local_player()
	game.mode=4;game.load_map("攀登顶峰");game.attractions.refresh();game.arena_features.refresh();game.party.map_changed();game.party.reset();game.phase="playing";game.duration=600;game.time_left=600
	await physics_frame;await physics_frame
	var ladders=game.room.get_node("Furniture").find_children("wood_ladder*","",false,false)
	check(ladders.size()==3,"three ladders on the course","%d"%ladders.size())
	var space=game.room.get_world_3d().direct_space_state
	for ladder in ladders:
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(ladder.to_global(Vector3(0,9,-1.6)),ladder.to_global(Vector3(0,-1,-1.6)),1))
		var deck=hit.position.y if hit else NAN;var top=top_of(ladder)
		check(hit and absf(top-deck)<.06,"%s ends flush with its deck"%ladder.name,"ladder top %.2f, deck %.2f, foot %.2f"%[top,deck,ladder.global_position.y])
		for who in ["maodie","naifrog"]:
			p.set_character(who)
			await reset(ladder.to_global(Vector3(0,0,1.2)))
			var on=false
			for i in 60*6:
				var d=ladder.to_global(Vector3(0,0,-2.5))-p.position;p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1);await step(1)
				if p.grounded and p.position.y>deck-.1 and ladder.to_local(p.position).z<-.6:on=true;break
			p.wish=Vector2.ZERO;await step(30)
			check(on and p.position.y>deck-.1,"%s climbs %s onto the deck"%[who,ladder.name],"at %s"%str(ladder.to_local(p.position).snapped(Vector3.ONE*.01)))
	var fails=results.filter(func(x):return not x.ok)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v85"))
	FileAccess.open("res://captures/v85/summit_ladders_v85.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("SUMMIT_LADDERS_V85 ",results.size()," checks, ",fails.size()," failures")
	game.leave_game();game.free();await process_frame;quit()
