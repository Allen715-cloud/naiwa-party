extends SceneTree
## V86 电玩城 (V87: own colour per kind, no text hint, racing lever): every working machine has a start button or pull lever you can see - mounted on a surface (not
## floating), in view from where you stand to press E - green and pulsing with an 'E 启动' hint while it can be
## started; pressing E sinks the button / pulls the lever, turns it amber, blinks the lamp on top and switches the
## hint to '运行中'; pressing again while it runs does not restart it; when the run ends it is green again.
## Run windowed (training mode, real frames); before / pressed shots in captures/v86.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("CONTROLS86 ",("PASS " if ok else "FAIL "),label," ",data)
func frames(n):
	for i in n:await process_frame
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await process_frame
	await frames(2)   # let the machines' _process run after the last physics step
func shot(name):
	await frames(2);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v86/%s.png"%name)
func stand_at(m)->void:
	## Where a player stands to press E: off the Control, away from the knob (or along the knob's normal), on the floor.
	var c:Vector3=game.arcade.control_of(m.node).global_position;var k:Vector3=m.knob.global_position
	var away=Vector3(c.x-k.x,0,c.z-k.z)
	if away.length()<.3:
		var frame=m.knob.get_node("KnobFrame");away=frame.global_basis.y;away.y=0
	var at=c+away.normalized()*.55;at.y=m.node.global_position.y
	p.position=at;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO
	var eye=at+Vector3.UP*2.55;var d=k-eye
	game.camera_yaw=atan2(-d.x,-d.z);p.yaw=game.camera_yaw;game.camera_pitch=clampf(atan2(d.y,Vector2(d.x,d.z).length()),-1.2,1.2)
	await frames(8)
func run():
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v86"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28686;game.step_volume=0;game.selected_character="maodie"
	await frames(3);game.apply_graphics(2);game.start_training("电玩城");await frames(10)
	p=game.local_player();game.third_person=false
	var a=game.arcade;a.refresh()
	var missing=[];var floating=[];var hidden=[];var kinds={}
	var space=game.room.get_world_3d().direct_space_state
	for key in a.machines:
		var m=a.machines[key]
		if not m.has("cap_mat"):missing.append(m.kind);continue
		kinds[m.kind]=key
		var frame:Node3D=m.knob.get_node("KnobFrame");var n:Vector3=frame.global_basis.y.normalized();var k:Vector3=m.knob.global_position
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(k+n*.3,k-n*.25,1))
		if hit.is_empty():floating.append(m.kind)
	check(missing.is_empty() and kinds.size()==13,"every working machine (13 kinds) has a start button or lever","%d machines, kinds %s, missing %s"%[a.machines.size(),str(kinds.keys()),str(missing)])
	check(floating.is_empty(),"each button / lever is mounted on a surface, not floating",str(floating))
	var styles=kinds.keys().map(func(k):return "%s:%s"%[k,a.machines[kinds[k]].style])
	check(styles.any(func(s):return s.ends_with("lever")) and styles.any(func(s):return s.ends_with("button")),"buttons and pull levers",str(styles))
	var bad=[];var pressed_bad=[];var busy_bad=[]
	for kind in kinds:
		var key=kinds[kind];var m=a.machines[key]
		a.cycles.erase(key);await frames(2)
		await stand_at(m)
		var eye=p.position+Vector3.UP*2.55;var frame:Node3D=m.knob.get_node("KnobFrame")
		var target=m.knob.global_position+frame.global_basis.y.normalized()*.25
		var blocked=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target,1,[p.get_rid()]))
		if not blocked.is_empty():hidden.append("%s by %s"%[kind,str(blocked.collider.name)])
		var own=m.cap_mat.albedo_color.is_equal_approx(a.KNOB_COLOURS[kind]);var calm=m.cap_mat.emission_energy_multiplier<2.0
		var texts=m.node.find_children("*","Label3D",true,false).filter(func(l):return l.visible)
		if not (own and (calm or kind=="crane") and texts.is_empty()):bad.append("%s own colour %s calm %s texts %d"%[kind,str(own),str(calm),texts.size()])
		await shot("%s_ready"%kind)
		if kind=="crane":a.cycles.erase(key)
		var started=a.interact(p)
		await wait(.1)
		var c=a.cycles.get(key,{})
		var moved=(absf(m.pivot.rotation.x-.7)>.5) if m.style=="lever" else (m.plunger.position.y<m.plunger_rest-.05)
		var lit=m.cap_mat.emission_energy_multiplier>3.0
		if not (started and c.get("pressed",false) and moved and lit):
			pressed_bad.append("%s started %s pressed %s moved %s lit %s"%[kind,str(started),str(c.get("pressed",false)),str(moved),str(lit)])
		await shot("%s_pressed"%kind)
		var t0=float(c.get("start",-1.0));a.interact(p);await frames(2)
		if a.cycles.has(key) and float(a.cycles[key].start)!=t0:busy_bad.append(kind)
	check(hidden.is_empty(),"each button / lever is in plain view from where you stand to press E",str(hidden))
	check(bad.is_empty(),"ready: the knob in its machine's own colour, breathing softly, and no text hint",str(bad))
	var colours=kinds.keys().map(func(k):return a.KNOB_COLOURS[k].to_html(false))
	var distinct={}
	for col in colours:distinct[col]=true
	check(distinct.size()==13,"every kind of machine has a different knob colour",str(colours))
	check(a.machines[kinds["racing"]].style=="lever","the racing seats have a pull lever")
	check(pressed_bad.is_empty(),"E sinks the button / pulls the lever and it glows hard, its ring flashing",str(pressed_bad))
	check(busy_bad.is_empty(),"pressing again while it runs does not restart it",str(busy_bad))
	# The run ends: green again, the button back up.
	var hk=kinds["hoops"];var hm=a.machines[hk]
	await wait(6.5)
	check(not a.cycles.has(hk) and hm.cap_mat.emission_energy_multiplier<2.0 and absf(hm.plunger.position.y-hm.plunger_rest)<.01,"when the run ends the button is up and calm again")
	check(ResourceLoader.exists("res://assets/audio/arcade_start.wav") and ResourceLoader.exists("res://assets/audio/arcade_busy.wav"),"start chime and busy buzz sounds")
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/v86/arcade_controls_v86.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("ARCADE_CONTROLS_V86 ",results.size()," checks, ",fails.size()," failures")
	game.leave_game();game.free();await process_frame;quit()
