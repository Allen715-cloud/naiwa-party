extends SceneTree
## V124: first-person stills of the humanoid 奶蛙 candidate's own arm (windowed): empty fist, punch, each mode 9 item
## held and used.   Godot --path . -s res://tests/human_fp_v124.gd -- [--only=stick,tea] [--out=dir]
const MODEL="res://assets/models/naifrog.glb"
const MAP="奶蛙游乐园"
const DT=1.0/60
var game
var p
var d
var out="res://captures/v124/fp"
var only=[]
var at=Vector3(1,0,20)
var yaw=-PI/2
func _initialize():run.call_deferred()
func step(wish:=Vector2.ZERO):
	await physics_frame
	p.wish=wish;p.sprint=false;p.jump_queued=false;p.yaw=yaw
	p.simulate(DT,true);game.elapsed+=DT;d.clock+=DT
	p.animate(DT,true,false,game.mode,false,0)
	game.camera.global_position=p.position+Vector3.UP*p.eye_height();game.camera.rotation=Vector3(-.06,yaw,0);game.camera.fov=fov
	p.feedback.sync_camera();game.sync_rifle_view(p)
	for n in d.held_nodes.values():
		if is_instance_valid(n):n.visible=false
	await process_frame
var fov=75.0
func snap(name:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png"%[out,name])
func give(k:String):
	for id in d.items.keys():
		if int(d.items[id].h)==p.pid:d.items.erase(id)
	if k!="":d.next_item+=1;d.items[d.next_item]={"k":k,"h":p.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):only=Array(a.substr(7).split(","))
		if a.begins_with("--out="):out=a.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28375;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide()
	for n in game.redlight_props:n.hide()
	game.load_map(MAP)
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=9;game.light_state=0;game.apply_graphics(2);game.third_person=false
	d=game.party.dark;d.lights_on=true;d.set_process(false);d.torch.visible=false;d.lightning.visible=false
	for i in 6:await physics_frame
	p=game.local_player();p.alive=true;p.nickname=""
	p.model_path_override=MODEL
	if p.character_id=="naifrog":p.set_character("maodie")
	p.set_character("naifrog")
	fov=game.camera.fov
	print("FP human ",p.feedback.human," fov ",fov)
	p.position=at;p.velocity=Vector3.ZERO
	if "--ref" in OS.get_cmdline_user_args():
		# the body model itself, turned so its right hand is beside the view arm in the same light
		var ref=load(MODEL).instantiate();game.room.add_child(ref);ref.scale=Vector3.ONE*1.37
		ref.global_position=at+Vector3(1.7,-.25,-1.2);ref.rotation.y=0
	for i in 30:await step()
	if only.is_empty() or "fist" in only:
		await snap("fist_rest")
		p.attack_left=.38
		for i in 30:
			await step()
			if i in [2,5,7,9,12,16,20]:
				var a=p.feedback.arm_targets.get("R",{})
				print("PUNCH f",i," bend ",snappedf(rad_to_deg(a.get("bend",0.0)),.1)," twist ",snappedf(rad_to_deg(a.get("twist",0.0)),.1))
				await snap("fist_punch_%02d"%i)
		for i in 20:await step(Vector2(0,-1))
		await snap("fist_walk")
		for i in 10:await step()
	for k in ["stick","hammer","guitar","dagger","pistol","tea","popsicle","betel","rock","c4"]:
		if not (only.is_empty() or k in only):continue
		give(k)
		for i in 25:await step()
		var a=p.feedback.arm_targets.get("R",{})
		print("HOLD ",k," bend ",snappedf(rad_to_deg(a.get("bend",0.0)),.1)," twist ",snappedf(rad_to_deg(a.get("twist",0.0)),.1))
		await snap("%s_hold"%k)
		if d.MELEE.has(k):d.anim[p.pid]=[d.now(),float(d.MELEE[k].len)]
		else:d.use_anim[p.pid]=[d.now(),k]
		var total=int((float(d.MELEE[k].len) if d.MELEE.has(k) else 1.2)/DT)
		for i in total:
			await step()
			for f in [.2,.32,.5,.72]:
				if i==int(total*f):
					a=p.feedback.arm_targets.get("R",{})
					print("USE ",k," ",f," bend ",snappedf(rad_to_deg(a.get("bend",0.0)),.1)," twist ",snappedf(rad_to_deg(a.get("twist",0.0)),.1))
					await snap("%s_use_%02d"%[k,int(f*100)])
	give("")
	# two-handed: the rifle, the bazooka, the basketball, both parcels
	for k in ["rifle","bazooka","ball","parcel1","parcel2"]:
		if not (only.is_empty() or k in only):continue
		if k in ["rifle","bazooka"]:give(k)
		elif k=="ball":game.arcade.held[p.pid]=true
		else:p.carry_kind=1 if k=="parcel1" else 2
		for i in 30:await step()
		await snap("two_%s"%k)
		if k=="bazooka":
			p.recoil=1.0
			for i in 4:await step()
			await snap("two_bazooka_fire")
		for i in 20:await step(Vector2(0,-1))
		await snap("two_%s_walk"%k)
		p.position=at;give("");game.arcade.held.erase(p.pid);p.carry_kind=0
		for i in 10:await step()
	print("FP_DONE");quit()
