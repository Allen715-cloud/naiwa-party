extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(path,pos,target):
    game.camera.position=pos;game.camera.look_at(target)
    for i in 8:await process_frame
    RenderingServer.force_draw()
    root.get_texture().get_image().save_png(path)
    print("SAVED ",path)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27962;game.host_game(3);game.set_process(false);game.set_physics_process(false);game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.phase="playing";game.mode=3
    game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    game.camera.fov=65
    for i in 3:
        var map=game.Maps.NAMES[i+2];var file=game.Maps.FILES[i+2];game.load_map(map);game.apply_graphics(1);game.party.reset();game.party.begin()
        var index=0
        for p in game.players.values():p.position=Vector3(-2+index*1.5,0,12);p.yaw=PI;p.animate(.1,false,true,3,false,0);index+=1
        await shot("res://assets/covers/"+file+".png",Vector3(3,3.2,22),Vector3(-9,2,-5))
        await shot("res://captures/"+file+"_v13.png",Vector3(2,2.8,20),Vector3(-9,1.7,-4))
    game.mode=4;game.party.reset();game.time_left=14;game.duration=90;game.party.tick(.1);game.party.sync_visuals()
    await shot("res://captures/tide_v13.png",Vector3(9,6.8,16),Vector3(-2,3.8,-7))
    game.mode=5;game.party.reset();var p=game.local_player();p.team=0;p.position=Vector3(0,0,14);game.party.packages[0].carrier=p.pid;p.carry_kind=2;game.third_person=false;game.camera.rotation=Vector3.ZERO;game.camera.position=p.position+Vector3.UP*1.35
    p.animate(.1,true,false,5,false,0);game.party.sync_visuals()
    for i in 8:await process_frame
    RenderingServer.force_draw();root.get_texture().get_image().save_png("res://captures/courier_first_person_v13.png")
    game.leave_game();game.free();await process_frame;print("CAPTURE_V13_OK");quit()
