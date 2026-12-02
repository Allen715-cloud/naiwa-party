extends SceneTree
## V72: borderless fullscreen / window from the settings, V switches first <-> third person and the choice is saved.
## Run windowed (needs a real display).
var game
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("WINVIEW ",("PASS " if ok else "FAIL "),label," ",data)
func frames(n):
	for i in n:await process_frame
func run():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28500;game.host_game(0)
	await frames(5)
	var saved_window=game.ui.settings.get_value("display","window",0);var saved_view=game.ui.settings.get_value("display","third_person",false)
	var screen=DisplayServer.window_get_current_screen()
	game.apply_window_mode(1);await frames(20)
	var full_size=DisplayServer.window_get_size();var full_pos=DisplayServer.window_get_position()
	check(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN and full_size==DisplayServer.screen_get_size(screen),"无边框全屏 covers the whole screen (no exclusive mode switch)","size %s at %s, screen %s"%[full_size,full_pos,DisplayServer.screen_get_size(screen)])
	game.ui.open_settings();await frames(10);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v72_settings.png");game.ui.settings_layer.hide()
	game.apply_window_mode(0);await frames(20)
	check(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_size()==Vector2i(1280,800),"窗口 goes back to a 1280 x 800 window","size %s"%DisplayServer.window_get_size())
	# V toggles the view and remembers it.
	var before=game.third_person
	var e=InputEventKey.new();e.keycode=KEY_V;e.physical_keycode=KEY_V;e.pressed=true;Input.parse_input_event(e);await frames(3)
	var r=InputEventKey.new();r.keycode=KEY_V;r.physical_keycode=KEY_V;r.pressed=false;Input.parse_input_event(r);await frames(3)
	var cfg=ConfigFile.new();cfg.load("user://settings.cfg")
	check(game.third_person!=before and bool(cfg.get_value("display","third_person",false))==game.third_person,"V switches first / third person and the choice is saved","third_person %s"%game.third_person)
	# Put the player's own settings back.
	game.ui.settings.set_value("display","window",saved_window);game.ui.settings.set_value("display","third_person",saved_view);game.ui.settings.save("user://settings.cfg")
	var fails=results.filter(func(x):return not x.ok)
	print("WINDOW_VIEW_V72 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
