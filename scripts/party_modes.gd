extends Node3D
const Rules=preload("res://scripts/rules.gd")
var game
var hats={}
var held={}
var packages={}
var totals=[0,0,0,0]
var team_count=1
var destination=Vector3.ZERO
var destination_index=-1
var delivery_routes=[]
var tide_routes=[]  # the summit course (layout route kind "tide"), also the bots' way up
var switched=false
# V69 冲冲榜 (mode 4, was 涨潮): race up the summit course; finishing order scores like 木头人.
var race_finish_y=INF
var race_ranks={}
var race_step={}
var race_watch={}
var station_points=[]
var route_platforms={}  # route index -> the blinking tile under that course point
# V73: route index -> {kind slide / swing / spin, node, local}: course points on something that moves (rafts,
# bobbing pillars, drifting rocks, the swing, the spinning discs), so bots can tell where that point is (or will be).
var route_movers={}
var peak_centre=Vector3.ZERO
const SEA_DROP=-.7  # V75: feet this far down (the sea is -.32, its bed -1.2) = in the sea: back to the beach start
var station_heights=[]
var finish_arch:Node3D
var platforms={}
var platform_state={}
var platform_origins={}
var sinking={}
var props={}
var visual_root:Node3D
var receiver:Node3D
var hazards=[]
var hazard_strips=[]
var material_cache={}
var last_map=""
var bot_route={}
var hazard_next={}
var settled=false
var venue_open=false
var venue_gate:Node3D
var venue_switch:Node3D
var gate_origin=Vector3.ZERO
var last_interaction=-10.0
var gate_height=0.0
# V47 玻璃桥: panes by "row_side"; fragile panes are known only to the host, broken ones to everyone.
var bridge:Node3D
var panes={}
var fragile={}
var broken={}
var proven={}
var bot_choice={}
var bridge_timer:Label3D
var bridge_count:Label3D
var ice  # V55 除除冰 (scripts/ice_mode.gd)
var depot  # V57 速递 on its own map (scripts/depot.gd)
var shrine  # V58 木头人 on its own map (scripts/shrine.gd)
var dark  # V89 mode 9, the dark (scripts/dark_mode.gd)
var rally  # V108 mode 10 车车爆 (scripts/rally_mode.gd)

func _ready():
    game=get_parent();visual_root=Node3D.new();add_child(visual_root)
    ice=preload("res://scripts/ice_mode.gd").new();add_child(ice);ice.setup(game)
    depot=preload("res://scripts/depot.gd").new();add_child(depot);depot.setup(game)
    shrine=preload("res://scripts/shrine.gd").new();add_child(shrine);shrine.setup(game)
    dark=preload("res://scripts/dark_mode.gd").new();add_child(dark);dark.setup(game)
    rally=preload("res://scripts/rally_mode.gd").new();add_child(rally);rally.setup(game)
func material(color:String,glow=false):
    var key=color+str(glow)
    if material_cache.has(key):return material_cache[key]
    var m=StandardMaterial3D.new();m.albedo_color=Color(color);m.roughness=.65
    if glow:m.emission_enabled=true;m.emission=Color(color);m.emission_energy_multiplier=.6
    material_cache[key]=m;return m
func mesh_box(parent,pos,size,color):
    var n=MeshInstance3D.new();var mesh=BoxMesh.new();mesh.size=size;n.mesh=mesh;n.position=pos;n.material_override=material(color);parent.add_child(n);return n
func map_changed():
    for id in platforms:
        if is_instance_valid(platforms[id]):platforms[id].position=platform_origins[id]
    platforms.clear();platform_state.clear();platform_origins.clear();sinking.clear();hazards.clear();hazard_strips.clear();bot_route.clear();last_map=game.map_name
    for n in game.room.find_children("*","Node3D",true,false):
        if n.get_meta("platform_kind","") in ["float","sink"]:
            var key=str(game.room.get_path_to(n));platforms[key]=n;platform_origins[key]=n.position;sinking[key]=0.0
        if n.has_meta("hazard"):hazards.append(n)
        if n.has_meta("hazard_strip"):hazard_strips.append(n)
    venue_gate=game.room.find_child("VenueGate",true,false);venue_switch=game.room.find_child("VenueSwitch",true,false)
    bridge=game.room.find_child("GlassBridge",true,false);panes.clear();broken.clear();fragile.clear();proven.clear()
    if bridge:
        for n in bridge.get_children():
            if n.has_meta("glass_pane"):panes["%d_%d"%[n.get_meta("row"),n.get_meta("side")]]=n
    if is_instance_valid(bridge_timer):bridge_timer.queue_free()
    if is_instance_valid(bridge_count):bridge_count.queue_free()
    var spot=game.room.find_child("BridgeTimer",true,false)
    if spot:
        bridge_timer=Label3D.new();bridge_timer.font_size=150;bridge_timer.pixel_size=.012;bridge_timer.modulate=Color("f4f4f4");bridge_timer.outline_size=0;bridge_timer.position=Vector3(0,-.25,0);spot.add_child(bridge_timer)
        bridge_count=Label3D.new();bridge_count.font_size=60;bridge_count.pixel_size=.012;bridge_count.modulate=Color("3aa0ff");bridge_count.outline_size=0;bridge_count.position=Vector3(0,.95,0);spot.add_child(bridge_count)
    if venue_gate:gate_origin=venue_gate.position;gate_height=gate_origin.y
    ice.map_changed(game.room)
    depot.map_changed(game.room)
    shrine.map_changed(game.room)
    rally.map_changed(game.room)
    delivery_routes.clear();tide_routes.clear()
    for n in game.room.get_node("Gameplay").get_children():
        if n.has_meta("delivery_route") or n.has_meta("tide_route"):
            var points=[]
            for m in n.get_children():points.append(m.global_position)
            if n.has_meta("delivery_route"):delivery_routes.append(points)
            else:tide_routes.append(points)
    race_finish_y=INF;station_heights.clear();station_points.clear()
    var top=-INF
    for points in tide_routes:
        for q in points:top=maxf(top,q.y)
    if top>-INF:race_finish_y=top-.35
    var furniture=game.room.get_node_or_null("Furniture")
    if furniture:
        for n in furniture.get_children():
            if str(n.name).begins_with("Station"):station_heights.append(n.global_position.y);station_points.append([str(n.name),n.global_position])
    station_heights.sort();station_points.sort_custom(func(a,b):return a[0]<b[0])
    station_points=station_points.map(func(e):return e[1])
    route_platforms.clear();route_movers.clear()
    var peak=furniture.get_node_or_null("island_peak") if furniture else null
    peak_centre=peak.global_position if peak else Vector3.ZERO
    if not tide_routes.is_empty():
        # Which course points sit on something that moves or blinks (bots aim at where it is, or will be).
        var space=game.room.get_world_3d().direct_space_state
        for i in tide_routes[0].size():
            var q:Vector3=tide_routes[0][i]
            var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.4,q-Vector3.UP*.6,1))
            var n=hit.get("collider")
            while n!=null and n!=game.room:
                if n.has_meta("blink"):route_platforms[i]=n;break
                if n.has_meta("moving_platform"):route_movers[i]={"kind":"slide","node":n};break
                if n.has_meta("swing_ride"):
                    route_movers[i]={"kind":"swing","node":n,"local":(n.global_transform*Transform3D(Basis.IDENTITY,n.get_meta("pivot"))).affine_inverse()*q};break
                if n.has_meta("carousel"):route_movers[i]={"kind":"spin","node":n,"local":n.global_transform.affine_inverse()*q};break
                n=n.get_parent()
    build_finish_arch()
    # Receivers follow the modular map's authored routes, including the living room
    # and playground. Old hard-coded furniture coordinates no longer override them.
func choose_destination():
    var choices=[]
    for i in delivery_routes.size():
        if i!=destination_index:choices.append(i)
    if choices.is_empty():return
    destination_index=choices[game.rng.randi_range(0,choices.size()-1)]
    destination=delivery_routes[destination_index].back()+Vector3.UP*.035
    bot_route.clear()
func reset():
    if last_map!=game.map_name:map_changed()
    for id in platforms:
        platforms[id].position=platform_origins[id]
    hats.clear();held.clear();race_ranks.clear();race_step.clear();race_watch.clear();packages.clear();platform_state.clear();sinking.clear();hazard_next.clear();bot_route.clear();totals=[0,0,0,0];switched=false;settled=false;venue_open=false
    broken.clear();fragile.clear();proven.clear();bot_choice.clear();ice.reset();dark.reset();rally.reset()
    for key in panes:set_pane(key,true)
    if game.mode==6 and bridge:
        # Pick the trap rows, then the fragile side of each.
        var rows=range(int(bridge.get_meta("rows")))
        shuffle(rows)
        for r in rows.slice(0,Rules.glass_traps(game.players.size(),rows.size())):fragile["%d_%d"%[r,game.rng.randi_range(0,1)]]=true
    for p in game.players.values():held[p.pid]=0.0;p.carry_kind=0
    team_count=Rules.courier_teams(game.players.size())
    destination_index=-1;choose_destination()
    if is_instance_valid(venue_gate):venue_gate.position=gate_origin;gate_height=gate_origin.y
    if game.mode==5 and depot.active:depot.reset_round(packages,team_count)
    elif game.mode==5:
        for i in clampi(game.players.size(),3,8):spawn_package(i)
    elif depot.active:depot.team_count=team_count
    sync_visuals()
func begin():
    ice.begin();dark.begin();rally.begin()
    if game.mode==3:
        var ids=game._active_ids();shuffle(ids)
        for i in mini(ids.size(),Rules.hat_count(ids.size())):hats[ids[i]]=i
func shuffle(a):
    for i in range(a.size()-1,0,-1):
        var j=game.rng.randi_range(0,i);var v=a[i];a[i]=a[j];a[j]=v
func anchor(key:String,fallback:Vector3)->Vector3:
    var n=game.room.find_child(key,true,false);return n.global_position if n else fallback
func spawn_package(id:int):
    var spot=anchor("PackageSpawn"+str(id%8),Vector3(-3.5 if id%2==0 else 3.5,.08,-14+int(id/2)*9))
    packages[id]={"p":spot,"carrier":0,"large":id%3==0,"wait":0.0,"lock":0.0,"last":0}
func removed(id:int):
    ice.removed(id);dark.removed(id);rally.removed(id)
    var hat=hats.get(id,-1);hats.erase(id)
    if hat>=0:
        var choices=[]
        for p in game.players.values():
            if p.pid!=id and p.alive and not p.finished and not hats.has(p.pid):choices.append(p.pid)
        if not choices.is_empty():hats[choices[game.rng.randi_range(0,choices.size()-1)]]=hat
    drop(id)
func on_hit(attacker,victim):
    if game.mode==3 and hats.has(victim.pid) and not hats.has(attacker.pid):
        hats[attacker.pid]=hats[victim.pid];hats.erase(victim.pid)
        game.effect.rpc("win",attacker.position,attacker.position,attacker.pid)
        game._broadcast_snapshot(true)
    if game.mode==5:drop(victim.pid)
func carried(id:int)->int:
    for key in packages:
        if packages[key].carrier==id:return int(key)
    return -1
func drop(id:int):
    var key=carried(id)
    if key<0:return
    var p=game.players.get(id);var pack=packages[key]
    pack.carrier=0;pack.last=id;pack.lock=.55
    if p:
        p.carry_kind=0
        var point=p.position+Vector3.FORWARD.rotated(Vector3.UP,p.yaw)*.85
        var wall=game._ray(p.position+Vector3.UP*.7,point+Vector3.UP*.7,[p.get_rid()])
        if wall:point=p.position
        var floor_hit=game._ray(point+Vector3.UP*.6,point-Vector3.UP*8,[p.get_rid()])
        pack.p=floor_hit.position+Vector3.UP*.02 if floor_hit else p.position
    if depot.active:depot.on_drop(pack)
func interact(p)->bool:
    if game.mode==9 and dark.pickup(p):return true  # V89: an item lying on the ground
    if game.mode==10:return rally.interact(p)  # V108: board / leave your car
    if game.mode!=5 or carried(p.pid)<0:
        if venue_switch and p.position.distance_to(venue_switch.global_position)<2.2:
            if game.elapsed-last_interaction>.5:
                venue_open=not venue_open;last_interaction=game.elapsed;game._broadcast_snapshot(true)
            return true
    if game.mode!=5:return false
    if carried(p.pid)>=0:drop(p.pid);return true
    var nearest=-1;var distance=2.4 if depot.active else 2.0
    for id in packages:
        var item=packages[id]
        if item.carrier!=0 or item.wait>0 or (item.last==p.pid and item.lock>0):continue
        if depot.active:
            # Depot: parcels ride a 45 cm belt and sit on pallets, so reach is measured across and in sight of the eyes.
            var at=depot.visual_point(item);var across=Vector2(p.position.x-at.x,p.position.z-at.z).length()
            if across<distance and depot.can_reach(p,at):nearest=id;distance=across
            continue
        var d=p.position.distance_to(item.p)
        if d>=distance:continue
        if not game._ray(p.position+Vector3.UP*.8,item.p+Vector3.UP*.3,[p.get_rid()]).is_empty():continue
        nearest=id;distance=d
    if nearest<0:return false
    packages[nearest].carrier=p.pid;p.carry_kind=2 if packages[nearest].large else 1
    if depot.active:depot.picked(packages[nearest])
    return true
func tick(dt:float):
    if game.mode==3:
        for id in hats.keys():
            if not game.players.has(id) or not game.players[id].alive:removed(id)
            else:held[id]=float(held.get(id,0))+dt
    elif game.mode==4:race_tick(dt)
    elif game.mode==5:courier_tick(dt)
    elif game.mode==6:glass_tick(dt)
    elif game.mode in [7,8]:ice.tick(dt)
    elif game.mode==9:dark.tick(dt)
    elif game.mode==10:rally.tick(dt)
func set_pane(key,whole:bool):
    var n=panes.get(key)
    if not is_instance_valid(n):return
    n.collision_layer=1 if whole else 0
    for c in n.get_children():
        if c is MeshInstance3D:c.visible=whole
func break_pane(key):
    broken[key]=true;set_pane(key,false)
    var at=panes[key].global_position
    game.effect.rpc("glass_break",at,at,0);game._broadcast_snapshot(true)
func glass_tick(_dt):
    if not bridge:return
    var top=float(bridge.get_meta("top"));var size:Vector3=bridge.get_meta("pane")
    for p in game.players.values():
        if not p.alive or p.finished:continue
        if p.position.y<float(bridge.get_meta("fall_y")):
            game.eliminate(p.pid,p.nickname+" 掉下了玻璃桥","fall");continue
        if p.position.z<float(bridge.get_meta("finish_z")) and p.position.y>top-1.0:
            p.finished=true;game.finish_count+=1;p.score+=Rules.finish_points(game.finish_count,game.players.size(),game.round_number);p.collision_layer=0
            game.announce("%s 第 %d 个走完玻璃桥！"%[p.nickname,game.finish_count]);game.effect.rpc("win",p.position,p.position,p.pid);continue
        if p.velocity.y>.5:continue
        # Whoever lands on a pane tests it: a fragile one shatters, a tempered one is now proven.
        for key in panes:
            if broken.has(key):continue
            var l=panes[key].to_local(p.position)
            if absf(l.x)<size.x*.5+.25 and absf(l.z)<size.z*.5+.25 and l.y>size.y*.5-.2 and l.y<size.y*.5+.4:
                if fragile.has(key):break_pane(key)
                else:proven[key]=true
                break
func race_tick(dt):
    ## Sinking planks still give way under a crowd; whoever reaches the summit plateau finishes, in order.
    for key in platforms:
        var n=platforms[key];var old=n.global_position;var base=platform_origins[key];var size:Vector2=n.get_meta("platform_size");var top:float=n.get_meta("platform_top");var passengers=[]
        if n.get_meta("platform_kind")!="sink":continue
        for p in game.players.values():
            var local=n.to_local(p.position)
            if p.alive and absf(local.x)<size.x*.5+.15 and absf(local.z)<size.y*.5+.15 and absf(local.y-top)<.3 and p.velocity.y<=.1:passengers.append(p)
        var overloaded=passengers.size()>int(n.get_meta("capacity",2))
        sinking[key]=clampf(float(sinking.get(key,0))+dt*(.22 if overloaded else -.055),0,2.0)
        n.position=base-Vector3.UP*sinking[key]
        var motion=n.global_position-old
        for p in passengers:p.position+=motion
        platform_state[key]=n.position
    # The round runs its full time, and whoever is up stays in play: free to look on from the summit, or jump
    # back down. V75 (user): a fall into the sea puts you straight back at the start on the beach (wading back
    # took too long) - once you are in the water past the splash, not a checkpoint, the beginning.
    for p in game.players.values():
        if not p.alive:continue
        if p.position.y<SEA_DROP:
            p.position=game.spawn_at(absi(p.pid)%12,-1)+Vector3.UP*.1;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.target_pos=p.position
            race_step.erase(p.pid);race_watch.erase(p.pid);game._broadcast_snapshot(true)
            continue
        if race_ranks.has(p.pid):continue
        if p.position.y<race_finish_y or not p.grounded:continue
        game.finish_count+=1;race_ranks[p.pid]=game.finish_count
        p.score+=Rules.finish_points(game.finish_count,game.players.size(),game.round_number)
        game.announce("%s 第 %d 个冲上山顶！"%[p.nickname,game.finish_count]);game.effect.rpc("win",p.position,p.position,p.pid)
        game._broadcast_snapshot(true)
    if not race_ranks.is_empty() and game.players.values().all(func(q):return race_ranks.has(q.pid)):game._end_round("所有人都冲上了山顶")
func build_finish_arch():
    ## The finish gate where the summit ramp meets the plateau: two posts, a chequered banner and 终点.
    if is_instance_valid(finish_arch):finish_arch.queue_free()
    finish_arch=null
    if tide_routes.is_empty():return
    var pts:Array=tide_routes[0];var i=1
    while i<pts.size()-1 and pts[i].y<race_finish_y+.3:i+=1
    var at:Vector3=pts[i-1].lerp(pts[i],.5);var ahead=Vector3(pts[i].x-pts[i-1].x,0,pts[i].z-pts[i-1].z).normalized()
    finish_arch=Node3D.new();finish_arch.name="FinishArch";visual_root.add_child(finish_arch)
    finish_arch.global_transform=Transform3D(Basis.looking_at(ahead,Vector3.UP),Vector3(at.x,race_finish_y+.35,at.z))
    for s in [-1,1]:
        var post=MeshInstance3D.new();var c=CylinderMesh.new();c.top_radius=.12;c.bottom_radius=.14;c.height=3.6;post.mesh=c;post.material_override=material("e9e4d8")
        post.position=Vector3(s*1.9,1.8,0);finish_arch.add_child(post)
    for k in 12:
        for row in 2:
            var cell=MeshInstance3D.new();var b=BoxMesh.new();b.size=Vector3(.33,.28,.08);cell.mesh=b
            cell.material_override=material("1d1d1f" if (k+row)%2==0 else "f4f1ea");cell.position=Vector3(-1.815+k*.33,3.16+row*.28,0);finish_arch.add_child(cell)
    for k in 12:
        var tile=MeshInstance3D.new();var t=BoxMesh.new();t.size=Vector3(.32,.02,.32);tile.mesh=t
        tile.material_override=material("1d1d1f" if k%2==0 else "f4f1ea");tile.position=Vector3(-1.76+k*.32,.03,0);finish_arch.add_child(tile)
    for face in [1,-1]:
        var sign=Label3D.new();sign.text="终点";sign.font_size=96;sign.pixel_size=.008;sign.modulate=Color("ffd34d");sign.outline_size=14;sign.double_sided=false
        sign.position=Vector3(0,3.9,.06*face);sign.rotation.y=0.0 if face>0 else PI;finish_arch.add_child(sign)
func courier_tick(dt):
    if depot.active:depot.courier_tick(dt,packages,totals);return
    if not switched and game.time_left<=game.duration*.25:
        switched=true;choose_destination();game.announce("收货点已迁移");game._broadcast_snapshot(true)
    for id in packages:
        var item=packages[id];item.lock=maxf(0,item.lock-dt)
        if item.wait>0:
            item.wait=maxf(0,item.wait-dt)
            if item.wait==0:spawn_package(id)
            continue
        var p=game.players.get(item.carrier)
        if not p or not p.alive:
            if item.carrier!=0:drop(item.carrier)
            continue
        item.p=p.position
        if Vector2(p.position.x-destination.x,p.position.z-destination.z).length()<.8 and absf(p.position.y-destination.y)<.25:
            totals[p.team]+=5 if item.large else 2;p.carry_kind=0;item.carrier=0;item.wait=3.0
            game.effect.rpc("win",destination,destination,p.pid)
    # Short centre route periodically knocks packages loose; long wall routes bypass it.
    if fmod(game.elapsed,7.0)>=5.0:
        for p in game.players.values():
            if not p.alive or game.elapsed<float(hazard_next.get(p.pid,0)):continue
            for h in hazards:
                var d=p.position-h.global_position
                if absf(d.x)<3 and absf(d.z)<1.0 and d.y<.5:
                    drop(p.pid);game.skills.knockback(p,Vector3.RIGHT*(1 if p.position.x>=0 else -1),3.0,0)
                    hazard_next[p.pid]=game.elapsed+2.5;break
func settle():
    if settled:return
    settled=true
    if game.mode in [7,8]:game.result_reason=ice.settle();return
    if game.mode==9:game.result_reason=dark.settle();return
    if game.mode==10:game.result_reason=rally.settle();return
    for p in game.players.values():
        if game.mode==3:p.score+=Rules.held_points(float(held.get(p.pid,0)),game.round_number)
        elif game.mode==5 and p.team>=0:p.score+=int(round(totals[p.team]*Rules.multiplier(game.round_number)))
        elif game.mode==6 and p.alive and not p.finished:game.eliminate(p.pid,p.nickname+" 没能走完玻璃桥")
    game.result_reason={3:"按累计持帽时间计分",4:"%d 人冲上山顶"%game.finish_count,5:"配送积分计入全队",6:"%d 人走完玻璃桥"%game.finish_count}.get(game.mode,"")
func state()->Dictionary:
    return {"hats":hats,"held":held,"race_ranks":race_ranks,"packages":packages,"totals":totals,"teams":team_count,"destination":destination,"destination_index":destination_index,"switched":switched,"platforms":platform_state,"venue_open":venue_open,"gate_height":gate_height,"glass_broken":broken}.merged(ice.state()).merged(dark.state()).merged(rally.state())
func apply_state(s:Dictionary):
    if last_map!=game.map_name:map_changed()
    hats=s.get("hats",{});held=s.get("held",{});race_ranks=s.get("race_ranks",{});packages=s.get("packages",{});totals=s.get("totals",[0,0,0,0]);team_count=s.get("teams",1);destination=s.get("destination",Vector3.ZERO);switched=s.get("switched",false);platform_state=s.get("platforms",{})
    venue_open=s.get("venue_open",false)
    destination_index=s.get("destination_index",-1)
    depot.team_count=team_count
    gate_height=s.get("gate_height",0.0)
    broken=s.get("glass_broken",{})
    ice.apply_state(s);dark.apply_state(s);rally.apply_state(s)
    for key in panes:set_pane(key,not broken.has(key))
    if game.mode!=4:
        for key in platforms:platforms[key].position=platform_origins[key]
    for key in platform_state:
        if platforms.has(key):platforms[key].position=platform_state[key]
    for p in game.players.values():
        var id=carried(p.pid);p.carry_kind=(2 if packages[id].large else 1) if id>=0 else 0
func get_hat(key):
    if props.has(key):return props[key]
    var n=Node3D.new();visual_root.add_child(n)
    for dims in [Vector3(.48,.055,.48),Vector3(.30,.32,.30)]:
        var mesh=MeshInstance3D.new();var shape=CylinderMesh.new();shape.top_radius=dims.x;shape.bottom_radius=dims.x;shape.height=dims.y;mesh.mesh=shape;mesh.position.y=dims.y*.5;mesh.material_override=material("e8c45f");n.add_child(mesh)
    var band=MeshInstance3D.new();var ring=TorusMesh.new();ring.inner_radius=.297;ring.outer_radius=.315;ring.rings=32;ring.ring_segments=8;band.mesh=ring;band.position.y=.09;band.material_override=material("845334");n.add_child(band)
    props[key]=n;return n
func get_package(key,large):
    if props.has(key):return props[key]
    var n=Node3D.new();visual_root.add_child(n);var size=Vector3(1.15,1.05,.9) if large else Vector3(.5,.45,.45)
    mesh_box(n,Vector3(0,size.y*.5,0),size,"b99763")
    for x in [-.24,.24]:mesh_box(n,Vector3(x*size.x,size.y*.5,0),Vector3(.065,size.y+.013,size.z+.018),"dfc9a3")
    mesh_box(n,Vector3(0,size.y*.58,size.z*.5+.01),Vector3(size.x*.38,size.y*.25,.01),"f2e7cd")
    props[key]=n;return n
func sync_visuals():
    for n in props.values():n.hide()
    var active=game.phase in ["playing","loading","results"]
    var pulse=fmod(game.elapsed,7.0)
    for strip in hazard_strips:
        var color="649c96" if game.map_name=="奶蛙洗浴中心" else "bc8154"
        if game.mode==5 and active:color="ec6749" if pulse>=5 else ("e6cb58" if pulse>=4 else "659c7a")
        strip.material_override=material(color,game.mode==5 and active and pulse>=4)
    if game.mode==3 and active:
        for id in hats:
            var p=game.players.get(id)
            if not p or not p.alive:continue
            var n=get_hat("hat"+str(hats[id]));n.global_position=p.position+Vector3.UP*(p.body_height()-(.04 if p.character_id=="naifrog" else .2));n.rotation.y=p.yaw
            n.visible=p.pid!=game.local_id() or not game.rifle_first_person()
    if game.mode==5 and active:
        for id in packages:
            var item=packages[id]
            if item.wait>0:continue
            var n=get_package("pack"+str(id)+str(item.large),item.large);n.show();n.position=depot.visual_point(item) if depot.active else item.p
            if item.carrier!=0 and game.players.has(item.carrier):
                var p=game.players[item.carrier];n.position=p.position+Vector3(0,.85,-.85).rotated(Vector3.UP,p.yaw);n.rotation.y=p.yaw
                if is_instance_valid(p.laugh_pose) and p.laugh_pose.human!=null:n.global_position=p.laugh_pose.human.parcel_point(item.large)   # V124: where the humanoid frog's hands are
                if p.pid==game.local_id() and game.rifle_first_person():
                    n.hide()  # V69: the first-person view hands carry their own parcel (cat_feedback.gd)
            else:n.rotation=Vector3.ZERO
    if is_instance_valid(finish_arch):finish_arch.visible=active and game.mode==4
    if not is_instance_valid(receiver):
        receiver=Node3D.new();visual_root.add_child(receiver)
        var ring=MeshInstance3D.new();var torus=TorusMesh.new();torus.inner_radius=.64;torus.outer_radius=.74;ring.mesh=torus;ring.material_override=material("baf28d",true);receiver.add_child(ring)
        var sign=Label3D.new();sign.text="收货点";sign.position=Vector3(0,2.1,0);sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sign.font_size=50;sign.pixel_size=.012;receiver.add_child(sign)
    receiver.visible=active and game.mode==5 and not depot.active;receiver.position=destination
    if depot.active:depot.ensure_layout()
    if is_instance_valid(bridge_timer):
        var t=int(ceil(game.time_left)) if game.mode==6 and game.phase=="playing" else 0
        bridge_timer.text="%02d:%02d"%[t/60,t%60];bridge_count.text="走完 %d 人"%game.finish_count if game.mode==6 and active else "00:00"
func _process(dt):
    sync_visuals()
    if is_instance_valid(venue_gate):
        var destination_y=gate_origin.y+(3.2 if venue_open else 0)
        var blocked=false
        if not venue_open:
            for p in game.players.values():
                if p.alive and absf(p.position.x-venue_gate.global_position.x)<3.5 and absf(p.position.z-venue_gate.global_position.z)<.7 and p.position.y<3.2:blocked=true;break
        if game.is_host():
            if not blocked:venue_gate.position.y=move_toward(venue_gate.position.y,destination_y,dt*2.0)
            gate_height=venue_gate.position.y
        else:venue_gate.position.y=gate_height
        if game.map_name=="通宵网吧":
            for lamp in game.room.get_node("Lighting").get_children():
                if lamp is OmniLight3D and lamp.position.x<0:lamp.light_energy=.12 if venue_open else 1.4
func hud_text()->String:
    var p=game.local_player()
    if not p:return ""
    if game.mode==3:return "持帽 %.1f 秒"%float(held.get(p.pid,0))+(" · 已戴帽" if hats.has(p.pid) else "")
    if game.mode==4:
        if race_ranks.has(p.pid):return "已冲上山顶 · 第 %d 名"%int(race_ranks[p.pid])
        var done=station_heights.filter(func(y):return y<=p.position.y+.3).size()
        return "第 %d / %d 站 · 已有 %d 人到达山顶"%[done,station_heights.size(),game.finish_count] if not station_heights.is_empty() else ""
    if game.mode in [7,8]:return ice.hud_text()
    if game.mode==9:return dark.hud_text()
    if game.mode==10:return rally.hud_text()
    if game.mode==6 and bridge:
        if p.finished:return "已走完玻璃桥"
        var row=int(floor((float(bridge.get_meta("z0"))+float(bridge.get_meta("pitch"))*.5-p.position.z)/float(bridge.get_meta("pitch"))))
        var rows=int(bridge.get_meta("rows"))
        return "前面有 %d 排玻璃"%rows if row<0 else "第 %d / %d 排"%[mini(row+1,rows),rows]
    if game.mode==5 and depot.active:return depot.hud(p,totals)
    if game.mode==5:
        var lines=[]
        for i in team_count:lines.append("%s %d"%[Rules.TEAM_NAMES[i],totals[i]])
        return "  /  ".join(lines)
    return ""
func bot_target(p):
    if game.mode==9:return dark.bot_target(p)
    if game.mode==3:
        var target=null;var distance=INF
        for other in game.players.values():
            if other==p or not other.alive:continue
            if hats.has(p.pid) or hats.has(other.pid):
                var d=p.position.distance_to(other.position)
                if d<distance:target=other;distance=d
        if target:
            if hats.has(p.pid):return p.position+(p.position-target.position).normalized()*4
            if distance<1.8:p.yaw=atan2(p.position.x-target.position.x,p.position.z-target.position.z);game._action(p.pid,"primary",p.yaw,0)
            return target.position
    if game.mode==5 and depot.active:return depot.bot_target(p,packages,carried(p.pid))
    if game.mode==5:
        if carried(p.pid)>=0:
            if destination_index>=0 and destination_index<delivery_routes.size():return follow_route(p,delivery_routes[destination_index])
            return p.position
        bot_route.erase(p.pid)
        var nearest=Vector3.ZERO;var distance=INF
        for item in packages.values():
            if item.carrier!=0 or item.wait>0:continue
            var d=p.position.distance_to(item.p)
            if d<distance:distance=d;nearest=item.p
        if distance<1.6:interact(p)
        return nearest
    if game.mode==4:
        if not tide_routes.is_empty():return race_bot(p,tide_routes[absi(p.pid)%tide_routes.size()])
    if game.mode==6 and bridge:return glass_bot(p)
    if game.mode in [7,8]:return ice.bot_target(p)
    return p.position
func glass_bot(p)->Vector3:
    # Bots keep their target while airborne, prefer a pane someone already crossed, avoid a broken
    # one and otherwise stay in their column. Straight jumps are walked (the 0.11 s think tick still
    # catches the pane edge); switching column is a sprint jump.
    if not p.grounded and bot_choice.has(p.pid):return bot_choice[p.pid]
    var rows=int(bridge.get_meta("rows"));var pitch=float(bridge.get_meta("pitch"));var z0=float(bridge.get_meta("z0"));var cols=bridge.get_meta("columns")
    var row=int(floor((z0+pitch*.5-p.position.z)/pitch));var next=row+1
    p.sprint=false
    # Past the last row the finish platform counts as one more "row" to jump to.
    if next>rows:return Vector3(0,p.position.y,float(bridge.get_meta("finish_z"))-3.0)
    var here=0 if p.position.x<0 else 1;var side=here
    for c in 2:
        if proven.has("%d_%d"%[next,c]):side=c
    for c in 2:
        if broken.has("%d_%d"%[next,c]):side=1-c
    var target=Vector3(float(cols[side]),p.position.y,z0-next*pitch)
    # Queue behind whoever is still standing on the pane ahead, or still in the air on the way to it,
    # so the pane has been tested before the bot commits.
    for q in game.players.values():
        var ahead=not q.grounded and q.position.z<p.position.z and q.position.z>target.z-1.6 and absf(q.position.x-target.x)<2.0
        if q!=p and q.alive and not q.finished and (ahead or absf(q.position.y-target.y)<1.0 and Vector2(q.position.x-target.x,q.position.z-target.z).length()<1.8):
            bot_choice.erase(p.pid);return p.position
    # On the start platform, line up behind the chosen column first.
    if row<0 and absf(p.position.x-target.x)>.5:return Vector3(target.x,p.position.y,maxf(p.position.z,z0+5.5))
    var diagonal=side!=here and row>=0
    p.sprint=diagonal
    var d=Vector2(target.x-p.position.x,target.z-p.position.z).length()
    if p.grounded and d<(6.3 if diagonal else 4.7):p.jump_queued=true
    bot_choice[p.pid]=target
    return target
func race_bot(p,pts:Array)->Vector3:
    ## V69 冲冲榜 bots: pick the course up from the nearest point (start, or wherever a fall left them), skip
    ## points already passed, jump up steps and over gaps between platforms, nudge themselves when stuck,
    ## and spread out a little so they don't queue on one point.
    if race_ranks.has(p.pid):
        # Up: amble about the summit plateau, clear of where the ramp arrives, a new spot every few seconds.
        var a=absi(p.pid)*2.3+floor(game.elapsed/5.0)*1.7;var end:Vector3=pts.back()
        var inward=Vector3(peak_centre.x-end.x,0,peak_centre.z-end.z).normalized()
        return end+inward*2.5+Vector3(cos(a),0,sin(a))*1.8
    var k=int(race_step.get(p.pid,-1))
    # (1.7: a bobbing pillar can sit 1.3 below where it rests)
    if k<0 or (p.grounded and k>0 and p.position.y<float(pts[k-1].y)-1.7):k=race_reacquire(p,pts);race_watch[p.pid]=[k,game.elapsed]
    for guard in 8:
        if k>=pts.size()-1:break
        var t:Vector3=course_at(k,pts[k],game.elapsed);var n:Vector3=course_at(k+1,pts[k+1],game.elapsed)
        var flat=Vector2(t.x-p.position.x,t.z-p.position.z).length();var flat_next=Vector2(n.x-p.position.x,n.z-p.position.z).length()
        # Only count a point once standing: passing over a narrow plank mid-air must not move the aim beyond it.
        if p.grounded and ((flat<.9 and absf(t.y-p.position.y)<.7) or (flat_next<flat and flat_next<2.5 and absf(n.y-p.position.y)<.7)):k+=1
        else:break
    race_step[p.pid]=k
    var w:Array=race_watch.get(p.pid,[k,game.elapsed])
    if k>int(w[0]):w=[k,game.elapsed]
    race_watch[p.pid]=w
    var stuck=game.elapsed-float(w[1])
    if stuck>9.0:
        k=race_reacquire(p,pts);race_step[p.pid]=k;race_watch[p.pid]=[k,game.elapsed]
    var target:Vector3=pts[k]
    var plat=route_platforms.get(k)
    var mover=route_movers.get(k)
    if mover!=null and is_instance_valid(mover.node):
        # Something that moves (raft, bobbing pillar, swing, spinning disc): walk on it or steer onto it in
        # the air towards where that point is; from the edge, jump only if it will be within reach on
        # landing (no further than at rest, not much higher), else wait at the edge.
        var rest:Vector3=target
        if not p.grounded or riding(p,mover):target=course_at(k,rest,game.elapsed)
        else:
            var flat=Vector2(rest.x-p.position.x,rest.z-p.position.z).length()
            if flat<6.0 and race_gap(p,rest):
                var land:=course_at(k,rest,game.elapsed+.55)
                if Vector2(land.x-p.position.x,land.z-p.position.z).length()<=flat+.5 and land.y<=p.position.y+1.4:
                    p.jump_queued=true;return land
                return p.position
    var d=Vector2(target.x-p.position.x,target.z-p.position.z)
    if is_instance_valid(plat) and plat.has_meta("blink") and p.grounded and d.length()<3.0:
        # A blinking tile: wait at the edge until it is solid with time to spare.
        var v=plat.get_meta("blink");var c=fmod(game.elapsed+float(v[2]),float(v[0]))
        if c>float(v[1])-1.0:return p.position
    if p.grounded:
        # Bots think every 0.11 s (about 0.8 at a sprint), so the gap probe looks up to 1.7 ahead.
        if sweeper_coming(p):p.jump_queued=true
        elif d.length()>.6 and d.length()<6.0 and race_gap(p,target):p.jump_queued=true
        elif target.y>p.position.y+.45 and d.length()<2.2:p.jump_queued=true
        elif stuck>3.0 and fmod(game.elapsed+absi(p.pid)*.37,1.3)<.15:p.jump_queued=true
    if d.length()>2.0:
        var across=Vector3(-d.y,0,d.x).normalized()*(float(absi(p.pid)%3-1)*.35)
        target+=across
    return target
func sweeper_coming(p)->bool:
    ## A sweeper arm that will reach this bot within about a third of a second (its padded bar, swung ahead).
    for n in game.arena_features.sweepers:
        if not is_instance_valid(n) or n.global_position.distance_to(p.position)>7.0:continue
        var arm=n.get_node_or_null("Arm");var cs=arm.get_node_or_null("SolidPaddedBar") if arm else null
        if cs==null:continue
        var speed=float(n.get_meta("angular_speed",.62))
        for lead in [.12,.3]:
            var q=PhysicsShapeQueryParameters3D.new();q.shape=cs.shape;q.collision_mask=2
            q.transform=n.global_transform*Transform3D(Basis(Vector3.UP,arm.rotation.y+speed*lead),arm.position)*cs.transform
            for hit in get_world_3d().direct_space_state.intersect_shape(q,8):
                if hit.collider==p:return true
    return false
func course_at(k:int,rest:Vector3,t:float)->Vector3:
    ## Where course point k is at time t (the same motion arena_features / attractions apply).
    var m=route_movers.get(k)
    if m==null or not is_instance_valid(m.node):return rest
    var n:Node3D=m.node
    match m.kind:
        "slide":
            var travel:Vector3=n.get_meta("travel")
            return rest+n.get_parent().global_basis*(travel*sin(t*TAU/float(n.get_meta("period"))+float(n.get_meta("phase"))))
        "swing":
            var angle=float(n.get_meta("amplitude",.45))*sin(TAU*t/float(n.get_meta("period",7.0)))
            return n.global_transform*Transform3D(Basis(Vector3.BACK,angle),n.get_meta("pivot"))*m.local
        "spin":
            return n.global_transform*Transform3D(Basis(Vector3.UP,t*float(n.get_meta("spin",.30))),Vector3.ZERO)*m.local
    return rest
func riding(p,m)->bool:
    ## Is this bot standing on that moving thing?
    var hit=game._ray(p.position+Vector3.UP*.2,p.position-Vector3.UP*.4,[p.get_rid()])
    return not hit.is_empty() and (hit.collider==m.node or m.node.is_ancestor_of(hit.collider))
func race_reacquire(p,pts:Array)->int:
    ## The nearest course point at about this height (standing level or a step up), else the nearest at all.
    var best=-1;var dist=INF
    for i in pts.size():
        var q:Vector3=pts[i]
        if q.y<p.position.y-.6 or q.y>p.position.y+.8:continue
        var d=Vector2(q.x-p.position.x,q.z-p.position.z).length()-i*.002
        if d<dist:dist=d;best=i
    if best>=0:return best
    for i in pts.size():
        var d=p.position.distance_to(pts[i])
        if d<dist:dist=d;best=i
    return maxi(best,0)
func race_gap(p,target:Vector3)->bool:
    ## Open air (or a long drop) between here and the next point: time to jump.
    var dir=Vector3(target.x-p.position.x,0,target.z-p.position.z).normalized()
    for s in [.6,1.1,1.7]:
        var probe=p.position+dir*s+Vector3.UP*.5
        var hit=game._ray(probe,probe-Vector3.UP*3.0,[p.get_rid()])
        if hit.is_empty() or hit.position.y<minf(p.position.y,target.y)-.7:return true
    return false
func follow_route(p,points):
    var step=int(bot_route.get(p.pid,0));step=clampi(step,0,points.size()-1)
    if step>0 and p.position.y<points[step-1].y-.6:step=0
    var target:Vector3=points[step]
    if Vector2(target.x-p.position.x,target.z-p.position.z).length()<.4 and absf(p.position.y-target.y)<.3 and step<points.size()-1:
        step+=1;target=points[step]
    bot_route[p.pid]=step
    if p.grounded and target.y>p.position.y+.15 and Vector2(target.x-p.position.x,target.z-p.position.z).length()<4:p.jump_queued=true
    return target
func interact_switch_bot(_p):
    venue_open=true
