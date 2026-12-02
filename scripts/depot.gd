extends Node3D
## V57 速递 on its own map (快递分拣中心). Owned by party_modes.gd as party.depot.
## Each team delivers into its own box truck at the loading dock: the doors in use open, the trucks are
## painted red / yellow / blue / green (left to right) and a line in the team colour runs on the floor from
## the team's spawn pad into its truck. Small parcels ride the loop conveyor, large ones wait on rack
## pallets and the mezzanines. Forklifts drive along the aisles and knock parcels loose; the freight lift
## goes up and down by itself. Bots navigate a waypoint graph built from the map's nav routes.
const Rules=preload("res://scripts/rules.gd")
# Which of the five doors (x = -32 / -16 / 0 / 16 / 32) each team count uses: symmetric every time.
const DOCKS_FOR={1:[2],2:[1,3],3:[0,2,4],4:[0,1,3,4]}
const PAD_X={1:[0.0],2:[-6.0,6.0],3:[-10.0,0.0,10.0],4:[-13.5,-4.5,4.5,13.5]}
const PAD_Z=40.0
const SLOTS=[Vector3(-1.6,0,-1.4),Vector3(1.6,0,-1.4),Vector3(0,0,1.6),Vector3(-1.6,0,1.6),Vector3(1.6,0,1.6)]
# Truck paint (body) and the brighter colour used for lines, signs and the HUD.
const PAINT=[Color("c8402c"),Color("e0ad22"),Color("2e6bb0"),Color("3f9a4a")]
const DOCK_H=4.8
const BELT_SPEED=3.0
const BELT_TOP=1.82
const LIFT_TOP=10.0
const LIFT_CYCLE=12.0
const FORK_SPEED=5.0
const FORK_PAUSE=1.4
const LARGE_IDS=8
var game
var active=false
var room_id=0
var docks=[]          # {x, frame, door, truck, sign_label}
var team_docks=[]     # dock index for each team
var team_count=1
var layout_key=""
var belt=PackedVector3Array()
var belt_lengths=PackedFloat32Array()
var belt_len=0.0
var infeed_s=0.0
var large_spots=[]
var guides={}         # dock index -> PackedVector3Array
var lift:Node3D
var lift_gates=[]
var forklifts=[]      # {node, a, b, phase, bodies}
var fork_hit={}
var visuals:Node3D
var beacon:Label3D
var nav=[]            # positions
var links={}          # index -> [[j, cost]]
var reach={}          # nodes reachable from the floor graph
var plans={}          # bot pid -> {goal, path, step, at}
var claims={}         # parcel id -> bot pid
var team_mats={}
var hit_cooldown={}
var ex_cache=[]
var belt_centre=Vector3.ZERO
var reach_cache={}
var no_skip={}
var last_goal={}

func setup(owner_game):game=owner_game
func map_changed(room:Node3D):
    room_id=room.get_instance_id();layout_key="";ex_cache=[];belt_centre=Vector3.ZERO;docks.clear();forklifts.clear();lift_gates.clear();large_spots.clear();guides.clear();plans.clear();claims.clear()
    nav.clear();links.clear();reach.clear();lift=null;belt=PackedVector3Array();belt_lengths=PackedFloat32Array();belt_len=0
    if is_instance_valid(visuals):visuals.queue_free()
    visuals=null;beacon=null
    var furniture=room.get_node_or_null("Furniture")
    active=furniture!=null and furniture.has_node("Truck0")
    if not active:return
    for k in 5:
        var frame=furniture.get_node("DockFrame%d"%k)
        docks.append({"x":frame.global_position.x,"frame":frame,"door":furniture.get_node("DockDoor%d"%k),"truck":furniture.get_node("Truck%d"%k),"open":false,"roll":0.0})
    lift=furniture.get_node_or_null("FreightLift")
    for n in ["LiftGateBottom","LiftGateTop"]:
        if furniture.has_node(n):lift_gates.append(furniture.get_node(n))
    var g=room.get_node("Gameplay")
    for i in LARGE_IDS:
        var spot=g.get_node_or_null("LargeSpot%d"%i)
        if spot:large_spots.append(spot.global_position)
    var infeed=g.get_node_or_null("BeltInfeed")
    var nav_routes=[]
    var fork_routes=[]
    for r in g.get_children():
        var pts=PackedVector3Array()
        for m in r.get_children():pts.append(m.global_position)
        if r.has_meta("belt_route"):belt=pts
        for k in 5:
            if r.has_meta("guide%d_route"%k):guides[k]=pts
        for kind in ["navnode","navlink","navoneway","navstairs"]:
            if r.has_meta(kind+"_route"):nav_routes.append([kind,pts])
        if r.has_meta("forklift_route"):fork_routes.append(pts)
    belt_lengths.append(0.0)
    for i in range(1,belt.size()):
        belt_len+=belt[i].distance_to(belt[i-1]);belt_lengths.append(belt_len)
    if infeed:infeed_s=belt_s(infeed.global_position)
    for q in belt:belt_centre+=q/maxf(belt.size(),1)
    for i in fork_routes.size():
        var n=furniture.get_node_or_null("Forklift%d"%i)
        if n:forklifts.append({"node":n,"a":fork_routes[i][0],"b":fork_routes[i][1],"phase":i*3.7})
    build_nav(nav_routes)

# ------------------------------------------------------------------ belt
func belt_point(s:float)->Vector3:
    if belt_len<=0:return Vector3.ZERO
    s=fposmod(s,belt_len)
    for i in range(1,belt.size()):
        if s<=belt_lengths[i]:return belt[i-1].lerp(belt[i],(s-belt_lengths[i-1])/maxf(belt_lengths[i]-belt_lengths[i-1],.001))
    return belt[0]
func belt_s(pos:Vector3)->float:
    var best=INF;var at=0.0
    for i in range(1,belt.size()):
        var a=belt[i-1];var b=belt[i];var ab=Vector2(b.x-a.x,b.z-a.z);var t=clampf(Vector2(pos.x-a.x,pos.z-a.z).dot(ab)/maxf(ab.length_squared(),.001),0,1)
        var q=a.lerp(b,t);var d=Vector2(pos.x-q.x,pos.z-q.z).length()
        if d<best:best=d;at=belt_lengths[i-1]+t*(belt_lengths[i]-belt_lengths[i-1])
    return at
func on_belt(pos:Vector3)->bool:
    if belt_len<=0 or absf(pos.y-BELT_TOP)>.45:return false
    var q=belt_point(belt_s(pos));return Vector2(pos.x-q.x,pos.z-q.z).length()<1.55
func belt_dir(s:float)->Vector3:return (belt_point(s+.3)-belt_point(s-.3)).normalized()

# ------------------------------------------------------------------ docks, trucks, guides
func pads()->Array:
    var xs:Array=PAD_X.get(team_count,[0.0]);var out=[]
    for x in xs:out.append(Vector3(x,0,PAD_Z))
    return out
func spawn_point(team:int,slot:int)->Vector3:
    var list=pads()
    if list.is_empty():return Vector3(0,.08,PAD_Z)
    return list[clampi(team,0,list.size()-1)]+SLOTS[slot%SLOTS.size()]+Vector3(0,.08,0)
func truck_goal(team:int)->Vector3:
    if team<0 or team>=team_docks.size():return Vector3(0,DOCK_H+.05,-41)
    return Vector3(docks[team_docks[team]].x,DOCK_H+.05,-41.0)
func dock_of(team:int)->int:return team_docks[team] if team>=0 and team<team_docks.size() else -1
func in_truck(pos:Vector3,team:int)->bool:
    var k=dock_of(team)
    if k<0:return false
    return absf(pos.x-docks[k].x)<4.5 and pos.z<-36.45 and pos.z>-51.4 and pos.y>DOCK_H-.4 and pos.y<DOCK_H+5.0
func team_mat(team:int,kind:String)->Material:
    var key=kind+str(team)
    if team_mats.has(key):return team_mats[key]
    var c:Color=Rules.TEAM_COLORS[team]
    var m=StandardMaterial3D.new()
    if kind=="paint":
        m.albedo_color=PAINT[team];m.roughness=.4;m.clearcoat_enabled=true;m.clearcoat=.25
    elif kind=="glow":
        m.albedo_color=c;m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=2.2
    elif kind=="line":
        m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color(c,.92);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    elif kind=="pad":
        m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color(c,.30);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    elif kind=="beam":
        m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color(c,.16);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
    team_mats[key]=m;return m
func closed_mat(kind:String)->Material:
    var key="closed_"+kind
    if team_mats.has(key):return team_mats[key]
    var m=StandardMaterial3D.new();m.albedo_color=Color("5a5f63") if kind=="sign" else Color("3a2220");m.roughness=.6
    if kind=="lamp":m.emission_enabled=true;m.emission=Color("b02a1a");m.emission_energy_multiplier=.5
    team_mats[key]=m;return m
func label(parent:Node3D,text:String,pos:Vector3,size:int,color:Color)->Label3D:
    var l=Label3D.new();l.text=text;l.font_size=size;l.pixel_size=.012;l.modulate=color;l.outline_size=8;l.outline_modulate=Color(0,0,0,.6);l.position=pos;parent.add_child(l);return l
func ensure_layout():
    ## Doors, trucks, signs, pads and guide lines for the current team count (host and peers alike).
    if not active:return
    var me=game.local_player();var my_team=me.team if me and game.mode==5 else -1
    var key="%d:%d:%d:%d"%[room_id,team_count,my_team,game.mode]
    if key==layout_key:return
    layout_key=key
    team_docks=DOCKS_FOR.get(clampi(team_count,1,4),[2])
    if is_instance_valid(visuals):visuals.free()
    visuals=Node3D.new();visuals.name="DepotGuides";add_child(visuals);beacon=null
    for k in docks.size():
        var d=docks[k];var team=team_docks.find(k);d.open=team>=0
        d.roll=1.0 if d.open else 0.0
        for c in d.door.get_children():
            if not c is StaticBody3D:c.scale.y=lerpf(1.0,.04,d.roll)
        for b in d.door.find_children("*","StaticBody3D",true,false):b.collision_layer=0 if d.open else 1
        d.truck.visible=d.open
        for m in d.truck.find_children("V33_paint_red","MeshInstance3D",true,false):
            if team>=0:m.material_override=team_mat(team,"paint")
        var lamp=d.frame.find_child("DoorLamp",true,false);var sign=d.frame.find_child("DoorSign",true,false)
        if lamp:lamp.material_override=team_mat(team,"glow") if team>=0 else closed_mat("lamp")
        if sign:
            sign.material_override=team_mat(team,"paint") if team>=0 else closed_mat("sign")
            for c in sign.get_children():c.free()
            label(sign,("%s货车"%Rules.TEAM_NAMES[team]) if team>=0 else "暂停收货",Vector3(0,.25,.09),150 if team>=0 else 110,Color.WHITE)
            label(sign,"%d 号门"%(k+1),Vector3(0,-.85,.09),64,Color(1,1,1,.85))
    var list=pads()
    for team in team_docks.size():
        var k=team_docks[team];var x=docks[k].x;var c:Color=Rules.TEAM_COLORS[team]
        # Receiving zone inside the truck, its name on the front wall and a light (V68: no light beams).
        var zone=MeshInstance3D.new();var zm=BoxMesh.new();zm.size=Vector3(8.8,.03,9.6);zone.mesh=zm;zone.material_override=team_mat(team,"pad");zone.position=Vector3(x,DOCK_H+.03,-41.5);zone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;visuals.add_child(zone)
        var flat=label(visuals,"收货区",Vector3(x,DOCK_H+.06,-40.0),200,c);flat.rotation_degrees.x=-90
        label(visuals,Rules.TEAM_NAMES[team],Vector3(x,DOCK_H+5.2,-46.1),260,c)
        var lamp=OmniLight3D.new();lamp.position=Vector3(x,DOCK_H+7.5,-42);lamp.light_color=c.lerp(Color.WHITE,.55);lamp.light_energy=1.4;lamp.omni_range=11;visuals.add_child(lamp)
        # Spawn pad and the floor line from it into the truck.
        var pad:Vector3=list[team] if team<list.size() else Vector3(0,0,PAD_Z)
        var pm=MeshInstance3D.new();var pb=BoxMesh.new();pb.size=Vector3(6.4,.03,6.4);pm.mesh=pb;pm.material_override=team_mat(team,"pad");pm.position=pad+Vector3.UP*.02;pm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;visuals.add_child(pm)
        var pl=label(visuals,"%s出发"%Rules.TEAM_NAMES[team],pad+Vector3(0,.06,3.9),110,c);pl.rotation_degrees.x=-90
        draw_line(guide_path(team),team)
        if team==my_team:
            # Seen through everything and the same size on screen from anywhere in the hall.
            beacon=label(visuals,"▼ 你的货车",Vector3(x,DOCK_H+17.5,-33.5),96,c);beacon.billboard=BaseMaterial3D.BILLBOARD_ENABLED;beacon.no_depth_test=true;beacon.fixed_size=true;beacon.pixel_size=.0008;beacon.render_priority=10;beacon.outline_size=18
func guide_path(team:int)->PackedVector3Array:
    ## Spawn pad -> north to the team's lane -> along it, up the ramp and into the truck.
    var list=pads();var k=dock_of(team)
    var pad:Vector3=list[team] if team>=0 and team<list.size() else Vector3(0,0,PAD_Z)
    var path=PackedVector3Array([pad])
    if guides.has(k):path.append(Vector3(pad.x,0,guides[k][0].z));path.append_array(guides[k])
    return path
func draw_line(path:PackedVector3Array,team:int):
    var walked=0.0
    for i in range(1,path.size()):
        var a=path[i-1]+Vector3.UP*.035;var b=path[i]+Vector3.UP*.035;var L=a.distance_to(b)
        if L<.05:continue
        var f=(b-a)/L;var side=f.cross(Vector3.UP).normalized();var n=side.cross(f).normalized()
        var seg=MeshInstance3D.new();var bm=BoxMesh.new();bm.size=Vector3(.55,.02,L+.55);seg.mesh=bm;seg.material_override=team_mat(team,"line");seg.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        seg.transform=Transform3D(Basis(n.cross(f),n,f),(a+b)/2);visuals.add_child(seg)
        # Arrow heads every 3.5 units along the way.
        var t=fmod(3.5-fmod(walked,3.5),3.5)
        while t<L:
            var arrow=MeshInstance3D.new();var pr=PrismMesh.new();pr.size=Vector3(1.3,1.1,.02);arrow.mesh=pr;arrow.material_override=team_mat(team,"line");arrow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            arrow.transform=Transform3D(Basis(f.cross(n),f,n),a+f*t+n*.015);visuals.add_child(arrow)
            t+=3.5
        walked+=L

# ------------------------------------------------------------------ moving parts (host and peers)
func lift_height(t:float)->float:
    var u=fposmod(t,LIFT_CYCLE)
    if u<3.0:return 0.0
    if u<6.0:return LIFT_TOP*smoothstep(0,1,(u-3.0)/3.0)
    if u<9.0:return LIFT_TOP
    return LIFT_TOP*(1-smoothstep(0,1,(u-9.0)/3.0))
func fork_pose(f:Dictionary,t:float)->Array:
    var a:Vector3=f.a;var b:Vector3=f.b;var travel=a.distance_to(b)/FORK_SPEED;var cycle=2*(travel+FORK_PAUSE)
    var u=fposmod(t+float(f.phase),cycle);var k=0.0
    if u<travel:k=smoothstep(0,1,u/travel)
    elif u<travel+FORK_PAUSE:k=1.0
    elif u<2*travel+FORK_PAUSE:k=1-smoothstep(0,1,(u-travel-FORK_PAUSE)/travel)
    var moving=(u<travel or (u>=travel+FORK_PAUSE and u<2*travel+FORK_PAUSE))
    return [a.lerp(b,k),moving]
func motion(_dt:float):
    if not active or game.room.get_instance_id()!=room_id:return
    ensure_layout()
    var riders=[]
    if lift:
        var y=lift_height(game.elapsed);var old=lift.position.y
        if game.is_host() and absf(y-old)>.0001:
            for p in game.players.values():
                if not p.alive or p.velocity.y>1.0:continue
                var local=p.position-lift.position
                if absf(local.x)<3.1 and absf(local.z)<3.1 and absf(local.y)<.45:riders.append(p)
        lift.position.y=y
        for p in riders:p.position.y+=y-old
        # Gates: the floor one is down unless the car is at the floor, the top one unless it is up.
        for i in lift_gates.size():
            var shut=(y>.05) if i==0 else (y<LIFT_TOP-.05)
            var gate=lift_gates[i]
            for b in gate.find_children("*","StaticBody3D",true,false):b.collision_layer=1 if shut else 0
            for n in ["GateBar","GateBarLow"]:
                var bar=gate.find_child(n,true,false)
                if bar:bar.position.y=move_toward(bar.position.y,(3.2 if n=="GateBar" else 1.6)+(0.0 if shut else 3.0),_dt*8.0)
    for f in forklifts:
        var pose=fork_pose(f,game.elapsed);var n:Node3D=f.node;var dir:Vector3=(f.b-f.a).normalized()
        n.position=pose[0];n.rotation.y=atan2(-dir.x,-dir.z)
    for d in docks:
        d.roll=move_toward(d.roll,1.0 if d.open else 0.0,_dt*.9)
        for c in d.door.get_children():
            if not c is StaticBody3D:c.scale.y=lerpf(1.0,.04,d.roll)

# ------------------------------------------------------------------ rules (host)
func spawn_large(packages:Dictionary,id:int):
    var spot:Vector3=large_spots[id%large_spots.size()] if not large_spots.is_empty() else Vector3(0,.1,24)
    packages[id]={"p":spot,"carrier":0,"large":true,"wait":0.0,"lock":0.0,"last":0,"belt":false,"s":0.0,"st":0.0,"idle":0.0,"home":spot}
func spawn_small(packages:Dictionary,id:int,s:float):
    packages[id]={"p":belt_point(s)+Vector3.UP*(BELT_TOP-belt_point(s).y),"carrier":0,"large":false,"wait":0.0,"lock":0.0,"last":0,"belt":true,"s":s,"st":game.elapsed,"idle":0.0,"home":Vector3.ZERO}
func small_count()->int:return clampi(game.players.size()+2,5,10)
func reset_round(packages:Dictionary,count:int):
    team_count=count;layout_key="";ensure_layout();plans.clear();claims.clear();hit_cooldown.clear();fork_hit.clear()
    build_links()
    for i in mini(LARGE_IDS,large_spots.size()):spawn_large(packages,i)
    var n=small_count()
    for i in n:spawn_small(packages,100+i,infeed_s+belt_len*float(i)/n)
func courier_tick(dt:float,packages:Dictionary,totals:Array):
    for id in packages:
        var item=packages[id];item.lock=maxf(0,item.lock-dt)
        if item.wait>0:
            item.wait=maxf(0,item.wait-dt)
            if item.wait==0:
                if item.large:spawn_large(packages,id)
                elif clear_infeed(packages,id):spawn_small(packages,id,infeed_s)
                else:item.wait=.4
            continue
        var p=game.players.get(item.carrier)
        if item.carrier!=0:
            if not p or not p.alive:
                game.party.drop(item.carrier);continue
            item.p=p.position;item.idle=0.0
            if in_truck(p.position,p.team):
                totals[p.team]+=5 if item.large else 2;p.carry_kind=0;item.carrier=0;item.wait=3.0 if item.large else 2.0;claims.erase(id)
                game.effect.rpc("truck_load",p.position,p.position,p.pid);game.effect.rpc("win",p.position,p.position,p.pid)
            continue
        if item.belt:
            item.s=fposmod(float(item.s)+BELT_SPEED*dt,belt_len);item.st=game.elapsed
            var q=belt_point(item.s);item.p=Vector3(q.x,BELT_TOP,q.z)
        else:
            item.idle=float(item.idle)+dt
            # A parcel left lying about (or knocked somewhere odd) goes back where it came from.
            var home:Vector3=item.home
            if item.idle>25.0 and (not item.large or item.p.distance_to(home)>1.0):
                item.idle=0.0
                if item.large:spawn_large(packages,id)
                else:item.wait=.1
    # Riders on the belt are carried along it.
    for p in game.players.values():
        if p.alive and not p.finished and p.grounded and on_belt(p.position):p.position+=belt_dir(belt_s(p.position))*BELT_SPEED*dt
    # Forklifts knock players aside and make them drop what they carry.
    for f in forklifts:
        var pose=fork_pose(f,game.elapsed)
        if not pose[1]:continue
        var n:Node3D=f.node
        for p in game.players.values():
            if not p.alive or p.finished or game.elapsed<float(hit_cooldown.get(p.pid,0)):continue
            var l=n.to_local(p.position)
            if absf(l.x)<2.7 and l.z>-7.2 and l.z<6.0 and l.y>-.5 and l.y<3.8:
                var side=n.global_basis.x*(1.0 if l.x>=0 else -1.0);side.y=0
                game.party.drop(p.pid);game.skills.knockback(p,side.normalized(),10.0,0,4.0)
                hit_cooldown[p.pid]=game.elapsed+1.4;fork_hit[p.pid]=int(fork_hit.get(p.pid,0))+1
                game.effect.rpc("forklift_hit",p.position,p.position,p.pid)
func clear_infeed(packages:Dictionary,except:int)->bool:
    for id in packages:
        var it=packages[id]
        if id!=except and it.belt and it.wait<=0 and it.carrier==0 and absf(fposmod(float(it.s)-infeed_s+belt_len*.5,belt_len)-belt_len*.5)<3.2:return false
    return true
func on_drop(pack:Dictionary):
    pack.idle=0.0
    if on_belt(pack.p):pack.belt=true;pack.s=belt_s(pack.p);pack.st=game.elapsed
    else:pack.belt=false
func picked(pack:Dictionary):pack.belt=false
func visual_point(item:Dictionary)->Vector3:
    if item.get("belt",false) and belt_len>0:
        var q=belt_point(float(item.s)+BELT_SPEED*clampf(game.elapsed-float(item.st),0,.3));return Vector3(q.x,BELT_TOP,q.z)
    return item.p
func can_reach(p,pos:Vector3)->bool:
    ## Pickup reach: within 2.3 across, from 1 below the feet to 2.4 above, in sight of the eyes.
    if Vector2(p.position.x-pos.x,p.position.z-pos.z).length()>2.3:return false
    var dy=pos.y-p.position.y
    if dy<-1.0 or dy>2.4:return false
    return game._ray(p.position+Vector3.UP*p.eye_height(),pos+Vector3.UP*.3,[p.get_rid()]).is_empty()
func hud(p,totals:Array)->String:
    var lines=[]
    for i in team_count:lines.append("%s %d"%[Rules.TEAM_NAMES[i],totals[i]])
    return "  /  ".join(lines)
func _process(_dt):
    if is_instance_valid(beacon):
        var p=game.local_player();var carrying=p!=null and p.carry_kind>0
        beacon.text="▼ 送到这里" if carrying else "▼ 你的货车"
        beacon.scale=Vector3.ONE*((1.25+.12*sin(game.elapsed*6.0)) if carrying else 1.0)
        beacon.visible=game.phase in ["playing","loading","results"] and game.mode==5

# ------------------------------------------------------------------ bot navigation
func level_of(y:float)->int:return 0 if y<1.0 else (1 if absf(y-DOCK_H)<.6 else (2 if absf(y-LIFT_TOP)<.6 else 3))
func build_nav(routes:Array):
    nav.clear();links.clear()
    var chains=[]
    for r in routes:
        var ids=[]
        for q in r[1]:ids.append(node_id(q))
        if r[0]!="navnode":chains.append([r[0],ids])
    for c in chains:
        # Stairs cost four times their length: bots (carriers above all) take a ramp when there is one.
        var w=4.0 if c[0]=="navstairs" else 1.0
        for i in range(1,c[1].size()):
            link(c[1][i-1],c[1][i],w)
            if c[0]!="navoneway":link(c[1][i],c[1][i-1],w)
func node_id(q:Vector3)->int:
    for i in nav.size():
        if nav[i].distance_to(q)<.5:return i
    nav.append(q);links[nav.size()-1]=[];return nav.size()-1
func link(a:int,b:int,w:=1.0):
    for e in links[a]:
        if e[0]==b:return
    links[a].append([b,(nav[a].distance_to(nav[b])+absf(nav[a].y-nav[b].y)*1.5)*w])
func excluded()->Array:
    if not ex_cache.is_empty():return ex_cache
    var out=[]
    for f in forklifts:
        for b in f.node.find_children("*","StaticBody3D",true,false):out.append(b.get_rid())
    if lift:
        for b in lift.find_children("*","StaticBody3D",true,false):out.append(b.get_rid())
    ex_cache=out;return out
func clear_line(a:Vector3,b:Vector3,ex:Array)->bool:
    var flat=Vector3(b.x-a.x,0,b.z-a.z);var side=flat.cross(Vector3.UP).normalized()*.42 if flat.length()>.01 else Vector3.ZERO
    for o in [Vector3(0,.55,0),Vector3(0,1.6,0),side*1.2+Vector3(0,.35,0),-side*1.2+Vector3(0,.35,0)]:
        if not game._ray(a+o,b+o,ex).is_empty():return false
    return true
func supported(a:Vector3,b:Vector3,ex:Array)->bool:
    if level_of(a.y)==0:return true
    var steps=int(a.distance_to(b)/1.5)+1
    for i in range(1,steps):
        var q=a.lerp(b,float(i)/steps)
        if game._ray(q+Vector3.UP*.5,q-Vector3.UP*1.0,ex).is_empty():return false
    return true
func build_links():
    ## Same-level edges wherever the way is clear (doors set first, so closed trucks drop out).
    if nav.is_empty():return
    for i in links:links[i]=links[i].filter(func(e):return e.size()<3)
    ex_cache=[];var ex=excluded()
    for i in nav.size():
        for j in range(i+1,nav.size()):
            var a=nav[i];var b=nav[j]
            if level_of(a.y)!=level_of(b.y) or level_of(a.y)==3 or Vector2(a.x-b.x,a.z-b.z).length()>26:continue
            if clear_line(a,b,ex) and supported(a,b,ex):
                var cost=a.distance_to(b)
                links[i].append([j,cost,true]);links[j].append([i,cost,true])
    # Which nodes a bot starting on the floor can get to (the east mezzanine needs the lift: bots skip it).
    reach.clear();reach_cache.clear();var start=nearest_node(Vector3(0,0,PAD_Z),ex,false);var stack=[start] if start>=0 else []
    while not stack.is_empty():
        var c=stack.pop_back()
        if reach.has(c):continue
        reach[c]=true
        for e in links[c]:stack.append(e[0])
func approach(pos:Vector3)->Vector3:
    ## A clear spot on the ground beside a parcel from where it can be picked up (the aisle side of a pallet).
    var key="a"+str(pos.snapped(Vector3.ONE*.5))
    if reach_cache.has(key):return reach_cache[key]
    var best=pos;var best_y=INF;var ex=excluded()
    var space=get_world_3d().direct_space_state
    for r in [0.0,1.5,2.0]:
        for k in (1 if r==0.0 else 12):
            var q=pos+Vector3(cos(k*TAU/12),0,sin(k*TAU/12))*r
            var down=game._ray(q+Vector3.UP*.4,q-Vector3.UP*3.0,ex)
            if down.is_empty():continue
            var g:Vector3=down.position
            if pos.y-g.y>2.2 or g.y>pos.y+.1:continue
            var query=PhysicsShapeQueryParameters3D.new();var cap=CapsuleShape3D.new();cap.radius=.5;cap.height=2.6;query.shape=cap;query.collision_mask=1;query.exclude=ex
            query.transform=Transform3D(Basis.IDENTITY,g+Vector3.UP*1.38)
            if not space.intersect_shape(query,1).is_empty():continue
            if not game._ray(g+Vector3.UP*2.2,pos+Vector3.UP*.3,ex).is_empty():continue
            # Prefer the lowest standing place (the aisle floor rather than the pallet top), then the nearest.
            if g.y<best_y-.2:best=g;best_y=g.y
        if best_y<INF and best_y<pos.y-.3:break
    reach_cache[key]=best;return best
func reachable(pos:Vector3)->bool:
    ## Can a bot on the floor get to this spot by the waypoint graph (the east mezzanine needs the lift: no).
    var key=pos.snapped(Vector3.ONE*.5)
    if not reach_cache.has(key):reach_cache[key]=nearest_node(pos,excluded())>=0
    return reach_cache[key]
func nearest_node(pos:Vector3,ex:Array,need_reach:=true)->int:
    var order=[]
    for i in nav.size():
        if need_reach and not reach.has(i):continue
        order.append([pos.distance_to(nav[i])+absf(pos.y-nav[i].y)*2.0,i])
    order.sort_custom(func(x,y):return x[0]<y[0])
    for k in mini(order.size(),10):
        var i=order[k][1]
        if absf(nav[i].y-pos.y)<1.3 and clear_line(pos,nav[i],ex):return i
    return -1
func path_between(a:int,b:int)->Array:
    var dist={a:0.0};var prev={};var open=[a];var done={}
    while not open.is_empty():
        var best=0
        for i in open.size():
            if dist[open[i]]<dist[open[best]]:best=i
        var c=open[best];open.remove_at(best)
        if c==b:break
        if done.has(c):continue
        done[c]=true
        for e in links[c]:
            var nd=dist[c]+float(e[1])
            if nd<float(dist.get(e[0],INF)):dist[e[0]]=nd;prev[e[0]]=c;open.append(e[0])
    if not dist.has(b):return []
    var out=[b]
    while out[0]!=a:out.push_front(prev[out[0]])
    return out
func steer(p,goal:Vector3)->Vector3:
    ## Next point to walk to on the way to goal.
    var ex=excluded()
    last_goal[p.pid]=goal
    if absf(goal.y-p.position.y)<1.0 and game.elapsed>float(no_skip.get(p.pid,0)) and clear_line(p.position,goal,ex) and supported(p.position,goal,ex):
        var direct=plans.get(p.pid,{})
        if not direct.has("direct"):direct={"direct":true,"goal":goal,"path":[],"step":0,"at":game.elapsed,"seen":p.position,"seen_at":game.elapsed}
        if p.position.distance_to(direct.seen)>=.5:direct.seen=p.position;direct.seen_at=game.elapsed
        elif game.elapsed-float(direct.seen_at)>1.5:no_skip[p.pid]=game.elapsed+3.0;p.jump_queued=true
        plans[p.pid]=direct;return goal
    if plans.has(p.pid) and plans[p.pid].has("direct"):plans.erase(p.pid)
    var plan=plans.get(p.pid)
    # Stuck (pressed against something for 1.5 s): plan again from the nearest waypoint, no corner cutting for a while.
    var stuck=plan!=null and p.position.distance_to(plan.get("seen",Vector3.ZERO))<.5 and game.elapsed-float(plan.get("seen_at",game.elapsed))>1.5
    if plan!=null and (stuck or p.position.distance_to(plan.get("seen",Vector3.ZERO))>=.5):plan.seen=p.position;plan.seen_at=game.elapsed
    if stuck:no_skip[p.pid]=game.elapsed+3.0;p.jump_queued=true
    if plan==null or stuck or plan.goal.distance_to(goal)>3.0 or game.elapsed-plan.at>2.5 or plan.step>=plan.path.size():
        var a=nearest_node(p.position,ex);var b=nearest_node(goal,ex)
        plan={"goal":goal,"path":path_between(a,b) if a>=0 and b>=0 else [],"step":0,"at":game.elapsed,"seen":p.position,"seen_at":game.elapsed};plans[p.pid]=plan
        if plan.path.is_empty():return goal
    var target:Vector3=nav[plan.path[plan.step]]
    if Vector2(target.x-p.position.x,target.z-p.position.z).length()<1.1 and absf(target.y-p.position.y)<1.6:
        plan.step+=1
        if plan.step>=plan.path.size():return goal
        target=nav[plan.path[plan.step]]
    elif plan.step+1<plan.path.size() and game.elapsed>float(no_skip.get(p.pid,0)):
        var nxt:Vector3=nav[plan.path[plan.step+1]]
        if absf(nxt.y-p.position.y)<5.5 and clear_line(p.position,nxt,ex) and supported(p.position,nxt,ex):plan.step+=1;target=nxt
    # Stairs (open risers too) and the belt edge need a hop; ramps do not.
    var dy=target.y-p.position.y;var across=Vector2(target.x-p.position.x,target.z-p.position.z)
    if p.grounded and dy>.5:
        var fwd=Vector3(across.x,0,across.y).normalized()
        for h in [.35,1.0]:
            var hit=game._ray(p.position+Vector3.UP*h,p.position+Vector3.UP*h+fwd*1.1,[p.get_rid()])
            if hit and absf(hit.normal.y)<.5:p.jump_queued=true
        if dy>1.0 and across.length()<2.6:p.jump_queued=true
    return target
func bot_target(p,packages:Dictionary,carried_id:int)->Vector3:
    if carried_id>=0:
        p.sprint=true
        return steer(p,truck_goal(p.team))
    # Knock a nearby enemy carrier.
    var foe=null;var fd=7.0
    for q in game.players.values():
        if q==p or not q.alive or q.carry_kind==0 or q.team==p.team:continue
        var d=p.position.distance_to(q.position)
        if d<fd:foe=q;fd=d
    if foe:
        if fd<1.8:
            var dd=foe.position-p.position;p.yaw=atan2(-dd.x,-dd.z);game._action(p.pid,"primary",p.yaw,0)
        return steer(p,foe.position)
    # Nearest worthwhile parcel nobody else is after.
    var best=-1;var score=-INF;var home=truck_goal(p.team)
    for id in packages:
        var it=packages[id]
        if it.carrier!=0 or it.wait>0 or (it.last==p.pid and it.lock>0):continue
        if claims.has(id) and claims[id]!=p.pid and game.players.has(claims[id]):continue
        var pos=visual_point(it)
        if not it.belt and not reachable(pos):continue
        # Worth it if close to you and not too far from your own truck.
        var s=(5.0 if it.large else 2.0)/(p.position.distance_to(pos)+absf(pos.y-p.position.y)*4.0+pos.distance_to(home)*.5+8.0)
        if s>score:score=s;best=id
    for id in claims.keys():
        if claims[id]==p.pid:claims.erase(id)
    if best<0:return p.position
    claims[best]=p.pid
    var it=packages[best];var pos:Vector3=visual_point(it)
    if it.belt:pos=belt_point(float(it.s)+BELT_SPEED*.6);pos.y=BELT_TOP
    if can_reach(p,visual_point(it)):game.party.interact(p)
    if not it.belt:return steer(p,approach(pos))
    # Stand beside the belt rather than on it.
    if it.belt:
        var q=pos;var inward=belt_dir(belt_s(q)).cross(Vector3.UP)
        var side=q+inward*2.1;var other=q-inward*2.1
        side.y=0;other.y=0
        pos=side if Vector2(side.x-belt_centre.x,side.z-belt_centre.z).length()>Vector2(other.x-belt_centre.x,other.z-belt_centre.z).length() else other
    return steer(p,pos)
