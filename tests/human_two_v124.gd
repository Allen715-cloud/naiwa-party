extends SceneTree
## V124: stills of the humanoid 奶蛙's laugh and two-handed holds, third person (windowed):
##   Godot --path . -s res://tests/human_two_v124.gd -- [--only=laugh,rifle,bazooka,ball,parcel] [--out=dir]
const MODEL="res://assets/models/naifrog.glb"
const MAP="奶蛙游乐园"
const DT=1.0/60
var game
var p
var d
var out="res://captures/v124/two"
var only=[]
var box:MeshInstance3D
func _initialize():run.call_deferred()
func step(wish:Vector2,cam:Vector3,look:Vector3):
	await physics_frame
	p.wish=wish;p.sprint=false;p.jump_queued=false
	p.simulate(DT,true);game.elapsed+=DT;d.clock+=DT
	p.animate(DT,true,true,game.mode,false,0)
	if is_instance_valid(box) and box.visible:box.global_position=p.laugh_pose.human.parcel_point(p.carry_kind==2);box.rotation.y=p.yaw
	game.camera.global_position=cam;game.camera.look_at(look);game.camera.fov=44
	await process_frame
func snap(name:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png"%[out,name])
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
		if a.begins_with("--only="):only=Array(a.substr(7).split(","))
		if a.begins_with("--out="):out=a.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28377;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide()
	for n in game.redlight_props:n.hide()
	game.load_map(MAP)
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=9;game.light_state=0;game.apply_graphics(2);game.third_person=true
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	d=game.party.dark;d.lights_on=true;d.set_process(false);d.torch.visible=false;d.lightning.visible=false
	for i in 6:await physics_frame
	p=game.local_player();p.alive=true;p.nickname=""
	p.model_path_override=MODEL
	if p.character_id=="naifrog":p.set_character("maodie")
	p.set_character("naifrog")
	var mid=Vector3(-23,0,-22);var dir=Vector3(1,0,0);var side=Vector3(0,0,-1)
	var views={"q":(side+dir).normalized()*5.2+Vector3(0,2.0,0),"front":dir*5.2+Vector3(0,1.9,0),"side":side*5.2+Vector3(0,1.8,0),"back":(side*.6-dir).normalized()*5.2+Vector3(0,2.2,0)}
	var look=Vector3(0,1.75,0)
	p.position=mid;p.yaw=atan2(-dir.x,-dir.z);p.velocity=Vector3.ZERO
	for i in 30:await step(Vector2.ZERO,mid+views.q,mid+look)
	if want("laugh"):
		p.laugh_source=false
		for i in 400:
			p.laugh_left=3.0;await step(Vector2.ZERO,mid+views.q,mid+look)
			if i in [4,10,60,110,160,210,260]:await snap("laugh_q_%03d"%i)
		for v in ["front","side"]:
			for i in 100:
				p.laugh_left=3.0;await step(Vector2.ZERO,mid+views[v],mid+look)
				if i in [20,70]:await snap("laugh_%s_%03d"%[v,i])
		for i in 60:
			p.laugh_left=3.0;await step(Vector2.ZERO,mid+dir*2.4+side*.8+Vector3(0,2.6,0),mid+Vector3(0,2.45,0))
			if i in [10,50]:await snap("laugh_face_%03d"%i)
		p.laugh_left=0
		for i in 40:await step(Vector2.ZERO,mid+views.q,mid+look)
	if want("mouth"):   # the open mouth from awkward angles: nothing behind it may show through
		p.laugh_source=false
		var cams={"lowside":dir*1.3+side*1.7+Vector3(0,1.9,0),"lowside2":dir*1.3-side*1.7+Vector3(0,1.9,0),"lowfront":dir*2.3+Vector3(0,1.6,0),"side":dir*.3+side*2.4+Vector3(0,2.6,0),"high":dir*1.7+side*.5+Vector3(0,3.7,0),"under":dir*1.0+side*.4+Vector3(0,1.3,0)}
		for v in cams:
			for i in 200:
				p.laugh_left=3.0;await step(Vector2.ZERO,mid+cams[v],mid+Vector3(0,2.55,0))
				if i in [40,95,150]:await snap("mouth_%s_%03d"%[v,i])
		p.laugh_left=0
		for i in 40:await step(Vector2.ZERO,mid+views.q,mid+look)
	if only.has("leak"):   # (asked for by name) can anything be seen THROUGH the laughing face? Bright markers sit inside the
		# head, where no line of sight may ever reach; the frog is watched from all round, through the whole laugh
		p.laugh_source=false
		var h=p.laugh_pose.human;var marks=[]
		var mm=StandardMaterial3D.new();mm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mm.albedo_color=Color(1,0,1)
		for spec in [[Vector3(0,1.984,-.026),.13],[Vector3(0,1.73,.09),.09]]:
			var mi=MeshInstance3D.new();var sm=SphereMesh.new();sm.radius=spec[1];sm.height=spec[1]*2.0;mi.mesh=sm;mi.material_override=mm;game.room.add_child(mi);marks.append([mi,spec[0]])
		var worst=0;var shots=0;var bad=0
		for hy in [1.45,2.2,2.75,3.4]:
			for ai in 11:
				var a=deg_to_rad(-110.0+22.0*ai)
				var cam=mid+(dir*cos(a)+side*sin(a))*2.5+Vector3(0,hy,0)
				for i in 132:
					p.laugh_left=3.0;await step(Vector2.ZERO,cam,mid+Vector3(0,2.5,0))
					for m in marks:m[0].global_position=h.sk.global_transform*(h.head_xf*h.rests["Head"].affine_inverse()*m[1])
					if i%22==21:
						await RenderingServer.frame_post_draw
						var img:Image=root.get_texture().get_image();var n=0
						for y in range(0,img.get_height(),2):
							for x in range(0,img.get_width(),2):
								var c=img.get_pixel(x,y)
								if c.r>.6 and c.b>.6 and c.g<c.r*.45:n+=1
						shots+=1
						if n>0:
							bad+=1
							if n>worst or bad<=6:img.save_png("%s/leak_h%d_a%02d_%03d_n%d.png"%[out,int(hy*100),ai,i,n])
							worst=maxi(worst,n)
		print("LEAK_CHECK shots %d, with something showing through %d, worst %d px"%[shots,bad,worst])
		for m in marks:m[0].queue_free()
		p.laugh_left=0
	if only.has("viewer"):   # (asked for by name) ANOTHER player's frog, seen by the local player: it looks at the viewer when
		# the viewer is near, and at nobody when the viewer is far - even with a third player standing right beside it
		game._add_player(2,"",true,"maodie");var q=game.players[2];q.alive=true;q.model_path_override=MODEL;q.set_character("naifrog")
		game._add_player(3,"",true,"maodie");var third_p=game.players[3];third_p.alive=true
		game.third_person=false
		q.position=mid
		for i in 20:
			await physics_frame
			q.animate(DT,true,true,game.mode,false,0);await process_frame
		var qf:Vector3=q.laugh_pose.human.sk.global_transform.basis.z;qf.y=0;qf=qf.normalized();var qs:=Vector3(qf.z,0,-qf.x)   # (where this frog really faces)
		for spec in [["near_front",qf*2.6],["near_left",qf*1.8+qs*2.2],["near_right",qf*1.8-qs*2.2],["far",qf*13.0],["far_side",qf*9.0+qs*9.0]]:
			q.position=mid;q.velocity=Vector3.ZERO
			third_p.position=mid+qf*1.6-qs*1.6;third_p.velocity=Vector3.ZERO
			p.position=mid+spec[1];p.velocity=Vector3.ZERO
			var eye_at:Vector3=p.position+Vector3.UP*p.eye_height()
			var h2=q.laugh_pose.human
			for i in 50:
				await physics_frame
				game.elapsed+=DT;h2.blink_in=9.0
				q.animate(DT,true,true,game.mode,false,0);third_p.animate(DT,true,true,game.mode,false,0)
				q.position=mid;third_p.position=mid+qf*1.6-qs*1.6;p.position=mid+spec[1]
				game.camera.global_position=eye_at;game.camera.look_at(mid+Vector3(0,2.55,0));game.camera.fov=clampf(rad_to_deg(2.0*atan(.75/spec[1].length())),4.0,44.0)
				await process_frame
			print("VIEWER %s: pupils turned L %.1f R %.1f degrees from rest"%[spec[0],rad_to_deg(Vector3.UP.angle_to(h2.gaze["L"])),rad_to_deg(Vector3.UP.angle_to(h2.gaze["R"]))])
			await snap("viewer_%s"%spec[0])
	if want("eyes"):
		var h=p.laugh_pose.human;var face_cam=mid+dir*2.3+Vector3(0,2.75,0);var face_at=mid+Vector3(0,2.6,0)
		var ball=MeshInstance3D.new();var sm=SphereMesh.new();sm.radius=.12;sm.height=.24;ball.mesh=sm;var bm=StandardMaterial3D.new();bm.albedo_color=Color(1,.2,.2);ball.material_override=bm;game.room.add_child(ball)
		for spec in [["ahead",Vector3.ZERO,false],["viewer",dir*2.3+Vector3(0,2.75,0),true],["fleft",dir*2.6+side*.9+Vector3(0,2.6,0),true],["fright",dir*2.6-side*.9+Vector3(0,2.6,0),true],["sideL",side*3.0+Vector3(0,2.6,0),true],["left",dir*2.0+side*2.2+Vector3(0,2.6,0),true],["right",dir*2.0-side*2.2+Vector3(0,2.6,0),true],["up",dir*1.6+Vector3(0,4.4,0),true],["down",dir*1.6+Vector3(0,1.2,0),true]]:
			h.extra_target=(mid+spec[1]) if spec[2] else null;ball.visible=spec[2];ball.global_position=mid+spec[1]
			for i in 40:
				h.blink_in=9.0;await step(Vector2.ZERO,face_cam,face_at)
			await snap("eyes_%s"%spec[0])
		h.extra_target=null;ball.queue_free()
		h.blink_in=0.0
		for i in 14:
			await step(Vector2.ZERO,face_cam,face_at)
			if i in [2,4,6,9,12]:await snap("blink_%02d"%i)
	for k in ["rifle","bazooka"]:
		if not want(k):continue
		give(k)
		for i in 40:await step(Vector2.ZERO,mid+views.q,mid+look)
		for v in views:
			for i in 2:await step(Vector2.ZERO,mid+views[v],mid+look)
			await snap("%s_%s"%[k,v])
		for i in 40:await step(Vector2(0,-1),p.position+views.side,p.position+look)
		await snap("%s_walk"%k)
		p.position=mid;p.velocity=Vector3.ZERO
		give("")
		for i in 30:await step(Vector2.ZERO,mid+views.q,mid+look)
	if want("ball"):
		game.arcade.held[p.pid]=true
		for i in 40:await step(Vector2.ZERO,mid+views.q,mid+look)
		for v in ["q","front","side"]:
			for i in 2:await step(Vector2.ZERO,mid+views[v],mid+look)
			await snap("ball_%s"%v)
		game.arcade.held.erase(p.pid)
		for i in 30:await step(Vector2.ZERO,mid+views.q,mid+look)
	if want("parcel"):
		box=MeshInstance3D.new();game.room.add_child(box);var m=StandardMaterial3D.new();m.albedo_color=Color("b99763");m.roughness=.8;box.material_override=m
		for kind in [1,2]:
			var bm=BoxMesh.new();bm.size=Vector3(1.15,1.05,.9) if kind==2 else Vector3(.5,.45,.45);box.mesh=bm;box.visible=true
			p.carry_kind=kind
			for i in 40:await step(Vector2.ZERO,mid+views.q,mid+look+Vector3(0,.4,0))
			for v in ["q","front","side"]:
				for i in 2:await step(Vector2.ZERO,mid+views[v],mid+look+Vector3(0,.4,0))
				await snap("parcel%d_%s"%[kind,v])
			for i in 40:await step(Vector2(0,-1),p.position+views.side,p.position+look+Vector3(0,.4,0))
			await snap("parcel%d_walk"%kind)
			p.position=mid;p.velocity=Vector3.ZERO
		p.carry_kind=0;box.visible=false
	print("TWO_DONE");quit()
