extends SceneTree
## V111 车车爆 map check shots (windowed): the new snow switchbacks, the broken road's new place, the yurts, the
## checkpoint flags, the crew tents and an overhead plan.
## Run: godot --path . -s tests/rally_map_shots_v111.gd [-- name ...]   -> captures/v111/map_<name>.png
var cam:Camera3D
func _initialize():run.call_deferred()
func run():
	DisplayServer.window_set_size(Vector2i(1600,1000))
	var room=load("res://scenes/maps/rally_track.tscn").instantiate();root.add_child(room)
	cam=Camera3D.new();cam.far=3000;room.add_child(cam);cam.current=true
	var rl=room.get_node("Gameplay/RallyLine");var pts:PackedVector3Array=rl.get_meta("points");var dist:PackedFloat32Array=rl.get_meta("dist")
	var cps:PackedFloat32Array=rl.get_meta("checkpoints");var gap:Vector2=rl.get_meta("gap");var fin=float(rl.get_meta("finish_d"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v111"))
	var only=OS.get_cmdline_user_args()
	var at=func(d:float)->Array:
		var i=0
		while i<dist.size()-1 and dist[i]<d:i+=1
		var q=pts[i];var f=(pts[mini(i+8,pts.size()-1)]-pts[maxi(i-8,0)]);f.y=0;f=f.normalized()
		return [q,f]
	var views={"plan":[Vector3(-40,1500,-90),Vector3(-40,0,-89),0.0]}
	for d in [2560.0,2700.0,2850.0,3000.0,3150.0,3300.0,3450.0,3600.0,gap.x-20.0,3900.0,4100.0]:
		var a=at.call(d);var q:Vector3=a[0];var f:Vector3=a[1]
		views["d%d"%int(d)]=[q-f*34+Vector3.UP*14,q+f*40+Vector3.UP*2,1.0]
	views["switchbacks"]=[Vector3(-20,330,-180),Vector3(-10,190,-470),1.0]
	views["switchbacks_side"]=[Vector3(420,300,-470),Vector3(0,190,-470),1.0]
	views["descent"]=[Vector3(-300,260,-300),Vector3(-480,120,-450),1.0]
	views["camp"]=[Vector3(-340,96,-262),Vector3(-395,72,-210),1.0]
	views["yurt"]=[Vector3(-430,80,-216),Vector3(-394,73,-232),1.0]
	var c=at.call(float(cps[9]));var cq:Vector3=c[0];var cf:Vector3=c[1]
	views["checkpoint"]=[cq-cf*30+Vector3.UP*6,cq+cf*10+Vector3.UP*4,1.0]
	var s=at.call(80.0+40.0);var sq:Vector3=s[0];var sf:Vector3=s[1]
	views["tent"]=[sq-sf*20+Vector3(0,12,0)+Vector3(-sf.z,0,sf.x)*-8,sq+Vector3(-sf.z,0,sf.x)*-35,1.0]
	views["canyon_river"]=[Vector3(480,190,-120),Vector3(578,40,-60),1.0]
	for key in views:
		if not only.is_empty() and key not in only:continue
		var v=views[key]
		var env:Environment=room.find_child("Environment",true,false).environment
		env.fog_enabled=v[2]!=0.0
		if v[2]==0.0:
			cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1400;cam.position=v[0];cam.look_at(v[1],Vector3.FORWARD)
		else:
			cam.projection=Camera3D.PROJECTION_PERSPECTIVE;cam.fov=70;cam.position=v[0];cam.look_at(v[1])
		for f in 8:await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_viewport().get_texture().get_image()
		img.save_png("res://captures/v111/map_%s.png"%key);print("SHOT ",key)
	quit()
