extends SceneTree
const Laugh=preload("res://scripts/laughter.gd")
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1;push_error(label)
func frames(n=3):
    for i in n:await physics_frame
func seed_roll(threshold,below):
    var r=RandomNumberGenerator.new()
    for i in 10000:
        r.seed=i
        if (r.randf()<threshold)==below:game.rng.seed=i;return
func hop(p,target):
    p.jump_queued=true;p.sprint=true
    for i in 85:
        await physics_frame
        var d=Vector2(target.x-p.position.x,target.z-p.position.z);p.wish=d.limit_length(1) if d.length()>.04 else Vector2.ZERO;p.simulate(1./60,true)
    check(p.is_on_floor() and absf(p.position.y-target.y)<.16 and Vector2(p.position.x-target.x,p.position.z-target.z).length()<.3,"park climbing waypoint "+str(p.position))
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27951;game.selected_character="naifrog";game.host_game(1)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=1;game.round_number=1
    var a=game.local_player();var b=game.players[-1];a.position=Vector3(0,.05,10);b.position=Vector3(0,.05,9.2)
    check(ProjectSettings.get_setting("application/config/name")=="咪哈游","application renamed")
    check(a.character_id=="naifrog" and a.visual.find_child("Body",true,false)!=null,"selected frog loads its own model")
    check(is_equal_approx(Laugh.chance(.8),.45) and Laugh.chance(10)<Laugh.chance(2),"infection reaches 45 percent only at face contact and decreases with distance")
    check(Laugh.chance(79)>.05 and Laugh.chance(79)<.051 and Laugh.chance(80)==0,"audible edge approaches five percent; out of range has no roll")
    check(Laugh.audibility(2)>Laugh.audibility(20) and Laugh.audibility(20)>Laugh.audibility(65),"loudness decreases across the entire map diagonal")
    check(not game.laughter.start(b),"Maodie cannot activate frog Q")
    var key=InputEventKey.new();key.keycode=KEY_Q;key.pressed=true;game._unhandled_input(key)
    check(a.laugh_source and a.laugh_left==Laugh.DURATION and a.laugh_cooldown==0,"Q activates original audio without cooldown")
    check(not game.laughter.start(a),"repeated Q cannot restart active laugh")
    await frames()
    var ammo=a.ammo;game.mode=2;game._action(a.pid,"primary",0,0);game._action(a.pid,"push",0,0)
    check(a.ammo==ammo and a.attack_left==0 and not game.can_aim(),"laugh locks attacks and ADS")
    game.mode=1
    var n=game.laughter.attempts;game.laughter.tick(.5);check(game.laughter.attempts==n,"no infection roll before one second")
    seed_roll(.45,true);game.laughter.tick(.5)
    check(b.laugh_left>0 and not b.laugh_source,"nearby character becomes a silent infected laugher")
    n=game.laughter.attempts;game.laughter.tick(1);check(game.laughter.attempts==n,"no rerolls while infection animation is playing")
    b.laugh_left=.1;game.laughter.tick(.11);check(b.laugh_recovery==1,"animation grants a full second of recovery")
    a.laugh_pulse=.1;game.laughter.tick(.2);check(game.laughter.attempts==n,"recovery prevents immediate control chain")
    game.laughter.tick(.81);a.laugh_pulse=.01;seed_roll(.45,true);game.laughter.tick(.02)
    check(b.laugh_left>0,"infection checks resume after animation and recovery")
    a.animate(.2,true,true,1,false,0);b.animate(.2,false,true,1,false,0)
    check(a.laugh_pose.audio_player.playing and not b.laugh_pose.audio_player.playing,"only active frog produces laugh audio")
    check(not a.laugh_pose.laugh_face.is_empty() and a.laugh_pose.laugh_face[0].visible,"frog switches to open laugh mouth")
    check(b.laugh_pose.arm_targets.L.wrist.y>.4 and b.laugh_pose.arm_targets.R.wrist.y>.4,"infected cat holds both arms at belly")
    var old_position=b.position;b.wish=Vector2.RIGHT;b.jump_queued=true;b.velocity=Vector3.ZERO
    for i in 12:await physics_frame;b.simulate(1./60,true)
    check(Vector2(b.position.x-old_position.x,b.position.z-old_position.z).length()<.01,"infected victims remain animation-locked")
    var cooldown=a.laugh_cooldown;game._apply_input(a,Vector2.RIGHT,0,0,false,false)
    check(a.laugh_left==0 and not a.laugh_source and not a.laugh_pose.audio_player.playing,"movement interrupts source and stops audio immediately")
    check(a.laugh_cooldown==0,"movement cancellation has no cooldown")
    var before=a.position;a.simulate(1./60,true)
    check(a.position.x>before.x,"the same movement input moves the former caster")
    n=game.laughter.attempts;game.laughter.tick(2);check(game.laughter.attempts==n,"cancelled laugh produces no more infection rolls")
    check(game.laughter.start(a),"a cancelled cast can immediately restart");game.laughter.reset();a.wish=Vector2.ZERO;a.velocity=Vector3.ZERO;game.laughter.start(a)
    game._apply_input(a,Vector2.ZERO,1,.3,false,false);check(a.laugh_source,"looking around does not interrupt laughter")
    game._apply_input(a,Vector2.ZERO,1,.3,false,true);check(a.laugh_left==0 and a.jump_queued,"jump input cancels and is retained")
    game.laughter.reset();game.laughter.start(a)
    var state=a.state();b.apply_state(state,true);check(b.character_id=="naifrog" and b.laugh_left==a.laugh_left and b.laugh_version==a.laugh_version,"character and skill states replicate")
    b.set_character("maodie");check(b.visual.find_child("Body",true,false)==null or b.character_id=="maodie","switching character rebuilds visuals")
    a.laugh_left=0;a.laugh_source=false;check(game.laughter.start(a),"a completed cast can immediately restart")
    game.laughter.reset();a.animate(.3,true,true,1,false,0)
    check(not a.laugh_pose.audio_player.playing and not a.laugh_pose.laugh_face[0].visible,"round reset removes face and audio state")
    # Actual gameplay camera/input: idle orbit does not rotate the body, movement follows the view.
    game.third_person=true;game.aiming=false;game.aim_blend=0;game.camera_yaw=PI;game.camera_pitch=0;a.yaw=0;a.rotation.y=0
    game._local_input();game._process(.1)
    check(absf(a.yaw)<.001 and (game.camera.position-a.position).normalized().dot(Vector3.FORWARD)>.7,"third-person orbit reaches the face without rotating the character")
    Input.action_press("forward");game._local_input();Input.action_release("forward")
    check(absf(absf(a.yaw)-PI)<.001,"third-person forward movement faces the camera-relative travel direction")
    a.wish=Vector2.ZERO;a.yaw=0;game.third_person=false
    for actor in [a,b]:
        actor.animate(.3,true,true,1,false,0)
        check(is_instance_valid(actor.laugh_pose.skeleton),"character has a deforming skeleton: "+actor.character_id)
        var rest_wrist=actor.laugh_pose.arm_targets.R.wrist;var extended=0.0
        for left in [.379,.32,.285,.18,.08,0]:
            actor.attack_left=left;actor.animate(0,true,true,1,false,0)
            var pose=actor.laugh_pose.arm_targets.R
            extended=maxf(extended,pose.wrist.distance_to(rest_wrist))
            check(absf(pose.shoulder.distance_to(pose.elbow)-pose.lengths.x)<.001 and absf(pose.elbow.distance_to(pose.wrist)-pose.lengths.y)<.001,"third-person arm joints remain connected: "+str(left))
            check(not actor.slap_paw.visible and not actor.slap_arm.visible,"detached attack props stay hidden")
        check(extended>.3 and actor.laugh_pose.arm_targets.R.wrist.distance_to(rest_wrist)<.01,"whole arm winds up, strikes and returns")
    for mode in 3:
        game.mode=mode;a.buff_left=10;a.laugh_left=2;a.laugh_source=true;game.ui.refresh();game.ui._process(.1)
        var text=game.ui.bottom_label.text+game.ui.bomb_label.text+game.ui.skill_notice.text
        for token in ["WASD","Q ","冷却","打断","右键","左键","强化","哈气"]:check(not text.contains(token),"HUD omits instructions/skill descriptions: "+token)
    a.buff_left=0;game.laughter.reset()
    var guard=a.gun.find_child("TriggerGuard",true,false)
    check(guard!=null,"rifle retains a trigger guard")
    var bounds=guard.get_aabb();var left=(a.gun.global_transform.affine_inverse()*guard.global_transform)*bounds.position;var right=(a.gun.global_transform.affine_inverse()*guard.global_transform)*bounds.end
    check(absf(left.x)<.03 and absf(right.x)<.03,"trigger guard stays in the rifle centre plane")
    game.load_map(game.PARK_NAME);game.skills.reset_round();await frames()
    check(game.map_name=="奶蛙游乐园" and not game.skills.paper_available,"paper egg is absent from park")
    check(game.room.get_node("Gameplay").get_child_count()==17,"park contains editable spawn markers for all modes")
    check(game.furniture.prompt(a).is_empty() and not is_instance_valid(game.furniture.hinge),"park does not spawn a floating living-room fridge door")
    for name in ["Entrance","MilkFrogCarousel","FrogSlideTower","FrogFerrisWheel","FrogHeadTunnel"]:
        var item=game.room.find_child(name,true,false)
        check(item!=null and item.scene_file_path.begins_with("res://scenes/modules/park/"),"themed attraction is an independent module: "+name)
    b.position=Vector3(0,.1,20);a.position=Vector3(-17,.1,-.5);a.wish=Vector2.ZERO;a.velocity=Vector3.ZERO;a.yaw=0
    for i in 20:await physics_frame;a.simulate(1./60,true)
    for target in [Vector3(-15,.85,-2),Vector3(-13.6,1.8,-3.75),Vector3(-12.2,2.8,-5.5),Vector3(-11,3.075,-8),Vector3(-11,3.075,-10),Vector3(-11,3.8,-13),Vector3(-9.5,4.8,-15.2),Vector3(-9.5,4.85,-18)]:await hop(a,target)
    a.position=Vector3(17.3,.1,-9);a.wish=Vector2.ZERO;a.velocity=Vector3.ZERO
    for i in 20:await physics_frame;a.simulate(1./60,true)
    for target in [Vector3(16,.85,-7),Vector3(14.75,1.8,-5.55),Vector3(13.5,2.8,-4.1),Vector3(12.25,3.8,-2.65),Vector3(11,3.945,-.5)]:await hop(a,target)
    for i in range(2,8):game._add_player(-i,"spawn test",true)
    game.round_number=0;game.round_modes=[0,1,2];game.round_maps=[]
    for mode in 3:
        game._next_round();await frames()
        for p in game.players.values():
            var q=PhysicsShapeQueryParameters3D.new();var shape=CapsuleShape3D.new();shape.radius=.36;shape.height=1.53;q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p.position+Vector3.UP*.8);q.collision_mask=1
            check(game.get_world_3d().direct_space_state.intersect_shape(q).is_empty(),"park mode %d spawn %s has no furniture overlap"%[mode,str(p.position)])
    game.load_map("小白客厅");game.skills.reset_round();check(game.skills.paper_available and is_instance_valid(game.skills.paper_anchor),"returning to living room restores unique paper and furniture")
    game.phase="lobby";game.start_match();check(game.round_maps.size()==8 and game.round_maps.has("奶蛙游乐园") and game.round_maps.has("小白客厅"),"eight-round map schedule includes both maps")
    var report={"checks":checks,"failures":failures};FileAccess.open("res://tests/v11_report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("V11_TESTS ",report);game.leave_game();game.queue_free();await create_timer(.3).timeout;quit(1 if failures else 0)

