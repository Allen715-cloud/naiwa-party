extends SceneTree
## V124: stills of the humanoid 奶蛙 candidate in each third-person action, on a game map (windowed):
##   Godot --path . -s res://tests/human_shots_v124.gd -- [--old] [--only=walk,run,...] [--out=dir]
## --old runs the V30 poses on the new rig instead (laugh_pose.old_path), for comparison.
const MODEL="res://assets/models/naifrog.glb"
const MAP="奶蛙游乐园"
const DT=1.0/60
var LANE_A=Vector3(-34,0,-22)
var LANE_B=Vector3(-12,0,-22)
var game
var p
var out="res://captures/v124"
var only=[]
var tag=""
var d

func _initialize():run.call_deferred()
func step(wish:Vector2,sprint:bool,jump:bool,cam:Vector3,look:Vector3):
	await physics_frame
	p.wish=wish;p.sprint=sprint;p.jump_queued=jump
	p.simulate(DT,true);game.elapsed+=DT;d.clock+=DT
	p.animate(DT,true,true,game.mode,false,0)
	game.camera.global_position=cam;game.camera.look_at(look);game.camera.fov=42
	await process_frame
func snap(name:String):
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image();img.save_png("%s/%s%s.png"%[out,tag,name])
func want(k:String)->bool:return only.is_empty() or k in only
func give(k:String):
	for id in d.items.keys():
		if int(d.items[id].h)==p.pid:d.items.erase(id)
	for n in d.held_nodes.values():
		if is_instance_valid(n):n.queue_free()
	d.held_nodes.clear()
	if k!="":d.next_item+=1;d.items[d.next_item]={"k":k,"h":p.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
func run():
	for a in OS.get_cmdline_user_args():
		if a=="--old":preload("res://scripts/laugh_pose.gd").old_path=true;tag="old_"
		if a.begins_with("--only="):only=Array(a.substr(7).split(","))
		if a.begins_with("--out="):out=a.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28374;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide()
	for n in game.redlight_props:n.hide()
	game.load_map(MAP)
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=9;game.light_state=0;game.apply_graphics(2);game.third_person=true
	d=game.party.dark;d.lights_on=true;d.set_process(false);d.torch.visible=false;d.lightning.visible=false
	for i in 6:await physics_frame
	p=game.local_player();p.alive=true;p.nickname=""
	p.model_path_override=MODEL
	if p.character_id=="naifrog":p.set_character("maodie")
	p.set_character("naifrog")
	print("HUMAN ",p.laugh_pose.human!=null," fp ",p.feedback.human)
	for a in OS.get_cmdline_user_args():
		for m in p.visual.find_children("*","MeshInstance3D",true,false):
			if a=="--noshadow":m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if a.begins_with("--q="):game.apply_graphics(int(a.substr(4)))
			if a=="--v30":p.model_path_override="";p.set_character("maodie");p.set_character("naifrog")
			if a=="--nomsaa":root.msaa_3d=Viewport.MSAA_DISABLED
			if a=="--sq":RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
			for l in game.room.find_children("*","DirectionalLight3D",true,false):
				if a=="--info":print("SUN bias ",l.shadow_bias," normal ",l.shadow_normal_bias," blur ",l.shadow_blur," angular ",l.light_angular_distance," max ",l.directional_shadow_max_distance," mode ",l.directional_shadow_mode)
				if a.begins_with("--nb="):l.shadow_normal_bias=float(a.substr(5))
				if a.begins_with("--ang="):l.light_angular_distance=float(a.substr(6))
				if a.begins_with("--blur="):l.shadow_blur=float(a.substr(7))
			var env0=game.room.find_child("Environment",true,false).environment
			if a=="--on=ssao":game.apply_graphics(0);env0.ssao_enabled=true
			if a=="--on=glow":game.apply_graphics(0);env0.glow_enabled=true
			if a=="--on=fog":game.apply_graphics(0);env0.volumetric_fog_enabled=true
			if a=="--on=msaa":game.apply_graphics(0);root.msaa_3d=Viewport.MSAA_2X
			if a=="--on=shadow":
				game.apply_graphics(0)
				for l in game.room.find_children("*","DirectionalLight3D",true,false):l.shadow_enabled=true
			if a=="--nossao":game.room.find_child("Environment",true,false).environment.ssao_enabled=false
			if a=="--nossr":game.room.find_child("Environment",true,false).environment.ssr_enabled=false
			if a=="--nogi":game.room.find_child("Environment",true,false).environment.sdfgi_enabled=false
	var dir=(LANE_B-LANE_A).normalized();var side=Vector3(dir.z,0,-dir.x);var mid=(LANE_A+LANE_B)*.5
	var yaw_to=func(v:Vector3):return atan2(-v.x,-v.z)
	var views={"side":side*6.0+Vector3(0,1.6,0),"front":dir*6.0+Vector3(0,1.7,0),"q":(side+dir).normalized()*6.0+Vector3(0,2.0,0),"back":(side*.5-dir).normalized()*6.0+Vector3(0,2.2,0)}
	var look=Vector3(0,1.55,0)
	if want("idle"):
		p.position=mid;p.yaw=yaw_to.call(dir);p.velocity=Vector3.ZERO
		for i in 40:await step(Vector2.ZERO,false,false,mid+views.q,mid+look)
		for v in views:
			for i in 2:await step(Vector2.ZERO,false,false,mid+views[v],mid+look)
			await snap("idle_"+v)
	for g in [["walk",false],["run",true]]:
		if not want(g[0]):continue
		p.position=LANE_A+dir*4;p.yaw=yaw_to.call(dir);p.velocity=Vector3.ZERO
		for i in 50:await step(Vector2(0,-1),g[1],false,p.position+views.side,p.position+look)
		var start=p.laugh_pose.human.phase if p.laugh_pose.human else p.step_time
		var slide={"L":0.0,"R":0.0};var last={}
		for n in 8:
			# one stride in eighths
			while true:
				await step(Vector2(0,-1),g[1],false,p.position+views.side,p.position+look)
				var ph=fposmod((p.laugh_pose.human.phase if p.laugh_pose.human else p.step_time)-start,1.0)
				if ph>=n/8.0 and ph<n/8.0+.2:break
			await snap("%s_side_%d"%[g[0],n])
			if n in [1,5]:
				for v in ["front","q","back"]:
					game.camera.global_position=p.position+views[v];game.camera.look_at(p.position+look);await process_frame
					await snap("%s_%s_%d"%[g[0],v,n])
		if p.laugh_pose.human:
			# how far a planted foot slides over the floor, in model units, through two strides
			var h=p.laugh_pose.human;var worst=0.0;var prev={}
			for i in 60:
				await step(Vector2(0,-1),g[1],false,p.position+views.side,p.position+look)
				for sd in ["L","R"]:
					var a:Vector3=p.visual.global_transform*h.sk.global_transform.affine_inverse()*Vector3.ZERO
					var w:Vector3=h.sk.global_transform*(h.probe["ankle"+sd] as Vector3)
					var ph=fposmod(h.phase+(0.0 if sd=="L" else .5),1.0)
					var st=lerpf(.56,.36,h.run)
					if ph>st*.36 and ph<st*.5 and prev.has(sd):worst=maxf(worst,Vector2(w.x-prev[sd].x,w.z-prev[sd].z).length())
					prev[sd]=w
			print("SLIDE ",g[0]," worst flat-foot slip per frame ",snappedf(worst,.0001)," world units (speed/frame ",snappedf(Vector2(p.velocity.x,p.velocity.z).length()*DT,.0001),")")
	if want("jump"):
		p.position=mid;p.yaw=yaw_to.call(dir);p.velocity=Vector3.ZERO
		for i in 20:await step(Vector2.ZERO,false,false,mid+views.q,mid+look+Vector3(0,.5,0))
		var names={0:"takeoff",6:"rise",14:"rise2",24:"top",36:"fall",46:"fall2"};var landed=-1
		for i in 90:
			await step(Vector2.ZERO,false,i==0,mid+views.q,mid+look+Vector3(0,.5,0))
			if names.has(i):await snap("jump_%02d_%s"%[i,names[i]])
			if i>10 and p.grounded and landed<0:landed=i
			if landed>=0 and i-landed in [1,5,12]:await snap("jump_land_%02d"%(i-landed))
		p.position=LANE_A+dir*4;p.velocity=Vector3.ZERO
		for i in 70:
			await step(Vector2(0,-1),true,i==30,p.position+views.side,p.position+look+Vector3(0,.5,0))
			if i in [36,48,60]:await snap("runjump_%02d"%i)
	if want("punch"):
		p.position=mid;p.yaw=yaw_to.call(dir);p.velocity=Vector3.ZERO
		for i in 20:await step(Vector2.ZERO,false,false,mid+views.q,mid+look)
		for v in ["q","side","front"]:
			p.attack_left=.38;p.attack_dir=Vector3.FORWARD.rotated(Vector3.UP,p.yaw)
			for i in 30:
				await step(Vector2.ZERO,false,false,mid+views[v],mid+look)
				if i in [3,6,9,12,18]:await snap("punch_%s_%02d"%[v,i])
	if want("crouch"):
		p.position=mid;p.yaw=yaw_to.call(dir);p.velocity=Vector3.ZERO
		for i in 50:
			p.crouch_wish=true;await step(Vector2.ZERO,false,false,mid+views.q,mid+look-Vector3(0,.4,0))
		await snap("crouch_q")
		for v in ["side","front"]:
			for i in 2:
				p.crouch_wish=true;await step(Vector2.ZERO,false,false,mid+views[v],mid+look-Vector3(0,.4,0))
			await snap("crouch_"+v)
		for i in 30:
			p.crouch_wish=true;await step(Vector2(0,-1),false,false,p.position+views.side,p.position+look-Vector3(0,.4,0))
		await snap("crouch_walk")
		p.crouch_wish=false
		for i in 30:await step(Vector2.ZERO,false,false,p.position+views.side,p.position+look)
	if want("laugh"):
		p.position=mid;p.yaw=yaw_to.call(dir);p.velocity=Vector3.ZERO
		p.laugh_left=3.0;p.laugh_source=false
		for i in 60:
			p.laugh_left=3.0;await step(Vector2.ZERO,false,false,mid+views.q,mid+look)
		await snap("laugh_q")
		for i in 2:
			p.laugh_left=3.0;await step(Vector2.ZERO,false,false,mid+views.side,mid+look)
		await snap("laugh_side")
		p.laugh_left=0
		for i in 30:await step(Vector2.ZERO,false,false,mid+views.q,mid+look)
	if want("items"):
		p.position=mid;p.yaw=yaw_to.call(dir);p.velocity=Vector3.ZERO
		var close={"q":(side*.8+dir).normalized()*4.2+Vector3(0,2.0,0),"side":-side*4.2+Vector3(0,1.9,0)}
		for k in ["stick","hammer","guitar","dagger","pistol","tea","popsicle","betel","rock","c4"]:
			if only.any(func(x):return d.NAMES.has(x)) and not k in only:continue
			give(k)
			for i in 25:await step(Vector2.ZERO,false,false,mid+close.q,mid+look+Vector3(0,.25,0))
			await snap("item_%s_hold_q"%k)
			game.camera.global_position=mid+close.side;game.camera.look_at(mid+look+Vector3(0,.25,0));await process_frame
			await snap("item_%s_hold_side"%k)
			p.action_cd=0
			if d.MELEE.has(k):d.anim[p.pid]=[d.now(),float(d.MELEE[k].len)]
			else:d.use_anim[p.pid]=[d.now(),k]
			var total=int((float(d.MELEE[k].len) if d.MELEE.has(k) else 1.2)/DT)
			for i in total:
				await step(Vector2.ZERO,false,false,mid+close.q,mid+look+Vector3(0,.25,0))
				for f in [.2,.32,.5,.72]:
					if i==int(total*f):await snap("item_%s_use_%02d"%[k,int(f*100)])
		give("")
	print("SHOTS_DONE");quit()
