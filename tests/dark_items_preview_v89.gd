extends SceneTree
## V89: the dark mode's hand-held items side by side (plus the iced tea), for a look. Run windowed;
## captures/v89/items_preview.png.
func _initialize():run.call_deferred()
func run():
	root.size=Vector2i(1600,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v89"))
	var stage=Node3D.new();root.add_child(stage)
	var env=WorldEnvironment.new();var e=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("2a2f3a")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("c8cbd0");e.ambient_light_energy=.55;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.environment=e;stage.add_child(env)
	var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,30,0);sun.light_energy=1.4;stage.add_child(sun)
	var items=[["rifle","res://assets/models/rifle_v89.glb",Vector3(0,0,0),Vector3(0,90,0)],["pistol","res://assets/models/dark/pistol.glb",Vector3(0,0,0),Vector3(0,90,0)],
		["bazooka","res://assets/models/dark/bazooka.glb",Vector3(0,0,0),Vector3(0,90,0)],["guitar","res://assets/models/dark/guitar.glb",Vector3(0,0,0),Vector3(0,0,0)],
		["hammer","res://assets/models/dark/hammer.glb",Vector3(0,0,0),Vector3(0,30,0)],["dagger","res://assets/models/dark/dagger.glb",Vector3(0,0,0),Vector3(0,0,0)],
		["stick","res://assets/models/dark/stick.glb",Vector3(0,0,0),Vector3(0,0,0)],["rock","res://assets/models/dark/rock.glb",Vector3(0,0,0),Vector3(0,0,0)],
		["c4","res://assets/models/dark/c4.glb",Vector3(0,0,0),Vector3(30,20,0)],["popsicle","res://assets/models/dark/popsicle.glb",Vector3(0,0,0),Vector3(0,20,0)],
		["betel","res://assets/models/dark/betel.glb",Vector3(0,0,0),Vector3(0,20,0)],["tea","res://assets/models/iced_tea_v24.glb",Vector3(0,0,0),Vector3(0,0,0)]]
	for i in items.size():
		var n=load(items[i][1]).instantiate();stage.add_child(n)
		n.position=Vector3((i%6)*1.9-4.75,1.4-int(i/6)*2.0,0);n.rotation_degrees=items[i][3]
		var l=Label3D.new();l.text=items[i][0];l.font_size=48;l.pixel_size=.006;l.position=n.position+Vector3(0,-.55,.4);stage.add_child(l)
	var cam=Camera3D.new();cam.position=Vector3(0,.5,7.2);cam.fov=60;stage.add_child(cam);cam.current=true
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v89/items_preview.png");print("PREVIEW_DONE");quit()
