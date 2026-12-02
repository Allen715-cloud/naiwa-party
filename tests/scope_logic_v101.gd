extends SceneTree
## V101 (headless): a shot taken through the scope ("primary_scoped") has no spread: the rifle's ray goes exactly down
## the aim, every time, in mode 9; a hip shot may stray. Also: the state drops out when the rifle goes away.
var game
var d
var fails=0
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func check(ok:bool,what:String):
	print("  ok " if ok else "  FAIL ",what)
	if not ok:fails+=1
func run():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28703;game.step_volume=0
	await frames(3);game.host_game(2);await frames(3)
	d=game.party.dark
	for p in game.players.values():p.bot=false
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var me=game.local_player()
	var t0=game.elapsed
	while game.elapsed-t0<3.6:await process_frame
	var straight=0;var strayed=0
	for scoped_shot in [true,false]:
		for i in 12:
			var a0:Vector3=Vector3(0,sin(.05),-cos(.05)).rotated(Vector3.UP,.3)
			me.yaw=.3;me.pitch=.05;me.steady=scoped_shot
			var got=d.aim_of(me,0.0 if me.steady else .006)
			if got.angle_to(a0)<.0001:straight+=1 if scoped_shot else 0
			elif not scoped_shot:strayed+=1
	check(straight==12,"12 of 12 scoped rifle shots go exactly down the aim (%d)"%straight)
	check(strayed>=10,"hip shots still stray (%d of 12)"%strayed)
	# through the action path
	for id in d.items.keys():d.items.erase(id)
	game.arcade.held.clear()
	d.next_item+=1;d.items[d.next_item]={"k":"rifle","h":me.pid,"p":Vector3.ZERO,"a":5}
	var item=d.items[d.next_item]
	me.action_cd=0;game._action(me.pid,"primary_scoped",0,0)
	check(me.steady and int(item.a)==4,"primary_scoped fires the rifle, marked steady (ammo %d)"%int(item.a))
	me.action_cd=0;game._action(me.pid,"primary",0,0)
	check(not me.steady and int(item.a)==3,"primary fires unsteady (ammo %d)"%int(item.a))
	game.aiming=true;await frames(30)
	check(game.scoped(),"right click reaches the scope")
	for id in d.items.keys():d.items.erase(id)
	await frames(3)
	check(not game.scoped() and not game.aiming,"losing the rifle leaves the scope")
	print("SCOPE_LOGIC %d failures"%fails);game.leave_game();game.free();await process_frame;quit()
