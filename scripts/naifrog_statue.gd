extends Node3D
# V44: a 奶蛙 statue (bath fountain, summit) built from the real character model, frozen in the
# laugh pose from laugh_pose.gd: eyes squeezed shut, mouth open, leaning forward, hands on the belly.
const LEAN=.48
# V68: a fountain statue (meta "spout": reach, water_y) pours a real stream from its open mouth - droplets
# under gravity that land in the water with a splash, rings and spray, and a looping pour sound.
const MOUTH=Vector3(0,1.625,.5)
const HUMAN_LEAN=.30   # V124: the humanoid model's lean (its head is over its feet already)
var mouth=MOUTH
const SPOUT_GRAVITY=24.0
const SPOUT_UP=6.0
var spout_land=Vector3.ZERO
func _ready():
    var visual=get_child(0)
    if not visual.find_children("LidUpL","",true,false).is_empty() or _has_bone(visual,"LidUpL"):
        # V124: the humanoid 奶蛙 - scripts/frog_human.gd holds its laugh still (lean, hands on the belly, mouth open, eyes shut)
        var FrogHuman=preload("res://scripts/frog_human.gd")
        mouth=visual.transform*(FrogHuman.still(visual,1.0,HUMAN_LEAN)*FrogHuman.MOUTH_OPEN)
        if has_meta("spout"):build_spout(get_meta("spout"))
        return
    if has_meta("spout"):build_spout(get_meta("spout"))
    for n in visual.find_children("*","MeshInstance3D",true,false):
        var label=str(n.name)
        if n.get_blend_shape_count()>0:n.set_blend_shape_value(0,1.0)
        if label.begins_with("Open") or label.begins_with("RestMouth"):n.visible=false
        if label.begins_with("Closed") or label.begins_with("Laugh"):n.visible=true
    var found=visual.find_children("*","Skeleton3D",true,false)
    if found.is_empty():return
    var skeleton:Skeleton3D=found[0];var bones={};var rests={}
    for i in skeleton.get_bone_count():
        bones[skeleton.get_bone_name(i)]=i;rests[skeleton.get_bone_name(i)]=skeleton.get_bone_global_rest(i)
    var body_pose=Transform3D.IDENTITY
    if bones.has("Spine"):
        var pivot=rests["Spine"].origin;var rotation=Basis(Vector3.RIGHT,LEAN)
        body_pose=Transform3D(rotation,pivot-rotation*pivot)
        skeleton.set_bone_global_pose_override(bones["Spine"],body_pose*rests["Spine"],1,true)
    for side in ["L","R"]:
        if not bones.has("Upper"+side):continue
        var s=-1.0 if side=="L" else 1.0
        var upper:Transform3D=rests["Upper"+side];var fore:Transform3D=rests["Fore"+side];var hand:Transform3D=rests["Hand"+side]
        var l1=upper.origin.distance_to(fore.origin);var l2=fore.origin.distance_to(hand.origin)
        var shoulder=body_pose*upper.origin;var wrist=Vector3(s*.64,.95,.29);var pole=Vector3(s,-.2,.10)
        var ray=wrist-shoulder;var d=clampf(ray.length(),absf(l1-l2)+.01,l1+l2-.002);var forward=ray.normalized();wrist=shoulder+forward*d
        var bend=(pole-forward*pole.dot(forward)).normalized()
        var along=(l1*l1-l2*l2+d*d)/(2*d);var elbow=shoulder+forward*along+bend*sqrt(maxf(0,l1*l1-along*along))
        _segment(skeleton,bones["Upper"+side],upper,shoulder,elbow)
        _segment(skeleton,bones["Fore"+side],fore,elbow,wrist)
        _segment(skeleton,bones["Hand"+side],hand,wrist,wrist+hand.basis.y.normalized()*.12)
func _has_bone(visual:Node,bone:String)->bool:
    var found=visual.find_children("*","Skeleton3D",true,false)
    return not found.is_empty() and found[0].find_bone(bone)>=0
func build_spout(spec:Dictionary):
    var mouth=global_transform*self.mouth;var ahead=Vector3(global_basis.z.x,0,global_basis.z.z).normalized()
    var drop=mouth.y-float(spec.water_y);var t=(SPOUT_UP+sqrt(SPOUT_UP*SPOUT_UP+2*SPOUT_GRAVITY*drop))/SPOUT_GRAVITY
    var launch=ahead*float(spec.reach)/t+Vector3.UP*SPOUT_UP
    spout_land=mouth+ahead*float(spec.reach);spout_land.y=float(spec.water_y)
    var water=StandardMaterial3D.new();water.albedo_color=Color(.72,.90,.95,.62);water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;water.roughness=.05;water.metallic_specular=.9;water.emission_enabled=true;water.emission=Color(.30,.42,.46);water.vertex_color_use_as_albedo=true
    # The stream: many stretched droplets aligned with their velocity, a little wider as they fall.
    var stream=spout_particles("SpoutStream",mouth,180,t,water)
    stream.direction=launch.normalized();stream.spread=1.2;stream.initial_velocity_min=launch.length()*.985;stream.initial_velocity_max=launch.length()*1.015
    stream.gravity=Vector3.DOWN*SPOUT_GRAVITY;stream.particle_flag_align_y=true;stream.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE;stream.emission_sphere_radius=.06
    var drop_mesh=CapsuleMesh.new();drop_mesh.radius=.06;drop_mesh.height=.36;drop_mesh.radial_segments=6;drop_mesh.rings=1;stream.mesh=drop_mesh
    stream.scale_amount_min=.75;stream.scale_amount_max=1.25;stream.scale_amount_curve=curve([Vector2(0,.7),Vector2(1,1.35)])
    # Where it lands: droplets thrown back up, spreading rings and a soft white spray.
    var crown=spout_particles("SpoutSplash",spout_land,60,.5,water)
    crown.direction=Vector3.UP;crown.spread=38;crown.initial_velocity_min=1.6;crown.initial_velocity_max=3.4;crown.gravity=Vector3.DOWN*SPOUT_GRAVITY
    crown.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE;crown.emission_sphere_radius=.25;var bead=SphereMesh.new();bead.radius=.045;bead.height=.09;bead.radial_segments=6;bead.rings=3;crown.mesh=bead
    crown.scale_amount_min=.6;crown.scale_amount_max=1.4
    var foam=StandardMaterial3D.new();foam.albedo_color=Color(.92,.98,1.0,.55);foam.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;foam.roughness=.1;foam.vertex_color_use_as_albedo=true
    var rings=spout_particles("SpoutRings",spout_land+Vector3.UP*.03,5,1.4,foam)
    rings.gravity=Vector3.ZERO;rings.initial_velocity_min=0;rings.initial_velocity_max=0;var torus=TorusMesh.new();torus.inner_radius=.45;torus.outer_radius=.49;torus.rings=32;torus.ring_segments=4;rings.mesh=torus
    rings.scale_amount_curve=curve([Vector2(0,.6),Vector2(1,3.2)]);rings.color_ramp=fade_ramp(.45)
    var mist_mat=StandardMaterial3D.new();mist_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mist_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mist_mat.vertex_color_use_as_albedo=true;mist_mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES;mist_mat.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
    var g=GradientTexture2D.new();var gg=Gradient.new();gg.set_color(0,Color(1,1,1,1));gg.set_color(1,Color(1,1,1,0));g.gradient=gg;g.fill=GradientTexture2D.FILL_RADIAL;g.fill_from=Vector2(.5,.5);g.fill_to=Vector2(1,.5);mist_mat.albedo_texture=g
    var mist=spout_particles("SpoutMist",spout_land+Vector3.UP*.2,10,1.1,mist_mat)
    mist.direction=Vector3.UP;mist.spread=50;mist.initial_velocity_min=.4;mist.initial_velocity_max=1.0;mist.gravity=Vector3.UP*.2
    var quad=QuadMesh.new();quad.size=Vector2(.9,.9);mist.mesh=quad;mist.scale_amount_min=.7;mist.scale_amount_max=1.4;mist.color_ramp=fade_ramp(.13)
    var sound=AudioStreamPlayer3D.new();sound.name="SpoutSound";var loop:AudioStreamWAV=load("res://assets/audio/fountain_loop.wav").duplicate()
    loop.loop_mode=AudioStreamWAV.LOOP_FORWARD;loop.loop_begin=0;loop.loop_end=int(loop.get_length()*loop.mix_rate);sound.stream=loop
    sound.volume_db=-7.0;sound.unit_size=7.0;sound.max_distance=70.0;sound.autoplay=true;sound.top_level=true;add_child(sound);sound.global_position=spout_land+Vector3.UP*.4
func spout_particles(label:String,at:Vector3,amount:int,life:float,material:Material)->CPUParticles3D:
    var p=CPUParticles3D.new();p.name=label;p.amount=amount;p.lifetime=life;p.preprocess=life;p.local_coords=false;p.top_level=true;p.material_override=material
    p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(p);p.global_transform=Transform3D(Basis.IDENTITY,at);return p
func curve(points:Array)->Curve:
    var c=Curve.new();c.max_value=4.0
    for v in points:c.add_point(v)
    return c
func fade_ramp(alpha:float)->Gradient:
    var r=Gradient.new();r.set_color(0,Color(1,1,1,alpha));r.set_color(1,Color(1,1,1,0));return r
func _segment(skeleton,bone,rest:Transform3D,a:Vector3,b:Vector3):
    skeleton.set_bone_global_pose_override(bone,Transform3D(Basis(Quaternion(rest.basis.y.normalized(),(b-a).normalized()))*rest.basis,a),1,true)
