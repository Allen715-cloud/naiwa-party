extends SceneTree
var game
func _initialize():run.call_deferred()
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27985;game.host_game(0);game.set_process(false);game.set_physics_process(false)
    game.phase="playing";game.mode=3;game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.local_player().hide();game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    for map in game.Maps.NAMES:
        game.load_map(map);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh()
        game.elapsed=2.;game.attractions.tick(.016);game.camera.position=Vector3(0,3.5,17);game.camera.look_at(Vector3(7,3,-9))
        for i in 18:await process_frame
        RenderingServer.force_draw()
        if map=="奶蛙游乐园":
            var tag="compat" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else "forward"
            root.get_texture().get_image().save_png("<PROJECT_DIR>/captures/pack_park_"+tag+"_v24.png")
        print("PACK_MAP_OK ",map)
    game.leave_game();await process_frame;game.host_game(0);game.phase="playing";game.mode=0;game._process(.016)
    game.leave_game();game.free();await create_timer(.25).timeout;print("V24_PACK_RENDER_OK ",RenderingServer.get_current_rendering_method());quit()
