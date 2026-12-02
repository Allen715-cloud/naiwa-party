extends Node
# V45 奶蛙游乐园 bumper cars. Press E next to a free car to drive it round the rink: W drives
# towards where you look at 2.5x running speed, S backs up, E again gets out. Every hard crash
# (rink wall, another car, a player on foot) counts while someone drives it; the 4th one blows the car up, throwing the
# driver and everyone near it, and the car comes back home a few seconds later.
# The host simulates the cars; peers get them through attractions.state().
const MAX_SPEED=17.5
const REVERSE_SPEED=7.0
const ACCEL=24.0
const TURN_RATE=3.2
const RADIUS=1.25
const HIT_SPEED=3.5
const CRASH_LIMIT=3
const RESPAWN=6.0
const BLAST_RADIUS=7.0
const SEAT=Vector3(-.05,.9,0)   # V125: in front of the new backrest (tools/mapkit_park_v37.py); 奶蛙 is posed from the car's own cushion
var game
var rink:Node3D
var half=Vector2(8.8,6.3)
var cars=[]
var explosions=0
func setup(g):game=g
func refresh(room):
    for car in cars:_release(car,false)
    cars.clear();rink=null
    for n in room.find_children("*","Node3D",true,false):
        if n.has_meta("bumper_rink"):rink=n;break
    if not rink:return
    half=rink.get_meta("rink_half",half)
    for n in rink.get_children():
        if not n.has_meta("bumper_car"):continue
        var home=Vector3(n.position.x,n.position.z,n.rotation.y)
        cars.append({"node":n,"body":n.get_node("Body"),"home":home,"pos":Vector2(home.x,home.y),"yaw":home.z,"vel":Vector2.ZERO,
            "driver":0,"hits":0,"cd":0.0,"dead":0.0,"input":0.0,"look":0.0,"target":Vector3(home.x,home.y,home.z)})
func driving(p)->Dictionary:
    for car in cars:
        if car.driver==p.pid:return car
    return {}
func forward(yaw:float)->Vector2:return Vector2(cos(yaw),-sin(yaw))
func interact(p)->bool:
    if not rink:return false
    var own=driving(p)
    if not own.is_empty():_release(own,true);return true
    var best={};var distance=3.0
    for car in cars:
        if car.driver!=0 or car.dead>0:continue
        var d=Vector2(p.position.x-car.node.global_position.x,p.position.z-car.node.global_position.z).length()
        if d<distance and absf(p.position.y-car.node.global_position.y)<2.5:distance=d;best=car
    if best.is_empty():return false
    best.driver=p.pid;best.input=0.0;best.hits=0 if best.hits>CRASH_LIMIT else best.hits
    p.collision_layer=0;p.collision_mask=0;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
    return true
func before_motion(p,_dt)->bool:
    var car=driving(p)
    if car.is_empty():return false
    car.input=-p.wish.y;car.look=p.look_yaw if p.look_ready else p.yaw
    p.position=car.node.to_global(SEAT);p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.floor_snap_length=0;p.jump_queued=false;p.jump_buffer=0
    return true
func _release(car,place:bool):
    var p=game.players.get(car.driver) if car.driver!=0 else null
    car.driver=0;car.input=0.0
    if not p:return
    p.collision_layer=2;p.collision_mask=3;p.velocity=Vector3.ZERO;p.floor_snap_length=.2
    if place and is_instance_valid(rink):
        # Step out on the side of the car, kept inside the rink walls.
        var side=Vector2(-forward(car.yaw).y,forward(car.yaw).x)
        var spot=car.pos+side*2.3
        if absf(spot.x)>half.x+.6 or absf(spot.y)>half.y+.6:spot=car.pos-side*2.3
        spot=Vector2(clampf(spot.x,-half.x-.6,half.x+.6),clampf(spot.y,-half.y-.6,half.y+.6))
        p.position=rink.to_global(Vector3(spot.x,.15,spot.y))
func _crash(car):
    # Only a driven car counts crashes (V45.1: empty cars never blow up).
    if car.driver==0 or car.cd>0 or car.dead>0:return
    car.cd=.35;car.hits+=1
    var at=car.node.global_position+Vector3.UP
    game.effect.rpc("impact",at,at,car.driver)
    if car.hits>CRASH_LIMIT:_explode(car)
func _explode(car):
    var at=car.node.global_position+Vector3.UP
    explosions+=1
    var p=game.players.get(car.driver) if car.driver!=0 else null
    if p:game.announce(p.nickname+" 的碰碰车撞爆了")
    _release(car,false)
    game.effect.rpc("car_boom",at,at,0)
    for q in game.players.values():
        if not q.alive or q.finished or not driving(q).is_empty():continue
        var d=q.position.distance_to(at)
        if d>BLAST_RADIUS:continue
        var dir=q.position-at;dir.y=0
        if dir.length()<.2:dir=Vector3.FORWARD.rotated(Vector3.UP,game.rng.randf()*TAU)
        var k=1.0-d/BLAST_RADIUS
        game.skills.knockback(q,dir,10.0+14.0*k,0,12.0+5.0*k)
        q.floor_snap_length=0
    car.dead=game.elapsed+RESPAWN;car.vel=Vector2.ZERO;car.input=0.0
    _show(car,false)
func _show(car,alive:bool):
    car.node.visible=alive;car.body.collision_layer=1 if alive else 0
func tick(dt):
    if not rink or not is_instance_valid(rink):return
    if not game.is_host():
        # Peers ease towards the host's last snapshot.
        for car in cars:
            var t:Vector3=car.target
            car.pos=car.pos.lerp(Vector2(t.x,t.y),minf(dt*16,1));car.yaw=lerp_angle(car.yaw,t.z,minf(dt*16,1))
            _place(car)
        return
    for car in cars:
        car.cd=maxf(0,car.cd-dt)
        if car.dead>0:
            if game.elapsed<car.dead:continue
            car.dead=0.0;car.hits=0;car.pos=Vector2(car.home.x,car.home.y);car.yaw=car.home.z;car.vel=Vector2.ZERO;_show(car,true)
        var p=game.players.get(car.driver) if car.driver!=0 else null
        if car.driver!=0 and (not p or not p.alive or p.finished):_release(car,false);p=null
        var fwd=forward(car.yaw)
        if p:
            if car.input>.1:
                # Steer towards the view direction (rink-local), then accelerate along the nose.
                var look=rink.global_basis.inverse()*Vector3.FORWARD.rotated(Vector3.UP,car.look)
                car.yaw=rotate_toward(car.yaw,atan2(-look.z,look.x),TURN_RATE*dt);fwd=forward(car.yaw)
            var desired=fwd*(car.input*MAX_SPEED if car.input>0 else car.input*REVERSE_SPEED)
            car.vel=car.vel.move_toward(desired,ACCEL*dt)
            var lateral=car.vel-fwd*car.vel.dot(fwd);car.vel-=lateral*minf(1,6*dt)
        else:
            car.vel=car.vel.move_toward(Vector2.ZERO,10*dt)
        var pos:Vector2=car.pos+car.vel*dt;var vel:Vector2=car.vel;var impact=0.0
        for axis in [0,1]:
            if absf(pos[axis])>half[axis]:
                impact=maxf(impact,absf(vel[axis]));pos[axis]=signf(pos[axis])*half[axis];vel[axis]=-vel[axis]*.45
        car.pos=pos;car.vel=vel
        if impact>HIT_SPEED:_crash(car)
    for i in cars.size():
        for j in range(i+1,cars.size()):
            var a=cars[i];var b=cars[j]
            if a.dead>0 or b.dead>0:continue
            var delta:Vector2=b.pos-a.pos;var d=delta.length()
            if d>=RADIUS*2 or d<.001:continue
            var n=delta/d;var overlap=RADIUS*2-d
            a.pos-=n*overlap/2;b.pos+=n*overlap/2
            var rel=(a.vel-b.vel).dot(n)
            if rel>0:
                a.vel-=n*rel*.9;b.vel+=n*rel*.9
                if rel>HIT_SPEED:_crash(a);_crash(b)
    for q in game.players.values():
        if not q.alive or q.finished or not driving(q).is_empty():continue
        var l=rink.to_local(q.position)
        if l.y<-.6 or l.y>1.6:continue
        for car in cars:
            if car.dead>0:continue
            var delta=Vector2(l.x,l.z)-car.pos
            if delta.length()>=RADIUS+.55:continue
            var speed=car.vel.length()
            if speed>HIT_SPEED and car.cd<=0:
                var n=delta.normalized() if delta.length()>.01 else forward(car.yaw)
                game.skills.knockback(q,rink.global_basis*Vector3(n.x,0,n.y),9.0+speed*.6,car.driver,7.0)
                car.vel*=.55;_crash(car)
    for car in cars:_place(car)
func _place(car):
    car.node.position=Vector3(car.pos.x,0,car.pos.y);car.node.rotation.y=car.yaw
func state()->Array:
    var out=[]
    for car in cars:out.append([snappedf(car.pos.x,.01),snappedf(car.pos.y,.01),snappedf(car.yaw,.001),car.driver,car.hits,1 if car.dead>0 else 0])
    return out
func apply_state(s:Array):
    for i in mini(s.size(),cars.size()):
        var car=cars[i];var r=s[i]
        car.target=Vector3(float(r[0]),float(r[1]),float(r[2]));car.driver=int(r[3]);car.hits=int(r[4])
        var alive=int(r[5])==0
        if alive!=car.node.visible:
            if alive:car.pos=Vector2(car.target.x,car.target.y);car.yaw=car.target.z
            _show(car,alive)
