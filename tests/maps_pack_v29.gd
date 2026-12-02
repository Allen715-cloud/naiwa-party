extends SceneTree
func _initialize():run.call_deferred()
func run():
    var file="<WORKSPACE_DIR>/咪哈游_Play/咪哈游_v29_pending.pck"
    assert(ProjectSettings.load_resource_pack(file,true))
    var game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28297;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
    for name in game.Maps.NAMES:
        game.load_map(name);assert(game.room.get_meta("art_version",0)==29);game.party.map_changed();game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh()
        assert(game.party.delivery_routes.size()>=2)
        var spawns=[]
        for i in 12:
            var pos=game.room.get_node("Gameplay/BombSpawn%d"%i).global_position
            for other in spawns:assert(other.distance_to(pos)>=.99)
            spawns.append(pos)
            if name=="攀登顶峰":assert(pos.z>20)
        for character in ["maodie","naifrog"]:
            var p=game.local_player();p.set_character(character);p.attack_left=.24;p.animate(0,true,false,3,false,0);p.feedback.sync_camera();game.camera.position=Vector3(0,1.35,20);game.camera.rotation=Vector3.ZERO
            for i in 12:await process_frame
        print("V29_PACK_MAP_OK ",name)
    game.free();await process_frame;print("V29_PACK_OK ",RenderingServer.get_current_rendering_method());quit()
