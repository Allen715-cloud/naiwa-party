extends SceneTree
## V124: demo of the humanoid 奶蛙 candidate in the game - the real player script and physics, every pose from
## scripts/frog_human.gd (third person) and cat_feedback.gd's own-arm path (first person). Record windowed:
##   Godot --path . --write-movie x.avi --fixed-fps 60 -s res://tools/frog_human_demo_v124.gd [-- --part=tp|fp]
const MODEL="res://assets/models/naifrog.glb"
const MAP="奶蛙游乐园"
const ITEMS=["stick","hammer","guitar","dagger","pistol","tea","popsicle","betel","rock","c4"]
const DT=1.0/60
var LANE_A=Vector3(-34,0,-22)
var LANE_B=Vector3(-12,0,-22)
var FP_AT=Vector3(1,0,20)
var game
var p
var d
var caption:Label
var cam_pos=Vector3.ZERO
var cam_look=Vector3.ZERO
var third=true
var fp_yaw=-PI/2
var part=""

func _initialize():run.call_deferred()
func step(wish:Vector2,sprint:bool,jump:bool,cam:=Vector3.ZERO,look:=Vector3.ZERO,cut:=false):
	await physics_frame
	p.wish=wish;p.sprint=sprint;p.jump_queued=jump
	if not third:p.yaw=fp_yaw
	p.simulate(DT,true);game.elapsed+=DT;d.clock+=DT
	p.animate(DT,true,third,game.mode,false,0)
	if third:
		if cut or cam_pos==Vector3.ZERO:cam_pos=cam;cam_look=look
		cam_pos=cam_pos.lerp(cam,.14);cam_look=cam_look.lerp(look,.2)
		game.camera.global_position=cam_pos;game.camera.look_at(cam_look);game.camera.fov=52
	else:
		game.camera.global_position=p.position+Vector3.UP*p.eye_height();game.camera.rotation=Vector3(-.06,fp_yaw,0);game.camera.fov=82
		p.feedback.sync_camera();game.sync_rifle_view(p)
		for n in d.held_nodes.values():
			if is_instance_valid(n):n.visible=false
	await process_frame
func give(k:String):
	for id in d.items.keys():
		if int(d.items[id].h)==p.pid:d.items.erase(id)
	for n in d.held_nodes.values():
		if is_instance_valid(n):n.queue_free()
	d.held_nodes.clear()
	if k!="":d.next_item+=1;d.items[d.next_item]={"k":k,"h":p.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
func use(k:String)->int:
	## Start the item's own use animation; returns how many frames it runs.
	if d.MELEE.has(k):
		d.anim[p.pid]=[d.now(),float(d.MELEE[k].len)];return int(float(d.MELEE[k].len)/DT)
	if k=="pistol":
		p.recoil=1.0;return 18
	d.use_anim[p.pid]=[d.now(),k];return int(1.25/DT)
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):part=a.substr(7)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28376;game.host_game(0)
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
	# under the rink's roof the sun's soft shadow is sampled coarsely and shows as a fine weave on any skin: finest filter
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	var layer=CanvasLayer.new();root.add_child(layer)
	var font=preload("res://scripts/ui_fonts.gd").weight(800)
	var title=Label.new();title.text="新奶蛙模型（人形骨骼） ·  游戏内动作演示";title.add_theme_font_override("font",font);title.add_theme_font_size_override("font_size",46)
	title.add_theme_color_override("font_outline_color",Color(0,0,0,.75));title.add_theme_constant_override("outline_size",14);title.position=Vector2(56,36);layer.add_child(title)
	caption=Label.new();caption.add_theme_font_override("font",font);caption.add_theme_font_size_override("font_size",40)
	caption.add_theme_color_override("font_color",Color("ffe9a8"));caption.add_theme_color_override("font_outline_color",Color(0,0,0,.75));caption.add_theme_constant_override("outline_size",12);caption.position=Vector2(60,104);layer.add_child(caption)
	var s=root.size.y/1080.0;title.scale=Vector2(s,s);caption.scale=Vector2(s,s);title.position*=s;caption.position*=s
	game.camera.far=160
	var dir=(LANE_B-LANE_A).normalized();var side=Vector3(dir.z,0,-dir.x);var mid=(LANE_A+LANE_B)*.5
	var yaw_to=func(v:Vector3):return atan2(-v.x,-v.z)
	var pan=mid+side*6.0+Vector3(0,1.7,0)
	var eye=Vector3(0,1.5,0)
	if part in ["","tp"]:
		# 1. the look, standing: the camera circles; a 耄耋 beside it for scale
		caption.text="外观与待机站姿  ·  旁边是耄耋（游戏内实际比例）"
		p.position=mid;p.yaw=yaw_to.call(side);p.velocity=Vector3.ZERO
		var cat=load("res://assets/models/maodie.glb").instantiate();cat.scale=Vector3.ONE*1.462;cat.position=mid-dir*2.6;cat.rotation.y=p.yaw+PI+.25;game.room.add_child(cat)
		var base=atan2(side.x,side.z)
		for i in int(7.0/DT):
			var a=base+smoothstep(0.0,1.0,i*DT/7.0)*TAU
			await step(Vector2.ZERO,false,false,mid+Vector3(sin(a)*5.6,2.2,cos(a)*5.6)-dir*1.0,mid+eye-dir*1.0,true)
		cat.queue_free()
		# 2. walk: from the side, then toward the camera
		caption.text="行走  ·  脚掌踩地不打滑，肚子保持圆"
		p.position=LANE_A+dir*6.5;p.yaw=yaw_to.call(dir);cam_pos=Vector3.ZERO
		while (p.position-LANE_A).dot(dir)<(LANE_B-LANE_A).length()*.80:
			await step(Vector2(0,-1),false,false,p.position+side*4.6+dir*.6+Vector3(0,1.6,0),p.position+eye)
		caption.text="行走  ·  正面"
		p.position=LANE_A+dir*6.5;cam_pos=Vector3.ZERO
		while (p.position-LANE_A).dot(dir)<(LANE_B-LANE_A).length()*.72:
			await step(Vector2(0,-1),false,false,p.position+dir*6.0+side*1.6+Vector3(0,1.7,0),p.position+eye)
		# 3. run
		caption.text="奔跑"
		p.position=LANE_B-dir*3.0;p.yaw=yaw_to.call(-dir);cam_pos=Vector3.ZERO
		while (p.position-LANE_B).dot(-dir)<(LANE_B-LANE_A).length()*.74:
			await step(Vector2(0,-1),true,false,p.position+side*4.8-dir*.8+Vector3(0,1.6,0),p.position+eye)
		caption.text="奔跑  ·  游戏内第三人称视角"
		p.position=LANE_A+dir*9.0;p.yaw=yaw_to.call(dir);cam_pos=Vector3.ZERO
		while (p.position-LANE_A).dot(dir)<(LANE_B-LANE_A).length()*.95:
			await step(Vector2(0,-1),true,false,p.position-dir*6.2+Vector3(0,3.3,0),p.position+Vector3(0,2.0,0)+dir*2.0)
		# 4. jumps
		caption.text="跳跃  ·  原地"
		p.position=mid;p.yaw=yaw_to.call((side+dir*.5).normalized());p.velocity=Vector3.ZERO
		var jc=mid+side*5.8+dir*1.8+Vector3(0,2.0,0)
		for i in int(3.6/DT):await step(Vector2.ZERO,false,i in [30,120],jc,mid+Vector3(0,1.9,0),i==0)
		caption.text="跳跃  ·  助跑"
		p.position=LANE_A+dir*6.0;p.yaw=yaw_to.call(dir);var n=0
		while (p.position-LANE_A).dot(dir)<(LANE_B-LANE_A).length()*.85:
			n+=1;await step(Vector2(0,-1),true,n in [25,80],p.position*Vector3(1,0,1)+side*4.8+dir*.6+Vector3(0,2.0,0),p.position*Vector3(1,0,1)+Vector3(0,1.9,0),n==1)
		# 5. the punch
		caption.text="左键挥击（空手）  ·  新做的直拳：转体送肩"
		p.position=mid;p.yaw=yaw_to.call((side+dir*.7).normalized());p.velocity=Vector3.ZERO
		for i in int(5.4/DT):
			if i in [24,72,120,200,250]:p.attack_left=.38;p.attack_dir=Vector3.FORWARD.rotated(Vector3.UP,p.yaw)
			var front=i<170
			await step(Vector2.ZERO,false,false,mid+(side*5.0+dir*1.2 if front else side*.6+dir*5.4)+Vector3(0,2.0,0),mid+Vector3(0,1.7,0),i==0 or (not front and i<172))
		# 6. crouch
		caption.text="下蹲与蹲走"
		p.position=LANE_A.lerp(LANE_B,.42);p.yaw=yaw_to.call((dir+side*.35).normalized());p.velocity=Vector3.ZERO
		for i in int(3.8/DT):
			p.crouch_wish=i>20 and i<190
			await step(Vector2(0,-1) if i>80 and i<180 else Vector2.ZERO,false,false,p.position+side*4.2+dir*2.4+Vector3(0,1.5,0),p.position+Vector3(0,1.2,0),i==0)
		p.crouch_wish=false
		# 7. third person: every item held, then used
		p.position=mid;p.yaw=yaw_to.call((side+dir*.75).normalized());p.velocity=Vector3.ZERO
		var close=mid+(side*.9+dir*.6).normalized()*4.6+Vector3(0,2.1,0)
		for k in ITEMS:
			give(k);caption.text="第三人称  ·  握持与使用  ·  "+d.NAMES[k]
			var t0=36;var len=0
			for i in 400:
				if i==t0:len=use(k)
				await step(Vector2.ZERO,false,false,close,mid+Vector3(0,1.75,0),k==ITEMS[0] and i==0)
				if len>0 and i>t0+len+26:break
		give("")
	if part in ["","fp"]:
		third=false;game.third_person=false
		p.position=FP_AT;p.velocity=Vector3.ZERO;p.attack_left=0
		caption.text="第一人称  ·  空手：站立、行走、出拳"
		for i in 60:await step(Vector2.ZERO,false,false)
		for i in 80:await step(Vector2(0,-1),false,false)
		p.position=FP_AT
		for i in int(3.4/DT):
			if i in [20,70,120]:p.attack_left=.38;p.attack_dir=Vector3.FORWARD.rotated(Vector3.UP,p.yaw)
			await step(Vector2.ZERO,false,false)
		for k in ITEMS:
			give(k);caption.text="第一人称  ·  握持与使用  ·  "+d.NAMES[k]
			var t0=40;var len=0;var again=-1
			for i in 500:
				if i==t0:len=use(k)
				if d.MELEE.has(k) and len>0 and again<0 and i>t0+len+14:again=i;use(k)
				await step(Vector2.ZERO,false,false)
				if len>0 and i>(again if again>0 else t0)+len+24:break
		give("")
	if part=="extra":
		# ---- the laugh, then everything held in two hands: third person, then first person
		third=true;game.third_person=true
		p.position=mid;p.yaw=yaw_to.call((side+dir*.6).normalized());p.velocity=Vector3.ZERO
		caption.text="大笑（技能）  ·  仰头大笑与弯腰捧腹交替"
		var around=mid+(side+dir*.6).normalized()*5.4+Vector3(0,2.0,0)
		for i in int(8.0/DT):
			if i>30:p.laugh_left=3.0
			await step(Vector2.ZERO,false,false,around,mid+Vector3(0,1.75,0),i==0)
		caption.text="大笑  ·  表情特写：张嘴、牙、舌、笑眼"
		for i in int(5.0/DT):
			p.laugh_left=3.0
			var a=.45*sin(i*DT*.8)
			await step(Vector2.ZERO,false,false,mid+(side*cos(a)+dir*(.6+sin(a))).normalized()*2.7+Vector3(0,2.7,0),mid+Vector3(0,2.5,0),i==0)
		caption.text="大笑  ·  侧面"
		for i in int(4.5/DT):
			p.laugh_left=3.0 if i<200 else 0.0
			await step(Vector2.ZERO,false,false,mid+(side*.25-dir).normalized()*-5.2+Vector3(0,2.0,0),mid+Vector3(0,1.75,0),i==0)
		p.laugh_left=0
		for i in 40:await step(Vector2.ZERO,false,false,around,mid+Vector3(0,1.75,0),i==0)
		for k in ["rifle","bazooka"]:
			give(k);caption.text="第三人称  ·  双手握持  ·  "+d.NAMES[k]+"（侧身站姿）"
			p.position=mid;p.velocity=Vector3.ZERO
			for i in int(3.2/DT):
				if i==110:p.recoil=1.0
				var a=-.9+1.8*smoothstep(0.0,1.0,i*DT/3.2)
				await step(Vector2.ZERO,false,false,mid+(side*cos(a)+dir*sin(a))*5.0+Vector3(0,2.0,0),mid+Vector3(0,1.7,0),i==0)
			for i in int(1.6/DT):await step(Vector2(0,-1),false,false,p.position+side*4.8+dir*1.0+Vector3(0,1.8,0),p.position+Vector3(0,1.6,0),i==0)
			give("")
		p.position=mid;p.velocity=Vector3.ZERO
		caption.text="第三人称  ·  双手握持  ·  篮球"
		game.arcade.held[p.pid]=true
		for i in int(3.0/DT):
			var a=-.6+1.6*smoothstep(0.0,1.0,i*DT/3.0)
			await step(Vector2(0,-1) if i>120 else Vector2.ZERO,false,false,p.position+(side*cos(a)+dir*sin(a))*5.0+Vector3(0,2.0,0),p.position+Vector3(0,1.7,0),i==0)
		game.arcade.held.erase(p.pid)
		for kind in [1,2]:
			p.position=mid;p.velocity=Vector3.ZERO;p.carry_kind=kind
			caption.text="第三人称  ·  双手握持  ·  "+("大包裹（顶在头上，双手扶住）" if kind==2 else "小包裹（抱在胸前）")
			var box=parcel(kind==2);game.room.add_child(box)
			for i in int(3.4/DT):
				var a=-.6+1.6*smoothstep(0.0,1.0,i*DT/3.4)
				await step(Vector2(0,-1) if i>130 else Vector2.ZERO,false,false,p.position+(side*cos(a)+dir*sin(a))*5.4+Vector3(0,2.2,0),p.position+Vector3(0,1.9,0),i==0)
				box.global_position=p.laugh_pose.human.parcel_point(kind==2);box.rotation.y=p.yaw
			box.queue_free();p.carry_kind=0
		third=false;game.third_person=false
		p.position=FP_AT;p.velocity=Vector3.ZERO
		for k in ["rifle","bazooka","ball","parcel1","parcel2"]:
			caption.text="第一人称  ·  双手握持  ·  "+{"rifle":"拉栓步枪","bazooka":"火箭筒","ball":"篮球","parcel1":"小包裹","parcel2":"大包裹"}[k]
			if k in ["rifle","bazooka"]:give(k)
			elif k=="ball":game.arcade.held[p.pid]=true
			else:p.carry_kind=1 if k=="parcel1" else 2
			p.position=FP_AT
			for i in int(2.6/DT):
				if i==70 and k in ["rifle","bazooka"]:p.recoil=1.0
				await step(Vector2(0,-1) if i>100 and i<150 else Vector2.ZERO,false,false)
			give("");game.arcade.held.erase(p.pid);p.carry_kind=0
		for i in 12:await step(Vector2.ZERO,false,false)
	if part=="face":
		# ---- the laugh again, then the small things: blinking, and eyes that find whoever is near
		third=true;game.third_person=true
		var h=p.laugh_pose.human
		p.position=mid;p.yaw=yaw_to.call((side+dir*.6).normalized());p.velocity=Vector3.ZERO
		var fwd=(side+dir*.6).normalized();var across=Vector3(fwd.z,0,-fwd.x)
		caption.text="表情特写  ·  嘴沿模型原有的嘴唇张开、合上"
		for i in int(7.0/DT):
			p.laugh_left=3.0 if (i>70 and i<200) or (i>290 and i<360) else 0.0
			var a0=-.55 if i<240 else .0
			await step(Vector2.ZERO,false,false,mid+(fwd*cos(a0)+across*sin(a0))*2.7+Vector3(0,2.65,0),mid+Vector3(0,2.5,0),i==0 or i==240)
		p.laugh_left=0
		for i in 30:await step(Vector2.ZERO,false,false,mid+fwd*5.4+Vector3(0,2.0,0),mid+Vector3(0,1.75,0),i==0)
		caption.text="大笑（技能）  ·  仰头大笑与弯腰捧腹交替"
		for i in int(8.0/DT):
			if i>40:p.laugh_left=3.0
			await step(Vector2.ZERO,false,false,mid+fwd*5.4+Vector3(0,2.0,0),mid+Vector3(0,1.75,0),i==0)
		caption.text="大笑  ·  表情特写"
		for i in int(6.0/DT):
			p.laugh_left=3.0 if i<300 else 0.0
			var a=.5*sin(i*DT*.8)
			await step(Vector2.ZERO,false,false,mid+(fwd*cos(a)+across*sin(a))*2.9+Vector3(0,2.7,0),mid+Vector3(0,2.5,0),i==0)
		p.laugh_left=0
		caption.text="微表情  ·  眨眼，眼珠看向靠近的玩家（一只耄耋从左走到右）"
		var cat=load("res://assets/models/maodie.glb").instantiate();cat.scale=Vector3.ONE*1.462;game.room.add_child(cat)
		for i in int(11.0/DT):
			var u=sin(i*DT*.75)
			var spot=mid+fwd*3.4+across*(3.2*u)
			cat.global_position=spot;cat.rotation.y=atan2(across.x,across.z)+(0.0 if cos(i*DT*.75)>0 else PI)
			h.extra_target=spot+Vector3(0,1.9,0)
			await step(Vector2.ZERO,false,false,mid+fwd*6.2+Vector3(0,2.9,0),mid+fwd*1.2+Vector3(0,2.2,0),i==0)
		caption.text="微表情  ·  特写"
		for i in int(8.0/DT):
			var u=sin(i*DT*.9)
			var spot=mid+fwd*3.0+across*(2.6*u)+Vector3(0,1.9+1.2*sin(i*DT*.5),0)
			cat.global_position=Vector3(spot.x,0,spot.z);h.extra_target=spot
			await step(Vector2.ZERO,false,false,mid+fwd*2.5+Vector3(0,2.75,0),mid+Vector3(0,2.6,0),i==0)
		cat.queue_free()
		caption.text="其他玩家视角  ·  远处看它眼睛不动，走近后两只眼珠一起看向你"
		for i in int(9.0/DT):
			var t=i*DT/9.0
			var a=-1.1+2.2*smoothstep(0.0,1.0,t);var dist=lerpf(13.0,2.6,smoothstep(0.0,.55,t))
			var cam=mid+(fwd*cos(a)+across*sin(a))*dist+Vector3(0,2.6,0)
			h.extra_target=cam
			await step(Vector2.ZERO,false,false,cam,mid+Vector3(0,2.3,0),true)
		h.extra_target=null
	for i in 20:await process_frame
	print("DEMO_DONE");quit()
func parcel(large:bool)->Node3D:
	var n=Node3D.new();var size=Vector3(1.15,1.05,.9) if large else Vector3(.5,.45,.45)
	for spec in [[Vector3.ZERO,size,"b99763"],[Vector3(-.24*size.x,0,0),Vector3(.065,size.y+.013,size.z+.018),"dfc9a3"],[Vector3(.24*size.x,0,0),Vector3(.065,size.y+.013,size.z+.018),"dfc9a3"]]:
		var mi=MeshInstance3D.new();var bx=BoxMesh.new();bx.size=spec[1];mi.mesh=bx;var m=StandardMaterial3D.new();m.albedo_color=Color(spec[2]);m.roughness=.8;mi.material_override=m;mi.position=spec[0];n.add_child(mi)
	return n
