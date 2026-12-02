extends "res://tests/capture_maps_v16.gd"
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28025;game.host_game(0);game.set_process(false);game.set_physics_process(false)
    game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.phase="playing";game.mode=3
    game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    game.load_map("小白客厅");game.camera.fov=82;game.camera.position=Vector3(1,1.35,4);game.camera.rotation=Vector3.ZERO
    var p=game.local_player();p.position=Vector3(1,0,4);p.grounded=true;p.velocity=Vector3.ZERO
    for id in ["maodie","naifrog"]:
        p.set_character(id)
        for time in [0.0,.26,.50,1.0]:
            p.attack_left=.38*(1-time) if time>0 and time<1 else 0
            p.animate(0,true,false,3,false,0);p.feedback.sync_camera()
            for i in 14:await process_frame
            RenderingServer.force_draw();root.get_texture().get_image().save_png("res://captures/%s_arm_%d_v25.png"%[id,int(time*100)])
    game.free();await create_timer(.2).timeout;print("ARMS_CAPTURE_OK");quit()
