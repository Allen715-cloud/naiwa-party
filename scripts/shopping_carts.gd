extends Node
# V77 小超市 shopping carts. Press E behind a cart (the handle side) to push it: you walk behind the handle and
# look from above it, W pushes toward where you look at 2.5x walking speed (10.75), S pulls it back, E again lets
# go. V78: E anywhere else climbs into the basket (one rider) - someone else can push you about; E climbs out.
# Like the park's bumper cars, every hard crash while someone pushes (shelf, counter, wall, another cart, a player
# on foot) counts, and the 4th blows the cart up, throwing pusher, rider and everyone near; it comes back where
# it was parked a few seconds later. Unlike the bumper rink the store is full of things, so a cart moves by
# sweeping a box (cart + pusher) through the world: it stops at whatever it meets and slides along it.
# The host simulates; peers get attractions.state().
const MAX_SPEED=10.75  # V78: 2.5 x the 4.3 walk (was 2.5 x the run)
const REVERSE_SPEED=5.0
const ACCEL=22.0
const TURN_RATE=3.0
const HIT_SPEED=4.0
const CRASH_LIMIT=3    # the 4th crash explodes (same as the bumper cars)
const RESPAWN=6.0
const BLAST_RADIUS=7.0
const PUSHER=Vector3(-2.9,0,0)   # where the pusher walks, behind the handle (cart local, nose toward +x)
const PUSHER_CAT=Vector3(-3.2,0,0)   # V126: 耄耋 holds nothing - a step further back, clear of the lowered handle (2.2: the frog's hands)
const PUSH_VIEW=Vector3(-2.55,4.9,0)  # the pusher's eye: above the handle (3.7 high), so the road ahead shows
const SEAT=Vector3(.25,1.56,0)   # the rider stands in the basket
const BACK_X=-1.5                # E from behind this (handle side) pushes, from anywhere else climbs in
var game
var carts=[]
var explosions=0
var sweep:BoxShape3D
var sweep_offset=Vector3(-.83,1.68,0)
func setup(g):
	game=g;sweep=BoxShape3D.new();sweep.size=Vector3(5.15,2.65,2.2)
func refresh(room):
	for cart in carts:_release(cart);_dismount(cart)
	carts.clear()
	for n in room.find_children("*","Node3D",true,false):
		if not n.has_meta("shopping_cart"):continue
		var bodies=n.find_children("*","StaticBody3D",true,false)
		carts.append({"node":n,"bodies":bodies,"rids":bodies.map(func(b):return b.get_rid()),"y":n.global_position.y,
			"home":Vector3(n.global_position.x,n.global_position.z,n.rotation.y),"pos":Vector2(n.global_position.x,n.global_position.z),
			"yaw":n.rotation.y,"vel":Vector2.ZERO,"driver":0,"rider":0,"hits":0,"cd":0.0,"dead":0.0,"input":0.0,"look":0.0,"target":Vector3(n.global_position.x,n.global_position.z,n.rotation.y)})
func forward(yaw:float)->Vector2:return Vector2(cos(yaw),-sin(yaw))
func pushing(p)->Dictionary:
	for cart in carts:
		if cart.driver==p.pid:return cart
	return {}
func riding(p)->Dictionary:
	for cart in carts:
		if cart.rider==p.pid:return cart
	return {}
func view_point(p):
	## Where the camera's head goes for this player: above the handle while pushing, else null (the usual eye).
	if p==null:return null
	for cart in carts:
		if cart.driver==p.pid and is_instance_valid(cart.node) and cart.dead==0.0:return cart.node.to_global(PUSH_VIEW)
	return null
func pose(cart,pos:Vector2,yaw:float)->Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw),Vector3(pos.x,cart.y,pos.y))*Transform3D(Basis.IDENTITY,sweep_offset)
func query(cart,xf:Transform3D,mask:=1,shape:Shape3D=null)->PhysicsShapeQueryParameters3D:
	var q=PhysicsShapeQueryParameters3D.new();q.shape=shape if shape else sweep;q.transform=xf;q.collision_mask=mask;q.exclude=cart.rids;return q
func cast(cart,motion:Vector3)->float:
	## How far along `motion` the cart (with its pusher) can move before it touches something (0..1).
	var q=query(cart,pose(cart,cart.pos,cart.yaw));q.motion=motion
	return game.room.get_world_3d().direct_space_state.cast_motion(q)[0]
func blocked(cart,pos:Vector2,yaw:float,inset:=.06)->bool:
	## Would the cart (with its pusher) overlap something at this pose? Inset a little: resting against a shelf
	## after a sweep is touching, not overlapping.
	var b=BoxShape3D.new();b.size=sweep.size-Vector3.ONE*inset*2
	return not game.room.get_world_3d().direct_space_state.intersect_shape(query(cart,pose(cart,pos,yaw),1,b),1).is_empty()
func interact(p)->bool:
	if carts.is_empty():return false
	var own=pushing(p)
	if not own.is_empty():_release(own);return true
	var seat=riding(p)
	if not seat.is_empty():_dismount(seat);return true
	var best={};var distance=3.6
	for cart in carts:
		if cart.dead>0:continue
		var d=Vector2(p.position.x-cart.pos.x,p.position.z-cart.pos.y).length()
		if d<distance and absf(p.position.y-cart.y)<1.5:distance=d;best=cart
	if best.is_empty():return false
	# Behind the handle: push (if nobody is, and there is room); anywhere else: climb in (if the basket is free).
	if best.node.to_local(p.position).x<BACK_X:
		if best.driver!=0 or blocked(best,best.pos,best.yaw):return false
		best.driver=p.pid;best.input=0.0
		p.collision_layer=0;p.collision_mask=1;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
		return true
	if best.rider!=0:return false
	best.rider=p.pid
	p.collision_layer=0;p.collision_mask=0;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
	return true
func _dismount(cart):
	## Out of the basket onto a clear spot beside it (either side, then in front, then behind).
	var p=game.players.get(cart.rider) if cart.rider!=0 else null
	cart.rider=0
	if not p:return
	p.collision_layer=2;p.collision_mask=3;p.velocity=Vector3.ZERO
	if not is_instance_valid(cart.node) or not cart.node.is_inside_tree():return  # the map is going away
	var shape=CapsuleShape3D.new();shape.radius=.5;shape.height=2.6
	for spot in [Vector3(0,0,2.4),Vector3(0,0,-2.4),Vector3(3.0,0,0),Vector3(-4.0,0,0)]:
		var at=cart.node.to_global(spot);at.y=cart.y+.05
		var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*1.4);q.collision_mask=1
		if game.room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():p.position=at;return
	p.position=cart.node.to_global(SEAT)+Vector3.UP*2.2  # boxed in: hop out over the top
func before_motion(p,dt)->bool:
	var seat=riding(p)
	if not seat.is_empty():
		p.position=seat.node.to_global(SEAT);p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.floor_snap_length=0;p.jump_queued=false;p.jump_buffer=0
		return true
	var cart=pushing(p)
	if cart.is_empty():return false
	cart.input=-p.wish.y;cart.look=p.look_yaw if p.look_ready else p.yaw
	# Stand behind the handle; the velocity is the cart's, so the walk cycle and footsteps play.
	var at=cart.node.to_global(PUSHER if p.character_id=="naifrog" else PUSHER_CAT);at.y=cart.y+.05
	p.velocity=Vector3(cart.vel.x,-.1,cart.vel.y);p.position=at-p.velocity*dt;p.push=Vector3.ZERO
	p.floor_snap_length=.2;p.jump_queued=false;p.jump_buffer=0
	return true
func _release(cart):
	var p=game.players.get(cart.driver) if cart.driver!=0 else null
	cart.driver=0;cart.input=0.0
	if p:p.collision_layer=2;p.collision_mask=3;p.velocity=Vector3.ZERO
func _crash(cart):
	if cart.driver==0 or cart.cd>0 or cart.dead>0:return  # only a pushed cart counts crashes
	cart.cd=.35;cart.hits+=1
	var at=cart.node.global_position+Vector3.UP*2.0
	game.effect.rpc("impact",at,at,cart.driver)
	if cart.hits>CRASH_LIMIT:_explode(cart)
func _explode(cart):
	var at=cart.node.global_position+Vector3.UP*1.5
	explosions+=1
	var p=game.players.get(cart.driver) if cart.driver!=0 else null
	if p:game.announce(p.nickname+" 的购物车撞爆了")
	_release(cart);_dismount(cart)  # (the rider is thrown with everyone else)
	game.effect.rpc("car_boom",at,at,0)
	for q in game.players.values():
		if not q.alive or q.finished or not pushing(q).is_empty():continue
		var d=q.position.distance_to(at)
		if d>BLAST_RADIUS:continue
		var dir=q.position-at;dir.y=0
		if dir.length()<.2:dir=Vector3.FORWARD.rotated(Vector3.UP,game.rng.randf()*TAU)
		var k=1.0-d/BLAST_RADIUS
		game.skills.knockback(q,dir,10.0+14.0*k,0,12.0+5.0*k);q.floor_snap_length=0
	cart.dead=game.elapsed+RESPAWN;cart.vel=Vector2.ZERO;cart.input=0.0
	_show(cart,false)
func _show(cart,alive:bool):
	cart.node.visible=alive
	for b in cart.bodies:b.collision_layer=1 if alive else 0
func unstick(cart):
	## Push the cart out of anything it overlaps (a sweep can't start from inside something).
	var space=game.room.get_world_3d().direct_space_state
	for i in 6:
		var info=space.get_rest_info(query(cart,pose(cart,cart.pos,cart.yaw)))
		if info.is_empty():return
		var n:Vector3=info.normal;n.y=0
		if n.length()<.1:n=Vector3(cart.pos.x-info.point.x,0,cart.pos.y-info.point.z)
		n=n.normalized();cart.pos+=Vector2(n.x,n.z)*.06
func move(cart,dt)->float:
	## Sweep the cart along its velocity: stop at what it meets, slide along it axis by axis. Returns the speed
	## it hit something with (0 if nothing).
	var impact=0.0
	var motion=Vector3(cart.vel.x,0,cart.vel.y)*dt
	if motion.length_squared()<1e-8:return 0.0
	var f=cast(cart,motion)
	cart.pos+=Vector2(motion.x,motion.z)*f
	if f>=1.0:return 0.0
	var rest=motion*(1.0-f);var vel:Vector2=cart.vel
	for axis in [0,2]:
		var part=Vector3(rest.x,0,0) if axis==0 else Vector3(0,0,rest.z)
		if absf(part[axis])<1e-5:continue
		var g=cast(cart,part)
		cart.pos+=Vector2(part.x,part.z)*g
		if g<1.0:
			var i=0 if axis==0 else 1
			impact=maxf(impact,absf(vel[i]));vel[i]=-vel[i]*.3   # bounce off what it hit, keep sliding the other way
	cart.vel=vel
	return impact
func tick(dt):
	if carts.is_empty():return
	if not game.is_host():
		for cart in carts:
			var t:Vector3=cart.target
			cart.pos=cart.pos.lerp(Vector2(t.x,t.y),minf(dt*16,1));cart.yaw=lerp_angle(cart.yaw,t.z,minf(dt*16,1))
			_place(cart)
		return
	for cart in carts:
		cart.cd=maxf(0,cart.cd-dt)
		if cart.dead>0:
			if game.elapsed<cart.dead:continue
			cart.dead=0.0;cart.hits=0;cart.pos=Vector2(cart.home.x,cart.home.y);cart.yaw=cart.home.z;cart.vel=Vector2.ZERO;_show(cart,true)
		var p=game.players.get(cart.driver) if cart.driver!=0 else null
		if cart.driver!=0 and (not p or not p.alive or p.finished):_release(cart);p=null
		var r=game.players.get(cart.rider) if cart.rider!=0 else null
		if cart.rider!=0 and (not r or not r.alive or r.finished):_dismount(cart)
		var fwd=forward(cart.yaw)
		if p:
			if absf(cart.input)>.1:
				# Turn toward the view, unless the turn would swing the cart into something.
				var look=Vector3.FORWARD.rotated(Vector3.UP,cart.look)
				var yaw=rotate_toward(cart.yaw,atan2(-look.z,look.x),TURN_RATE*dt)
				if not blocked(cart,cart.pos,yaw,0.0):cart.yaw=yaw;fwd=forward(yaw)
			var desired=fwd*(cart.input*MAX_SPEED if cart.input>0 else cart.input*REVERSE_SPEED)
			cart.vel=cart.vel.move_toward(desired,ACCEL*dt)
			var lateral=cart.vel-fwd*cart.vel.dot(fwd);cart.vel-=lateral*minf(1,6*dt)
		else:
			cart.vel=cart.vel.move_toward(Vector2.ZERO,10*dt)
		if p:unstick(cart)
		var impact=move(cart,dt)
		if impact>HIT_SPEED:_crash(cart)
		_place(cart)
	# Players on foot in the way get bowled over (and it counts as a crash).
	var space=game.room.get_world_3d().direct_space_state
	for cart in carts:
		if cart.dead>0 or cart.driver==0:continue
		var speed=cart.vel.length()
		if speed<=HIT_SPEED or cart.cd>0:continue
		for hit in space.intersect_shape(query(cart,pose(cart,cart.pos,cart.yaw),2),8):
			var q=hit.collider
			if not q is CharacterBody3D or not "pid" in q or q.pid==cart.driver or not q.alive or q.finished:continue
			var n=Vector3(q.position.x-cart.pos.x,0,q.position.z-cart.pos.y).normalized()
			game.skills.knockback(q,n,9.0+speed*.6,cart.driver,7.0)
			cart.vel*=.55;_crash(cart);break
func _place(cart):
	cart.node.global_position=Vector3(cart.pos.x,cart.y,cart.pos.y);cart.node.rotation.y=cart.yaw
func state()->Array:
	var out=[]
	for cart in carts:out.append([snappedf(cart.pos.x,.01),snappedf(cart.pos.y,.01),snappedf(cart.yaw,.001),cart.driver,cart.hits,1 if cart.dead>0 else 0,cart.rider])
	return out
func apply_state(s:Array):
	for i in mini(s.size(),carts.size()):
		var cart=carts[i];var r=s[i]
		cart.target=Vector3(float(r[0]),float(r[1]),float(r[2]));cart.driver=int(r[3]);cart.hits=int(r[4]);cart.rider=int(r[6]) if r.size()>6 else 0
		var alive=int(r[5])==0
		if alive!=cart.node.visible:
			if alive:cart.pos=Vector2(cart.target.x,cart.target.y);cart.yaw=cart.target.z
			_show(cart,alive)
