extends SceneTree
## V125: the main menu as the published pack draws it (version label). Windowed, from a folder that is not the project:
##   Godot --main-pack <奶蛙派对.pck> -s <abs path>/tests/menu_shot_v125.gd -- <abs out.png>
func _initialize():run.call_deferred()
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	root.add_child(load("res://main.tscn").instantiate())
	for i in 90:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]);print("MENU_SHOT");quit()
