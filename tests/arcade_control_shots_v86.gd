extends SceneTree
## V86: a look at each machine's start button / lever from a few steps away, slightly to one side - ready (green,
## 'E 启动') and just pressed (amber, button down / lever pulled, '运行中'). Run windowed; captures/v86/view_*.png.
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func shot(name):
	await frames(2);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v86/view_%s.png"%name)
func run():
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v86"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28687;game.step_volume=0;game.selected_character="maodie"
	await frames(3);game.apply_graphics(2);game.start_training("电玩城");await frames(10)
	var p=game.local_player();game.third_person=false;var a=game.arcade;a.refresh();var done={}
	for key in a.machines:
		var m=a.machines[key]
		if done.has(m.kind) or not m.has("knob"):continue
		done[m.kind]=true
		var frame:Node3D=m.knob.get_node("KnobFrame");var n=frame.global_basis.y;var k:Vector3=m.knob.global_position
		var out=Vector3(n.x,0,n.z)
		if out.length()<.3:out=m.node.global_basis.z   # an upward button: from the machine's front
		out=out.normalized();var side=out.cross(Vector3.UP)
		var at=k+out*3.0+side*1.1;at.y=m.node.global_position.y
		if m.kind=="photo":at=k+out*2.0;at.y=m.node.global_position.y   # inside the booth
		if m.kind=="crane":at=game.arcade.control_of(m.node).global_position+out*1.6;at.y=m.node.global_position.y
		p.position=at;p.velocity=Vector3.ZERO
		var d=k-(at+Vector3.UP*2.55);game.camera_yaw=atan2(-d.x,-d.z);p.yaw=game.camera_yaw;game.camera_pitch=atan2(d.y,Vector2(d.x,d.z).length())
		a.cycles.erase(key);await frames(10);await shot("%s_ready"%m.kind)
		a.start_cycle(key,p.pid);a.cycles[key].pressed=true
		var t=game.elapsed
		while game.elapsed-t<.16:await process_frame
		await shot("%s_pressed"%m.kind)
	print("CONTROL_SHOTS_DONE ",done.size());game.leave_game();game.free();await process_frame;quit()
