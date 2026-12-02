extends Node3D
## V30/V31 character in-game check (奶蛙 or 耄耋, pass `-- --char=maodie`). Uses the real Player / laugh_pose / cat_feedback / vfx code.
## Writes stills and PNG frame sequences; tools/encode_check_v30.py turns frames into MP4.
## Run: Godot --path HaqiParty res://tools/check_frog_v30.tscn
var game
var p
var cam:Camera3D
var title:Label
var sun:DirectionalLight3D
var out_dir=""
var frame_dir=""
var character="naifrog"
var cname="奶蛙 V30"
const DT=1.0/30.0
const SPEED_WALK=4.2
const SPEED_RUN=6.8
const PHASES=[["待机",2.0],["走",2.2],["跑（Shift）",2.2],["停下",.5],["跳跃",1.4],["挥拳",1.2],["表情",3.2],["被淘汰",2.6]]

func _ready():
	run.call_deferred()

func label(text,pos,size,colour=Color("f2efe6")):
	var l=Label.new();l.text=text;l.position=pos;l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",colour)
	l.add_theme_color_override("font_outline_color",Color(0,0,0,.75));l.add_theme_constant_override("outline_size",6)
	l.theme=game.ui.menu.theme;game.ui.add_child(l);return l

func reset_actor():
	if p:p.free()
	game.players.clear()
	p=game.Player.new();p.pid=1;p.character_id=character;p.nickname="";p.bot=true
	game.players[1]=p;game.add_child(p);p.position=Vector3.ZERO;p.yaw=PI;p.rotation.y=PI;p.tag.hide()
	p.grounded=true;p.velocity=Vector3.ZERO;p.alive=true

func step(local:bool,third:bool):
	p.rotation.y=p.yaw
	p.animate(DT,local,third,1,false,0);p.tag.hide()
	game.elapsed+=DT
	cam.fov=82 if local and not third else 38
	if local and not third:
		cam.position=p.position+Vector3(0,1.35,0);cam.rotation=Vector3(-.10,p.yaw,0)
		p.feedback.sync_camera()

func grab(path):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func settle_and_grab(path):
	for i in 4:
		await get_tree().process_frame
	await grab(path)

func phase_start(i):
	match i:
		0,3:
			p.velocity=Vector3.ZERO;p.sprint=false
		4:
			p.velocity=Vector3(0,8.0,0);p.grounded=false
		5:
			p.attack_left=.38
		6:
			if character=="naifrog":
				p.laugh_left=3.2;p.laugh_source=true;p.laugh_version+=1
			else:
				p.hiss_time=1.4
		7:
			p.laugh_left=0;p.laugh_source=false
			game.vfx.laser(Vector3(0,3.5,-14),p.position+Vector3.UP)
			p.death_origin=p.position;p.death_kind="laser";p.death_version+=1;p.alive=false
			game.vfx.death(p,"laser")

func phase_frame(i,t):
	match i:
		0,3:
			p.velocity=Vector3.ZERO
		1,2:
			p.sprint=i==2;p.grounded=true
			p.velocity=Vector3(0,0,-1).rotated(Vector3.UP,p.yaw)*(SPEED_RUN if i==2 else SPEED_WALK)
			p.position+=p.velocity*DT
		4:
			if not p.grounded:
				p.velocity.y-=23*DT;p.position.y+=p.velocity.y*DT
				if p.position.y<=0:
					p.position.y=0;p.velocity=Vector3.ZERO;p.grounded=true
		5:
			if t>.6 and t<.6+DT*1.5:p.attack_left=.38
		6:
			if character=="maodie" and t>1.5 and t<1.5+DT*1.5:p.hiss_time=1.4

func place_camera(first:bool):
	if first:return
	var focus=p.position+Vector3(0,1.0,0)
	cam.position=Vector3(focus.x+4.2,2.2,focus.z+4.6);cam.look_at(focus)

func record(name,first:bool):
	reset_actor()
	var dir=frame_dir.path_join(name);DirAccess.make_dir_recursive_absolute(dir)
	var frame=0
	for i in PHASES.size():
		phase_start(i)
		for k in int(PHASES[i][1]/DT):
			phase_frame(i,k*DT)
			step(first,not first)
			place_camera(first)
			var ph=PHASES[i][0]
			if i==6:ph="捧腹大笑（Q）" if character=="naifrog" else "哈气"
			title.text=cname+" · "+("第一人称" if first else "第三人称")+" · "+ph
			await get_tree().process_frame
			await grab(dir.path_join("f%04d.png"%frame));frame+=1
	game.vfx.clear_all()
	print("RECORDED ",name," ",frame)

func compose(paths,cols,out):
	var imgs=[]
	for path in paths:imgs.append(Image.load_from_file(path))
	var w=imgs[0].get_width();var h=imgs[0].get_height();var rows=int(ceil(paths.size()/float(cols)))
	var sheet=Image.create(w*cols,h*rows,false,imgs[0].get_format())
	for i in imgs.size():sheet.blit_rect(imgs[i],Rect2i(0,0,w,h),Vector2i((i%cols)*w,(i/cols)*h))
	sheet.save_png(out);print("SHEET ",out)

func debug_first_person():
	# Pose the first-person rig, then look at it from outside the eye.
	for m in [["idle",-1.0],["punch",.30]]:
		reset_actor();p.yaw=PI
		if m[1]>=0:
			p.attack_left=.38;var t=0.0
			while t<m[1]:
				step(true,false);t=1-p.attack_left/.38
		else:
			for i in 20:step(true,false)
		var eye=p.position+Vector3(0,1.35,0)
		for side in [["right",Vector3(-2.2,.3,1.0)],["above",Vector3(-.3,2.0,.4)]]:
			cam.global_position=eye+side[1];cam.look_at(eye+Vector3(-.3,-.5,.6))
			title.text="debug fp "+m[0]+" "+side[0]
			await settle_and_grab(frame_dir.path_join("debugfp_"+m[0]+"_"+side[0]+".png"))

func setup_world():
	var envn=game.room.find_child("Environment",true,false)
	if envn:envn.environment=null
	# natural daylight: procedural sky for ambient and reflections, one sun
	var we=WorldEnvironment.new();var e=Environment.new();var sky=Sky.new();var sm=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color("6f9fd8");sm.sky_horizon_color=Color("c9d8e6");sm.ground_horizon_color=Color("b9b6a8");sm.ground_bottom_color=Color("6d6a60");sky.sky_material=sm
	e.background_mode=Environment.BG_SKY;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;e.ambient_light_energy=.9
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.ssao_enabled=true;e.ssao_intensity=.9
	we.environment=e;add_child(we)
	sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48,-38,0);sun.light_energy=1.25;sun.light_color=Color("fff2df");sun.shadow_enabled=true;add_child(sun)
	var ground=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(120,120);ground.mesh=plane;var gm=StandardMaterial3D.new()
	gm.albedo_color=Color("8f9486");gm.roughness=.95;ground.material_override=gm;add_child(ground)
	for i in 30:
		var m=MeshInstance3D.new();var b=BoxMesh.new();b.size=Vector3(.12,.02,.6);m.mesh=b;var mm=StandardMaterial3D.new();mm.albedo_color=Color("d9d4c4");m.material_override=mm
		m.position=Vector3(-1.2 if i%2==0 else 1.2,.01,8-i*1.5);add_child(m)

func run():
	get_window().size=Vector2i(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--char="):character=arg.substr(7)
	if character=="maodie":cname="耄耋 V31"
	out_dir=ProjectSettings.globalize_path("res://").path_join("../奶蛙模型检查/V30新模型" if character=="naifrog" else "../耄耋模型检查/V31新模型").simplify_path()
	# Frame sequences are large; keep them out of the project (pass `-- --frames=<dir>`).
	frame_dir=ProjectSettings.globalize_path("user://check_frames_v30")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):frame_dir=arg.substr(9)
	DirAccess.make_dir_recursive_absolute(out_dir.path_join("单帧"))
	game=load("res://main.tscn").instantiate();add_child(game);game.set_process(false);game.set_process_unhandled_input(false);game.set_physics_process(false)
	game.phase="playing";game.mode=1;game.world.hide();game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.ui.skill_overlay.hide()
	setup_world()
	cam=game.camera;cam.projection=Camera3D.PROJECTION_PERSPECTIVE;cam.fov=38
	title=label("",Vector2(28,18),30)
	if "--debugarmpit" in OS.get_cmdline_user_args():
		for t_target in [.30,.45]:
			reset_actor();p.yaw=PI;p.attack_left=.38;var t=0.0
			while t<t_target:
				step(false,true);t=1-p.attack_left/.38
			for v in [Vector3(1.3,1.2,1.0),Vector3(1.0,1.0,-0.4)]:
				cam.fov=30;cam.position=v;cam.look_at(Vector3(.36,1.35,.15))
				await settle_and_grab(frame_dir.path_join("armpit_%d_%d.png"%[int(t_target*100),int(v.z*10)]))
		get_tree().quit()
		return
	if "--debugfp" in OS.get_cmdline_user_args():
		await debug_first_person()
		get_tree().quit()
		return

	# 1) four views, idle, third person
	reset_actor()
	var paths=[]
	for v in [["正面",0.0],["侧面",-PI/2],["背面",PI],["四分之三",-PI/4]]:
		p.yaw=PI+v[1]
		for i in 20:step(false,true)
		var k=1.0 if character=="naifrog" else .78
		cam.position=Vector3(0,1.35*k,6.4*k);cam.look_at(Vector3(0,1.08*k,0))
		title.text=cname+" · "+v[0]+" · 自然光"
		var path=out_dir.path_join("单帧/view_%d.png"%paths.size())
		await settle_and_grab(path);paths.append(path)
	compose(paths,2,out_dir.path_join("01_四角度.png"))

	# 2) clipping close-ups: shoulder / elbow / belly during punch and laugh
	paths=[]
	var k=1.0 if character=="naifrog" else .74
	var moments=[["挥拳·蓄力",.16],["挥拳·击中",.30],["挥拳·收回",.55],["捧腹大笑",-1.0]]
	if character=="maodie":moments=[["扇掌·蓄力",.16],["扇掌·击中",.30],["扇掌·收回",.55],["被感染捧腹",-1.0],["哈气",-2.0]]
	for m in moments:
		for a in [["正面",Vector3(0,1.5,2.6)*k],["右侧",Vector3(2.6,1.5,.3)*k],["右前上方",Vector3(1.7,2.3,1.7)*k]]:
			reset_actor();p.yaw=PI
			if m[1]==-2.0:
				p.hiss_time=1.4
				for i in 6:step(false,true)
			elif m[1]<0:
				p.laugh_left=5
				for i in 45:step(false,true)
			else:
				p.attack_left=.38;var t=0.0
				while t<m[1]:
					step(false,true);t=1-p.attack_left/.38
			cam.position=a[1];cam.look_at(Vector3(.12,1.25,.2)*k)
			title.text="穿模检查 · "+m[0]+" · "+a[0]
			var path=out_dir.path_join("单帧/clip_%d.png"%paths.size())
			await settle_and_grab(path);paths.append(path)
	compose(paths,3,out_dir.path_join("03_穿模检查_肩肘腹.png"))

	# 3) first person vs third person: same moment, same right arm
	# Light from above-right so neither view looks into the sun.
	sun.rotation_degrees=Vector3(-60,100,0)
	paths=[]
	for m in [["待机",-1.0],["挥拳·击中",.30]]:
		for third in [false,true]:
			reset_actor();p.yaw=PI
			if m[1]>=0:
				p.attack_left=.38;var t=0.0
				while t<m[1]:
					step(not third,third);t=1-p.attack_left/.38
			else:
				for i in 20:step(not third,third)
			if third:
				var kk=1.0 if character=="naifrog" else .75
				cam.position=Vector3(1.9,1.9,1.6)*kk;cam.look_at(Vector3(.45,1.15,.35)*kk)
			title.text=("第三人称 · " if third else "第一人称 · ")+m[0]+" · 右臂"
			var path=out_dir.path_join("单帧/fp_%d.png"%paths.size())
			await settle_and_grab(path);paths.append(path)
	compose(paths,2,out_dir.path_join("04_第一第三人称手臂.png"))

	# 4) continuous action sequences
	await record("third",false)
	await record("first",true)
	sun.rotation_degrees=Vector3(-48,-38,0)
	get_tree().quit()
