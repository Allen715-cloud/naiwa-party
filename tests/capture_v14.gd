extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(path,pos,target):
    game.camera.position=pos;game.camera.look_at(target)
    for i in 10:await process_frame
    RenderingServer.force_draw();root.get_texture().get_image().save_png(path)
    print("SAVED ",path)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27962;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.phase="playing";game.mode=3
    game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    game.local_player().hide();game.camera.fov=72
    var views=[[Vector3(1,4,22),Vector3(-6,1.8,-6)],[Vector3(1,4.3,19),Vector3(9,1.5,-11)],[Vector3(0,3.1,22),Vector3(-4,2,-8)],[Vector3(15,8,24),Vector3(-1,7,-5)]]
    for i in 4:
        var file=game.Maps.FILES[i+2];game.load_map(game.Maps.NAMES[i+2]);game.apply_graphics(1);game.party.reset();game.party.begin()
        await shot("res://assets/covers/"+file+".png",views[i][0],views[i][1])
        await shot("res://captures/"+file+"_v14.png",views[i][0],views[i][1])
    game.mode=4;game.party.reset();game.duration=90;game.time_left=25;game.party.tick(.1)
    await shot("res://captures/tide_v14.png",Vector3(17,13.8,15),Vector3(-2,10,-14))
    game.load_map("通宵网吧");game.mode=5;game.party.reset();var p=game.local_player();p.team=0;p.position=Vector3(0,0,14);game.party.packages[0].carrier=p.pid;p.carry_kind=2;game.third_person=false;game.camera.rotation=Vector3.ZERO;game.camera.position=p.position+Vector3.UP*1.35
    p.animate(.1,true,false,5,false,0);game.party.sync_visuals()
    for i in 8:await process_frame
    RenderingServer.force_draw();root.get_texture().get_image().save_png("res://captures/courier_first_person_v14.png")
    game.party.packages[0].carrier=0;p.carry_kind=0
    await shot("res://captures/courier_destination_v14.png",Vector3(10,5,-14),Vector3(16,2.4,-22))
    game.leave_game();game.free();await create_timer(.4).timeout;print("CAPTURE_V14_OK");quit()
