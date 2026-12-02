extends SceneTree
## V108 车车爆 map check shots (windowed): an overhead plan and views along the course.
## Run: godot --path . -s tests/rally_map_shots_v108.gd [-- name ...]   -> captures/v108/map_<name>.png
var cam:Camera3D
func _initialize():run.call_deferred()
func run():
	DisplayServer.window_set_size(Vector2i(1600,1000))
	var room=load("res://scenes/maps/rally_track.tscn").instantiate();root.add_child(room)
	cam=Camera3D.new();cam.far=3000;room.add_child(cam);cam.current=true
	var rl=room.get_node("Gameplay/RallyLine");var pts:PackedVector3Array=rl.get_meta("points");var dist:PackedFloat32Array=rl.get_meta("dist")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v108"))
	var only=OS.get_cmdline_user_args()
	var views={"plan":[Vector3(40,1500,10),Vector3(40,0,9),0.0]}
	# Chase-style views at fractions of the course.
	for k in [0.0,.08,.16,.26,.38,.5,.6,.68,.76,.84,.92,.97]:
		var d=dist[dist.size()-1]*k;var i=0
		while i<dist.size()-1 and dist[i]<d:i+=1
		var q=pts[i];var f=(pts[mini(i+8,pts.size()-1)]-pts[maxi(i-8,0)]);f.y=0;f=f.normalized()
		views["at%02d"%int(k*100)]=[q-f*34+Vector3.UP*14,q+f*40+Vector3.UP*2,1.0]
	views["canyon"]=[Vector3(640,200,-120),Vector3(380,90,-120),1.0]
	views["camp"]=[Vector3(-300,150,-10),Vector3(-430,70,-170),1.0]
	views["lake"]=[Vector3(-360,300,-30),Vector3(-360,60,-120),1.0]
	views["gap"]=[Vector3(-120,150,-270),Vector3(-165,110,-331),1.0]
	views["tunnel"]=[Vector3(420,190,-300),Vector3(350,165,-327),1.0]
	for key in views:
		if not only.is_empty() and key not in only:continue
		var v=views[key]
		var env:Environment=room.find_child("Environment",true,false).environment
		env.fog_enabled=v[2]!=0.0
		if v[2]==0.0:
			cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1250;cam.position=v[0];cam.look_at(v[1],Vector3.FORWARD)
		else:
			cam.projection=Camera3D.PROJECTION_PERSPECTIVE;cam.fov=70;cam.position=v[0];cam.look_at(v[1])
		for f in 8:await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_viewport().get_texture().get_image()
		img.save_png("res://captures/v108/map_%s.png"%key);print("SHOT ",key)
	quit()
