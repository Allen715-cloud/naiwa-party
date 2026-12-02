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
    check(is_equal_approx(Laugh.chance(.8),.5) and Laugh.chance(10)<Laugh.chance(2),"infection reaches 50 percent only at face contact and decreases with distance")
    check(Laugh.chance(79)>.05 and Laugh.chance(79)<.051 and Laugh.chance(80)==0,"audible edge approaches five percent; out of range has no roll")
    check(Laugh.audibility(2)>Laugh.audibility(20) and Laugh.audibility(20)>Laugh.audibility(65),"loudness decreases across the entire map diagonal")
    check(not game.laughter.start(b),"Maodie cannot activate frog Q")
    var key=InputEventKey.new();key.keycode=KEY_Q;key.pressed=true;game._unhandled_input(key)
    check(a.laugh_source and a.laugh_left==Laugh.DURATION and a.laugh_cooldown==24,"Q activates authored audio duration and cooldown")
    check(not game.laughter.start(a),"repeated Q cannot restart active laugh")
    await frames();a.wish=Vector2.RIGHT;a.jump_queued=true;a.velocity=Vector3.ZERO;var origin=a.position
    for i in 20:await physics_frame;a.simulate(1./60,true)
    check(Vector2(a.position.x-origin.x,a.position.z-origin.z).length()<.01 and a.velocity.y<1,"voluntary movement and jumping disabled during laugh")
    var ammo=a.ammo;game.mode=2;game._action(a.pid,"primary",0,0);game._action(a.pid,"push",0,0)
    check(a.ammo==ammo and a.attack_left==0 and not game.can_aim(),"laugh locks attacks and ADS")
    game.mode=1
    var n=game.laughter.attempts;game.laughter.tick(.5);check(game.laughter.attempts==n,"no infection roll before one second")
    seed_roll(.5,true);game.laughter.tick(.5)
    check(b.laugh_left>0 and not b.laugh_source,"nearby character becomes a silent infected laugher")
    n=game.laughter.attempts;game.laughter.tick(1);check(game.laughter.attempts==n,"no rerolls while infection animation is playing")
    b.laugh_left=.1;game.laughter.tick(.11);check(b.laugh_recovery==1,"animation grants a full second of recovery")
    a.laugh_pulse=.1;game.laughter.tick(.2);check(game.laughter.attempts==n,"recovery prevents immediate control chain")
    game.laughter.tick(.81);a.laugh_pulse=.01;seed_roll(.5,true);game.laughter.tick(.02)
    check(b.laugh_left>0,"infection checks resume after animation and recovery")
    a.animate(.01,true,true,1,false,0);b.animate(.01,false,true,1,false,0)
    check(a.laugh_pose.audio_player.playing and not b.laugh_pose.audio_player.playing,"only active frog produces laugh audio")
    check(not a.laugh_pose.laugh_face.is_empty() and a.laugh_pose.laugh_face[0].visible,"frog switches to open laugh mouth")
    check(b.laugh_pose.extra.visible and b.laugh_pose.nodes.HandL.position.z>0,"infected cat holds both arms at belly")
    var state=a.state();b.apply_state(state,true);check(b.character_id=="naifrog" and b.laugh_left==a.laugh_left and b.laugh_version==a.laugh_version,"character and skill states replicate")
    b.set_character("maodie");check(b.visual.find_child("Body",true,false)==null or b.character_id=="maodie","switching character rebuilds visuals")
    a.laugh_left=0;a.laugh_source=false;check(not game.laughter.start(a),"cooldown remains after laugh ends")
    game.laughter.reset();a.animate(.01,true,true,1,false,0)
    check(not a.laugh_pose.audio_player.playing and not a.laugh_pose.laugh_face[0].visible,"round reset removes face and audio state")
    game.load_map(game.PARK_NAME);game.skills.reset_round();await frames()
    check(game.map_name=="奶蛙公园" and not game.skills.paper_available,"paper egg is absent from park")
    check(game.room.get_node("Gameplay").get_child_count()==17,"park contains editable spawn markers for all modes")
    check(game.furniture.prompt(a).is_empty() and not is_instance_valid(game.furniture.hinge),"park does not spawn a floating living-room fridge door")
    var pond=game.room.find_child("LilyPond",true,false);check(pond.scene_file_path.begins_with("res://scenes/modules/park/"),"pond is a reusable modular scene")
    b.position=Vector3(0,.1,20);a.position=Vector3(-15.5,.1,-6);a.wish=Vector2.ZERO;a.velocity=Vector3.ZERO;a.yaw=0
    for i in 20:await physics_frame;a.simulate(1./60,true)
    for target in [Vector3(-14.2,.9,-7),Vector3(-12.85,1.9,-9.2),Vector3(-11.5,2.9,-11.4),Vector3(-10.8,3.93,-14)]:await hop(a,target)
    for i in range(2,8):game._add_player(-i,"spawn test",true)
    game.round_number=0;game.round_modes=[0,1,2];game.round_maps=[]
    for mode in 3:
        game._next_round();await frames()
        for p in game.players.values():
            var q=PhysicsShapeQueryParameters3D.new();var shape=CapsuleShape3D.new();shape.radius=.36;shape.height=1.53;q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p.position+Vector3.UP*.8);q.collision_mask=1
            check(game.get_world_3d().direct_space_state.intersect_shape(q).is_empty(),"park mode %d spawn %s has no furniture overlap"%[mode,str(p.position)])
    game.load_map("小白客厅");game.skills.reset_round();check(game.skills.paper_available and is_instance_valid(game.skills.paper_anchor),"returning to living room restores unique paper and furniture")
    game.phase="lobby";game.start_match();check(game.round_maps.count("奶蛙公园")==4 and game.round_maps.count("小白客厅")==4,"eight-round map schedule includes both maps")
    var report={"checks":checks,"failures":failures};FileAccess.open("res://tests/v9_report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("V9_TESTS ",report);game.leave_game();game.queue_free();await create_timer(.3).timeout;quit(1 if failures else 0)
