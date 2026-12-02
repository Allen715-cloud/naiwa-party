extends CharacterBody3D

var death_version=0
var death_kind="timeout"
var death_origin=Vector3.ZERO
var pid: int
var nickname = "耄耋"
var score = 0
var alive = true
var finished = false
var team = -1
var carry_kind=0
var ammo = 5
var bot = false
var yaw = 0.0
var pitch = 0.0
var wish = Vector2.ZERO
var sprint = false
var jump_queued = false
var push = Vector3.ZERO
var action_cd = 0.0
var hiss_cd = 0.0
var hiss_time = 0.0
var recoil = 0.0
var last_input = 0.0
var target_pos = Vector3.ZERO
var visual: Node3D
var tag: Label3D
var bomb_mesh: MeshInstance3D
var holding_bomb=false
var bomb_label: Label3D
var gun: Node3D
var steady:=false   # V101 (host): this shot was taken through the scope
var step_time = 0.0
var motion: Dictionary
var limb_nodes: Array = []
var hiss_mouth: MeshInstance3D
var view_paw: Node3D
var feedback
var foot_ticker=0.0
var character_id="maodie"
# V48 character select: true once this player has locked in a character for the match.
var locked=false
var model_path_override=""
var laugh_left=0.0
var laugh_cooldown=0.0
var laugh_recovery=0.0
var laugh_pulse=0.0
var laugh_source=false
var laugh_version=0
var laugh_pose
var buff_left=0.0
var proc_count=0
var revive_count=0
var revive_wait=0.0
var revive_grace=0.0
var last_push_by=0
var last_push_time=-100.0
var bomb_from=0
var grounded=false
var attack_left=0.0
var look_yaw=0.0
var look_pitch=0.0
var look_ready=false
var look_moved=false
var red_body_yaw=0.0
var attack_dir=Vector3.FORWARD
var hit_react=0.0
var last_hiss_audio=-100.0
var slap_paw: Node3D
var slap_arm: MeshInstance3D
var foot_variants={}
var own_foot_audio: AudioStreamPlayer
var last_foot_index=-1
var foot_count=0
var was_grounded=false
var jump_buffer=0.0
var coyote_time=0.0
var foot_distance=0.0
var previous_foot_position=Vector3.ZERO
var foot_position_ready=false
var cosmetic_rng=RandomNumberGenerator.new()
# V34 body size: 4 units = 1 m. 耄耋 66 cm, 奶蛙 76 cm. Model scale, standing capsule and eye height.
const BODY={"maodie":{"scale":1.462,"height":2.64,"stand":2.60,"radius":.47,"eye":2.25},"naifrog":{"scale":1.370,"height":3.04,"stand":2.98,"radius":.47,"eye":2.70}}
# Crouched capsule fits beneath a 75 cm dining table (underside of the apron at 2.54 units).
const CROUCH_HEIGHT=1.95
const CROUCH_SPEED=.5
# V36 jump: apex (10^2)/(2*23) = 2.17 units = 54 cm, clears a 45 cm stool or chair seat
# from the floor; 12% more horizontal speed in the air for longer jumps.
const JUMP_SPEED=10.0
const AIR_SPEED_BONUS=1.12
var crouch_wish=false
var crouching=false
var crouch_blend=0.0
var body_shape:CapsuleShape3D
var body_cs:CollisionShape3D

func _ready():
    collision_layer = 2
    collision_mask = 3
    floor_snap_length = 0.2
    platform_floor_layers=0 # Moving rides carry contacts explicitly on the authority.
    body_cs = CollisionShape3D.new(); body_shape = CapsuleShape3D.new()
    body_cs.shape = body_shape; add_child(body_cs); apply_body()
    visual = load(model_path_override if not model_path_override.is_empty() else "res://assets/models/"+character_id+".glb").instantiate()
    add_child(visual); visual.rotation.y = PI
    for limb_name in ["ArmL", "ArmR", "LegL", "LegR"]:
        limb_nodes.append(visual.find_child(limb_name, true, false))
    hiss_mouth=MeshInstance3D.new(); var mouth=SphereMesh.new(); mouth.radius=.065; mouth.height=.12; hiss_mouth.mesh=mouth
    hiss_mouth.position=Vector3(0,1.21,.40); hiss_mouth.scale.z=.26
    var mouth_mat=StandardMaterial3D.new(); mouth_mat.albedo_color=Color("432326"); hiss_mouth.material_override=mouth_mat; visual.add_child(hiss_mouth); hiss_mouth.hide()
    var paw_mat=StandardMaterial3D.new(); paw_mat.albedo_color=Color("b58b57"); paw_mat.roughness=.9
    feedback=preload("res://scripts/cat_feedback.gd").new(); add_child(feedback); feedback.setup(self); view_paw=feedback.paw
    for surface in ["tile","wood","fabric","water"]:  # V69 water: wading steps in the pools
        foot_variants[surface]=[]
        for i in range(4):foot_variants[surface].append(load("res://assets/audio/paw_%s_%d.wav"%[surface,i]))
    cosmetic_rng.seed=absi(pid*279+17); foot_ticker=cosmetic_rng.randf()*.3
    own_foot_audio=AudioStreamPlayer.new(); add_child(own_foot_audio)
    slap_paw=Node3D.new(); add_child(slap_paw)
    slap_arm=MeshInstance3D.new(); var arm_mesh=CylinderMesh.new(); arm_mesh.top_radius=.09; arm_mesh.bottom_radius=.12; arm_mesh.height=1; slap_arm.mesh=arm_mesh; slap_arm.material_override=paw_mat; add_child(slap_arm)
    for root_paw in [slap_paw]:
        var palm=MeshInstance3D.new(); var palm_mesh=SphereMesh.new(); palm_mesh.radius=.14; palm_mesh.height=.35; palm.mesh=palm_mesh; palm.material_override=paw_mat; root_paw.add_child(palm)
        for i in range(3):
            var toe=MeshInstance3D.new(); var toe_mesh=SphereMesh.new(); toe_mesh.radius=.068; toe_mesh.height=.15; toe.mesh=toe_mesh; toe.material_override=paw_mat; toe.position=Vector3((i-1)*.08,.12,-.045); root_paw.add_child(toe)
    motion = JSON.parse_string(FileAccess.get_file_as_string("res://assets/motion/walk.json"))
    tag = Label3D.new(); tag.position.y = 1.98; tag.font_size = 32; tag.pixel_size = .0055
    tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.no_depth_test = false
    tag.outline_size = 10; tag.font = preload("res://scripts/ui_fonts.gd").weight(800); add_child(tag)
    bomb_mesh = MeshInstance3D.new(); var sphere = SphereMesh.new(); sphere.radius = .23; sphere.height = .46
    bomb_mesh.mesh = sphere; bomb_mesh.position = Vector3(.48, .95, -.22)
    var bm = StandardMaterial3D.new(); bm.albedo_color = Color("292e30"); bm.metallic = .7; bm.roughness = .3
    bomb_mesh.material_override = bm; add_child(bomb_mesh); bomb_mesh.hide()
    bomb_label = Label3D.new(); bomb_label.position.y = 2.3; bomb_label.font_size = 55; bomb_label.pixel_size = .009
    bomb_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bomb_label.modulate = Color("ffb259"); bomb_label.outline_size = 12; bomb_label.font = preload("res://scripts/ui_fonts.gd").weight(900); add_child(bomb_label)
    gun = Node3D.new(); gun.position = Vector3(.4, 1.04, -.25); add_child(gun)
    gun.add_child(load("res://assets/models/rifle_v89.glb").instantiate())  # V89: the new bolt-action rifle (scope, bolt, walnut stock)
    laugh_pose=preload("res://scripts/laugh_pose.gd").new();add_child(laugh_pose);laugh_pose.setup(self)

func set_character(id:String):
    if id not in ["maodie","naifrog"]:id="maodie"
    if id==character_id:return
    character_id=id
    if not is_node_ready():return
    if is_instance_valid(laugh_pose):laugh_pose.audio_player.free();laugh_pose.free()
    feedback.free();visual.free();limb_nodes.clear();apply_body()
    visual=load(model_path_override if not model_path_override.is_empty() else "res://assets/models/"+id+".glb").instantiate();add_child(visual);visual.rotation.y=PI
    for limb in ["ArmL","ArmR","LegL","LegR"]:limb_nodes.append(visual.find_child(limb,true,false))
    hiss_mouth=MeshInstance3D.new();var sphere=SphereMesh.new();sphere.radius=.065;sphere.height=.12;hiss_mouth.mesh=sphere;hiss_mouth.position=Vector3(0,1.21,.40);hiss_mouth.scale.z=.26
    var m=StandardMaterial3D.new();m.albedo_color=Color("432326");hiss_mouth.material_override=m;visual.add_child(hiss_mouth);hiss_mouth.hide()
    feedback=preload("res://scripts/cat_feedback.gd").new();add_child(feedback);feedback.setup(self);view_paw=feedback.paw
    laugh_pose=preload("res://scripts/laugh_pose.gd").new();add_child(laugh_pose);laugh_pose.setup(self)

func _gun_part(pos: Vector3, size: Vector3, col: Color):
    var mesh = MeshInstance3D.new(); var box = BoxMesh.new(); box.size = size; mesh.mesh = box
    var m = StandardMaterial3D.new(); m.albedo_color = col; m.roughness = .45; mesh.material_override = m; mesh.position = pos; gun.add_child(mesh)

func simulate(delta: float, active: bool):
    action_cd = maxf(0, action_cd-delta); hiss_cd = maxf(0,hiss_cd-delta)
    if not alive or finished:
        jump_buffer=0;coyote_time=0;jump_queued=false;foot_distance=0
        velocity = Vector3.ZERO; return
    var dir = Vector3(wish.x, 0, wish.y).rotated(Vector3.UP, yaw) if active and laugh_left<=0 else Vector3.ZERO
    update_crouch()
    var speed = 7.0 if sprint and carry_kind!=2 and not crouching else 4.3
    if crouching:speed=4.3*CROUCH_SPEED
    if carry_kind==1:speed*=.82
    elif carry_kind==2:speed*=.74
    if buff_left>0:speed*=1.09; push=Vector3.ZERO
    if not is_on_floor():speed*=AIR_SPEED_BONUS
    velocity.x = dir.x*speed + push.x; velocity.z = dir.z*speed + push.z
    push = push.move_toward(Vector3.ZERO, 12*delta)
    if laugh_left>0:jump_queued=false;jump_buffer=0
    if crouching:jump_queued=false
    if jump_queued:jump_buffer=.10
    else:jump_buffer=maxf(0,jump_buffer-delta)
    coyote_time=.075 if is_on_floor() else maxf(0,coyote_time-delta)
    if jump_buffer>0 and coyote_time>0 and active:
        velocity.y=JUMP_SPEED; jump_buffer=0; coyote_time=0
    # A mechanism may apply an upward impulse while last frame still says floor.
    # Preserve it through the first move_and_slide instead of cancelling launch.
    elif not is_on_floor() or velocity.y>0:velocity.y-=23*delta
    else:velocity.y=-.1
    jump_queued=false
    if is_instance_valid(get_parent().attractions):get_parent().attractions.before_motion(self,delta)
    move_and_slide()
    grounded=is_on_floor()
    rotation.y = yaw
    if position.y < -8 and get_parent().mode!=10: position = Vector3(0,2,12)   # (V110: 车车爆's mountain has its own: rally_mode.gd)

func animate(delta: float, local: bool, third_person: bool, mode: int, has_bomb: bool, fuse_left: float):
    crouch_blend=move_toward(crouch_blend,1.0 if crouching else 0.0,delta*7)
    gun.top_level=false;gun.position=Vector3(.4,1.04,-.25)*body_scale()*(1-.3*crouch_blend);gun.rotation=Vector3.ZERO
    tag.position.y=body_height()+.4;bomb_mesh.position=Vector3(.48,.95,-.22)*body_scale()*(1-.3*crouch_blend)
    visual.visible = alive and (not local or third_person)
    gun.visible = alive and get_parent().holds_rifle(self) and not (local and not third_person and attack_left>0) and not (local and get_parent().scoped())
    tag.visible = alive and not local
    tag.text = nickname
    tag.modulate = preload("res://scripts/rules.gd").team_color(mode,team)
    holding_bomb=has_bomb and alive
    bomb_mesh.visible = holding_bomb and (not local or third_person)  # V69: first person holds it in the view hand
    bomb_label.visible = has_bomb and alive and not local
    bomb_label.text = "%.1fs" % fuse_left
    step_time += delta * (1.6 if sprint else 1.0)
    hiss_time = maxf(0,hiss_time-delta); recoil = maxf(0,recoil-delta*4)
    var walking = Vector2(velocity.x,velocity.z).length() > .7 and grounded and get_parent().phase=="playing"
    foot_ticker+=delta
    if not foot_position_ready:previous_foot_position=position; foot_position_ready=true
    var travelled=Vector2(position.x-previous_foot_position.x,position.z-previous_foot_position.z).length()
    previous_foot_position=position
    if travelled>1.5:foot_distance=0
    elif walking and local:foot_distance+=travelled
    if not walking:foot_distance=0
    if walking and alive and foot_distance>(1.65 if sprint else 1.48) and foot_ticker>.18:
        play_footstep(local,false); foot_ticker=0; foot_distance=0
    if grounded and not was_grounded and alive and get_parent().phase=="playing" and step_time>.4:
        play_footstep(local,true); foot_ticker=0; foot_distance=0
    was_grounded=grounded
    hiss_mouth.visible=false # V28: expression is part of the skinned cat face.
    attack_left=maxf(0,attack_left-delta); hit_react=maxf(0,hit_react-delta)
    var attack_t=1-attack_left/.38
    var sweep=sin(attack_t*PI) if attack_left>0 else 0.0
    feedback.update_pose(local,third_person,mode)
    slap_paw.visible=alive and attack_left>0 and (not local or third_person)
    var relative=attack_dir.rotated(Vector3.UP,-yaw); relative.y=0
    if relative.length_squared()<.01:relative=Vector3.FORWARD
    slap_paw.position=relative.normalized()*(.35+sweep*.52)+Vector3(0,1.00+sweep*.23,0)
    slap_paw.rotation=Vector3(-PI/2,atan2(-relative.x,-relative.z),lerpf(-.8,1.0,sweep))
    slap_arm.visible=slap_paw.visible
    var shoulder=Vector3(.19,.87,-.12); var arm_delta=slap_paw.position-shoulder
    slap_arm.position=(shoulder+slap_paw.position)*.5; slap_arm.scale.y=maxf(.01,arm_delta.length())
    if arm_delta.length()>.01:slap_arm.quaternion=Quaternion(Vector3.UP,arm_delta.normalized())
    var idx = int(fmod(step_time, 1.0)*motion.left.size())
    for i in range(limb_nodes.size()):
        if is_instance_valid(limb_nodes[i]):
            var angle = float(motion.left[idx] if i%2==0 else motion.right[idx]) + .12
            limb_nodes[i].rotation.x = angle if walking else 0.0
    # Crouch: squash down to the crouched capsule and lean forward a little.
    # Lean forward 20 deg, then squash the rest of the way down to the crouched capsule.
    var lean=deg_to_rad(20.0)*crouch_blend
    var squash=lerpf(1.0,(CROUCH_HEIGHT-.05)/(float(body().height)*cos(deg_to_rad(20.0))),crouch_blend)
    visual.scale = Vector3(1+sin(hiss_time*18)*.025+crouch_blend*.06, (1+sin(step_time*3)*.009)*squash, 1+crouch_blend*.04)*body_scale()
    visual.rotation.x = (-.12 if hiss_time>0 else 0)+hit_react*.7-lean
    # A seated feline rocks through its shoulders rather than swinging detached human arms.
    visual.position.y=absf(sin(step_time*TAU*2))*(.014 if character_id=="maodie" else .045) if walking else 0.0
    visual.rotation.z=float(motion.left[idx])*.08 if walking else 0.0
    gun.rotation.x = pitch-recoil*.3
    gun.rotation.z = sin(step_time*4)*.02 + (.25 if action_cd > .6 else 0)
    laugh_pose.pose(delta)

func state() -> Dictionary:
    return {"carry":carry_kind,"p":position,"v":velocity,"y":yaw,"t":pitch,"s":score,"a":alive,"f":finished,"team":team,"ammo":ammo,"cd":action_cd,"hc":hiss_cd,"n":nickname,"bot":bot,"dv":death_version,"dk":death_kind,"dp":death_origin,"buff":buff_left,"procs":proc_count,"revives":revive_count,"rw":revive_wait,"ground":grounded,"char":character_id,"laugh":laugh_left,"laugh_cd":laugh_cooldown,"laugh_src":laugh_source,"laugh_ver":laugh_version,"laugh_recovery":laugh_recovery,"cr":crouching,"lk":locked}

func apply_state(s: Dictionary, instant: bool = false):
    death_version=s.get("dv",0); death_kind=s.get("dk","timeout"); death_origin=s.get("dp",s.p)
    buff_left=s.get("buff",0); proc_count=s.get("procs",0); revive_count=s.get("revives",0); revive_wait=s.get("rw",0); grounded=s.get("ground",false); set_character(s.get("char","maodie"))
    laugh_left=s.get("laugh",0);laugh_cooldown=s.get("laugh_cd",0);laugh_source=s.get("laugh_src",false);laugh_version=s.get("laugh_ver",0);laugh_recovery=s.get("laugh_recovery",0)
    carry_kind=s.get("carry",0);locked=s.get("lk",false)
    var cr=s.get("cr",false)
    if cr!=crouching:crouching=cr;apply_body()
    target_pos = s.p
    if instant: position = target_pos
    velocity=s.v; yaw=s.y; pitch=s.t; score=s.s; alive=s.a; finished=s.f
    team=s.team; ammo=s.ammo; action_cd=s.cd; hiss_cd=s.hc; nickname=s.n; bot=s.bot
    collision_layer = 2 if alive and not finished else 0
    rotation.y = yaw

func foot_surface() -> String:
    var hit=get_parent()._ray(position+Vector3.UP*.25,position-Vector3.UP*.35,[get_rid()])
    var surface=str(hit.collider.name).to_lower() if hit else ""
    if hit and hit.collider.has_meta("foot_surface"):return str(hit.collider.get_meta("foot_surface"))
    if position.y<.3:return "tile"
    if "cushion" in surface or "quilt" in surface or "blanket" in surface:return "fabric"
    if "fridge" in surface or "crt" in surface:return "tile"
    return "wood"
func play_footstep(local: bool,landing: bool):
    if not local or pid!=get_parent().local_id() or not alive or finished or get_parent().phase!="playing" or get_parent().step_volume<=0:return
    var wading=is_instance_valid(get_parent().arena_features) and get_parent().arena_features.pool_at(position)!=null
    var index=cosmetic_rng.randi_range(0,2)
    if index>=last_foot_index:index+=1
    index=clampi(index,0,3); last_foot_index=index
    var speaker=own_foot_audio
    speaker.stream=foot_variants["water" if wading else foot_surface()][index]
    speaker.pitch_scale=cosmetic_rng.randf_range(.99,1.065)*(.96 if landing else 1.0)
    speaker.volume_db=(-11.0 if wading else -7.0)+linear_to_db(get_parent().step_volume)+(.8 if landing else (.4 if sprint else 0))
    speaker.play(); foot_count+=1

func body()->Dictionary:return BODY.get(character_id,BODY.maodie)
func body_scale()->float:return float(body().scale)
func body_height()->float:return lerpf(float(body().height),CROUCH_HEIGHT,crouch_blend)
func eye_height()->float:return lerpf(float(body().eye),CROUCH_HEIGHT*.86,crouch_blend)
func apply_body():
    if body_shape==null:return
    var h=CROUCH_HEIGHT if crouching else float(body().stand)
    body_shape.radius=float(body().radius);body_shape.height=h;body_cs.position.y=h/2
func can_stand()->bool:
    if not is_inside_tree():return true
    var q=PhysicsShapeQueryParameters3D.new();var s=CapsuleShape3D.new();s.radius=float(body().radius)-.02;s.height=float(body().stand)
    q.shape=s;q.transform=Transform3D(Basis.IDENTITY,global_position+Vector3.UP*(s.height/2+.03));q.collision_mask=1;q.exclude=[get_rid()]
    return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func update_crouch():
    if collision_layer==0 and collision_mask==0 and get_parent().mode==10:return  # V108: seated in a car (the race sets the posture)
    # Bots duck automatically when the way ahead is only passable crouched.
    if bot and wish.length_squared()>.01 and is_inside_tree():
        var ahead=Vector3(wish.x,0,wish.y).rotated(Vector3.UP,yaw).normalized()*.7
        var q=PhysicsShapeQueryParameters3D.new();var s=CapsuleShape3D.new();s.radius=float(body().radius);s.height=float(body().stand)
        q.shape=s;q.transform=Transform3D(Basis.IDENTITY,global_position+ahead+Vector3.UP*(s.height/2+.25));q.collision_mask=1
        var blocked=not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
        # V69: only a low gap a crouched body fits through - not a wall or a crate to jump onto.
        if blocked:
            var low=CapsuleShape3D.new();low.radius=s.radius;low.height=CROUCH_HEIGHT-.05
            q.shape=low;q.transform=Transform3D(Basis.IDENTITY,global_position+ahead+Vector3.UP*(low.height/2+.25))
            blocked=get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
        crouch_wish=blocked and s.height>CROUCH_HEIGHT
    var want=crouch_wish and alive and not finished
    # Stay down while something is overhead, even if the key was released.
    var next=want or (crouching and not can_stand())
    if next!=crouching:crouching=next;apply_body()