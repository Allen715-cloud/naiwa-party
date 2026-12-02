extends "res://tests/capture_maps_v16.gd"
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27981;game.host_game(0);game.set_process(false);game.set_physics_process(false)
    game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.phase="playing";game.mode=3;game.round_number=1;game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    game.local_player().hide();game.camera.fov=72
    game.load_map("奶蛙游乐园");game.attractions.refresh();game.elapsed=2.0;game.attractions.tick(.016)
    await shot("res://captures/park_v24.png",Vector3(0,3.5,17),Vector3(7,3,-9))
    await shot("res://assets/covers/park_bomb.png",Vector3(0,4,20),Vector3(5,2.5,-7))
    await shot("res://captures/wheel_v24.png",Vector3(4,3.2,-8),Vector3(12,5,-17))
    await shot("res://captures/slide_v24.png",Vector3(7,2,10),Vector3(11,3,3))
    game.load_map("电玩城");game.attractions.refresh();game.arcade.refresh()
    await shot("res://captures/arcade_pads_v24.png",Vector3(-13,6.8,1),Vector3(-4,4,-7))
    await shot("res://assets/covers/arcade.png",Vector3(1,3.7,23),Vector3(1,3,-6))
    var dance=game.room.find_child("DanceArena",true,false)
    await shot("res://captures/dance_v24.png",dance.to_global(Vector3(5,2,9)),dance.to_global(Vector3(0,3,0)))
    game.load_map("曼巴烧烤摊");game.attractions.refresh()
    await shot("res://assets/covers/cat_night_market.png",Vector3(0,3.1,22),Vector3(-4,2,-8))
    var food=game.room.find_children("*","Node3D",true,false).filter(func(n):return n.scene_file_path.ends_with("grill_food_v24.glb"))[0]
    await shot("res://captures/grill_food_v24.png",food.to_global(Vector3(1,1.2,1.5)),food.global_position)
    var cooler=game.room.find_child("IcedTeaCooler",true,false)
    await shot("res://captures/tea_v24.png",cooler.to_global(Vector3(1.8,1.65,3.8)),cooler.to_global(Vector3(0,1.6,0)))
    game.load_map("通宵网吧");game.attractions.refresh()
    var screens=game.room.find_children("ScreenGlass*","MeshInstance3D",true,false)
    for i in 2:
        var s=screens[i];await shot("res://captures/cafe_screen_%d_v24.png"%i,s.to_global(Vector3(0,.06,1.4)),s.global_position)
    game.load_map("攀登顶峰");game.mode=4;game.arena_features.refresh();game.elapsed=1.4;game.arena_features.tick(.016)
    await shot("res://assets/covers/climbing_summit.png",Vector3(17,26,18),Vector3(0,17,-4))
    await shot("res://captures/sweepers_v24.png",Vector3(14,17,5),Vector3(6,14,-4))
    game.load_map("小白客厅");game.mode=0;game.phase="playing";game.ui.show_phase("playing")
    for state in [0,2]:
        game.light_state=state
        for i in 40:game._process(.016)
        game.ui.refresh();game.local_player().hide()
        await shot("res://captures/guardian_%d_v24.png"%state,Vector3(3,2.2,-16),Vector3(0,3,-23))
    game.leave_game();game.free();await create_timer(.3).timeout;print("CAPTURE_V24_OK");quit()
