extends SceneTree
## V76 镜子迷宫 live mirrors + the flume: standing in the maze facing a mirror, the nearest panels turn live
## (budget per graphics quality), the mirror shows the world reflected - your own body included in first
## person, never the first-person arms - and leaving the maze turns them off. The log flume has no log boat
## and riders shoot off its end with the slide's speed. Run windowed (mirror pictures need a GPU).
var game
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("MIRROR ",("PASS " if ok else "FAIL "),label," ",data)
func frames(n):
	for i in n:await process_frame
func shot(name):
	await frames(4);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v76/%s.png"%name)
func face(p,panel:Dictionary,back:float,shift:=0.0):
	## Stand `back` in front of a panel (shifted along it), looking straight at it.
	var n:Vector3=panel.normal;var at:Vector3=panel.centre+n*back+panel.right*shift;at.y=.06
	p.position=at;p.velocity=Vector3.ZERO;p.target_pos=at;p.yaw=atan2(n.x,n.z);p.pitch=0
	game.camera_yaw=p.yaw;game.camera_pitch=-.05
func run():
	root.size=Vector2i(1440,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v76"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28540;game.step_volume=0
	await frames(3);game.apply_graphics(2)
	game.start_training("奶蛙游乐园");await frames(10)
	var m=game.mirrors;var p=game.local_player()
	check(m.panels.size()==36,"the maze has 36 mirror faces (18 walls, both sides)",m.panels.size())
	# Pick a long inner panel to face.
	var best=m.panels[0]
	for q in m.panels:
		if q.size.x>best.size.x or (q.size.x==best.size.x and q.centre.distance_to(Vector3(-26.5,0,4))<best.centre.distance_to(Vector3(-26.5,0,4))):best=q
	game.third_person=false;face(p,best,2.4,-.6);await frames(20)
	var lit=m.panels.filter(func(q):return q.quad.visible)
	var arms_out=true
	if is_instance_valid(p.feedback) and p.feedback.rig:
		for mi in p.feedback.rig.find_children("*","VisualInstance3D",true,false):arms_out=arms_out and mi.layers==1<<(m.ARMS_LAYER-1)
	var body_in=p.visual.visible and not (game.camera.cull_mask&(1<<(m.BODY_LAYER-1))) and m.views[0].cam.cull_mask&(1<<(m.BODY_LAYER-1))!=0
	check(m.live>=1 and m.live<=3 and lit.size()==m.live and best.quad.visible,"facing a mirror at 精细: it is live, with at most 3 live panels in view","%d live"%m.live)
	check(body_in and arms_out and m.views[0].cam.cull_mask&(1<<(m.ARMS_LAYER-1))==0,"first person: your body is drawn for the mirrors only, the arms never")
	await shot("mirror_first_person")
	game.third_person=true;await frames(10);await shot("mirror_third_person");game.third_person=false
	face(p,best,4.0,1.5);game.camera_yaw+=.5;await frames(12);await shot("mirror_angle")
	# Mirror picture: the panel is not a flat colour (it shows a scene).
	var img=m.views[0].vp.get_texture().get_image();var lo=1.0;var hi=0.0
	for i in 40:
		var c=img.get_pixel(int(img.get_width()*(.1+.8*(i%8)/7.0)),int(img.get_height()*(.15+.7*int(i/8)/4.0)));lo=minf(lo,c.get_luminance());hi=maxf(hi,c.get_luminance())
	check(hi-lo>.15,"the mirror shows a reflected scene, not a flat colour","luminance %.2f .. %.2f"%[lo,hi])
	game.apply_graphics(0);await frames(8)
	check(m.live==1,"流畅 quality: one live mirror",m.live)
	game.apply_graphics(2)
	p.position=Vector3(0,.06,0);p.target_pos=p.position;await frames(10)
	check(m.live==0 and game.camera.cull_mask==m.ALL_LAYERS,"away from the maze no mirror renders",m.live)
	# The flume: no log boat; you shoot off the end at slide speed.
	var flume=game.room.find_child("LogFlume*",true,false)
	var boat=flume.find_children("*","MeshInstance3D",true,false).filter(func(x):return "boat" in str(x.name).to_lower())
	var slide=null
	for s in game.attractions.slides:
		if flume.is_ancestor_of(s):slide=s
	var hs=slide.get_meta("slide_half");p.position=slide.to_global(Vector3(0,.12,-float(hs[1])+.6));p.velocity=Vector3.ZERO;p.wish=Vector2.ZERO
	var exit_speed=0.0;var was_on=false;var off_for=0
	game.set_physics_process(false)
	for i in 60*5:
		game.elapsed+=1.0/60;p.simulate(1.0/60,true);await physics_frame
		var on=game.attractions.sliding.has(p.pid)
		if was_on and not on:off_for+=1
		if off_for==6:exit_speed=Vector2(p.velocity.x,p.velocity.z).length();break
		was_on=was_on or on
	game.set_physics_process(true)
	check(boat.is_empty() and exit_speed>4.0,"the flume has no log boat at the bottom, and riders shoot off its end at speed","horizontal speed 0.1 s after the end %.1f"%exit_speed)
	game.leave_game()
	var fails=results.filter(func(r):return not r.ok)
	FileAccess.open("res://captures/maps_v35/mirror_maze_v76.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("MIRROR_MAZE_V76 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
