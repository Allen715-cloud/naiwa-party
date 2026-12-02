extends SceneTree
## V108 车车爆 car line-up (windowed): the five cars in team colours on the start straight, from above-behind
## (sunroof openings) and from the passenger's seat of each. -> captures/v108/cars_*.png
const Rules=preload("res://scripts/rules.gd")
const KEYS=["hatch","suv","hatch80","pickup70","ranger"]
func _initialize():run.call_deferred()
func mat(name:String,color:Color)->Material:
	var m=StandardMaterial3D.new();m.roughness=.6
	if name=="Glass":m.albedo_color=Color(.55,.70,.85,.28);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.roughness=.05;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	else:
		m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true;m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if name=="Paint":m.albedo_color=color;m.roughness=.5;m.metallic=.08
	return m
func shot(name:String):
	for i in 8:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://captures/v108/cars_%s.png"%name);print("SHOT ",name)
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	var room=load("res://scenes/maps/rally_track.tscn").instantiate();root.add_child(room)
	var g:Transform3D=room.get_node("Gameplay/RallyGrid0").global_transform;var f=-g.basis.z;var r=g.basis.x
	var cars=[]
	for k in KEYS.size():
		var car=load("res://assets/models/rally/car_%s.glb"%KEYS[k]).instantiate();room.add_child(car)
		car.global_transform=Transform3D(g.basis,g.origin+r*(k-2)*8.5)
		for mi in car.find_children("*","MeshInstance3D",true,false):
			for s in mi.mesh.get_surface_count():
				var m=mi.mesh.surface_get_material(s);var n=m.resource_name if m else "Body"
				mi.set_surface_override_material(s,mat(n if n in ["Paint","Glass"] else "Body",Rules.TEAM_COLORS[k]))
		cars.append(car)
	var cam=Camera3D.new();cam.far=1700;room.add_child(cam);cam.current=true
	cam.global_position=g.origin-f*16+Vector3.UP*14;cam.look_at(g.origin+f*2);cam.fov=60
	await shot("lineup_top")
	cam.global_position=g.origin+f*22+r*10+Vector3.UP*6;cam.look_at(g.origin);cam.fov=55
	await shot("lineup_front")
	for k in KEYS.size():
		var car:Node3D=cars[k];var seat=car.find_child("SeatPassenger",true,false)
		cam.global_transform=car.global_transform*Transform3D(Basis(Vector3.UP,.35),seat.position+Vector3(0,1.68,0));cam.fov=78
		await shot("seat_"+KEYS[k])
	quit()
