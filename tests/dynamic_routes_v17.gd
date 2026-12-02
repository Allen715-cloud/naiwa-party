extends "res://tests/routes_v17.gd"
func moving_hop(p,point,target_node=null):
    p.jump_queued=true;p.sprint=true
    for i in 85:
        await physics_frame
        game.elapsed+=1./60;game.arena_features.tick(1./60)
        var target=target_node.global_position if target_node else point
        var d=Vector2(target.x-p.position.x,target.z-p.position.z);p.wish=d.limit_length(1) if d.length()>.04 else Vector2.ZERO;p.simulate(1./60,true)
    var target=target_node.global_position if target_node else point
    check(p.is_on_floor() and absf(p.position.y-target.y)<.18 and Vector2(p.position.x-target.x,p.position.z-target.z).length()<.65,"dynamic landing "+str(target)+" actual "+str(p.position))
func run():
    Engine.physics_ticks_per_second=240;Engine.time_scale=4
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27969;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.party.set_process(false)
    game.phase="playing";game.mode=4;game.load_map("攀登顶峰");game.party.reset();game.arena_features.refresh()
    # Check moving landings without unrelated sweepers; their collision and immunity have separate tests.
    game.arena_features.sweepers.clear()
    var p=game.local_player();p.bot=false;p.carry_kind=0
    for ri in 3:
        var points=game.party.tide_routes[ri]
        for i in [10,18,26]:
            var deck=game.room.find_child("PrecisionLanding_%d_%d"%[ri,i],true,false)
            var index=points.find(deck.get_meta("rest_origin",deck.position))
            assert(index>0)
            for time in [0.,1.5,3.,4.5]:
                game.elapsed=time;game.arena_features.tick(.01);p.position=points[index-1]+Vector3.UP*.06;p.wish=Vector2.ZERO;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
                for j in 12:await physics_frame;p.simulate(1./60,true)
                await moving_hop(p,Vector3.ZERO,deck)
                await moving_hop(p,points[index+1])
    FileAccess.open("res://tests/dynamic_routes_v17_report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures}));print("DYNAMIC_V17 ",checks," ",failures)
    game.leave_game();game.free();await create_timer(.3).timeout;quit(1 if failures else 0)
