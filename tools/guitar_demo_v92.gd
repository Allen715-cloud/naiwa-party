extends SceneTree
## V92: a short clip of the guitar in Chaos Crate Brawl, for the user (record with --write-movie, see the trailer
## pipeline): the lights go out, the guitar in hand, eight swings at a stand-in - the riff (V94) D#5 C#5 B4 C#5 D#5 F#4 D#5 C#5,
## 7 damage each, the eighth knocks it out - then beside another stand-in swinging the riff at a third.
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await process_frame
func face(me,target:Vector3):
	var dir=target-(me.position+Vector3.UP*me.eye_height())
	game.camera_yaw=atan2(-dir.x,-dir.z);me.yaw=game.camera_yaw;game.camera_pitch=atan2(dir.y,Vector2(dir.x,dir.z).length())
func riff(me,foe,spot:Vector3):
	for i in 8:
		foe.position=spot+Vector3(0,0,-2.3);foe.target_pos=foe.position;foe.velocity=Vector3.ZERO;foe.push=Vector3.ZERO;foe.yaw=PI
		me.position=spot;me.velocity=Vector3.ZERO;face(me,foe.position+Vector3.UP*foe.body_height()*.55)
		await frames(2);me.action_cd=0;game._action(me.pid,"primary",me.yaw,game.camera_pitch);print("SWING ",game.elapsed)
		await wait(.62)
func clear_spot()->Vector3:
	## A patch of open floor: nothing within 3 units, up to head height.
	var space=game.room.get_world_3d().direct_space_state;var box=BoxShape3D.new();box.size=Vector3(6,3,8)
	for x in range(-12,13,2):
		for z in range(-14,15,2):
			var hit=game._ray(Vector3(x,6,z),Vector3(x,-3,z))
			if hit.is_empty() or hit.position.y>.3:continue
			var q=PhysicsShapeQueryParameters3D.new();q.shape=box;q.collision_mask=1;q.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3(0,1.7,-1))
			if space.intersect_shape(q,1).is_empty():return hit.position+Vector3.UP*.08
	return Vector3(0,.08,6)
func run():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28692;game.step_volume=.8;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	var d=game.party.dark;game.third_person=false
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog")
	var foes=game.players.values().filter(func(q):return q!=me)
	foes[0].set_character("maodie");foes[1].set_character("naifrog")
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var spot=clear_spot()
	for q in game.players.values():q.position=spot+Vector3(0,0,-2.3 if q!=me else 0.0);q.target_pos=q.position
	face(me,spot+Vector3(0,1.4,-2.3));foes[1].position=spot+Vector3(9,0,9);foes[1].target_pos=foes[1].position
	await wait(3.6)   # the countdown, then the lights go out
	var old=d.held_id(me.pid)
	if old>=0:d.items.erase(old)
	game.arcade.held.erase(me.pid);d.next_item+=1;d.items[d.next_item]={"k":"guitar","h":me.pid,"p":Vector3.ZERO,"a":0}
	for q in foes:
		var o=d.held_id(q.pid)
		if o>=0:d.items.erase(o)
		game.arcade.held.erase(q.pid)
	await wait(1.2)
	print("DEMO_FIRST_PERSON ",game.elapsed)
	await riff(me,foes[0],spot)
	await wait(1.6)
	# Part 2: how the others see it - beside a stand-in who swings the guitar at another.
	d.items.erase(d.held_id(me.pid))
	var a=foes[1];var b=foes[0]
	b.alive=true;b.finished=false;b.collision_layer=2;d.hp[b.pid]=50
	d.next_item+=1;d.items[d.next_item]={"k":"guitar","h":a.pid,"p":Vector3.ZERO,"a":0}
	var spot2=spot   # the same clear patch of floor
	print("DEMO_THIRD_PERSON ",game.elapsed)
	for i in 8:
		a.position=spot2;a.target_pos=a.position;a.velocity=Vector3.ZERO;a.yaw=0
		b.position=spot2+Vector3(0,0,-2.3);b.target_pos=b.position;b.velocity=Vector3.ZERO;b.push=Vector3.ZERO;b.yaw=PI
		me.position=spot2+Vector3(5.6,0,-1.15);me.velocity=Vector3.ZERO;face(me,spot2+Vector3(0,1.0,-1.15))
		await frames(2);a.action_cd=0;game._action(a.pid,"primary",0,0);print("SWING ",game.elapsed)
		await wait(.62)
	await wait(2.0)
	print("GUITAR_DEMO_DONE");game.leave_game();game.free();await process_frame;quit()
