extends SceneTree
## V101 demo (record with --write-movie): the rifle's scope - from the hip up to the eye, looking round through it, a shot
## on a stand-in, the bolt, back down; the same in the dark; then the guitar with its strings toward you.
var game
var d
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await process_frame
func give(p,k:String):
	for id in d.items.keys():
		if int(d.items[id].h)==p.pid:d.items.erase(id)
	game.arcade.held.erase(p.pid)
	d.next_item+=1;d.items[d.next_item]={"k":k,"h":p.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
func clear_spot()->Vector3:
	var space=game.room.get_world_3d().direct_space_state;var box=BoxShape3D.new();box.size=Vector3(8,3,9)
	for x in range(-12,13,2):
		for z in range(-14,15,2):
			var hit=game._ray(Vector3(x,6,z),Vector3(x,-3,z))
			if hit.is_empty() or hit.position.y>.3:continue
			var q=PhysicsShapeQueryParameters3D.new();q.shape=box;q.collision_mask=1;q.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3(0,1.7,-1))
			if space.intersect_shape(q,1).is_empty():return hit.position+Vector3.UP*.08
	return Vector3(0,.08,6)
func hold_still(p,at:Vector3,yaw:float):
	p.position=at;p.target_pos=at;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.yaw=yaw;p.alive=true;p.finished=false;p.collision_layer=2;d.hp[p.pid]=50
func face(me,target:Vector3):
	var dir=target-(me.position+Vector3.UP*me.eye_height())
	game.camera_yaw=atan2(-dir.x,-dir.z);me.yaw=game.camera_yaw;game.camera_pitch=atan2(dir.y,Vector2(dir.x,dir.z).length())
func scope_pass(me,b,spot):
	give(me,"rifle");var far=spot+Vector3(0,0,-6)
	hold_still(b,far,PI);hold_still(me,spot,0);var head=far+Vector3.UP*b.body_height()*.7;face(me,head+Vector3(1.2,.3,0));await wait(.9)
	game.aiming=true;await wait(.5)
	# sweep the reticle across to the target
	var y0=game.camera_yaw;var p0=game.camera_pitch;face(me,head);var y1=game.camera_yaw;var p1=game.camera_pitch
	var t0=game.elapsed
	while game.elapsed-t0<1.2:
		var u=smoothstep(0,1,(game.elapsed-t0)/1.2);game.camera_yaw=lerpf(y0,y1,u);game.camera_pitch=lerpf(p0,p1,u);me.yaw=game.camera_yaw;hold_still(b,far,PI);await process_frame
	await wait(.5);me.action_cd=0;game._action(me.pid,"primary_scoped",game.camera_yaw,game.camera_pitch);await wait(1.2)
	game.aiming=false;await wait(.8)
func run():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28696;game.step_volume=.8;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	d=game.party.dark;game.third_person=false
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog")
	var foes=game.players.values().filter(func(q):return q!=me);var a=foes[0];var b=foes[1]
	b.set_character("maodie")
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var spot=clear_spot()
	hold_still(me,spot,0);hold_still(b,spot+Vector3(0,0,-6),PI);hold_still(a,spot+Vector3(-9,0,5),0)
	await wait(3.6)
	for p in game.players.values():
		for id in d.items.keys():
			if int(d.items[id].h)==p.pid:d.items.erase(id)
		game.arcade.held.erase(p.pid)
	d.lights_on=true;await frames(20)
	print("DEMO_DAY ",game.elapsed);await scope_pass(me,b,spot)
	d.lights_on=false;await wait(.5)
	print("DEMO_DARK ",game.elapsed);await scope_pass(me,b,spot)
	d.lights_on=true;await wait(.4)
	print("DEMO_GUITAR ",game.elapsed)
	give(me,"guitar");hold_still(b,spot+Vector3(0,0,-2.4),PI);hold_still(me,spot,0);face(me,b.position+Vector3.UP*b.body_height()*.55);await wait(1.2)
	for i in 3:
		hold_still(b,spot+Vector3(0,0,-2.4),PI);hold_still(me,spot,me.yaw);me.action_cd=0;game._action(me.pid,"primary",me.yaw,game.camera_pitch);await wait(.9)
	print("SCOPE_DEMO_DONE");game.leave_game();game.free();await process_frame;quit()
