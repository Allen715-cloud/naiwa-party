extends SceneTree
func _initialize():run.call_deferred()
func run():
    var g=load("res://main.tscn").instantiate();root.add_child(g);g.port=27933;g.host_game(0);g.set_process(false);g.set_physics_process(false);g.phase="playing";g.mode=1
    var p=g.local_player();p.position=Vector3(-14.9,.1,-3.5)
    for i in range(20):await physics_frame;p.simulate(1.0/60,true)
    print("START ",p.position," ground ",p.is_on_floor())
    p.sprint=true;p.jump_queued=true
    for i in range(60):
        await physics_frame
        var d=Vector2(-16.7-p.position.x,-3.5-p.position.z);p.wish=d.limit_length(1);p.simulate(1.0/60,true)
        if i<12 or i%10==0:print(i," ",p.position," vel ",p.velocity," floor ",p.is_on_floor()," slides ",p.get_slide_collision_count())
        for j in p.get_slide_collision_count():
            if i<12:print("HIT ",p.get_slide_collision(j).get_collider().get_path()," ",p.get_slide_collision(j).get_normal())
    g.leave_game();g.queue_free();await create_timer(.2).timeout;quit()
