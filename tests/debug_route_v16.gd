extends "res://tests/routes_v16.gd"
func hop(p,target):
    p.jump_queued=true;p.sprint=true
    for i in 85:
        await physics_frame
        var d=Vector2(target.x-p.position.x,target.z-p.position.z);p.wish=d.limit_length(1) if d.length()>.04 else Vector2.ZERO;p.simulate(1./60,true)
        if target.y>.9 and i in [1,5,10,15,20,30]:
            print("FRAME ",i," ",p.position," ",p.velocity)
            for j in p.get_slide_collision_count():print(p.get_slide_collision(j).get_collider().get_path())
    print("LAND ",p.position)
func run():
    Engine.physics_ticks_per_second=240;Engine.time_scale=4
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27968;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=5
    game.load_map("奶蛙洗浴中心");game.party.map_changed();game.party.reset()
    var p=game.local_player();p.carry_kind=2
    for r in game.party.delivery_routes:print(r)
    await path(p,game.party.delivery_routes[4])
    quit()
