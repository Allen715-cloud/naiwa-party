extends Node3D
# Only the host operates machinery and resolves contacts. Clients display snapshots.
# V65 电玩城: every machine works. Press E at a machine's Control to start a cycle:
#   claw     prize balls fly out            hockey   the puck sweeps the table
#   dance    stepping plays notes; waves throw dancers off one side
#   hoops    basketballs roll down the lane  boxing   the punch bag swings out three times
#   pusher / tokens   coins spill out       prize    plush toys pop over the counter
#   photo    camera flashes                 racing   the seats jolt
#   fight    (screens play; E lights it up) moles    moles pop up and launch whoever stands over them
#   crane    the giant claw machine runs on its own: it picks someone inside, grabs them and drops
#            them out of the prize chute.
var game
var machines={}
var cycles={}
var balls={}
var hit_until={}
var map_id=0
var epoch=-1
var next_ball=0
var activations=0
var contacts=0
var dance_steps={}
var notes_played=0
var grabs=0
# V79: basketballs that rolled out can be picked up (E) and thrown (left click) - snowball rules, a bigger
# ball that bounces. held: pid -> true while someone has one in their hands.
var held={}
var held_nodes={}
var throws=0
const THROW_SPEED=22.0
const THROW_COOLDOWN=.45
const THROW_SHOVE=7.0
const PICK_RANGE=2.2
const DURATION={"crane":10.0,"moles":7.5}
const MOLE_HOLES=[Vector2(-1.8,-1.8),Vector2(0,-1.8),Vector2(1.8,-1.8),Vector2(-1.8,0),Vector2(0,0),Vector2(1.8,0),Vector2(-1.8,1.8),Vector2(0,1.8),Vector2(1.8,1.8)]
const MOLE_TOP=3.0
const PUNCHES=[.5,2.5,4.5]
const CRANE_HOME=Vector3(4.9,9.2,4.9)
const CRANE_LOW=3.6
const CRANE_HALF=5.4
# V87: each kind of machine has its own start knob colour, spread round the colour wheel.
const KNOB_COLOURS={"racing":Color("ff3b30"),"hoops":Color("ff8c1a"),"pusher":Color("ffd21f"),"boxing":Color("a6e22e"),"moles":Color("3ddc5a"),"tokens":Color("22d3b0"),"hockey":Color("33ccff"),"crane":Color("4f7dff"),"dance":Color("9b5cff"),"fight":Color("d04dff"),"claw":Color("ff5fb4"),"photo":Color("eef4ff"),"prize":Color("c98a45")}
func _ready():game=get_parent()
func clear_all():
    for b in balls.values():b.node.queue_free()
    balls.clear();cycles.clear();hit_until.clear();dance_steps.clear();held.clear()
    for n in held_nodes.values():
        if is_instance_valid(n):n.queue_free()
    held_nodes.clear()
    for m in machines.values():
        for k in ["puck","rig"]:
            if m.has(k) and is_instance_valid(m[k]):m[k].queue_free()
    machines.clear();map_id=0
func mat(color:Color,rough:=.45,glow:=0.0)->StandardMaterial3D:
    var m=StandardMaterial3D.new();m.albedo_color=color;m.roughness=rough
    if glow>0:m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=glow
    return m
func part(parent:Node3D,mesh:Mesh,material:Material,pos:=Vector3.ZERO)->MeshInstance3D:
    var mi=MeshInstance3D.new();mi.mesh=mesh;mi.material_override=material;mi.position=pos;parent.add_child(mi);return mi
func sphere(r:float,h:=-1.0)->SphereMesh:
    var s=SphereMesh.new();s.radius=r;s.height=h if h>0 else r*2;s.radial_segments=16;s.rings=8;return s
func cylinder(r:float,h:float,r2:=-1.0)->CylinderMesh:
    var c=CylinderMesh.new();c.top_radius=r;c.bottom_radius=r if r2<0 else r2;c.height=h;c.radial_segments=16;return c
func refresh():
    if map_id==game.room.get_instance_id() and epoch==game.round_epoch:return
    clear_all();map_id=game.room.get_instance_id();epoch=game.round_epoch
    var screen_index=0
    for n in game.room.find_children("*","Node3D",true,false):
        # Arcade screens play (racing and fighting cabinets).
        if n is MeshInstance3D and str(n.name).begins_with("ScreenGlass") and game.map_name=="电玩城":
            var screen=ShaderMaterial.new();screen.shader=load("res://assets/materials/retro_screens_v24.gdshader");screen.set_shader_parameter("style",float(screen_index%3));n.material_override=screen;screen_index+=1
        if not n.has_meta("arcade_kind"):continue
        var key=str(game.room.get_path_to(n));var kind=str(n.get_meta("arcade_kind"))
        var lamp=n.find_child("StatusLamp",true,false)
        if lamp and lamp.material_override:lamp.material_override=lamp.material_override.duplicate()
        var tiles=[]
        for t in n.find_children("*","MeshInstance3D",true,false):
            if t.has_meta("dance_tile"):t.material_override=t.material_override.duplicate();tiles.append(t)
        var m={"node":n,"kind":kind,"lamp":lamp,"tiles":tiles,"puck":null}
        machines[key]=m
        build_knob(m)
        if kind=="dance":
            var display=n.find_child("AnimatedDisplay",true,false)
            if display:
                var material=ShaderMaterial.new();material.shader=load("res://assets/materials/retro_screens_v24.gdshader");material.set_shader_parameter("style",2.0);display.material_override=material
        if kind=="hockey":
            var puck=AnimatableBody3D.new();puck.name="MovingPuck";puck.sync_to_physics=false;puck.collision_layer=1;puck.collision_mask=2;n.add_child(puck)
            var cs=CollisionShape3D.new();var shape=CylinderShape3D.new();shape.radius=.52;shape.height=.24;cs.shape=shape;puck.add_child(cs)
            part(puck,cylinder(.52,.24),mat(Color("e9933c"),.27))
            puck.position=Vector3(-4.3,3.7,0);m.puck=puck
        if kind=="boxing":
            # Punch bag on an arm, hung from the BagPivot (swings toward +z).
            var pivot=n.get_node_or_null("BagPivot")
            if pivot:
                var rig=Node3D.new();rig.name="BagRig";pivot.add_child(rig);m.rig=rig
                var hub=part(rig,BoxMesh.new(),mat(Color("c8ccd0"),.25));hub.scale=Vector3(.3,.3,.3)
                part(rig,cylinder(.08,1.3),mat(Color("c8ccd0"),.25),Vector3(0,-.65,0))
                part(rig,sphere(.6,1.7),mat(Color("c23b31"),.55),Vector3(0,-1.35,0))
        if kind=="moles":
            var rig=Node3D.new();rig.name="MoleRig";n.add_child(rig);m.rig=rig;m.moles=[]
            var fur=mat(Color("7a5236"),.8);var eye=mat(Color("111111"),.3);var nose=mat(Color("e98aa0"),.4)
            for h in MOLE_HOLES:
                var mole=Node3D.new();rig.add_child(mole);mole.position=Vector3(h.x,MOLE_TOP-1.65,h.y)
                part(mole,cylinder(.5,1.0,.55),fur,Vector3(0,.5,0));part(mole,sphere(.5),fur,Vector3(0,1.0,0))
                for s in [-1,1]:part(mole,sphere(.09),eye,Vector3(s*.2,1.2,.42))
                part(mole,sphere(.12),nose,Vector3(0,1.05,.5))
                m.moles.append(mole)
        if kind=="crane":
            # The giant claw: carriage on the top rails, a cable, the claw head and three fingers.
            var rig=Node3D.new();rig.name="CraneRig";n.add_child(rig);m.rig=rig
            var chrome=mat(Color("d6dadd"),.2)
            m.carriage=part(rig,BoxMesh.new(),chrome);m.carriage.scale=Vector3(1.2,.5,1.2)
            m.cable=part(rig,cylinder(.05,1.0),mat(Color("30343a"),.4))
            m.head=Node3D.new();rig.add_child(m.head)
            part(m.head,sphere(.45),chrome);part(m.head,cylinder(.5,.3),mat(Color("ff4fb4"),.4,.6),Vector3(0,.25,0))
            m.fingers=[]
            for i in 3:
                var f=Node3D.new();f.rotation.y=i*TAU/3;m.head.add_child(f)
                var hinge=Node3D.new();hinge.position=Vector3(0,-.2,.35);f.add_child(hinge)
                var finger=part(hinge,BoxMesh.new(),chrome,Vector3(0,-.75,0));finger.scale=Vector3(.14,1.5,.14)
                var tip=part(hinge,BoxMesh.new(),chrome,Vector3(0,-1.45,-.22));tip.scale=Vector3(.14,.14,.5)
                m.fingers.append(hinge)
        if kind=="pusher":
            var shelf=n.get_node_or_null("Pusher")
            if shelf:m.shelf=shelf;m.shelf_base=shelf.position
func build_knob(m):
    ## V86: the machine's start button or pull lever, built at the kit's StartKnob mount (machine-local normal /
    ## up in its metas): a backing plate, a glow ring, and the moving part - a big domed push button that sinks
    ## when pressed, or a lever that swings down and springs back. V87: each kind of machine has its own knob colour
    ## (KNOB_COLOURS); it breathes slowly while it can be pressed, and glows hard with its ring flashing white while
    ## the machine runs. No text hint (the user asked for none).
    var k:Node3D=m.node.find_child("StartKnob",true,false)
    if not k:return
    var s=float(k.get_meta("control_size",1.0));var plate=float(k.get_meta("control_plate",.9))
    var nv=k.get_meta("control_normal",[0,0,1]);var nrm=Vector3(nv[0],nv[1],nv[2]).normalized()
    var hint=Vector3.UP if absf(nrm.y)<.7 else Vector3(0,0,1)
    if k.has_meta("control_up"):var uv=k.get_meta("control_up");hint=Vector3(uv[0],uv[1],uv[2])
    var z=(hint-nrm*hint.dot(nrm)).normalized();var frame=Node3D.new();frame.name="KnobFrame";k.add_child(frame)
    frame.basis=Basis(nrm.cross(z),nrm,z)
    var base=.02
    if plate>0:
        var rim=part(frame,BoxMesh.new(),mat(Color("f2c230"),.5,.35),Vector3(0,.02,0));rim.scale=Vector3(plate+.1,.04,plate+.1)
        var back=part(frame,BoxMesh.new(),mat(Color("15161a"),.6),Vector3(0,.05,0));back.scale=Vector3(plate,.04,plate)
        base=.07
    m.knob=k;m.knob_size=s;m.style=str(k.get_meta("control_style","button"))
    m.knob_colour=KNOB_COLOURS.get(m.kind,Color("46e06a"));m.cap_mat=mat(m.knob_colour,.3,1.0);m.halo_mat=mat(m.knob_colour,.4,1.0)
    var halo=TorusMesh.new()
    if m.style=="lever":
        halo.inner_radius=.38*s;halo.outer_radius=.46*s
        part(frame,halo,m.halo_mat,Vector3(0,base+.01,0))
        var housing=part(frame,BoxMesh.new(),mat(Color("8d949c"),.25),Vector3(0,base+.08*s,0));housing.scale=Vector3(.42,.16,.62)*s
        var slot=part(frame,BoxMesh.new(),mat(Color("101010"),.6),Vector3(0,base+.162*s,0));slot.scale=Vector3(.12*s,.01,.5*s)
        m.pivot=Node3D.new();m.pivot.position=Vector3(0,base+.16*s,0);frame.add_child(m.pivot)
        part(m.pivot,cylinder(.05*s,.78*s),mat(Color("c8ccd0"),.2),Vector3(0,.39*s,0))
        part(m.pivot,sphere(.17*s),m.cap_mat,Vector3(0,.82*s,0))
        m.pivot.rotation.x=.7
    else:
        halo.inner_radius=.36*s;halo.outer_radius=.47*s
        part(frame,halo,m.halo_mat,Vector3(0,base+.01,0))
        part(frame,cylinder(.36*s,.12*s),mat(Color("c8ccd0"),.2),Vector3(0,base+.06*s,0))
        m.plunger=Node3D.new();m.plunger.position=Vector3(0,base+.12*s,0);frame.add_child(m.plunger);m.plunger_rest=m.plunger.position.y
        part(m.plunger,sphere(.29*s,.34*s),m.cap_mat)
func knob_point(m)->Vector3:
    var k=m.get("knob")
    return k.global_position if k and is_instance_valid(k) else control_of(m.node).global_position
func ready_to_press(m,key)->bool:
    if not cycles.has(key):return true
    return m.kind=="crane" and game.elapsed-float(cycles[key].start)>7.3
func press_curve(t:float,down:float,hold:float,back:float)->float:
    if t<0 or t>down+hold+back:return 0.0
    if t<down:return t/down
    if t<down+hold:return 1.0
    return 1.0-(t-down-hold)/back
func control_of(n)->Node3D:return n.get_node_or_null("Control")
func interact(p)->bool:
    refresh()
    if not game.is_host() or game.phase!="playing" or not p.alive or p.finished or p.laugh_left>0:return false
    # V79: pick up a basketball lying (or rolling) near you, if your hands are free.
    if not held.has(p.pid) and p.carry_kind==0 and not (game.mode==9 and game.party.dark.held_id(p.pid)>=0):  # V89: hands full
        var pick=-1;var reach=PICK_RANGE
        for id in balls:
            var b=balls[id]
            if b.kind!="basket":continue
            var at:Vector3=b.node.position;var d=Vector2(at.x-p.position.x,at.z-p.position.z).length()
            if d<reach and at.y>p.position.y-1.0 and at.y<p.position.y+p.body_height()+.5:reach=d;pick=id
        if pick>=0:
            balls[pick].node.queue_free();balls.erase(pick);held[p.pid]=true
            game._broadcast_snapshot(true);return true
    var best="";var distance=1.85
    for key in machines:
        var c=control_of(machines[key].node)
        if not c:continue
        var target=c.global_position+Vector3.UP*.20
        var origin=p.position+Vector3.UP
        var d=origin.distance_to(target)
        if d>=distance:continue
        var ray=PhysicsRayQueryParameters3D.create(origin,target,1)
        if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
        best=key;distance=d
    if best.is_empty():return false
    var m=machines[best]
    if m.kind=="crane":
        # Pressing the crane's button hurries the claw out again once it is back home.
        if cycles.has(best) and game.elapsed-float(cycles[best].start)>7.3:cycles.erase(best)
    # V86: the start button sinks / the lever is pulled (cycles[key].pressed, synced), with a click and a rising
    # chime and sparks at it; pressing a machine that is already running gives a low double buzz instead.
    var at=knob_point(m)
    if not cycles.has(best):
        start_cycle(best,p.pid);cycles[best].pressed=true
        game.effect.rpc("arcade_start",at,at,p.pid)
    else:game.effect.rpc("arcade_busy",at,at,p.pid)
    return true
func start_cycle(key,owner):
    var m=machines[key];var c={"start":game.elapsed,"owner":owner,"wave":-1}
    if m.kind=="moles":
        var pops=[];var t=.5
        for i in 15:
            pops.append([snappedf(t,.01),game.rng.randi_range(0,8)]);t+=game.rng.randf_range(.3,.5)
        c.pops=pops
    if m.kind=="crane":
        # Aim at the nearest player inside the cabinet (else somewhere random), grab nobody yet.
        var best=null;var bd=INF
        for q in game.players.values():
            if not q.alive or q.finished:continue
            var l=m.node.to_local(q.position)
            if absf(l.x)<CRANE_HALF and absf(l.z)<CRANE_HALF and l.y<4.0:
                var d=Vector2(l.x-CRANE_HOME.x,l.z-CRANE_HOME.z).length()+game.rng.randf()*4.0
                if d<bd:bd=d;best=l
        if best==null:best=Vector3(game.rng.randf_range(-4.5,4.5),0,game.rng.randf_range(-4.5,4.5))
        c.tx=clampf(best.x,-4.8,4.8);c.tz=clampf(best.z,-4.8,4.8);c.grab=0;c.checked=false;c.released=false
    cycles[key]=c;activations+=1
func throw(p)->bool:
    ## Left click with a basketball in your hands: throw it where you look (like a snowball, but it bounces).
    if not game.is_host() or not held.has(p.pid) or not p.alive or p.finished:return false
    held.erase(p.pid);throws+=1;p.action_cd=THROW_COOLDOWN
    var pitch=p.pitch+.08
    var dir=Vector3(-sin(p.yaw)*cos(pitch),sin(pitch),-cos(p.yaw)*cos(pitch))
    var origin=p.position+Vector3.UP*(p.eye_height()-.35)+dir*.9
    next_ball+=1;new_ball(next_ball,origin,dir*THROW_SPEED,p.pid,"basket")
    balls[next_ball].thrown=true;balls[next_ball].life=999.0 if game.mode==9 else 10.0;balls[next_ball].node.add_collision_exception_with(p)  # V89: stays until picked up
    game.effect.rpc("swing",p.position+Vector3.UP,p.position+dir,p.pid)
    game._broadcast_snapshot(true)
    return true
func hit(p,direction,strength,owner,lift=0.0):
    if game.skills.knockback(p,direction,strength,owner,lift):
        contacts+=1;p.hit_react=.2
        if p.carry_kind>0:game.party.drop(p.pid)
func ball_radius(kind:String)->float:return {"basket":.45,"coin":.32,"plush":.55}.get(kind,.57)
func new_ball(id,pos,velocity,owner,kind:="prize"):
    var body=CharacterBody3D.new();body.name="PrizeBall"+str(id);body.collision_layer=0;body.collision_mask=3 if game.is_host() else 0;add_child(body);body.position=pos
    var r=ball_radius(kind)
    var cs=CollisionShape3D.new();var shape=SphereShape3D.new();shape.radius=r;cs.shape=shape;body.add_child(cs)
    match kind:
        "basket":
            part(body,sphere(r),mat(Color("e07a2c"),.6))
            var seam=TorusMesh.new();seam.inner_radius=r-.01;seam.outer_radius=r+.015;part(body,seam,mat(Color("1d1410"),.6))
        "coin":
            var coin=part(body,cylinder(r,.1),mat(Color("e8c25a"),.25));coin.rotation.x=PI/2
            coin.material_override.metallic=.8
        "plush":
            var colours=[Color("f2a7c8"),Color("ffd166"),Color("7dd3c0"),Color("8fb3ff")]
            var c=colours[id%4];part(body,sphere(r,r*1.8),mat(c,.9))
            for s in [-1,1]:part(body,sphere(.18),mat(c,.9),Vector3(s*.3,r*.75,0))
        _:
            part(body,sphere(r),mat(Color("dca260") if id%2 else Color("7dbfc0"),.38))
            var band=TorusMesh.new();band.inner_radius=r-.013;band.outer_radius=r+.008;part(body,band,mat(Color("ece4c5")))
    balls[id]={"node":body,"v":velocity,"target":pos,"owner":owner,"life":14.0 if kind=="basket" else 7.0,"kind":kind,"thrown":false}
func emit(m,velocity_local:Vector3,owner,kind:String):
    var e=m.node.get_node_or_null("Emitter")
    if not e:return
    next_ball+=1;new_ball(next_ball,e.global_position,m.node.global_basis*velocity_local,owner,kind)
func claw_local(c,age:float)->Vector3:
    var target=Vector3(float(c.tx),CRANE_HOME.y,float(c.tz))
    if age<2.5:return CRANE_HOME.lerp(target,smoothstep(0,1,age/2.5))
    if age<3.4:return Vector3(target.x,lerpf(CRANE_HOME.y,CRANE_LOW,smoothstep(0,1,(age-2.5)/.9)),target.z)
    if age<4.4:return Vector3(target.x,lerpf(CRANE_LOW,CRANE_HOME.y,smoothstep(0,1,(age-3.4)/1.0)),target.z)
    if age<6.9:return target.lerp(CRANE_HOME,smoothstep(0,1,(age-4.4)/2.5))
    return CRANE_HOME
func crane_holding(c,age:float)->bool:return int(c.get("grab",0))!=0 and age>=3.4 and age<6.9
func before_motion(p,_dt)->bool:
    ## A player in the giant claw is carried with it.
    for key in cycles:
        if not machines.has(key) or machines[key].kind!="crane":continue
        var c=cycles[key];var age=game.elapsed-float(c.start)
        if int(c.get("grab",0))==p.pid and crane_holding(c,age):
            p.position=machines[key].node.to_global(claw_local(c,age))+Vector3.DOWN*2.7
            p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.floor_snap_length=0;p.jump_queued=false
            return true
    return false
func tick(dt):
    refresh()
    if game.phase!="playing":return
    if game.is_host():
        for key in machines:
            var m=machines[key]
            if m.kind=="crane" and not cycles.has(key):start_cycle(key,0)
            if m.kind!="dance":continue
            for p in game.players.values():
                if not p.alive or p.finished:continue
                var q=m.node.to_local(p.position);var contact=key+":"+str(p.pid)
                if absf(q.x)<3.75 and q.z>-.8 and q.z<4.6 and q.y>.80 and q.y<1.22:
                    var tile=(0 if q.x<0 else 1)+(0 if q.z<1.8 else 2)
                    if int(dance_steps.get(contact,-1))!=tile:
                        dance_steps[contact]=tile;notes_played+=1;game.effect.rpc("dance_note",p.position,p.position,p.pid)
                        if not cycles.has(key):start_cycle(key,p.pid)
                else:dance_steps.erase(contact)
    for key in cycles.keys():
        if not machines.has(key):continue
        var m=machines[key];var c=cycles[key];var age=game.elapsed-float(c.start)
        if age>=float(DURATION.get(m.kind,6.0)):
            if game.is_host():
                if m.kind=="crane":release(m,c)
                cycles.erase(key)
            continue
        var host=game.is_host()
        if m.kind=="claw" and host:
            # V79: quicker and harder (was 0.4 s apart at 8).
            var wave=mini(2,floori((age-.3)/.22))
            while c.wave<wave:
                c.wave+=1;next_ball+=1
                new_ball(next_ball,m.node.get_node("Emitter").global_position,m.node.global_basis*Vector3((c.wave-1)*1.8,2.4,13),int(c.owner))
        elif m.kind=="hockey" and age>.6:
            var puck=m.puck;var old=puck.global_position
            puck.position=Vector3(sin((age-.6)*2.4-PI/2)*4.25,3.70,sin((age-.6)*1.7)*1.4)
            if host:
                var q=PhysicsShapeQueryParameters3D.new();q.shape=puck.get_child(0).shape;q.collision_mask=2
                var target=puck.global_position;var segments=clampi(ceili(old.distance_to(target)/.16),1,64)
                for step in segments:
                    q.transform=puck.global_transform;q.transform.origin=old.lerp(target,float(step+1)/segments)
                    for result in get_world_3d().direct_space_state.intersect_shape(q,24):
                        var p=result.collider
                        if not p is CharacterBody3D or not "pid" in p or not p.alive or p.finished:continue
                        var contact_key=key+":"+str(p.pid)
                        if game.elapsed<float(hit_until.get(contact_key,0)):continue
                        hit_until[contact_key]=game.elapsed+.7;hit(p,target-old,6.2,int(c.owner),1.4)
        elif m.kind=="dance" and host:
            var wave=mini(3,floori((age-.7)/1.35))
            if wave>c.wave:
                c.wave=wave
                for p in game.players.values():
                    if not p.alive or p.finished:continue
                    var local=m.node.to_local(p.position)
                    var safe_side=-1.0 if wave%2==0 else 1.0
                    if local.x*safe_side>0:continue
                    if absf(local.x)<3.95 and local.z> -1.15 and local.z<4.8 and local.y>.65 and local.y<1.45:
                        var direction=m.node.global_basis*Vector3(local.x,0,local.z-1.8)
                        if direction.length()<.1:direction=m.node.global_basis.z
                        hit(p,direction,3.8,int(c.owner),7.5)
        elif m.kind=="hoops" and host:
            # Basketballs roll down the lane toward whoever is standing on it.
            # V79: quicker and harder (was 0.45 s apart at 6.5).
            var wave=mini(11,floori((age-.25)/.28))
            while c.wave<wave:
                c.wave+=1;emit(m,Vector3(game.rng.randf_range(-.7,.7),1.5,11.0),int(c.owner),"basket")
        elif m.kind in ["pusher","tokens","prize"] and host:
            var count={"pusher":12,"tokens":6,"prize":3}[m.kind];var gap=.5 if m.kind=="prize" else .1
            var wave=mini(count-1,floori(age/gap))
            while c.wave<wave:
                c.wave+=1
                if m.kind=="prize":emit(m,Vector3(game.rng.randf_range(-2.5,2.5),5.0,4.5),int(c.owner),"plush")
                else:emit(m,Vector3(game.rng.randf_range(-1.6,1.6),2.4,3.6),int(c.owner),"coin")
                if c.wave==0:game.effect.rpc("coin_spill",m.node.global_position,m.node.global_position,int(c.owner))
        elif m.kind=="boxing" and host:
            for i in PUNCHES.size():
                var d=age-float(PUNCHES[i])
                if d<.12 or d>.34:continue
                for p in game.players.values():
                    if not p.alive or p.finished:continue
                    var l=m.node.to_local(p.position);var contact="%s:%d:%d"%[key,i,p.pid]
                    if hit_until.has(contact) or absf(l.x)>1.7 or l.z<.6 or l.z>4.2 or l.y<-.4 or l.y>4.6:continue
                    hit_until[contact]=game.elapsed+10.0;hit(p,m.node.global_basis.z,10.0,int(c.owner),6.0)
                    game.effect.rpc("impact",p.position,p.position,p.pid)
        elif m.kind=="photo" and host:
            var wave=mini(2,floori((age-.3)/.5))
            while c.wave<wave:
                c.wave+=1;var fp=m.node.get_node_or_null("FlashPoint")
                var at=fp.global_position if fp else m.node.global_position+Vector3.UP*5
                game.effect.rpc("photo_flash",at,at,int(c.owner))
        elif m.kind=="racing" and host:
            var wave=floori(age/.35)
            if wave>c.wave:
                c.wave=wave
                for p in game.players.values():
                    if not p.alive or p.finished:continue
                    var l=m.node.to_local(p.position)
                    if absf(l.x)<2.7 and l.z>-.4 and l.z<2.6 and l.y>1.6 and l.y<3.6:
                        p.velocity+=m.node.global_basis*Vector3(game.rng.randf_range(-2.5,2.5),2.8,game.rng.randf_range(-1.5,1.5))
        elif m.kind=="moles" and host:
            for i in c.pops.size():
                var pop=c.pops[i];var d=age-float(pop[0])
                if d<0 or d>.2:continue
                var h:Vector2=MOLE_HOLES[int(pop[1])]
                for p in game.players.values():
                    if not p.alive or p.finished:continue
                    var l=m.node.to_local(p.position);var contact="%s:m%d:%d"%[key,i,p.pid]
                    if hit_until.has(contact) or absf(l.x-h.x)>.95 or absf(l.z-h.y)>.95 or l.y<MOLE_TOP-.3 or l.y>MOLE_TOP+1.4:continue
                    hit_until[contact]=game.elapsed+10.0
                    var dir=m.node.global_basis*Vector3(game.rng.randf_range(-1,1),0,game.rng.randf_range(-1,1))
                    hit(p,dir,3.5,int(c.owner),15.0);game.effect.rpc("spring",p.position,p.position,p.pid)
                if d<dt+.001:game.effect.rpc("mole_pop",m.node.to_global(Vector3(h.x,MOLE_TOP+.5,h.y)),m.node.global_position,int(c.owner))
        elif m.kind=="crane" and host:
            if age>=3.4 and not bool(c.checked):
                c.checked=true;var claw=m.node.to_global(claw_local(c,3.4));var best=null;var bd=1.6
                for p in game.players.values():
                    if not p.alive or p.finished:continue
                    var d=Vector2(p.position.x-claw.x,p.position.z-claw.z).length()
                    var l=m.node.to_local(p.position)
                    if d<bd and l.y<4.0 and absf(l.x)<CRANE_HALF+.3 and absf(l.z)<CRANE_HALF+.3:bd=d;best=p
                if best:
                    c.grab=best.pid;grabs+=1
                    if best.carry_kind>0:game.party.drop(best.pid)
                    game.effect.rpc("crane_grab",claw,claw,best.pid)
                game._broadcast_snapshot(true)
            if age>=6.9 and not bool(c.released):release(m,c)
    if game.is_host():
        for id in balls.keys():
            var b=balls[id];b.life-=dt
            if b.life<=0 or b.node.position.y< -2:b.node.queue_free();balls.erase(id);continue
            b.v.y-=14*dt
            var collision=b.node.move_and_collide(b.v*dt)
            if collision:
                var p=collision.get_collider();var normal=collision.get_normal();var v:Vector3=b.v
                if p is CharacterBody3D and "pid" in p and p.alive and not p.finished:
                    var key="ball%d:%d"%[id,p.pid]
                    if game.elapsed>=float(hit_until.get(key,0)):
                        var strength={"coin":2.5,"plush":3.5,"basket":5.0}.get(b.kind,5.8)
                        if b.thrown and v.length()>6.0 and game.mode==9 and b.kind=="basket":
                            # V89 mode 9: a thrown basketball does 8 damage and knocks back.
                            hit_until[key]=game.elapsed+.8;contacts+=1
                            game.effect.rpc("dk_hit_wood",b.node.position,Vector3.ZERO,p.pid)
                            game.party.dark.damage(p,8,int(b.owner),"ball",Vector3(v.x,0,v.z),THROW_SHOVE,3.0)
                        elif b.thrown and v.length()>6.0:
                            # A thrown basketball shoves like a snowball, then drops away.
                            hit_until[key]=game.elapsed+.8;game.skills.knockback(p,Vector3(v.x,0,v.z),THROW_SHOVE,int(b.owner),3.0);contacts+=1;p.hit_react=.2
                            if p.carry_kind>0:game.party.drop(p.pid)
                            game.effect.rpc("impact",b.node.position,b.node.position,p.pid)
                        else:
                            hit_until[key]=game.elapsed+.8;hit(p,Vector3(v.x,0,v.z),strength,int(b.owner),.7)
                    b.thrown=false
                if b.kind=="basket" and v.dot(normal)<-2.5:
                    # V79: a basketball bounces (floor and walls alike), losing a third of its speed.
                    b.v=v.bounce(normal)*.68
                elif normal.y>.6:
                    # On the floor (or a lane): lose the push into it, keep rolling - downhill too.
                    var vn=v.dot(normal);b.v=v-normal*vn*(1.5 if vn<-3.0 else 1.0)
                    b.v*=1.0-(5.0 if b.kind=="coin" else 1.0)*dt
                else:b.v=v.bounce(normal)*.82
                # Carry on along the surface for the rest of this step (otherwise a rolling ball barely moves).
                var rest=collision.get_remainder().slide(normal)
                if rest.length()>.001:b.node.move_and_collide(rest)
    else:
        for b in balls.values():b.node.position=b.node.position.lerp(b.target,minf(dt*24,1))
func release(m,c):
    ## The claw opens over the prize chute: whoever it held drops out of the chute, outside the cabinet.
    if bool(c.get("released",false)):return
    c.released=true
    var p=game.players.get(int(c.get("grab",0)))
    if p and p.alive:
        var exit=m.node.get_node_or_null("ChuteExit")
        p.position=exit.global_position if exit else m.node.to_global(Vector3(4.9,0,7.6))
        p.velocity=m.node.global_basis*Vector3(0,3.0,5.0);p.floor_snap_length=0
        game.effect.rpc("spring",p.position,p.position,p.pid)
    game._broadcast_snapshot(true)
func held_ball(pid)->Node3D:
    ## The basketball someone carries, held out in front of their chest (others see it; first person, the view
    ## hands hold their own - cat_feedback.gd "basketball").
    if held_nodes.has(pid) and is_instance_valid(held_nodes[pid]):return held_nodes[pid]
    var n=Node3D.new();add_child(n);var r=ball_radius("basket")
    part(n,sphere(r),mat(Color("e07a2c"),.6))
    var seam=TorusMesh.new();seam.inner_radius=r-.01;seam.outer_radius=r+.015;part(n,seam,mat(Color("1d1410"),.6))
    var seam2=part(n,seam,mat(Color("1d1410"),.6));seam2.rotation.x=PI/2
    held_nodes[pid]=n;return n
func _process(_dt):
    refresh()
    for pid in held_nodes.keys():
        if not held.has(pid) and is_instance_valid(held_nodes[pid]):held_nodes[pid].hide()
    for pid in held:
        var p=game.players.get(pid)
        if not p or not p.alive:continue
        var n=held_ball(pid);n.show()
        if pid==game.local_id() and not game.third_person:n.hide()
        # V97: in third person the hands hold it (dark_mode.tp_attach, from laugh_pose.gd after the arms are posed)
        if int(n.get_meta("in_hands",-9))>=Engine.get_process_frames()-1:continue
        n.global_position=p.position+(Vector3(0,p.body_height()*.5,-.75)*p.body_scale()/1.4).rotated(Vector3.UP,p.yaw)
    for key in machines:
        var m=machines[key];var active=cycles.has(key);var age=game.elapsed-float(cycles[key].start) if active else 0.0
        var can_press=ready_to_press(m,key)
        if m.lamp and m.lamp.material_override:
            # V86: the lamp on top blinks while the machine runs.
            var color=Color("efac50") if active and m.kind!="crane" else Color("69bac1")
            if m.kind=="crane" and active and crane_holding(cycles[key],age):color=Color("ff5fa8")
            var lm:StandardMaterial3D=m.lamp.material_override;lm.albedo_color=color;lm.emission=color;lm.emission_enabled=true
            lm.emission_energy_multiplier=(3.2 if fmod(age,.5)<.28 else .5) if active and not can_press else 1.2
        if m.has("cap_mat"):
            var pulse=.5+.5*sin(game.elapsed*4.0)
            var color:Color=m.knob_colour
            m.cap_mat.albedo_color=color;m.cap_mat.emission=color;m.cap_mat.emission_energy_multiplier=(.35+.55*pulse) if can_press else 3.4   # soft enough to keep its hue
            var flash=not can_press and fmod(age,.24)<.12
            var ring=(Color.WHITE if color.s>.3 else Color("ffcf40")) if flash else color   # a white knob flashes gold
            m.halo_mat.albedo_color=ring;m.halo_mat.emission=ring
            m.halo_mat.emission_energy_multiplier=(.3+1.0*pulse) if can_press else (3.4 if flash else 1.6)
            var t=age if active and cycles[key].get("pressed",false) else -1.0
            if m.style=="lever":m.pivot.rotation.x=lerpf(.7,-.75,press_curve(t,.15,.45,.4))
            else:m.plunger.position.y=m.plunger_rest-.11*float(m.knob_size)*press_curve(t,.07,.25,.2)
        for t in m.tiles:
            var next_wave=maxi(0,ceili((age-.7)/1.35))
            var safe_side=-1.0 if next_wave%2==0 else 1.0
            var warning=active and t.position.x*safe_side<0
            var pulse=.65+.35*sin(age*TAU*3.) if warning else 1.0
            t.material_override.albedo_color=(Color("dfa04a")*pulse) if warning else Color("3b818b")
            t.material_override.emission_enabled=true;t.material_override.emission_energy_multiplier=.45
            t.material_override.emission=t.material_override.albedo_color
        if m.kind=="boxing" and m.has("rig"):
            var angle=0.0
            if active:
                for pt in PUNCHES:
                    var d=age-float(pt)
                    if d>=0 and d<.25:angle=-1.15*sin(d/.25*PI/2)
                    elif d>=.25 and d<.8:angle=-1.15*(1.0-(d-.25)/.55)
            m.rig.rotation.x=angle
        if m.kind=="pusher" and m.has("shelf"):m.shelf.position=m.shelf_base+Vector3(0,0,.45*sin(game.elapsed*1.6))
        if m.kind=="moles" and m.has("moles"):
            for i in m.moles.size():
                var up=0.0
                if active:
                    for pop in cycles[key].get("pops",[]):
                        if int(pop[1])!=i:continue
                        var d=age-float(pop[0])
                        if d>=0 and d<.12:up=maxf(up,d/.12)
                        elif d>=.12 and d<.62:up=1.0
                        elif d>=.62 and d<.9:up=maxf(up,1.0-(d-.62)/.28)
                m.moles[i].position.y=MOLE_TOP-1.65+1.75*up   # hidden below the top at rest
        if m.kind=="crane" and m.has("rig"):
            var claw=CRANE_HOME;var open=.15
            if active:
                var c=cycles[key];claw=claw_local(c,age)
                if age>=2.5 and age<3.4:open=.55
                elif crane_holding(c,age) or (age>=3.4 and age<6.9):open=.05
                elif age>=6.9 and age<7.6:open=.6
            m.carriage.position=Vector3(claw.x,10.35,claw.z)
            var length=10.1-claw.y;m.cable.position=Vector3(claw.x,claw.y+length/2,claw.z);m.cable.scale=Vector3(1,maxf(length,.05),1)
            m.head.position=claw
            for f in m.fingers:f.rotation.x=-open
func state()->Dictionary:
    refresh();var positions={}
    for id in balls:positions[id]={"p":balls[id].node.position,"v":balls[id].v,"owner":balls[id].owner,"k":balls[id].kind}
    return {"cycles":cycles,"balls":positions,"activations":activations,"contacts":contacts,"notes":notes_played,"grabs":grabs,"held":held}
func apply_state(data):
    refresh();cycles=data.get("cycles",{}).duplicate(true);activations=int(data.get("activations",0));contacts=int(data.get("contacts",0));notes_played=int(data.get("notes",0));grabs=int(data.get("grabs",0))
    held=data.get("held",{}).duplicate()
    var positions=data.get("balls",{})
    for id in balls.keys():
        if not positions.has(id):balls[id].node.queue_free();balls.erase(id)
    for id in positions:
        var b=positions[id]
        if not balls.has(id):new_ball(id,b.p,b.v,b.owner,str(b.get("k","prize")))
        balls[id].target=b.p;balls[id].v=b.v
