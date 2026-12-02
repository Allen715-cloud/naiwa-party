extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1;push_error(label)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.set_process(false);game.set_physics_process(false)
    var capsule=CapsuleShape3D.new();capsule.radius=.38;capsule.height=1.5
    for name in game.Maps.NAMES.slice(2,5):
        game.load_map(name)
        for i in 3:await physics_frame
        var open={};var space=game.get_world_3d().direct_space_state;var q=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.collision_mask=1
        for x in range(-25,26):
            for z in range(-32,33):
                q.transform.origin=Vector3(x*.75,.88,z*.75)
                if space.intersect_shape(q,1).is_empty():open[Vector2i(x,z)]=true
        var start=Vector2i(0,28);var seen={start:true};var queue=[start];var cursor=0
        while cursor<queue.size():
            var at=queue[cursor];cursor+=1
            for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
                var next=at+step
                if open.has(next) and not seen.has(next):seen[next]=true;queue.append(next)
        check(seen.size()>open.size()*.90,name+" dense layout keeps ground circulation connected")
        var reached_finish=false
        for point in seen:
            if point.y<-28:reached_finish=true;break
        check(reached_finish,name+" entrance connects to north end")
        for route in game.party.delivery_routes:
            var p=route[0];var key=Vector2i(roundi(p.x/.75),roundi(p.z/.75));var reachable=false
            for dx in range(-1,2):
                for dz in range(-1,2):
                    if seen.has(key+Vector2i(dx,dz)):reachable=true
            if not reachable:
                for candidate in seen:
                    var world=Vector3(candidate.x*.75,0,candidate.y*.75)
                    if world.distance_to(route[1]*Vector3(1,0,1))<6.0:print("ACCESS_OPTION ",world)
            check(reachable,name+" delivery climb entry remains reachable "+str(p))
        var interrupted=0
        for z in range(-23,24):
            if not open.has(Vector2i(0,z)):interrupted+=1
        check(interrupted>=7,name+" central uninterrupted empty corridor removed: "+str(interrupted))
    FileAccess.open("res://tests/layout_v16_report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures}))
    game.free();await create_timer(.3).timeout;print("LAYOUT_V16 ",checks," ",failures);quit(1 if failures else 0)

