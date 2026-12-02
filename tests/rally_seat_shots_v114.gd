extends SceneTree
## V114 车车爆 HUD shots (windowed): the new seat chooser card, and the bottom-right skill prompt for a standing
## passenger - 奶蛙 「Q 大笑」, 耄耋 「Q 哈气」 and its cooldown 「哈气 N 秒」. -> captures/v114/*.png
## Also checks the prompt texts and that the chooser card shows exactly while the chooser is open.
var game
var r
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append(ok);print("SEAT114 ",("PASS " if ok else "FAIL "),label," ",data)
func shot(name:String,frames:=8):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://captures/v114/%s.png"%name);print("SHOT ",name)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func park(car,i:int,lane:=0.0):
	var h=r.heading(i)
	car.pos=r.line[i]+Vector3(-h.z,0,h.x)*lane+Vector3.UP*.4;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.i=i;car.d=r.dist[i];car.dur=20;car.flat=-1;car.lost=0.0
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v114"))
	game=load("res://main.tscn").instantiate();game.selected_character="naifrog";root.add_child(game);game.port=28797;game.host_game(3);game.step_volume=0
	r=game.party.rally
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9
	r.stage="race";r.stage_at=game.elapsed-10;r.traps.next_rock=game.elapsed+1e6
	var me=game.local_player();var mine=r.cars[r.team_for(me.pid)]
	me.set_character("naifrog")   # ui._ready reads the saved character over selected_character
	for c in r.cars:park(c,r.index_at(r.start_d+300.0+r.cars.find(c)*30.0),r.lane_x(r.cars.find(c)))
	for pid in mine.members:
		var p=game.players[pid]
		if not r.car_of(p).is_empty():r.leave(p,mine,true)
	me.position=mine.pos+Vector3(-sin(mine.yaw+PI/2),0,-cos(mine.yaw+PI/2))*4.0
	game.camera.current=true;game.third_person=true;game.camera_yaw=mine.yaw+2.2;game.camera_pitch=-.25
	await wait(.6)
	var card=game.ui.seat_card
	check(not card.visible,"no chooser card before pressing E")
	r.local_e(true);r.local_e(false)
	await wait(.5)
	check(card.visible and r.chooser_open(),"E by your car: the chooser card shows")
	check(not game.ui.rally_repair.visible,"the old one-line banner is gone")
	# V115 (the user): only the two choices and E 取消 on the card
	var words=[]
	for l in card.find_children("*","Label",true,false):
		if l.is_visible_in_tree() and l.text.strip_edges()!="":words.append(l.text)
	words.sort()
	check(words==["1","2","E 取消","主驾驶","副驾驶"],"the card only says 1 主驾驶 / 2 副驾驶 / E 取消",str(words))
	await shot("seat_chooser")
	r.local_e(true);r.local_e(false);await wait(.3)
	check(not card.visible,"E again cancels: card hidden")
	# standing passenger: 奶蛙
	r.board(me,mine,"passenger");mine.standing=true
	await wait(.4)
	var t=r.state_label(me)
	check(t.contains("Q 大笑") and not t.contains("风压"),"奶蛙 standing: Q 大笑",t)
	await shot("prompt_frog")
	me.set_character("maodie");await wait(.3)
	t=r.state_label(me)
	check(t.contains("Q 哈气") and not t.contains("风压"),"耄耋 standing: Q 哈气",t)
	await shot("prompt_cat")
	r.items.cast_barrier(me);await wait(.4)
	t=r.state_label(me)
	check(t.contains("哈气") and t.contains("秒") and not t.contains("风压"),"耄耋 cooldown: 哈气 N 秒",t)
	await shot("prompt_cat_cooldown")
	check(not game.Rules.DESCRIPTIONS[10].contains("风压"),"the mode description says 哈气 too")
	var fails=results.count(false)
	print("SEAT_V114 %d checks, %d failures"%[results.size(),fails])
	game.leave_game();quit(1 if fails>0 else 0)
