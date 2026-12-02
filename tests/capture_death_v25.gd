extends "res://tests/capture_maps_v16.gd"
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28030;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.vfx.set_process(false)
    game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide()
    for n in game.redlight_props:n.hide()
    game.load_map("曼巴烧烤摊");game.camera.fov=72
    var p=game.local_player();p.position=Vector3(0,0,20);p.hide();p.set_character("naifrog");p.death_origin=p.position;p.death_version+=1
    game.vfx.death(p,"hit")
    for i in 9:game.vfx._process(1./60)
    await shot("res://captures/death_burst_v25.png",Vector3(1.7,1.8,23),Vector3(0,.85,20))
    for i in 111:game.vfx._process(1./60)
    await shot("res://captures/death_fall_v25.png",Vector3(1.7,1.4,22),Vector3(0,.1,20))
    for i in 480:game.vfx._process(1./60)
    await shot("res://captures/death_residue_v25.png",Vector3(1.7,1.4,22),Vector3(0,.1,20))
    game.free();await create_timer(.3).timeout;print("DEATH_CAPTURE_OK");quit()
