extends Node3D
## Cosmetic-only effects. Never participate in damage or collision queries.
var particles: Array=[]
var effects: Array=[]
var clock=0.0
var death_count=0
var spark_mesh: BoxMesh
var fragment_hits=0
var residue:Array=[]

func glow(color: Color, power: float=4.0) -> StandardMaterial3D:
    var m=StandardMaterial3D.new(); m.albedo_color=color; m.emission_enabled=true
    m.emission=color; m.emission_energy_multiplier=power; m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; return m
func ball(pos: Vector3, radius: float, color: Color, life: float, expansion: float=0):
    var n=MeshInstance3D.new(); var s=SphereMesh.new(); s.radius=radius; s.height=radius*2; s.radial_segments=12; s.rings=6
    n.mesh=s; n.material_override=glow(color); add_child(n); n.position=pos
    effects.append({"node":n,"life":life,"max":life,"grow":expansion,"alpha":color.a})
func beam(a: Vector3,b: Vector3,radius: float,color: Color,life: float):
    var n=MeshInstance3D.new(); var m=CylinderMesh.new(); m.top_radius=radius; m.bottom_radius=radius; m.height=maxf(a.distance_to(b),.001); m.radial_segments=12
    n.mesh=m; n.material_override=glow(color,7); add_child(n); n.position=(a+b)*.5
    if a.distance_to(b)>.001:n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
    effects.append({"node":n,"life":life,"max":life,"grow":0.0,"alpha":color.a})
func flash(pos: Vector3,color: Color,energy: float,life: float):
    var n=OmniLight3D.new(); n.light_color=color; n.light_energy=energy; n.omni_range=9; add_child(n); n.position=pos
    effects.append({"node":n,"life":life,"max":life,"grow":0.0})
func laser(a: Vector3,b: Vector3):
    # Hot white core, green inner beam, broad translucent halo and contact corona.
    beam(a,b,.025,Color(1,1,.88,1),.30)
    beam(a,b,.065,Color(.45,1,.13,.65),.35)
    beam(a,b,.16,Color(.2,.8,.06,.10),.42)
    ball(a,.16,Color(.65,1,.23),.30,1.0); ball(b,.19,Color(.9,1,.45),.25,2.5)
    flash(b,Color(.7,1,.2),5,.32)
    sparks(b,Vector3.UP,26,Color(.65,1,.24),8)
func sparks(pos: Vector3,direction: Vector3,count: int,color: Color,speed: float):
    var rng=RandomNumberGenerator.new(); rng.seed=int(pos.x*717+pos.z*371)+int(clock*100)
    if not spark_mesh:spark_mesh=BoxMesh.new();spark_mesh.size=Vector3(.018,.018,.12)
    var shared_material=glow(color,5)
    for i in mini(count,maxi(0,360-particles.size())):
        var n=MeshInstance3D.new(); n.mesh=spark_mesh; n.material_override=shared_material; n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position=pos
        var v=(direction+Vector3(rng.randf_range(-1,1),rng.randf_range(-.5,1),rng.randf_range(-1,1))).normalized()*rng.randf_range(speed*.4,speed)
        particles.append({"node":n,"v":v,"spin":Vector3.ZERO,"life":rng.randf_range(.3,.9),"max":.9,"bounce":0.0})

func death(p,kind: String):
    death_count+=1
    var rng=RandomNumberGenerator.new(); rng.seed=absi(p.pid*1337+p.death_version*53)
    var source: Vector3=p.death_origin+Vector3.UP*.75
    # Pre-fractured textured triangles, built offline in Blender, avoid death-frame stalls.
    var fragments=load("res://assets/models/"+p.character_id+"_fragments.glb").instantiate()
    add_child(fragments); fragments.global_transform=p.visual.global_transform
    fragments.global_position=p.death_origin+p.visual.position
    var remains=load("res://assets/models/"+p.character_id+"_remains.glb").instantiate()
    add_child(remains);remains.global_transform=fragments.global_transform
    var candidates=remains.find_children("*","MeshInstance3D",true,false)
    # Keep two modest recognizable pieces, plus ten short-lived surface shards.
    var parts=candidates.slice(0,2)
    var shards=fragments.find_children("*","MeshInstance3D",true,false)
    for i in mini(10,shards.size()):parts.append(shards[(i*7+p.death_version*3)%shards.size()])
    var count=0
    for n in parts:
        n.reparent(self,true)
        n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        # Shrink around each fragment's own geometric centre, even if its pivot
        # comes from the full character. No full-size limbs left across the floor.
        var center=n.get_aabb().get_center()
        var before=n.transform*center
        var extents=n.get_aabb().size*n.scale.abs()
        var size=maxf(extents.x,maxf(extents.y,extents.z))
        var factor=minf(.62,(.30 if count<2 else .18)/maxf(.01,size))
        n.scale*=factor;n.position+=before-n.transform*center
        var dir=(n.position-source).normalized()+Vector3(rng.randf_range(-.45,.45),rng.randf_range(.4,1),rng.randf_range(-.45,.45))
        var velocity=dir.normalized()*rng.randf_range(2,4.6 if kind=="bomb" else 3.5)
        var life=rng.randf_range(2.8,4.5)
        particles.append({"node":n,"v":velocity,"spin":Vector3(rng.randf_range(-5,5),rng.randf_range(-5,5),rng.randf_range(-5,5)),"life":life,"max":life,"bounce":.18,"collide":true,"retain":count<2,"base_scale":n.scale})
        count+=1
    fragments.queue_free();remains.queue_free()
    var color=Color(1,.42,.07) if kind=="bomb" else Color(.55,1,.22)
    if kind=="bomb":
        ball(source,.4,Color(1,.78,.27,.9),.3,8); ball(source,.65,Color(.65,.2,.05,.2),.65,7); flash(source,Color(1,.46,.12),9,.45)
    sparks(source,Vector3.UP,16,color,6)
    # Ash / dust billows; no opaque screen-filling sphere.
    for i in 4:
        var pos=source+Vector3(rng.randf_range(-.6,.6),rng.randf_range(0,.7),rng.randf_range(-.6,.6))
        ball(pos,.15,Color(.23,.21,.17,.12),1.5,4)

func clear_all():
    for n in residue:
        if is_instance_valid(n):n.queue_free()
    residue.clear()
    for item in particles:
        if is_instance_valid(item.node):item.node.queue_free()
    for item in effects:
        if is_instance_valid(item.node):item.node.queue_free()
    particles.clear(); effects.clear()
func _process(delta: float):
    clock+=delta
    for i in range(particles.size()-1,-1,-1):
        var p=particles[i]
        if not p.get("retain",false):p.life-=delta
        if p.life<=0 or not is_instance_valid(p.node):
            if is_instance_valid(p.node):p.node.queue_free()
            particles.remove_at(i); continue
        p.v.y-=13*delta
        p.node.rotation+=p.spin*delta
        var support=maxf(.015,-(Transform3D(p.node.basis,Vector3.ZERO)*p.node.get_aabb()).position.y) if p.get("collide",false) else .015
        var next=p.node.position+p.v*delta
        var resting=false
        if p.get("collide",false) and p.v.length_squared()>.08:
            var q=PhysicsRayQueryParameters3D.create(p.node.global_position,to_global(next-Vector3.UP*support),1)
            var hit=get_world_3d().direct_space_state.intersect_ray(q)
            # A ray beginning inside furniture reports a zero normal. Let the
            # fragment leave the solid instead of reflecting about an invalid normal.
            if hit and hit.normal.length_squared()>.5:
                next=to_local(hit.position+hit.normal*(support if hit.normal.y>.6 else .035));p.v=p.v.bounce(hit.normal)*p.bounce;p.spin*=.45;fragment_hits+=1
                resting=hit.normal.y>.6 and p.v.length()<.7
        p.node.position=next
        if p.node.position.y<support:
            p.node.position.y=support;p.v.y=absf(p.v.y)*p.bounce;p.v.x*=.65;p.v.z*=.65;p.spin*=.6;resting=p.v.length()<.7
        if resting:
            p.v=Vector3.ZERO;p.spin=Vector3.ZERO
            if p.get("retain",false):
                residue.append(p.node);particles.remove_at(i)
                while residue.size()>18:
                    var oldest=residue.pop_front()
                    if is_instance_valid(oldest):oldest.queue_free()
                continue
        if p.life<2 and not p.get("retain",false):p.node.scale=p.get("base_scale",Vector3.ONE)*maxf(.001,p.life/2)
    for i in range(effects.size()-1,-1,-1):
        var e=effects[i]; e.life-=delta
        if e.life<=0 or not is_instance_valid(e.node):
            if is_instance_valid(e.node):e.node.queue_free()
            effects.remove_at(i); continue
        if e.node is OmniLight3D:e.node.light_energy*=pow(.01,delta/e.max)
        else:
            e.node.scale+=Vector3.ONE*e.grow*delta
            e.node.material_override.albedo_color.a=maxf(0,e.life/e.max)*e.get("alpha",1.0)

func hiss(origin: Vector3,target: Vector3):
    var forward=(target-origin).normalized()
    var side=forward.cross(Vector3.UP).normalized()
    if side.length_squared()<.1:side=Vector3.RIGHT
    # Three curved claw streaks and a translucent expanding breath wave.
    for claw in range(3):
        var center=origin+forward*.52+side*(claw-1)*.14
        for j in range(5):
            var t=float(j)/5; var u=float(j+1)/5
            var a=center+side*(t-.5)*.40+Vector3.UP*(.32-t*.48)+forward*sin(t*PI)*.13
            var b=center+side*(u-.5)*.40+Vector3.UP*(.32-u*.48)+forward*sin(u*PI)*.13
            beam(a,b,.012,Color(1,.85,.44,.85),.28)
    var wave=MeshInstance3D.new(); var ring=TorusMesh.new(); ring.inner_radius=.23; ring.outer_radius=.26; ring.rings=32; ring.ring_segments=6
    wave.mesh=ring; wave.material_override=glow(Color(1,.72,.3,.42),2); add_child(wave)
    wave.position=origin+forward*.7; wave.quaternion=Quaternion(Vector3.UP,forward)
    effects.append({"node":wave,"life":.45,"max":.45,"grow":2.3,"alpha":.42})
    sparks(target,Vector3.UP,8,Color(1,.8,.4),2)

func paper_burst(pos: Vector3):
    flash(pos+Vector3.UP,Color(1,.64,.19),2,.65)
    sparks(pos+Vector3.UP,Vector3.UP,24,Color(1,.82,.45),3)
    for i in range(2):
        var n=MeshInstance3D.new(); var ring=TorusMesh.new(); ring.inner_radius=.43; ring.outer_radius=.47
        n.mesh=ring; n.material_override=glow(Color(1,.72,.26,.6),2); add_child(n); n.position=pos+Vector3.UP*(.1+i*.7)
        effects.append({"node":n,"life":.8,"max":.8,"grow":2.0,"alpha":.6})
