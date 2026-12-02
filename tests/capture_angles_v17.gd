extends "res://tests/capture_maps_v16.gd"
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27962;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.phase="playing";game.mode=3
    game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    game.local_player().hide();game.camera.fov=72
    game.load_map("电玩城");game.apply_graphics(1);game.arcade.refresh()
    await shot("res://assets/covers/arcade.png",Vector3(1,3.7,23),Vector3(1,3,-6))
    await shot("res://captures/arcade_v17.png",Vector3(1,1.4,23),Vector3(1,3,-6))
    await shot("res://captures/arcade_hockey_v17.png",Vector3(14,5,20),Vector3(2,3.7,10))
    await shot("res://captures/arcade_claw_v17.png",Vector3(6,2,1),Vector3(15,4,4))
    game.load_map("攀登顶峰");game.mode=4;game.party.reset();game.arena_features.refresh();game.elapsed=0;game.arena_features.tick(.016)
    for i in 4:
        var offset=[Vector3(0,3.5,6),Vector3(6,3.5,0),Vector3(0,3.5,-6),Vector3(-6,3.5,0)][i]
        await shot("res://captures/sweeper_angle%d_v17.png"%i,Vector3(-11,7.35,-4)+offset,Vector3(-11,7.35,-4))
    await shot("res://assets/covers/climbing_summit.png",Vector3(17,26,18),Vector3(0,17,-4))
    game.leave_game();game.free();await create_timer(.4).timeout;quit()
