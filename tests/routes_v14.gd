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
func path(p,points):
    p.position=points[0]+Vector3.UP*.06;p.wish=Vector2.ZERO;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.laugh_left=0;p.yaw=0
    for i in 12:await physics_frame;p.simulate(1./60,true)
    for t in points.slice(1):await hop(p,t)
func run():
    Engine.physics_ticks_per_second=240;Engine.time_scale=4
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27964;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.party.set_process(false);game.phase="playing";game.mode=5
    var p=game.local_player();p.bot=false
    for name in game.Maps.NAMES.slice(0,5):
        game.load_map(name);game.party.map_changed();game.party.reset()
        p.carry_kind=2
        for points in game.party.delivery_routes:
            print("DELIVERY_ROUTE ",name,points)
            await path(p,points)
    game.load_map("攀登顶峰");game.mode=4;game.party.reset();p.carry_kind=0
    for points in game.party.tide_routes:
        print("TIDE_ROUTE ",points)
        await path(p,points)
    # All intermediate crossovers can be reached from both adjacent routes.
    for level in [3,7,11,15]:
        for ri in [0,1]:
            var start=game.party.tide_routes[ri][level+1];var target=Vector3(-5+ri*10,start.y,start.z)
            await path(p,[start,target,game.party.tide_routes[ri+1][level+1]])
    FileAccess.open("res://tests/routes_v14_report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures}));print("ROUTES_V14 ",checks," ",failures)
    game.leave_game();game.free();await create_timer(.4).timeout;quit(1 if failures else 0)
