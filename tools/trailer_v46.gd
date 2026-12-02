extends SceneTree
## 咪哈游 V46 宣传片：每次运行录一个镜头，Godot Movie Maker 同时录下画面和游戏声音。
## godot --path HaqiParty --write-movie shot.avi --fixed-fps 30 --resolution 1920x1080 -s res://tools/trailer_v46.gd -- --shot=park_open
## Bots play the real rules; the director only places actors, nudges timers so the big moment
## lands inside the shot, and flies its own camera. Nothing here changes the shipped game.
const NAMES=["隔壁老耄","奶蛙陪练","手纸守护者","公园常客","哈气练习生","路过甩个锅","真的没在动","夜宵常客","帽子收藏家","快递员","通宵选手","奶蛙本蛙"]
const UP=Vector3.UP
var game
var shot="park_open"
var t=0.0
var length=8.0
var cam:Callable
var cam_pos=Vector3.ZERO
var cam_look=Vector3.ZERO
var cam_ready=false
var events=[]
var hooks=[]
var actors={}
var tide_speed=0.0
var tv_loud=false
var show_tags=false

class Director extends Node:
	var on_frame:Callable
	func _process(dt):on_frame.call(dt)

func _initialize():run.call_deferred()
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):shot=a.get_slice("=",1)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	if not has_method("shot_"+shot):
		push_error("unknown shot "+shot);quit(1);return
	call("shot_"+shot)
	events.sort_custom(func(a,b):return a[0]<b[0])
	# Runs after main.gd's _process, so the director's camera and hidden name tags win.
	var d=Director.new();d.process_priority=1000;d.on_frame=frame;root.add_child(d)
	print("TRAILER_SHOT ",shot," length=",length)

func setup(map:String,mode:int,characters:Array):
	game=load("res://main.tscn").instantiate();root.add_child(game)
	game.port=28700;game.apply_graphics(2);game.step_volume=.5
	game.host_game(0);game._remove_player(1)
	for i in characters.size():game._add_player(-(i+1),NAMES[i],true,characters[i])
	game.round_modes=[];game.round_maps=[]
	for i in 8:
		game.round_modes.append(mode);game.round_maps.append(map)
	game.round_number=0;game._next_round();game._begin_round()
	game.camera.far=600
func mix(n:int)->Array:
	var out=[]
	for i in n:out.append("naifrog" if i%2==1 else "maodie")
	return out
func players()->Array:return game.players.values()
func at(time:float,f:Callable):events.append([time,f])
func glide(a:Vector3,b:Vector3,u:float)->Vector3:return a.lerp(b,smoothstep(0.0,1.0,clampf(u,0,1)))
func face(from:Vector3,to:Vector3)->float:
	var d=to-from;return atan2(-d.x,-d.z)
func place(p,pos:Vector3,yaw:float):
	p.position=pos;p.target_pos=pos;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.yaw=yaw;p.look_yaw=yaw;p.look_ready=true;p.red_body_yaw=yaw
func act(p,wish:Vector2,yaw:float,extra:Dictionary={}):
	p.bot=false
	var a={"wish":wish,"yaw":yaw,"sprint":true,"crouch":false};a.merge(extra,true);actors[p.pid]=a
func idle(p):act(p,Vector2.ZERO,p.yaw)
func infect(p,seconds:float=4.0):
	if p.laugh_left>0:return
	p.laugh_left=seconds;p.laugh_source=false;p.laugh_version+=1;p.jump_queued=false
func slap(a,b):
	var dir=b.position-a.position;dir.y=0;dir=dir.normalized()
	a.yaw=face(a.position,b.position)
	if actors.has(a.pid):actors[a.pid].yaw=a.yaw
	game.effect("slap",a.position+UP*1.2,b.position+UP*1.2,a.pid)
	game.skills.knockback(b,dir,6.0,a.pid,1.0)
	game.effect("impact",a.position+UP,b.position+UP,b.pid)
func follow(target:Vector3,offset:Vector3,look_up:float,fov:float,rate:float)->Array:
	return [target+offset,target+UP*look_up,fov,rate,true]

func frame(dt):
	if game==null:return
	t+=dt
	while not events.is_empty() and events[0][0]<=t:events.pop_front()[1].call()
	for h in hooks:h.call()
	for id in actors.keys():
		var p=game.players.get(id)
		if p==null or not p.alive:continue
		var a=actors[id]
		if a.has("aim"):a.yaw=face(p.position,a.aim.call())
		# Pads and trampolines sit above the floor: hop onto them like a player would.
		if a.has("jump_at") and Vector2(p.position.x-a.jump_at.x,p.position.z-a.jump_at.z).length()<2.4 and p.grounded:p.jump_queued=true
		p.wish=a.wish;p.yaw=a.yaw;p.look_yaw=a.yaw;p.look_ready=true;p.sprint=a.sprint;p.crouch_wish=a.crouch;p.last_input=game.elapsed
	if not show_tags:
		for p in players():p.tag.visible=false
	game.ui.root.visible=false
	if tide_speed>0 and game.phase=="playing":game.time_left=maxf(1.0,game.time_left-dt*tide_speed)
	if tv_loud and is_instance_valid(game.furniture.video_player):game.furniture.video_player.volume_db=-6.0
	var c:Array=cam.call()
	if c.size()>4 and c[4]:
		# Follow shots: keep a clear line from the subject to the lens (world geometry only).
		var q=PhysicsRayQueryParameters3D.create(c[1],c[0],1)
		var hit=game.get_world_3d().direct_space_state.intersect_ray(q)
		if hit:c[0]=hit.position+(c[1]-hit.position).normalized()*.6
	var rate:float=c[3] if c.size()>3 else 0.0
	if not cam_ready or rate<=0:
		cam_pos=c[0];cam_look=c[1];cam_ready=true
	else:
		var k=1.0-exp(-rate*dt);cam_pos=cam_pos.lerp(c[0],k);cam_look=cam_look.lerp(c[1],k)
	game.camera.fov=c[2]
	game.camera.global_transform=Transform3D(Basis.looking_at(cam_look-cam_pos,UP),cam_pos)
	if t>=length:quit()

# ---------------------------------------------------------------- opening
func shot_park_open():
	setup("奶蛙游乐园",3,mix(12));length=10.5
	cam=func():
		var u=(t-2.0)/8.5
		return [glide(Vector3(2,24,33),Vector3(-6,12,4),u),glide(Vector3(-2,0,-6),Vector3(-15,6,-27.5),u),58.0]

# ---------------------------------------------------------------- characters
func shot_laugh():
	setup("小白客厅",3,["naifrog","maodie","maodie","maodie","maodie"]);length=7.0
	game.party.hats.clear()
	var ps=players();var frog=ps[0]
	place(frog,Vector3(0,.08,19),0.0);idle(frog)
	var spots=[Vector3(-3.8,.08,19.4),Vector3(3.8,.08,19.4),Vector3(-2.6,.08,22.2),Vector3(2.6,.08,22.2)]
	for i in 4:
		place(ps[i+1],spots[i],face(spots[i],frog.position));idle(ps[i+1])
	at(.8,func():game.laughter.start(frog))
	for i in 4:at(1.7+i*.55,func():infect(ps[i+1]))
	cam=func():
		var u=(t-.6)/6.0
		return [glide(Vector3(0,3.0,14.2),Vector3(0,4.0,11.8),u),glide(Vector3(0,2.6,19),Vector3(0,2.0,19.6),u),48.0]

func shot_hiss():
	setup("小白客厅",3,["maodie","maodie","naifrog"]);length=5.0
	game.party.hats.clear()
	var ps=players();var a=ps[0];var b=ps[1]
	place(a,Vector3(-1.4,.08,19),0.0);place(b,Vector3(1.4,.08,19),0.0)
	a.yaw=face(a.position,b.position);b.yaw=face(b.position,a.position)
	act(a,Vector2.ZERO,a.yaw);act(b,Vector2.ZERO,b.yaw)
	place(ps[2],Vector3(0,.08,22.5),0.0);idle(ps[2])
	at(1.0,func():slap(a,b))
	at(2.6,func():slap(b,a))
	cam=func():
		var u=t/5.0
		return [glide(Vector3(.4,2.6,11.2),Vector3(.2,2.4,12.4),u),Vector3(0,1.6,19),50.0]

# ---------------------------------------------------------------- modes
func shot_redlight():
	setup("曼巴烧烤摊",0,mix(12));length=8.0
	var rebel=players()[0]
	for p in players():
		if absf(p.position.x)<absf(rebel.position.x):rebel=p
	at(.05,func():
		game.light_state=0;game.light_timer=3.0
		act(rebel,Vector2(0,-1),0.0))
	at(3.75,func():game.light_timer=2.4)
	cam=func():
		var u=t/8.0
		# Behind the start line, looking down the lane at the guardian.
		return [glide(Vector3(0,4.2,24.8),Vector3(0,4.6,12),u),Vector3(0,2.6,-23),46.0]

func shot_bomb():
	setup("奶蛙洗浴中心",1,mix(12));length=9.5
	var doom=8.2
	var state={"last":Vector3.ZERO}
	at(.05,func():
		var keys=game.bombs.keys()
		for i in range(1,keys.size()):game.bombs.erase(keys[i]))
	hooks.append(func():
		if t<doom:
			for id in game.bombs.keys():game.bombs[id]=maxf(doom-t,.02)
		for id in game.bombs.keys():
			if t<doom+.1 and game.players.has(id):state.last=game.players[id].position)
	cam=func():return follow(state.last,Vector3(3,11,8),1.2,50.0,2.5)

func shot_rifle_rink():
	# 4v4 duel inside the bumper-car rink: open floor and a camera spot already proven.
	setup("奶蛙游乐园",2,mix(8));length=8.0;show_tags=true
	var bumper=game.attractions.bumper
	var ps=players()
	var clock={"next":1.4}
	at(.1,func():
		bumper.refresh(game.room)
		var rink=bumper.rink
		for i in 8:
			var red=i<4;var p=ps[i]
			p.team=0 if red else 1;p.ammo=5
			var spot=rink.to_global(Vector3(-7.0 if red else 7.0,.15,-4.5+(i%4)*3.0))
			place(p,spot,face(spot,rink.global_position))
			var foe=ps[(i+4)%8]
			act(p,Vector2(1 if i%2==0 else -1,0),p.yaw,{"sprint":false,"aim":func():return foe.position if foe.alive else rink.global_position}))
	hooks.append(func():
		# Strafe back and forth, and let one shooter with a clear line fire every ~0.8 s.
		for id in actors:
			if fmod(t+id*.37,2.4)<.03:actors[id].wish=-actors[id].wish
		if t<clock.next:return
		clock.next=t+.8
		var shooters=players().filter(func(p):return p.alive and p.ammo>0 and p.action_cd<=0)
		shooters.shuffle()
		for p in shooters:
			var foes=players().filter(func(q):return q.alive and q.team!=p.team)
			if foes.is_empty():return
			var q=foes[game.rng.randi_range(0,foes.size()-1)]
			var origin=p.position+UP*p.eye_height();var aim=q.position+UP*q.body_height()*.45
			var hit=game._ray(origin,aim,[p.get_rid()])
			if hit.is_empty() or hit.collider!=q:continue
			var d=aim-origin
			game._action(p.pid,"primary",atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()));return)
	cam=func():
		var rink=bumper.rink;var u=t/8.0
		return [rink.to_global(glide(Vector3(0,5,14),Vector3(0,4.2,12),u)),rink.to_global(Vector3(0,1.2,0)),56.0]
func shot_rifle_cafe():rifle_on("通宵网吧")
func shot_rifle_park():rifle_on("奶蛙游乐园")
func shot_rifle():rifle_on("奶蛙洗浴中心")
func rifle_on(map:String):
	setup(map,2,mix(12));length=10.0
	var clock={"next":2.0}
	hooks.append(func():
		if t<clock.next:return
		clock.next=t+.7
		var shooters=players().filter(func(p):return p.alive and p.ammo>0 and p.action_cd<=0)
		shooters.shuffle()
		for p in shooters:
			var best=null;var dist=1000.0
			for q in players():
				if q.alive and q.team!=p.team and p.position.distance_to(q.position)<dist:best=q;dist=p.position.distance_to(q.position)
			if best==null:continue
			var origin=p.position+UP*p.eye_height();var aim=best.position+UP*best.body_height()*.45
			var hit=game._ray(origin,aim,[p.get_rid()])
			if hit.is_empty() or hit.collider!=best:continue
			var d=aim-origin
			game._action(p.pid,"primary",atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()));break)
	var view={}
	var centroids=func()->Array:
		var c=[Vector3.ZERO,Vector3.ZERO];var n=[0,0]
		for p in players():
			if p.alive and p.team>=0:c[p.team]+=p.position;n[p.team]+=1
		for i in 2:c[i]=c[i]/maxf(1,n[i])
		return c
	at(.05,func():
		# Fixed lens from the spawn layout. Indoors: side-on above the desks (the camera
		# never drifts into the ceiling); outdoors: a high aerial clear of canopies.
		var c=centroids.call();var mid=(c[0]+c[1])*.5;var axis=(c[1]-c[0]).normalized();var side=axis.cross(UP).normalized()
		view.cam=mid+UP*18+side*16 if map=="奶蛙游乐园" else mid+side*16+UP*9-axis*3
		print("RIFLE_CAM ",view.cam))
	cam=func():
		var c=centroids.call();var mid=(c[0]+c[1])*.5
		if not view.has("cam"):return [mid+UP*10+Vector3.BACK*10,mid,52.0]
		return [view.cam,mid+UP,58.0,0.0 if t<.4 else 1.5]

func shot_hats():
	setup("电玩城",3,mix(12));length=9.0
	var state={"last":Vector3.ZERO}
	hooks.append(func():
		for id in game.party.hats:
			if int(game.party.hats[id])==0 and game.players.has(id):state.last=game.players[id].position)
	cam=func():return follow(state.last,Vector3(6.5,5,0).rotated(UP,.6+t*.12),1.5,55.0,2.2)

func clear_segment(a:Vector3,b:Vector3)->bool:
	var space=game.get_world_3d().direct_space_state
	var side=(b-a).normalized().cross(UP)
	for off in [Vector3.ZERO,side*1.1,-side*1.1]:
		for h in [.5,1.6,2.8]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a+off+UP*h,b+off+UP*h,1)).is_empty():return false
	for p in [a,b,(a+b)*.5]:
		var down=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+UP*2,p-UP*2,1))
		if down.is_empty() or absf(down.position.y)>.2:return false
	return true
func find_lane(length_needed:float)->Array:
	# The longest clear straight run nearest the middle of the map, for staged chases.
	var hs:Vector2=game.room.get_meta("half_size",Vector2(20,26))
	var best=[];var best_d=INF
	for x in range(-int(hs.x)+3,int(hs.x)-2,2):
		for z in range(-int(hs.y)+3,int(hs.y)-2,2):
			var a=Vector3(x,0,z)
			for d in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
				var b=a+d*length_needed
				if absf(b.x)>hs.x-2 or absf(b.z)>hs.y-2:continue
				var dist=((a+b)*.5).length()
				if dist<best_d and clear_segment(a,b):best=[a,d];best_d=dist
	return best
func lane_camera(start:Vector3,dir:Vector3,span:float)->Vector3:
	# A side-on spot with a clear view of the lane's middle.
	var mid=start+dir*span*.5;var space=game.get_world_3d().direct_space_state
	for h in [5.0,7.5,10.0,13.0]:
		for s in [1.0,-1.0]:
			var c=mid+dir.cross(UP)*s*10.0+UP*h
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(mid+UP*1.5,c,1)).is_empty():return c
	return mid+UP*14.0
func lane_shot(state:Dictionary,focus:Callable)->Callable:
	# Camera slides along the lane with the action, from the clear spot found at setup.
	return func():
		if not state.has("cam"):return [Vector3(0,20,20),Vector3.ZERO,52.0]
		var f:Vector3=focus.call();var mid:Vector3=state.mid;var dir:Vector3=state.dir
		var along=dir*clampf((f-mid).dot(dir),-6,6)*.7
		return [state.cam+along,f+UP*1.3,50.0,0.0 if t<.4 else 2.5]
func shot_bomb_chase():bomb_chase_on("奶蛙洗浴中心",false)
func shot_bomb_cafe():bomb_chase_on("通宵网吧",true)
func bomb_chase_on(map:String,end_on:bool):
	setup(map,1,["naifrog","maodie","maodie","naifrog"]);length=8.0
	var ps=players();var frog=ps[0];var cat=ps[1]
	var state={"doom":INF}
	at(.1,func():
		var lane=find_lane(22.0);print("BOMB_LANE ",lane)
		var start:Vector3=lane[0];var dir:Vector3=lane[1];var yaw=face(start,start+dir)
		state.dir=dir;state.mid=start+dir*11;state.cam=lane_camera(start,dir,22.0)
		# Down the aisle: the lens sits past the lane's far end, facing the chase head-on.
		if end_on:
			var hs:Vector2=game.room.get_meta("half_size",Vector2(20,26));var c=start+dir*24+UP*4.2
			state.cam=Vector3(clampf(c.x,-hs.x+1,hs.x-1),c.y,clampf(c.z,-hs.y+1,hs.y-1))
		game.bombs.clear();game.bombs[frog.pid]=60.0
		place(frog,start+UP*.08,yaw);act(frog,Vector2(0,-1),yaw,{"aim":func():return cat.position})
		place(cat,start+dir*6+UP*.08,yaw);act(cat,Vector2(0,-1),yaw,{"sprint":false})
		for i in 2:
			var spot=start+dir*(15+i*2.5)+dir.cross(UP)*(1.6 if i==0 else -1.6)
			place(ps[i+2],spot+UP*.08,face(spot,start));idle(ps[i+2]))
	hooks.append(func():
		if game.bombs.has(frog.pid) and frog.position.distance_to(cat.position)<1.7 and frog.action_cd<=0:
			game._action(frog.pid,"primary",face(frog.position,cat.position),0)
		if game.bombs.has(cat.pid) and state.doom==INF:
			state.doom=t+1.5;act(frog,Vector2.ZERO,frog.yaw)
		if game.bombs.has(cat.pid):game.bombs[cat.pid]=maxf(state.doom-t,.02)
		if game.bombs.has(frog.pid):game.bombs[frog.pid]=60.0)
	if end_on:
		cam=func():
			if not state.has("cam"):return [Vector3(0,20,20),Vector3.ZERO,52.0]
			return [state.cam,(frog.position+cat.position)*.5+UP*1.3,48.0,0.0 if t<.4 else 3.0]
	else:cam=lane_shot(state,func():return (frog.position+cat.position)*.5)
func shot_courier():
	setup("小白客厅",5,mix(6));length=7.5
	var ps=players();var carrier=ps[0];var chaser=ps[1]
	var state={"hit":false,"dir":Vector3.FORWARD,"yaw":0.0}
	# Collision shapes are queried after the first physics step, so the lane is found in an event.
	at(.1,func():
		var lane=find_lane(20.0)
		print("COURIER_LANE ",lane)
		var start:Vector3=lane[0];var dir:Vector3=lane[1];var yaw=face(start,start+dir)
		state.dir=dir;state.yaw=yaw;state.mid=start+dir*10;state.cam=lane_camera(start,dir,20.0)
		for k in game.party.packages:
			var pack=game.party.packages[k]
			if pack.large and pack.carrier==0:
				pack.carrier=carrier.pid;carrier.carry_kind=2;break
		place(carrier,start+dir*8+UP*.08,yaw);act(carrier,Vector2(0,-1),yaw,{"sprint":false})
		place(chaser,start+UP*.08,yaw);act(chaser,Vector2(0,-1),yaw,{"aim":func():return carrier.position}))
	hooks.append(func():
		if t>.2 and not state.hit and chaser.position.distance_to(carrier.position)<1.7:
			state.hit=true;chaser.action_cd=0
			game._action(chaser.pid,"primary",face(chaser.position,carrier.position),0)
			act(carrier,Vector2.ZERO,state.yaw)
			at(t+.45,func():
				game.party.interact(chaser)
				act(chaser,Vector2(0,-1),state.yaw,{"sprint":false}))
			events.sort_custom(func(a,b):return a[0]<b[0]))
	cam=lane_shot(state,func():return (carrier.position+chaser.position)*.5)

func tide_setup(progress:float):
	setup("攀登顶峰",4,mix(12))
	game.time_left=game.duration*(1-progress)
	var routes=game.party.tide_routes
	var ps=players()
	for i in ps.size():
		var route=routes[i%routes.size()];var want=game.party.tide_target(progress)+3.0+i*2.4;var step=route.size()-1
		for s in route.size():
			if route[s].y>=want:step=s;break
		var next=route[mini(step+1,route.size()-1)]
		place(ps[i],route[step]+UP*.1,face(route[step],next));game.party.bot_route[ps[i].pid]=mini(step+1,route.size()-1)
func shot_tide_wide():
	tide_setup(.30);length=8.0;tide_speed=5.0
	var statue=game.room.find_child("NaifrogStatue",true,false)
	var c=Vector3(statue.global_position.x,0,statue.global_position.z)
	cam=func():
		var a=.4+t*.09
		return [c+Vector3(cos(a)*58,30+t*1.2,sin(a)*58),c+UP*(20+t*.8),50.0]
func shot_tide_close():
	tide_setup(.22);length=7.0;tide_speed=2.5
	var hero=players()[4]
	cam=func():return follow(hero.position,Vector3(6,3.2,6.5),1.6,55.0,2.0)

# ---------------------------------------------------------------- park set pieces
func park(n:int):
	setup("奶蛙游乐园",3,mix(n));game.party.hats.clear()
func shot_bumper():
	park(8);length=8.5
	var bumper=game.attractions.bumper
	var ps=players()
	at(.1,func():
		bumper.refresh(game.room)
		for i in 4:
			place(ps[i],bumper.cars[i].node.global_position+UP*.1,0.0);bumper.interact(ps[i])
		bumper.cars[0].hits=2;bumper.cars[1].hits=2
		var pair=[1,0,3,2]
		for i in 4:
			var other=bumper.cars[pair[i]].node
			act(ps[i],Vector2(0,-1),0.0,{"aim":func():return other.global_position})
		var spots=[Vector3(0,.15,1.5),Vector3(-2.5,.15,-1),Vector3(2.8,.15,-.5),Vector3(.5,.15,-2.6)]
		for i in 4:
			var spot=bumper.rink.to_global(spots[i]);place(ps[i+4],spot,face(spot,bumper.rink.global_position));idle(ps[i+4]))
	cam=func():
		var rink=bumper.rink
		var u=t/8.5
		return [rink.to_global(glide(Vector3(0,5,14),Vector3(0,4,11.5),u)),rink.to_global(Vector3(0,1,0)),52.0]

func shot_trampoline():
	park(4);length=6.0
	var pads=[Vector3(14,1.1,-30),Vector3(14,1.1,-23.5),Vector3(9,1.1,-27)]
	var ps=players()
	for i in 3:
		var start=pads[i]+Vector3(-3.5,-1.0,2.5)
		place(ps[i],start,face(start,pads[i]));idle(ps[i])
		at(.6+i*.7,func():act(ps[i],Vector2(0,-1),face(ps[i].position,pads[i]),{"sprint":false,"jump_at":pads[i]}))
	cam=func():
		var u=t/6.0
		return [glide(Vector3(20,3.2,-17),Vector3(19,3.6,-18),u),Vector3(11.5,4.5,-27),55.0]

func shot_teacups():
	park(5);length=5.0
	var cups=null
	for n in game.room.find_children("*","Node3D",true,false):
		if n.has_meta("carousel") and str(n.name)=="teacups":cups=n
	var ps=players()
	var c=cups.global_position
	for i in 5:
		var a=TAU*i/5.0;place(ps[i],c+Vector3(cos(a)*3.2,3.0,sin(a)*3.2),a);idle(ps[i])
	cam=func():
		var a=1.1+t*.10
		return [c+Vector3(cos(a)*12,5.5,sin(a)*12),c+UP*1.8,50.0]

func shot_pirate():
	park(4);length=5.0
	var ship=null
	for n in game.room.find_children("*","Node3D",true,false):
		if n.has_meta("swing_ride"):ship=n
	var boat=ship.get_node("Boat")
	var ps=players()
	for i in 4:
		place(ps[i],boat.global_position+ship.global_basis*Vector3((i-1.5)*1.6,3.0,0),0.0);idle(ps[i])
	cam=func():return [ship.to_global(Vector3(0,4.5,16)),ship.to_global(Vector3(0,4,0)),55.0]

func shot_wheel():
	park(6);length=5.0
	cam=func():
		var u=t/5.0
		return [glide(Vector3(-17,2.6,-15.5),Vector3(-16,2.4,-16.5),u),Vector3(-15,7.5,-27.5),60.0]

# ---------------------------------------------------------------- venues
func shot_tv():
	setup("小白客厅",3,["maodie","naifrog"]);length=6.0
	game.party.hats.clear();tv_loud=true
	var ps=players()
	place(ps[0],Vector3(11,.08,-11.6),-PI/2);idle(ps[0])
	place(ps[1],Vector3(11,.08,-8.4),-PI/2);idle(ps[1])
	at(.3,func():
		game.furniture.tv_on=true;game.furniture.update_visuals())
	cam=func():
		var u=t/6.0
		return [glide(Vector3(4.5,4.6,-10),Vector3(6.2,4.2,-10),u),Vector3(17,3.4,-10),50.0]

func shot_arcade_pad():
	setup("电玩城",3,mix(4));length=6.0
	game.party.hats.clear()
	var pad=Vector3(7,.3,16)
	var ps=players()
	for i in 3:
		var start=pad+Vector3((i-1)*1.0,0,6.0+i*2.0)
		place(ps[i],start,0.0);idle(ps[i])
		at(.5+i*.8,func():act(ps[i],Vector2(0,-1),face(ps[i].position,pad),{"jump_at":pad}))
	cam=func():
		var u=t/6.0
		return [glide(Vector3(14,2.4,21),Vector3(14.5,3.2,20),u),glide(Vector3(6,3,13),Vector3(5,6,6),u),58.0]

func shot_fountain():
	setup("奶蛙洗浴中心",3,mix(3));length=5.0
	game.party.hats.clear()
	var f=game.room.find_child("frog_fountain",true,false).global_position
	cam=func():
		var a=.9+t*.12
		return [f+Vector3(cos(a)*9,4.5,sin(a)*9),f+UP*3.5,50.0]

func shot_crouch():
	setup("通宵网吧",3,["maodie","maodie"]);length=6.0
	game.party.hats.clear()
	var ps=players()
	place(ps[0],Vector3(-4.8,.08,-16),PI);place(ps[1],Vector3(-4.8,.08,-18.5),PI)
	idle(ps[0]);idle(ps[1])
	at(.3,func():act(ps[0],Vector2(0,-1),PI,{"crouch":true}))
	at(.9,func():act(ps[1],Vector2(0,-1),PI,{"crouch":true}))
	# From the centre aisle, side-on to the back-to-back desks the cats crawl under.
	cam=func():return [Vector3(-1.2,1.5,-11),Vector3(-4.8,.9,-11),55.0]

func shot_summit_end():
	setup("攀登顶峰",4,["naifrog","maodie"]);length=7.0
	var statue=game.room.find_child("NaifrogStatue",true,false).global_position
	var ps=players()
	place(ps[0],statue+Vector3(2.5,.5,2.5),0.0);idle(ps[0])
	place(ps[1],statue+Vector3(-2.5,.5,2.5),0.0);idle(ps[1])
	at(.8,func():game.laughter.start(ps[0]))
	cam=func():
		var u=t/7.0;var a=.6+t*.07
		return [statue+Vector3(cos(a)*13,lerpf(-1.0,6.0,smoothstep(0,1,u)),sin(a)*13),statue+UP*3.0,52.0]
