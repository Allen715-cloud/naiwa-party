extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(file,pos,target):
    game.camera.position=pos;game.camera.look_at(target)
    for i in 6:await process_frame
    RenderingServer.force_draw();root.get_texture().get_image().save_png(file)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27970;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.party.set_process(false);game.arena_features.set_process(false)
    game.phase="playing";game.mode=3;game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.guardian.hide();game.lamp.hide()
    for n in game.redlight_props:n.hide()
    var p=game.local_player();p.hide();game.camera.fov=68
    await shot("res://assets/covers/xiaobai_living_room.png",Vector3(12,7,19),Vector3(-3,2,-6))
    game.load_map("奶蛙游乐园");await shot("res://assets/covers/naifrog_park.png",Vector3(16,8,21),Vector3(0,3,-5))
    game.load_map("奶蛙洗浴中心");game.apply_graphics(1);game.arena_features.refresh()
    var water=null
    for n in game.arena_features.pools:
        if n.name=="PoolWater":water=n;break
    var at=water.global_position;p.position=at-Vector3.UP*.25;p.set_character("maodie");p.show();p.yaw=PI;p.animate(.1,false,true,3,false,0)
    game.arena_features.splash(at,true);game.arena_features._process(.15)
    await shot("res://captures/water_splash_v16.png",at+Vector3(2.9,2.1,3.2),at+Vector3.UP*.6)
    p.hide();game.load_map("攀登顶峰");game.mode=4;game.party.reset();game.arena_features.refresh();game.elapsed=2.3;game.arena_features.tick(.01)
    var deck=game.arena_features.sweepers[3].global_position
    await shot("res://captures/moving_obstacles_v16.png",deck+Vector3(8,3,8),deck)
    game.leave_game();game.free();await create_timer(.3).timeout;print("FEATURE_CAPTURE_V16_OK");quit()
