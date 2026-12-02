extends Node3D
# Host-owned contacts/consumption, elapsed-time ride transforms shared by all peers.
var game
var map_id=0
var epoch=-1
var wheels=[]
var carousels=[]
var slides=[]
var swings=[]
var ladders=[]
var pads=[]
var bottles={}
var consumed={}
var drinks={}
var held={}
var flights={}
var launch_until={}
var launches=0
var sliding={}  # pid -> horizontal velocity while on a slide (carried off its end, V76)
# V80: the park's pirate ship, teacups and frog carousel speed up while anyone rides them. Their motion runs on
# an accumulated phase (others still follow game.elapsed): key -> phase / current speed / host's target speed.
const RIDE_BOOST=1.9
const BOOSTED_RIDES=["pirate_ship","teacups","carousel"]
var ride_phase={}
var ride_speed={}
var ride_target={}
# V80 launches (jump pads, trampolines): in the air you steer toward where you push (relative to your view) at
# up to the launch speed (at least a sprint), and can brake or turn back - distance and direction are yours.
const AIR_ACCEL=16.0
const AIR_MIN_SPEED=7.0
var sips=0
var bumper  # V45 drivable bumper cars (scripts/bumper_cars.gd)
var carts  # V77 pushable shopping carts (scripts/shopping_carts.gd)
func _ready():
    game=get_parent()
    bumper=preload("res://scripts/bumper_cars.gd").new();add_child(bumper);bumper.setup(game)
    carts=preload("res://scripts/shopping_carts.gd").new();add_child(carts);carts.setup(game)
func refresh():
    if map_id==game.room.get_instance_id() and epoch==game.round_epoch:return
    map_id=game.room.get_instance_id();epoch=game.round_epoch
    for n in held.values():
        if is_instance_valid(n):n.queue_free()
    held.clear();wheels.clear();carousels.clear();slides.clear();swings.clear();ladders.clear();pads.clear();bottles.clear();consumed.clear();drinks.clear();flights.clear();launch_until.clear();sliding.clear();ride_phase.clear();ride_speed.clear();ride_target.clear()
    var screen_index=0
    for n in game.room.find_children("*","Node3D",true,false):
        if n.has_meta("ferris_wheel"):wheels.append(n)
        if n.has_meta("carousel"):carousels.append(n)
        if n.has_meta("swing_ride"):swings.append(n)
        if n.has_meta("ladder"):ladders.append(n)
        if n.has_meta("sliding_surface"):slides.append(n)
        if n.has_meta("launch_pad"):pads.append(n)
        if n.has_meta("tea_bottle"):bottles[str(game.room.get_path_to(n))]=n
        if n is MeshInstance3D and str(n.name).begins_with("ScreenGlass") and game.map_name=="通宵网吧":
            if screen_index%3!=2:
                var screen=ShaderMaterial.new();screen.shader=load("res://assets/materials/retro_screens_v24.gdshader");screen.set_shader_parameter("style",float(screen_index%2));n.material_override=screen
                var old_line=n.get_parent().get_node_or_null("WindowLine")
                if old_line:
                    for detail in n.get_parent().get_children():
                        if detail is MeshInstance3D and detail.mesh==old_line.mesh:detail.hide()
            screen_index+=1
        if n is Label3D and game.map_name in ["奶蛙游乐园","电玩城"]:n.hide()
    bumper.refresh(game.room);carts.refresh(game.room)
func move_rider(body,new_transform:Transform3D)->int:
    # Query passengers before moving the collider, including when the cabin rises. Returns how many rode.
    var riders=[];var old=body.global_transform
    if game.is_host():
        for p in game.players.values():
            if not p.alive or p.finished or p.velocity.y>1.0:continue
            var ray=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*.16,p.position-Vector3.UP*.28,1)
            var hit=get_world_3d().direct_space_state.intersect_ray(ray)
            if hit and hit.collider==body:riders.append(p)
    body.global_transform=new_transform
    for p in riders:p.position=new_transform*(old.affine_inverse()*p.position)
    return riders.size()
func ride_phase_step(n:Node3D,rate:float,dt:float)->float:
    ## V80: advance a boosted ride's phase at rate x its current speed (easing up to RIDE_BOOST while ridden).
    var key=str(game.room.get_path_to(n))
    var speed=move_toward(float(ride_speed.get(key,1.0)),float(ride_target.get(key,1.0)),dt*.8)
    ride_speed[key]=speed;ride_phase[key]=float(ride_phase.get(key,0.0))+rate*speed*dt
    return ride_phase[key]
func ridden(n:Node3D,count:int):
    if game.is_host():ride_target[str(game.room.get_path_to(n))]=RIDE_BOOST if count>0 else 1.0
func boosted(n:Node3D)->bool:return str(n.get_meta("module_key","")) in BOOSTED_RIDES
func tick(_dt):
    refresh()
    if game.phase!="playing":return
    for w in wheels:
        # V83: the big wheel carries its own size (the legacy wheel: radius 4.1, hub 6, cabin .55 under its pivot)
        var radius=float(w.get_meta("wheel_radius",4.1));var hub=float(w.get_meta("wheel_hub",6.0));var hang=float(w.get_meta("cabin_hang",.55))
        var a=game.elapsed*float(w.get_meta("wheel_speed",.32));w.get_node("Rotor").rotation.z=a
        for cabin in w.get_node("Cabins").get_children():
            var theta=a+float(cabin.get_meta("phase"))
            var local=Vector3(cos(theta)*radius,hub+sin(theta)*radius-hang,0)
            move_rider(cabin,w.global_transform*Transform3D(Basis.IDENTITY,local))
    for c in carousels:
        var body=c.get_node("Deck");var spin=float(c.get_meta("spin",.30))
        var turn=ride_phase_step(c,spin,_dt) if boosted(c) else game.elapsed*spin
        var n=move_rider(body,c.global_transform*Transform3D(Basis(Vector3.UP,turn),Vector3.ZERO))
        if boosted(c):ridden(c,n)
    for s in swings:
        # Pirate ship: a pendulum about the frame's top axle (local z).
        var rate=TAU/float(s.get_meta("period",7.0))
        var angle=float(s.get_meta("amplitude",.45))*sin(ride_phase_step(s,rate,_dt) if boosted(s) else game.elapsed*rate)
        var n=move_rider(s.get_node("Boat"),s.global_transform*Transform3D(Basis(Vector3.BACK,angle),s.get_meta("pivot")))
        if boosted(s):ridden(s,n)
    bumper.tick(_dt);carts.tick(_dt)
    if game.is_host():
        for id in drinks.keys():
            var p=game.players.get(id)
            if not p or not p.alive or p.finished or game.elapsed-float(drinks[id])>=1.8:drinks.erase(id)
func before_motion(p,dt):
    if not game.is_host() or game.phase!="playing" or not p.alive or p.finished:return
    if game.party.rally.before_motion(p,dt):return  # V108: seated in a 车车爆 car
    if bumper.before_motion(p,dt):return
    if carts.before_motion(p,dt):return
    if game.arcade.before_motion(p,dt):return  # V65: carried by the giant claw
    if game.party.ice.freeze(p):return
    game.party.shrine.wade(p)
    if flights.has(p.pid):
        var f=flights[p.pid]
        if game.elapsed-f.start>3.0 or (game.elapsed-f.start>.25 and p.grounded and p.velocity.y<=0):
            flights.erase(p.pid);p.floor_snap_length=.2
        else:
            # V80: steer toward where you push (view-relative) at up to the launch speed (at least a sprint);
            # pull back to brake or turn round; let go and you keep your momentum.
            var input=Vector3(p.wish.x,0,p.wish.y).rotated(Vector3.UP,p.yaw)
            if input.length_squared()>.01:
                var cruise=maxf(float(f.speed),AIR_MIN_SPEED)
                f.h=f.h.move_toward(input.normalized()*cruise*minf(1.0,input.length()),AIR_ACCEL*dt)
            p.velocity.x=f.h.x;p.velocity.z=f.h.z;p.floor_snap_length=0
    for pad in pads:
        var q=pad.to_local(p.position)
        if absf(q.x)<.9 and absf(q.z)<.9 and q.y>-.07 and q.y<.24 and p.velocity.y<1 and game.elapsed>=float(launch_until.get(p.pid,0)):
            var direction=Vector3.FORWARD.rotated(Vector3.UP,p.look_yaw if p.look_ready else p.yaw)
            var speed=float(pad.get_meta("launch_speed",14.0))
            flights[p.pid]={"h":direction*speed,"speed":speed,"start":game.elapsed}
            p.velocity=direction*speed+Vector3.UP*float(pad.get_meta("launch_lift",17.0));p.push=Vector3.ZERO;p.floor_snap_length=0
            p.jump_buffer=0;p.coyote_time=0;launch_until[p.pid]=game.elapsed+1.2;launches+=1
            game.effect.rpc("spring",p.position,p.position,p.pid);break
    # V39 ladders: inside the zone, pushing any direction climbs; letting go slides down slowly.
    for ladder in ladders:
        var hs=ladder.get_meta("ladder_half",null) if is_instance_valid(ladder) else null
        if hs==null:continue  # a zone without its size (seen mid map change in the physics test) is no ladder
        var l=ladder.to_local(p.position);var size:Vector3=Vector3(hs[0],hs[1],hs[2]) if hs is Array else hs
        if absf(l.x)<size.x and absf(l.z)<size.z and l.y>-.2 and l.y<size.y*2:
            if p.wish.length()>.1:p.velocity.y=7.5 if l.y<size.y*2-.9 else 4.0
            else:p.velocity.y=maxf(p.velocity.y,-2.0)
            p.floor_snap_length=0;return
    if p.velocity.y>1:return
    for slide in slides:
        var q=slide.to_local(p.position)
        var hs=slide.get_meta("slide_half",[1.14,3.56])
        if absf(q.x)<float(hs[0]) and absf(q.z)<float(hs[1]) and q.y>.01 and q.y<.42:
            var down=slide.global_basis.z.normalized();var across=slide.global_basis.x.normalized()
            var steer=Vector3(p.wish.x,0,p.wish.y).rotated(Vector3.UP,p.yaw).dot(across)
            p.velocity=down*float(slide.get_meta("slide_speed",7.8))+across*steer*2.0;p.floor_snap_length=.35  # V71: faster bath / park slides
            sliding[p.pid]=Vector3(p.velocity.x,0,p.velocity.z)*float(slide.get_meta("exit_carry",.5))
            return
    if sliding.has(p.pid):
        # V76: shoot off the end with part of the slide's speed (fading like a knock-back) instead of dropping to a
        # walk; a slide that ends over deep water (the bath's) has exit_carry 0 and drops you straight in.
        p.push=sliding[p.pid];sliding.erase(p.pid)
    if not flights.has(p.pid):p.floor_snap_length=.2
func interact(p)->bool:
    refresh()
    if not game.is_host() or game.phase!="playing" or not p.alive or p.finished or p.laugh_left>0 or p.carry_kind>0 or drinks.has(p.pid):return false
    if bumper.interact(p):return true
    if carts.interact(p):return true
    var best="";var distance=1.65
    for key in bottles:
        if consumed.has(key):continue
        var pos=bottles[key].global_position+Vector3.UP*.2
        var d=(p.position+Vector3.UP*1.15).distance_to(pos)
        if d>=distance:continue
        var ray=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*1.15,pos,1)
        if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
        distance=d;best=key
    if best.is_empty():return false
    consumed[best]=true;bottles[best].hide();drinks[p.pid]=game.elapsed;sips+=1
    game.effect.rpc("sip",p.position,p.position,p.pid);return true
func drinking(id)->bool:return drinks.has(id) and game.elapsed-float(drinks[id])<1.8
func drink_blend(id)->float:
    if not drinking(id):return 0.0
    var t=game.elapsed-float(drinks[id])
    return smoothstep(0,.42,t)*(1-smoothstep(1.35,1.8,t))
func _process(_dt):
    refresh()
    for key in bottles:bottles[key].visible=not consumed.has(key)
    for p in game.players.values():
        var active=drinking(p.pid) and p.alive and not p.finished
        if active and not held.has(p.pid):
            var n=load("res://assets/models/iced_tea_v24.glb").instantiate();p.visual.add_child(n);held[p.pid]=n
        if held.has(p.pid):
            var n=held[p.pid]
            if not is_instance_valid(n):held.erase(p.pid);continue
            if not active:n.queue_free();held.erase(p.pid);continue
            var b=drink_blend(p.pid);var frog=p.character_id=="naifrog"
            n.position=Vector3(.21,1.03 if frog else .62,.55).lerp(Vector3(.10,1.72 if frog else 1.12,.61),b)
            n.rotation.x=-1.03*b;n.scale=Vector3.ONE*.75
func state()->Dictionary:
    var rides={}
    for key in ride_phase:rides[key]=[snappedf(float(ride_phase[key]),.001),snappedf(float(ride_speed.get(key,1.0)),.01),float(ride_target.get(key,1.0))]
    return {"consumed":consumed,"drinks":drinks,"launches":launches,"sips":sips,"cars":bumper.state(),"carts":carts.state(),"rides":rides}
func apply_state(s):
    refresh();consumed=s.get("consumed",{}).duplicate();drinks=s.get("drinks",{}).duplicate();launches=int(s.get("launches",0));sips=int(s.get("sips",0))
    var rides=s.get("rides",{})
    for key in rides:
        var r=rides[key];ride_phase[key]=float(r[0]);ride_speed[key]=float(r[1]);ride_target[key]=float(r[2])
    bumper.apply_state(s.get("cars",[]));carts.apply_state(s.get("carts",[]))
