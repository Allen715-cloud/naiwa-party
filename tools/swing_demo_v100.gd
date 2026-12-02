extends SceneTree
## V100 demo (record with --write-movie): the 奶蛙's first-person attacks on a stand-in - stick, hammer, guitar (chops)
## and dagger (stabs), four each, at game speed, then each once more at quarter speed so the arm can be followed.
var game
var d
const ORDER=["stick","hammer","guitar","dagger"]
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await process_frame
func face(me,target:Vector3):
	var dir=target-(me.position+Vector3.UP*me.eye_height())
	game.camera_yaw=atan2(-dir.x,-dir.z);me.yaw=game.camera_yaw;game.camera_pitch=atan2(dir.y,Vector2(dir.x,dir.z).length())
func clear_items(p):
	for id in d.items.keys():
		if int(d.items[id].h)==p.pid:d.items.erase(id)
	game.arcade.held.erase(p.pid)
func give(p,k:String):
	clear_items(p);d.next_item+=1;d.items[d.next_item]={"k":k,"h":p.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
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
func run():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28696;game.step_volume=.8;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	d=game.party.dark;game.third_person=false
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog")
	var foes=game.players.values().filter(func(q):return q!=me);var a=foes[0];var b=foes[1]
	b.set_character("naifrog")
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var spot=clear_spot()
	hold_still(me,spot,0);hold_still(b,spot+Vector3(0,0,-2.4),PI);hold_still(a,spot+Vector3(-8,0,4),0)
	await wait(3.4)
	d.lights_on=true
	for p in game.players.values():clear_items(p)
	for k in ORDER:
		give(me,k)
		for i in 4:
			hold_still(b,spot+Vector3(0,0,-2.4),PI);hold_still(me,spot,me.yaw);face(me,b.position+Vector3.UP*b.body_height()*.55)
			await wait(.35);me.action_cd=0;game._action(me.pid,"primary",me.yaw,game.camera_pitch);await wait(.55)
	print("DEMO_SLOW ",game.elapsed)
	for k in ORDER:
		give(me,k);hold_still(b,spot+Vector3(0,0,-2.4),PI);hold_still(me,spot,me.yaw);face(me,b.position+Vector3.UP*b.body_height()*.55)
		await wait(.5);var dur=float(d.MELEE[k].len)*4.0
		# (a quarter-speed swing: the same animation, drawn out; the shot itself isn't fired)
		d.anim[me.pid]=[d.now(),dur];await wait(dur+.3);d.anim.erase(me.pid)
	print("SWING_DEMO_DONE");game.leave_game();game.free();await process_frame;quit()
