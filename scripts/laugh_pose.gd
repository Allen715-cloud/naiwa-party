extends Node3D
var actor
var extra:Node3D
var audio_player:AudioStreamPlayer3D
var audio_version=-1
var open_face=[]
var closed_face=[]
var laugh_face=[]
var skeleton:Skeleton3D
var bones={}
var rests={}
var laugh_blend=0.0
var arm_targets={}
var body_pose=Transform3D.IDENTITY
var smile_mesh:MeshInstance3D
var cat_faces=[]
var cat_air=0.0
var cat_landing=0.0
var cat_was_air=false
var cat_walk=0.0
var frog_air=0.0
var frog_landing=0.0
var frog_was_air=false
var frog_walk=0.0
# V123 candidate 奶蛙 models (player.model_path_override): the V30 hand targets, moved to this rig's shoulders and reach.
var fit={}
# V124 the humanoid candidate (knees, feet, fingers): scripts/frog_human.gd poses the whole skeleton instead.
var human=null
static var old_path:=false   # (comparison shots only: the V30 poses on the new rig)
func setup(p):
    actor=p
    audio_player=AudioStreamPlayer3D.new();audio_player.stream=load("res://assets/audio/naifrog_laugh.wav");audio_player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED;audio_player.max_distance=0;audio_player.max_db=0;audio_player.position.y=1.35;p.add_child(audio_player)
    extra=Node3D.new();actor.visual.add_child(extra)
    var found=actor.visual.find_children("*","Skeleton3D",true,false)
    if not found.is_empty():
        skeleton=found[0]
        for i in skeleton.get_bone_count():
            var name=skeleton.get_bone_name(i);bones[name]=i;rests[name]=skeleton.get_bone_global_rest(i)
        if actor.character_id=="naifrog" and not actor.model_path_override.is_empty() and bones.has("UpperL"):
            for side in ["L","R"]:
                var reach=rests["Upper"+side].origin.distance_to(rests["Fore"+side].origin)+rests["Fore"+side].origin.distance_to(rests["Hand"+side].origin)
                fit[side]={"from":Vector3(-.38 if side=="L" else .38,1.55,.01),"k":reach/.73}
        if actor.character_id=="naifrog" and bones.has("Hips") and bones.has("FootL") and bones.has("IndexL1") and not old_path:
            human=preload("res://scripts/frog_human.gd").new();human.setup(self)
    for n in actor.visual.find_children("*","MeshInstance3D",true,false):
        if n.get_blend_shape_count()>0:
            if actor.character_id=="maodie":cat_faces.append(n)
            else:smile_mesh=n
        if str(n.name).begins_with("Open") or str(n.name).begins_with("RestMouth"):open_face.append(n)
        if str(n.name).begins_with("Closed"):closed_face.append(n)
        if str(n.name).begins_with("Laugh"):laugh_face.append(n)
func bone_segment(name,a,b):
    if not bones.has(name):return
    var rest:Transform3D=rests[name]
    var rotation=Quaternion(rest.basis.y.normalized(),(b-a).normalized())
    skeleton.set_bone_global_pose_override(bones[name],Transform3D(Basis(rotation)*rest.basis,a),1,true)
func arm(side,wrist,finger_dir,pole):
    var upper:Transform3D=rests["Upper"+side];var fore:Transform3D=rests["Fore"+side];var hand:Transform3D=rests["Hand"+side]
    var l1=upper.origin.distance_to(fore.origin);var l2=fore.origin.distance_to(hand.origin)
    var shoulder=body_pose*upper.origin
    if fit.has(side):wrist=shoulder+(wrist-body_pose*fit[side].from)*fit[side].k
    var ray:Vector3=wrist-shoulder;var d=clampf(ray.length(),absf(l1-l2)+.01,l1+l2-.002);var forward=ray.normalized();wrist=shoulder+forward*d
    var bend:Vector3=(pole-forward*pole.dot(forward)).normalized()
    var along=(l1*l1-l2*l2+d*d)/(2*d);var height=sqrt(maxf(0,l1*l1-along*along))
    var elbow=shoulder+forward*along+bend*height
    bone_segment("Upper"+side,shoulder,elbow)
    if actor.character_id=="maodie":
        var ub=Basis(Quaternion(upper.basis.y.normalized(),(elbow-shoulder).normalized()))*upper.basis
        var fb=transported_segment("Fore"+side,elbow,wrist,ub,upper.basis)
        var hb=fb*fore.basis.inverse()*hand.basis
        var natural=hb.y.normalized();var desired=finger_dir.normalized()
        var angle=natural.angle_to(desired)
        var direction=natural.slerp(desired,minf(1.0,deg_to_rad(18.0)/maxf(angle,.0001)))
        transported_segment("Hand"+side,wrist,wrist+direction,fb,fore.basis)
    else:
        bone_segment("Fore"+side,elbow,wrist);bone_segment("Hand"+side,wrist,wrist+finger_dir)
    arm_targets[side]={"shoulder":shoulder,"elbow":elbow,"wrist":wrist,"lengths":Vector2(l1,l2)}
func transported_segment(name:String,origin:Vector3,target:Vector3,parent_pose:Basis,parent_rest:Basis)->Basis:
    var basis=parent_pose*parent_rest.inverse()*rests[name].basis
    basis=Basis(Quaternion(basis.y.normalized(),(target-origin).normalized()))*basis
    skeleton.set_bone_global_pose_override(bones[name],Transform3D(basis,origin),1,true)
    return basis
func pose(dt):
    var game=actor.get_parent();var laughing=actor.alive and actor.laugh_left>0 and game.phase=="playing"
    laugh_blend=move_toward(laugh_blend,1.0 if laughing else 0.0,dt*6)
    extra.visible=false
    if is_instance_valid(smile_mesh):smile_mesh.set_blend_shape_value(0,laugh_blend)
    var expression=laugh_blend
    if actor.character_id=="maodie":
        expression=maxf(laugh_blend*.75,clampf(actor.hiss_time/.15,0,1))
        for n in cat_faces:n.set_blend_shape_value(0,expression)
    var face_threshold=.12 if actor.character_id=="maodie" else .42
    for n in open_face:n.visible=expression<face_threshold
    for n in closed_face:n.visible=laugh_blend>=.42
    for n in laugh_face:n.visible=expression>=face_threshold
    var frog=actor.character_id=="naifrog"
    actor.slap_paw.hide();actor.slap_arm.hide()
    if frog and human==null:
        # V30: tuck and flail in the air, squash on landing, swing arms while moving.
        var frog_airborne=not actor.grounded and actor.alive and game.phase=="playing"
        if frog_was_air and not frog_airborne:frog_landing=1.0
        frog_was_air=frog_airborne
        frog_air=move_toward(frog_air,1.0 if frog_airborne else 0.0,dt*8)
        frog_landing=move_toward(frog_landing,0.0,dt*4.5)
        var frog_moving=actor.grounded and Vector2(actor.velocity.x,actor.velocity.z).length()>.7
        frog_walk=move_toward(frog_walk,(1.6 if actor.sprint else 1.0) if frog_moving else 0.0,dt*6)
        actor.visual.position.y-=.06*frog_landing
        actor.visual.scale.y*=1.0-.07*frog_landing
        actor.visual.scale.x*=1.0+.035*frog_landing
    if not frog:
        var airborne=not actor.grounded and actor.alive
        if cat_was_air and not airborne:cat_landing=1.0
        cat_was_air=airborne
        cat_air=move_toward(cat_air,1.0 if airborne else 0.0,dt*10)
        cat_landing=move_toward(cat_landing,0.0,dt*5)
        var walking=actor.grounded and Vector2(actor.velocity.x,actor.velocity.z).length()>.7
        cat_walk=move_toward(cat_walk,1.0 if walking else 0.0,dt*8)
        actor.visual.position.y-=.018*cat_walk+.045*cat_landing
        actor.visual.rotation.x-=.020*cat_walk
        actor.visual.scale.y*=1.0-.04*cat_landing

    if human!=null:human.pose(dt,laugh_blend)
    elif is_instance_valid(skeleton):
        skeleton.clear_bones_global_pose_override()
        body_pose=Transform3D.IDENTITY
        if frog and bones.has("Spine"):
            var pivot=rests["Spine"].origin
            var bend=(.48+sin(game.elapsed*2.1)*.045+sin(game.elapsed*14)*.012)*laugh_blend
            # V69: lean into the run (more when sprinting) and turn the shoulders against the stride.
            var run=clampf(frog_walk,0,1)*(1-laugh_blend);var sprint=clampf((frog_walk-1.0)/.6,0,1)*(1-laugh_blend)
            bend+=.05*run+.09*sprint
            var rotation=Basis(Vector3.UP,sin(actor.step_time*TAU)*(.05+.03*sprint)*run)*Basis(Vector3.RIGHT,bend)
            body_pose=Transform3D(rotation,pivot-rotation*pivot)
            skeleton.set_bone_global_pose_override(bones["Spine"],body_pose*rests["Spine"],1,true)
        for side in ["L","R"]:
            var s=-1.0 if side=="L" else 1.0
            var hand:Transform3D=rests["Hand"+side];var wrist=hand.origin;var finger_dir=hand.basis.y.normalized()*.12
            var pole:Vector3=rests["Fore"+side].origin-rests["Upper"+side].origin
            if frog and bones.has("Spine"):
                wrist=Vector3(s*.64,.95,.29);pole=Vector3(s,-.2,.10)
            if fit.has(side):finger_dir=Vector3(s*.07,-.95,.31)*.12   # (their bind pose is a T or a wave: hang the hand as V30's does)
            if frog and actor.crouch_blend>0:
                # Crouched: hands reach down to the floor in front of the belly.
                wrist=wrist.lerp(Vector3(s*.42,.30,.78),actor.crouch_blend*(1-laugh_blend));pole=pole.lerp(Vector3(s,.2,-.3),actor.crouch_blend)
            if frog:
                # V69: arms swing opposite to the legs on a real arc - elbows bent and pointing back, the hand
                # coming forward and up past the belly, then back behind the hip; wider and higher when
                # sprinting. In the air they lift out for balance.
                var run=clampf(frog_walk,0,1)*(1-laugh_blend);var sprint=clampf((frog_walk-1.0)/.6,0,1)
                var swing=sin(actor.step_time*TAU+(PI if side=="L" else 0.0));var u=(swing+1)*.5
                var ahead=Vector3(s*.58,1.10,.42).lerp(Vector3(s*.50,1.27,.42),sprint)
                var behind=Vector3(s*.70,.93,-.06).lerp(Vector3(s*.66,1.10,-.25),sprint)
                var arc=behind.lerp(ahead,u)+Vector3(0,.05*swing*swing,0)
                wrist=wrist.lerp(arc,run)
                pole=pole.lerp(Vector3(s*.75,-.35,-.75),run)
                finger_dir=finger_dir.lerp(Vector3(-s*.02,-.11,-.03).lerp(Vector3(-s*.09,.03,.07),u),run)
                wrist=wrist.lerp(Vector3(s*.80,1.34,.16),frog_air*(1-laugh_blend))
                wrist.y-=.05*frog_landing
            if not frog:
                var stride=sin(actor.step_time*TAU+(0 if side=="L" else PI))
                wrist+=Vector3(0,maxf(0,stride)*.12,stride*(.19 if actor.sprint else .13))*cat_walk*(1-laugh_blend)
                var tucked=hand.origin+Vector3(s*.035,.24,.015 if actor.velocity.y>0 else .09)
                wrist=wrist.lerp(tucked,cat_air*(1-laugh_blend))
                wrist.y-=.025*cat_landing
                pole=Vector3(s*.3,-.6,.12)
            var laugh_wrist=Vector3(s*(.15 if frog else .12),(.95 if frog else .60)+sin(game.elapsed*15)*.017,.46 if frog else .55)
            if frog:
                # Palms sit outside the belly surface. Elbows wrap around its
                # sides; the hands overlap neither each other nor the abdomen.
                laugh_wrist=Vector3(s*(.24+sin(game.elapsed*2.1)*.014),1.22+sin(game.elapsed*14+s*.3)*.014,.64)
                if bones.has("Spine"):
                    laugh_wrist=body_pose.affine_inverse()*Vector3(s*(.29+sin(game.elapsed*2.1)*.008),1.13+sin(game.elapsed*14+s*.3)*.010,.73)
            wrist=wrist.lerp(laugh_wrist,laugh_blend);finger_dir=finger_dir.lerp(Vector3(-s*.12,-.035,-.040) if frog else Vector3(-s*.13,-.025,.006),laugh_blend);pole=pole.lerp(Vector3(s,-.14,.48) if frog else Vector3(s*.35,-1,.25),laugh_blend)
            if actor.carry_kind>0 and laugh_blend<.05:
                wrist=Vector3(s*(.46 if actor.carry_kind==2 else .25),1.13 if frog else .78,.67 if frog else .58)
                finger_dir=Vector3(-s*.05,.07,.04);pole=Vector3(s,-.35,.35)
            if side=="R" and actor.attack_left>0 and laugh_blend<.05:
                var t=clampf(1-actor.attack_left/.38,0,1);var rest_wrist:Vector3=Vector3(s*.64,.95,.29) if frog and bones.has("Spine") else hand.origin
                var wind=Vector3(.36,1.00 if frog else .69,.07);var contact=Vector3(.10,1.25 if frog else 1.03,.62 if frog else .60);var follow=Vector3(-.14,1.02 if frog else .86,.55)
                if frog:
                    # V30 body is rounder: keep the swing outside the chest and belly.
                    wind=Vector3(.46,1.22,.10);contact=Vector3(.30,1.42,.86);follow=Vector3(.20,1.28,.82)
                if t<.16:wrist=rest_wrist.lerp(wind,smoothstep(0,.16,t))
                elif t<.28:wrist=wind.lerp(contact,smoothstep(.16,.28,t))
                elif t<.55:wrist=contact.lerp(follow,smoothstep(.28,.55,t))
                else:wrist=follow.lerp(rest_wrist,smoothstep(.55,1,t))
                finger_dir=finger_dir.lerp(Vector3(-.06,-.01,.13),sin(t*PI));pole=Vector3(1,-.12,.15)
                actor.visual.rotation.z-=sin(t*PI)*.075;actor.visual.rotation.x+=sin(t*PI)*.045
            if side=="R" and is_instance_valid(game.attractions) and game.attractions.drinking(actor.pid) and laugh_blend<.05:
                var b=game.attractions.drink_blend(actor.pid)
                wrist=wrist.lerp(Vector3(.16,1.71 if frog else 1.10,.61),b)
                finger_dir=finger_dir.lerp(Vector3(-.03,.07,-.04),b);pole=Vector3(1,-.12,.35)
            # V95: an item in hand (Chaos Crate Brawl, or the rifle) - the arm reaches for its grip.
            var hold=game.party.dark.tp_arm(actor,side) if is_instance_valid(game.party) and game.party.dark else {}
            if not hold.is_empty():wrist=hold.wrist;finger_dir=hold.finger;pole=hold.pole
            wrist=body_pose*wrist;finger_dir=body_pose.basis*finger_dir;pole=body_pose.basis*pole
            arm(side,wrist,finger_dir,pole)
            if frog and laugh_blend>.01:
                var current=skeleton.get_bone_global_pose(bones["Hand"+side])
                var axis=Vector3(-s,-.28,-.08).normalized()
                var normal=(Vector3.FORWARD-axis*Vector3.FORWARD.dot(axis)).normalized()
                var flat=body_pose.basis*Basis(axis.cross(normal),axis,normal)
                if bones.has("Spine"):flat=body_pose.basis*Basis(Vector3.BACK,-s*1.35)*rests["Hand"+side].basis
                var orientation=current.basis.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(),laugh_blend)
                skeleton.set_bone_global_pose_override(bones["Hand"+side],Transform3D(Basis(orientation),arm_targets[side].wrist),1,true)
        if is_instance_valid(game.party) and game.party.dark:game.party.dark.tp_attach(actor,skeleton,bones)   # V95: the item into the paw
        if not frog:
            for side in ["L","R"]:
                if not bones.has("Leg"+side):continue
                var rest:Transform3D=rests["Leg"+side]
                var stride=sin(actor.step_time*TAU+(PI if side=="L" else 0))
                var angle=stride*.28*cat_walk-.25*cat_air+.13*cat_landing
                var origin=rest.origin+Vector3(0,maxf(0,stride)*.045*cat_walk,0)
                skeleton.set_bone_global_pose_override(bones["Leg"+side],Transform3D(Basis(Vector3.RIGHT,angle)*rest.basis,origin),1,true)
            if bones.has("Tail"):
                var rest:Transform3D=rests["Tail"]
                var angle=sin(actor.step_time*3)*.035+.11*cat_air
                skeleton.set_bone_global_pose_override(bones["Tail"],Transform3D(Basis(Vector3.UP,angle)*rest.basis,rest.origin),1,true)
        if frog:
            for side in ["L","R"]:
                if not bones.has("Leg"+side):continue
                var rest:Transform3D=rests["Leg"+side]
                var angle=sin(actor.step_time*TAU+(0 if side=="L" else PI))*.24*frog_walk
                angle-=(.42 if side=="L" else .30)*frog_air
                angle+=.10*frog_landing
                skeleton.set_bone_global_pose_override(bones["Leg"+side],Transform3D(Basis(Vector3.RIGHT,angle)*rest.basis,rest.origin),1,true)
                if bones.has("Shin"+side):   # V123: a rig with knees - the shin folds back as the leg swings through, and tucks in the air
                    var phase=actor.step_time*TAU+(0 if side=="L" else PI)
                    var flex=maxf(0,-cos(phase))*.55*clampf(frog_walk,0,1)+.10*clampf(frog_walk,0,1)+.55*frog_air+.22*frog_landing
                    var shin:Transform3D=rests["Shin"+side];var knee=rest.origin+Basis(Vector3.RIGHT,angle)*(shin.origin-rest.origin)
                    skeleton.set_bone_global_pose_override(bones["Shin"+side],Transform3D(Basis(Vector3.RIGHT,angle+flex)*shin.basis,knee),1,true)
    if laugh_blend>0 and human==null:
        var breath=sin(game.elapsed*2.1)
        if not frog or not bones.has("Spine"):
            actor.visual.rotation.x+=(.07+breath*.12+sin(game.elapsed*14)*.016)*laugh_blend
        actor.visual.rotation.z+=sin(game.elapsed*2.8)*.025*laugh_blend
        actor.visual.position.y-=.025*absf(breath)*laugh_blend
        actor.visual.scale.y*=1+sin(game.elapsed*14)*.009*laugh_blend
    if laughing:
        if frog:actor.feedback.rig.hide()
        actor.gun.hide()
    var sounding=laughing and actor.laugh_source and frog
    if sounding:
        if audio_version!=actor.laugh_version:
            audio_version=actor.laugh_version;audio_player.play(maxf(0,preload("res://scripts/laughter.gd").DURATION-actor.laugh_left))
        var listener=game.local_player();var listener_pos=listener.position if listener and listener.alive else game.camera.position
        var gain=preload("res://scripts/laughter.gd").audibility(actor.position.distance_to(listener_pos))
        audio_player.volume_db=-5+linear_to_db(maxf(gain,.000001))
    else:audio_player.stop()
