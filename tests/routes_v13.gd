extends SceneTree
var game
var failures=0
var checks=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1;push_error(label)
func hop(p,target):
    p.jump_queued=true;p.sprint=true
    for i in 85:
        await physics_frame
        var d=Vector2(target.x-p.position.x,target.z-p.position.z);p.wish=d.limit_length(1) if d.length()>.04 else Vector2.ZERO;p.simulate(1./60,true)
    check(p.is_on_floor() and absf(p.position.y-target.y)<.18 and Vector2(p.position.x-target.x,p.position.z-target.z).length()<.35,"climb "+str(target)+" landed "+str(p.position))
func run():
    Engine.physics_ticks_per_second=180;Engine.time_scale=3
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27964;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.party.set_process(false);game.phase="playing";game.mode=4
    var p=game.local_player();p.bot=false;p.yaw=0
    for name in game.Maps.NAMES.slice(2):
        game.load_map(name);game.party.reset()
        for x in [-13,13]:
            for side in [-1,1]:
                p.position=Vector3(x,.10,side*20.5);p.wish=Vector2.ZERO;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.laugh_left=0
                for i in 12:await physics_frame;p.simulate(1./60,true)
                for level in 6:await hop(p,Vector3(x,.8*(level+1),side*(18-level*3.1)))
                # Last step can retreat to an independently supported central transfer.
                await hop(p,Vector3(x,4.8,0))
                await hop(p,Vector3(x-signf(x)*3.1,4.8,0))
    FileAccess.open("res://tests/routes_v13_report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures}));print("ROUTES_V13 ",checks," ",failures)
    game.leave_game();game.free();await process_frame;quit(1 if failures else 0)
