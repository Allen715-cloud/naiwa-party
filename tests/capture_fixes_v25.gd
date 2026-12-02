extends "res://tests/capture_maps_v16.gd"
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28026;game.host_game(0);game.set_process(false);game.set_physics_process(false)
    game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    game.local_player().hide();game.camera.fov=72
    game.load_map("曼巴烧烤摊");game.attractions.refresh()
    await shot("res://assets/covers/cat_night_market.png",Vector3(0,3.1,22),Vector3(-4,2,-8))
    var i=0
    for s in game.room.get_node("Furniture").get_children():
        if s.has_node("CounterDisplay"):
            await shot("res://captures/stall_%d_v25.png"%i,s.to_global(Vector3(2.2,3.4,2.7)),s.to_global(Vector3(0,1.65,0)));i+=1
    for id in ["frog_bathhouse","night_cafe"]:
        game.load_map("奶蛙洗浴中心" if id=="frog_bathhouse" else "通宵网吧")
        await shot("res://assets/covers/"+id+".png",Vector3(1,4.3,19),Vector3(9,1.5,-11))
    game.load_map("攀登顶峰");game.mode=4;game.arena_features.refresh();game.elapsed=1.4;game.arena_features.tick(.016)
    await shot("res://assets/covers/climbing_summit.png",Vector3(17,26,18),Vector3(0,17,-4))
    game.party.reset();game.party.begin();game.time_left=game.duration-8;game.party.tick(.016);game.ui.show_phase("playing");game.ui.refresh()
    await shot("res://captures/tide_hud_v25.png",Vector3(7,5,15),Vector3(0,4,0))
    game.free();await create_timer(.3).timeout;print("FIXES_CAPTURE_OK");quit()
