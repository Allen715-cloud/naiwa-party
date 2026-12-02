extends SceneTree
## V124: the humanoid model as THE 奶蛙 (no override): the player, a death, the three statues. Windowed:
##   Godot --path . -s res://tests/adopt_v124.gd
const MODEL="res://assets/models/naifrog.glb"
const MAP="奶蛙游乐园"
const DT=1.0/60
var game
var p
var d
var out="res://captures/v124/adopt"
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
	if p.character_id=="naifrog":p.set_character("maodie")
	p.set_character("naifrog")
	var mid=Vector3(-23,0,-22);var dir=Vector3(1,0,0);var side=Vector3(0,0,-1)
	var views={"q":(side+dir).normalized()*5.2+Vector3(0,2.0,0),"front":dir*5.2+Vector3(0,1.9,0),"side":side*5.2+Vector3(0,1.8,0),"back":(side*.6-dir).normalized()*5.2+Vector3(0,2.2,0)}
	var look=Vector3(0,1.75,0)
	p.position=mid;p.yaw=atan2(-dir.x,-dir.z);p.velocity=Vector3.ZERO
	for i in 30:await step(Vector2.ZERO,mid+views.q,mid+look)
	var fb=null
	for c in p.get_children():
		if "human" in c and "arm_h" in c:fb=c
	print("ADOPT player: humanoid poses %s, first-person own arm %s, model %s"%[p.laugh_pose.human!=null,fb!=null and fb.human,p.visual.scene_file_path])
	for i in 20:await step(Vector2.ZERO,mid+dir*4.2+Vector3(0,2.2,0),mid+Vector3(0,1.7,0))
	await snap("player_front")
	# a death: the pieces must be the new model's
	p.death_origin=p.position;p.visual.hide()
	game.vfx.death(p,"bomb")
	for i in 40:
		await step(Vector2.ZERO,mid+dir*4.2+Vector3(0,2.2,0),mid+Vector3(0,.9,0))
		if i in [5,30]:await snap("death_%02d"%i)
	p.visual.show()
	# the statues
	var statue_script=load("res://scripts/naifrog_statue.gd")
	for map_name in ["奶蛙游乐园","奶蛙洗浴中心","攀登顶峰"]:
		game.load_map(map_name)
		for i in 12:await physics_frame
		var n=0
		for node in game.room.find_children("*","Node3D",true,false):
			if node.get_script()!=statue_script:continue
			var t:Transform3D=node.global_transform;var k=t.basis.get_scale().y;var f=t.basis.z.normalized()
			for v in [["front",f*5.0+t.basis.x.normalized()*2.0],["side",t.basis.x.normalized()*5.5+f*.8]]:
				game.camera.global_position=t.origin+v[1]*k+Vector3(0,2.3*k,0);game.camera.look_at(t.origin+Vector3(0,1.7*k,0));game.camera.fov=50
				for i in 6:await process_frame
				await snap("statue_%s_%d_%s"%[map_name,n,v[0]])
			n+=1
		print("ADOPT statues on %s: %d"%[map_name,n])
	print("ADOPT_DONE");quit()
