extends Node3D
var game
var movers=[]
var sweepers=[]
# V41 summit traps: swinging rams, backward conveyors, blinking tiles, gusting fans.
var pendulums=[]
var conveyors=[]
var blinkers=[]
var fans=[]
var pools=[]
var last_map_id=0
var last_epoch=-1
var hit_until={}
var splash_until={}
var splash_count=0
var audio_count=0
var ripples=[]
var droplets=[]
# V68: who is in which pool (entry splash on the frame they go in), a foam ring at each wader's waterline,
# and the pool water shader.
var in_pool={}
var waterlines={}
var splash_audio:AudioStreamPlayer
var far_splash:AudioStreamPlayer3D
var water_material:ShaderMaterial
var droplet_mat:StandardMaterial3D
func _ready():
    game=get_parent();splash_audio=AudioStreamPlayer.new();splash_audio.stream=load("res://assets/audio/water_splash.wav");add_child(splash_audio)
    far_splash=AudioStreamPlayer3D.new();far_splash.stream=splash_audio.stream;far_splash.unit_size=6.0;far_splash.max_distance=60.0;add_child(far_splash)
    droplet_mat=StandardMaterial3D.new();droplet_mat.albedo_color=Color(.62,.84,.90,.72);droplet_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;droplet_mat.roughness=.08;droplet_mat.metallic_specular=.9
func refresh():
    if last_map_id==game.room.get_instance_id() and last_epoch==game.round_epoch:return
    last_map_id=game.room.get_instance_id();last_epoch=game.round_epoch;movers.clear();sweepers.clear();pools.clear();pendulums.clear();conveyors.clear();blinkers.clear();fans.clear();hit_until.clear();splash_until.clear();clear_fx()
    for n in game.room.find_children("*","Node3D",true,false):
        if n.has_meta("moving_platform"):
            if not n.has_meta("rest_origin"):n.set_meta("rest_origin",n.position)
            movers.append({"node":n,"base":n.get_meta("rest_origin")})
        if n.has_meta("sweeper"):sweepers.append(n)
        if n.has_meta("pendulum"):pendulums.append(n)
        if n.has_meta("conveyor"):conveyors.append(n)
        if n.has_meta("fan"):fans.append(n)
        if n.has_meta("blink"):blinkers.append({"node":n,"bodies":n.find_children("*","StaticBody3D",true,false)})
        if n.has_meta("splash_pool"):pools.append(n);dress_water(n)
func dress_water(n):
    ## V68: clear pools (not the black river shallows) get animated water: waves, sheen, shimmer.
    if not n is MeshInstance3D or str(n.name)=="Shallows" or n.has_meta("keep_material"):return  # V73: the island sea keeps its look
    if water_material==null:
        water_material=ShaderMaterial.new();water_material.shader=load("res://assets/materials/pool_water.gdshader")
        var waves=NoiseTexture2D.new();waves.width=256;waves.height=256;waves.seamless=true;waves.as_normal_map=true;waves.bump_strength=5.0
        var wn=FastNoiseLite.new();wn.frequency=.018;wn.seed=68;waves.noise=wn;water_material.set_shader_parameter("wave_normal",waves)
        var glints=NoiseTexture2D.new();glints.width=256;glints.height=256;glints.seamless=true
        var cn=FastNoiseLite.new();cn.noise_type=FastNoiseLite.TYPE_CELLULAR;cn.frequency=.03;cn.seed=69;cn.cellular_return_type=FastNoiseLite.RETURN_DISTANCE;glints.noise=cn;water_material.set_shader_parameter("shimmer",glints)
    n.material_override=water_material
func clear_fx():
    for item in ripples+droplets:
        if is_instance_valid(item.node):item.node.queue_free()
    for ring in waterlines.values():
        if is_instance_valid(ring):ring.queue_free()
    ripples.clear();droplets.clear();waterlines.clear();in_pool.clear();splash_audio.stop()
func tick(dt):
    refresh()
    if game.phase!="playing":return
    # Who stands on what (one ray per player), so fast platforms carry riders anywhere on them.
    var standing={}
    if game.is_host() and not movers.is_empty():
        for p in game.players.values():
            if not p.alive or p.velocity.y>.1:continue
            var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*.2,p.position-Vector3.UP*.35,1))
            if hit:standing[p.pid]=hit.collider
    for entry in movers:
        var n=entry.node;var old=n.global_position
        n.position=entry.base+n.get_meta("travel")*sin(game.elapsed*TAU/float(n.get_meta("period"))+float(n.get_meta("phase")))
        if game.is_host():
            for p in game.players.values():
                var body=standing.get(p.pid)
                if body and is_instance_valid(body) and n.is_ancestor_of(body):p.position+=n.global_position-old
    for n in sweepers:advance_sweeper(n,dt)
    for n in pendulums:advance_pendulum(n,dt)
    for entry in blinkers:advance_blinker(entry)
    for n in fans:advance_fan(n,dt)
    # Summit traps and (V62) the supermarket checkout belts.
    if game.is_host():
        for n in conveyors:advance_conveyor(n,dt)
func advance_sweeper(n,dt):
    var arm=n.get_node("Arm");var speed=float(n.get_meta("angular_speed",.62));var angle=game.elapsed*speed+float(n.get_meta("phase"))
    if not game.is_host() or game.mode!=4:arm.rotation.y=angle;return
    var cs=arm.get_node("SolidPaddedBar")
    var query=PhysicsShapeQueryParameters3D.new();query.shape=cs.shape;query.collision_mask=2
    # Sweep the real capsule through intermediate angles to catch contacts during a slow frame.
    var count=clampi(ceili(absf(speed*dt)/.035),1,24)
    for step in count:
        arm.rotation.y=angle-speed*dt*(1-float(step+1)/count);query.transform=cs.global_transform
        for hit in get_world_3d().direct_space_state.intersect_shape(query,32):
            var p=hit.collider
            if not p is CharacterBody3D or not "pid" in p or not p.alive or p.finished:continue
            var key=str(n.get_instance_id())+":"+str(p.pid)
            if float(hit_until.get(key,0))>game.elapsed:continue
            var radial=p.position-n.global_position;radial.y=0
            var tangent=Vector3(radial.z,0,-radial.x)*signf(speed)
            game.skills.knockback(p,tangent,12.5,0,8.8);hit_until[key]=game.elapsed+1.1
    arm.rotation.y=angle
func advance_pendulum(n,dt):
    var arm=n.get_node("Arm");var amp=float(n.get_meta("amplitude",.9));var w=TAU/float(n.get_meta("period",2.6))
    var t=game.elapsed*w+float(n.get_meta("phase",0));arm.rotation.z=amp*sin(t)
    if not game.is_host() or game.mode!=4:return
    var cs=arm.get_node("Ram");var query=PhysicsShapeQueryParameters3D.new();query.shape=cs.shape;query.collision_mask=2;query.transform=cs.global_transform
    for hit in get_world_3d().direct_space_state.intersect_shape(query,16):
        var p=hit.collider
        if not p is CharacterBody3D or not "pid" in p or not p.alive or p.finished:continue
        var key=str(n.get_instance_id())+":"+str(p.pid)
        if float(hit_until.get(key,0))>game.elapsed:continue
        var dir=n.global_basis.x*(1.0 if cos(t)>=0 else -1.0);dir.y=0
        game.skills.knockback(p,dir,14.0,0,7.5);hit_until[key]=game.elapsed+1.0
func advance_blinker(entry):
    var n=entry.node;var v=n.get_meta("blink");var period=float(v[0]);var on=float(v[1])
    var c=fmod(game.elapsed+float(v[2]),period);var solid=c<on
    # Flicker for the last 0.7 s before the tile vanishes.
    n.visible=solid and (c<on-.7 or fmod(game.elapsed*8.0,1.0)<.6)
    for b in entry.bodies:b.collision_layer=1 if solid else 0
func advance_fan(n,dt):
    var period=float(n.get_meta("period",4.0));var gust=float(n.get_meta("gust",1.6));var on=fmod(game.elapsed+float(n.get_meta("phase",0)),period)<gust
    var rotor=n.get_node_or_null("Rotor")
    if rotor:rotor.rotation.z+=dt*(22.0 if on else 3.0)
    if not on or not game.is_host() or game.mode!=4:return
    var half:Vector2=n.get_meta("zone",Vector2(3,9))
    for p in game.players.values():
        if not p.alive or p.finished:continue
        var q=n.to_local(p.position)
        if absf(q.x)<half.x and q.z>0 and q.z<half.y and q.y>-2.5 and q.y<3.5:p.push=n.global_basis.z*float(n.get_meta("strength",8.5))
func advance_conveyor(n,dt):
    var a:Vector3=n.get_meta("a");var b:Vector3=n.get_meta("b");var hw=float(n.get_meta("half_width",1.4));var speed=float(n.get_meta("speed",2.4))
    var ab=Vector2(b.x-a.x,b.z-a.z);var len2=ab.length_squared();var back=(a-b).normalized()
    for p in game.players.values():
        if not p.alive or p.finished or not p.grounded:continue
        var ap=Vector2(p.position.x-a.x,p.position.z-a.z);var t=ap.dot(ab)/len2
        if t<0 or t>1:continue
        var lateral=absf(ap.x*ab.y-ap.y*ab.x)/sqrt(len2)
        if lateral<hw and absf(p.position.y-lerpf(a.y,b.y,t))<.5:p.position+=back*speed*dt
func pool_at(pos:Vector3):
    for n in pools:
        var local=n.to_local(pos);var size:Vector2=n.get_meta("pool_half_size")
        if absf(local.x)<size.x and absf(local.z)<size.y and local.y>-float(n.get_meta("pool_depth",.4))-.15 and local.y<.04:return n
    return null
func splash(pos:Vector3,own:bool,strength:=0.0):
    ## A wading kick (strength 0) or, V68, the splash of going in (strength .35 walking in .. 1.6 a long drop):
    ## rings on the surface, a white foam disc, a crown of droplets and the splash sound.
    splash_count+=1;var big=strength>0
    ripple(pos,.65,3.8,.6)
    if big:
        ripple(pos,1.25,4.6+strength*1.6,.45)
        var disc=CylinderMesh.new();disc.top_radius=.55;disc.bottom_radius=.55;disc.height=.01;disc.radial_segments=24;ripple(pos+Vector3.UP*.01,.45,2.2+strength,.7,disc)
    var count=9 if not big else 14+int(10*strength)
    for i in count:
        var d=MeshInstance3D.new();var ball=SphereMesh.new();ball.radius=.016+(i%3)*.006+(.012 if big else 0.0);ball.height=ball.radius*2.5;ball.radial_segments=6;ball.rings=3;d.mesh=ball;d.material_override=droplet_mat;add_child(d)
        var angle=i*TAU/count+sin(i*2.1+splash_count)*.18;var speed=(1.2+(i%4)*.21)*(1.0+strength*.5);var up=(1.6+(i%3)*.2)*(1.0+strength*.9)
        d.position=pos+Vector3(cos(angle)*.38,0,sin(angle)*.38);droplets.append({"node":d,"life":.55+strength*.25,"v":Vector3(cos(angle)*speed,up,sin(angle)*speed)})
    if game.step_volume<=0:return
    # V69: wading steps are footsteps (player.gd plays paw_water_* on the step rhythm); this is the jump-in sound.
    # V91: the softer splash (tools/water_sfx_v91.py), a few dB down, pitched a touch lower rather than higher.
    if own and big:
        splash_audio.volume_db=-7.0+strength*1.5+linear_to_db(game.step_volume);splash_audio.pitch_scale=.88+fmod(splash_count*.05,.1);splash_audio.play();audio_count+=1
    elif big:
        far_splash.global_position=pos;far_splash.volume_db=-6.0+linear_to_db(game.step_volume);far_splash.pitch_scale=.9+fmod(splash_count*.05,.1);far_splash.play()
func ripple(pos:Vector3,life:float,grow:float,alpha:float,mesh:Mesh=null):
    var n=MeshInstance3D.new()
    if mesh==null:
        var torus=TorusMesh.new();torus.inner_radius=.45;torus.outer_radius=.46+alpha*.04;torus.rings=32;torus.ring_segments=6;mesh=torus
    n.mesh=mesh;var mat=StandardMaterial3D.new();mat.albedo_color=Color(.88,.96,.98,alpha);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.roughness=.22;n.material_override=mat
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n);n.position=pos+Vector3.UP*.025;ripples.append({"node":n,"life":life,"max":life,"grow":grow,"alpha":alpha})
func waterline(p,top:float):
    ## V68: a foam ring round a wader's body at the water surface, livelier when they move.
    var ring=waterlines.get(p.pid)
    if ring==null or not is_instance_valid(ring):
        ring=MeshInstance3D.new();var torus=TorusMesh.new();torus.inner_radius=.5;torus.outer_radius=.58;torus.rings=32;torus.ring_segments=4;ring.mesh=torus
        var mat=StandardMaterial3D.new();mat.albedo_color=Color(.84,.95,.97,.3);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.roughness=.1;ring.material_override=mat
        ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(ring);waterlines[p.pid]=ring
    var speed=Vector2(p.velocity.x,p.velocity.z).length();var wob=1.0+.05*sin(game.elapsed*5.0)
    ring.visible=top-p.position.y>.3;ring.position=Vector3(p.position.x,top-.03,p.position.z)
    ring.scale=Vector3(wob,1,wob)*(1.0+clampf(speed/8.0,0,1)*.25);ring.material_override.albedo_color.a=.16+.24*clampf(speed/6.0,0,1)
func _process(dt):
    refresh()
    var wet={}
    if game.phase=="playing":
        for p in game.players.values():
            if not p.alive or p.finished:continue
            var pool=pool_at(p.position)
            if not pool:continue
            var top=pool.global_position.y;var at=Vector3(p.position.x,top,p.position.z);wet[p.pid]=true
            if not in_pool.has(p.pid):
                splash_until[p.pid]=game.elapsed+.33;splash(at,p.pid==game.local_id(),clampf(-p.velocity.y/9.0,.35,1.6))
            elif Vector2(p.velocity.x,p.velocity.z).length()>.65 and game.elapsed>=float(splash_until.get(p.pid,0)):
                splash_until[p.pid]=game.elapsed+.33;splash(at,p.pid==game.local_id())
            in_pool[p.pid]=pool;waterline(p,top)
    for pid in in_pool.keys():
        if not wet.has(pid):
            in_pool.erase(pid)
            if is_instance_valid(waterlines.get(pid)):waterlines[pid].visible=false
    for i in range(ripples.size()-1,-1,-1):
        var r=ripples[i];r.life-=dt
        if r.life<=0:r.node.queue_free();ripples.remove_at(i);continue
        r.node.scale=Vector3.ONE*(1+(r.max-r.life)*r.grow);r.node.material_override.albedo_color.a=r.life/r.max*r.alpha
    for i in range(droplets.size()-1,-1,-1):
        var d=droplets[i];d.life-=dt
        if d.life<=0:d.node.queue_free();droplets.remove_at(i);continue
        d.v.y-=6*dt;d.node.position+=d.v*dt
        d.node.scale=Vector3.ONE*minf(1,d.life/.15)
