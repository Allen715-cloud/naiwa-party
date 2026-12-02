extends SceneTree
func _initialize():run.call_deferred()
func run():
    var game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27955;game.selected_character="naifrog";game.host_game(0);game.set_process(false);game.set_physics_process(false)
    var p=game.local_player();print(p.laugh_pose.rests)
    game.leave_game();game.free();await create_timer(.3).timeout;quit()
