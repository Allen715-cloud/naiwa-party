extends SceneTree
var game
var checks=0
var failures=[]
func _initialize():run.call_deferred()
func check(ok,message):
    checks+=1
    if not ok:failures.append(message);push_error(message)
func settle(p,frames=8):
    for i in frames:await physics_frame;p.simulate(1./60,true)
func run():
    Engine.physics_ticks_per_second=480
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28027;game.host_game(0);game.set_process(false);game.set_physics_process(false)
    game.phase="playing";game.mode=3;game.party.set_process(false);game.vfx.set_process(false)
    var p=game.local_player();p.wish=Vector2.ZERO;p.sprint=false
    for map in game.Maps.NAMES:
        game.load_map(map)
        check(game.room.find_children("*","Label3D",true,false).is_empty(),map+" has no static map/equipment names")
    game.load_map("曼巴烧烤摊")
    check(not game.room.has_node("Dressing/maodie") and game.room.find_child("CatSignPlinth",true,false)==null,"market cat statue and collision pedestal removed")
    var variants={};var displays=0
    for stall in game.room.get_node("Furniture").get_children():
        if not stall.has_node("CounterDisplay"):continue
        var food=stall.get_node("CounterDisplay");displays+=1;variants[food.get_meta("food_variant")]=true
        check(stall.scene_file_path.contains("market_stall_"),"stall remains an independent module")
        var bounds=AABB();var first=true
        for mesh in food.find_children("*","MeshInstance3D",true,false):
            var b=food.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
            bounds=b if first else bounds.merge(b);first=false
        check(bounds.position.y>=-.001 and bounds.position.y<.05,"food display rests on counter")
        check(bounds.position.x>=-2.1 and bounds.end.x<=2.1 and bounds.position.z>=-1.02 and bounds.end.z<=1.02,"food stays inside counter footprint, clear of canopy poles")
        check(absf(food.position.y-1.41)<.001,"display origin matches physical counter top")
    check(displays==8 and variants.size()==8,"eight stalls have eight distinct food displays")
    for actor in ["maodie","naifrog"]:
        p.set_character(actor)
        check(p.feedback.skeleton!=null,"view arm has official skeletal chain")
        for mesh in p.feedback.rig.find_children("*","MeshInstance3D",true,false):
            check(mesh.mesh is ArrayMesh and mesh.skin!=null,"view arm is a skinned sculpt, not a primitive")
            check(mesh.material_override==null,"view arm keeps imported character materials")
        for frame in 61:
            p.attack_left=.38*(1-frame/60.0);p.feedback.update_pose(true,false,3)
            for side in ["L","R"]:
                var a=p.feedback.arm_targets[side]
                check(a.wrist.is_finite() and a.elbow.is_finite(),"view arm IK remains finite")
                check(absf(a.shoulder.distance_to(a.elbow)-a.lengths.x)<.002 and absf(a.elbow.distance_to(a.wrist)-a.lengths.y)<.002,"view arm keeps shoulder/elbow/wrist connected throughout punch")
        p.feedback.update_pose(true,true,3);check(not p.feedback.rig.visible,"third-person hides camera arm")
        p.alive=false;p.feedback.update_pose(true,false,3);check(not p.feedback.rig.visible,"dead player hides camera arm");p.alive=true
    game.load_map("攀登顶峰");game.mode=4;game.arena_features.refresh();game.party.reset();game.party.begin();game.duration=120;game.time_left=120
    var start=game.party.tide_target(0);var previous=start
    for second in range(1,121):
        var level=game.party.tide_target(second/120.)
        check(level>previous,"tide rises from opening and has no plateau");previous=level
    check(game.party.tide_target(.10)>3.7 and game.party.tide_target(.24)>8,"early tide reaches lower floors faster")
    game.time_left=119;game.party.tick(1)
    check(game.party.water_level>start and float(game.party.survived.get(p.pid,0))>0,"water rises at one second and scoring still records survival internally")
    game.ui.show_phase("playing");game.ui.refresh()
    check(game.status_text().is_empty() and not game.ui.status_label.visible and not game.ui.hud.get_node("ModeStatusPanel").visible,"no tide height/time UI or empty banner")
    check(game.arena_features.sweepers.size()==5,"five full-size sweepers retained")
    for n in game.arena_features.sweepers:
        check(absf(n.get_meta("angular_speed"))>=1.66,"sweeper spins faster")
        var cs=n.get_node("Arm/SolidPaddedBar")
        check(cs.shape is CapsuleShape3D and cs.shape.height>=7,"sweeper retains full beam collision volume")
        game.elapsed=10;game.arena_features.tick(.016);var arm=n.get_node("Arm")
        p.position=arm.to_global(Vector3(2,0,0))-Vector3.UP*.65;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.buff_left=0
        await settle(p,3)
        # Place inside the padded beam and query the actual character capsule.
        p.position=arm.to_global(Vector3(2,0,0))-Vector3.UP*.65;await physics_frame;await physics_frame
        game.arena_features.hit_until.clear();game.arena_features.tick(.016)
        check(p.push.length()>12 and p.velocity.y>8,"actual sweeper contact applies horizontal and upward launch")
        var before=p.position;await settle(p,3)
        check(p.position.y>before.y+.20,"launch survives the next ground movement frames")
        p.buff_left=20;p.push=Vector3.ZERO;p.velocity=Vector3.ZERO;p.position=arm.to_global(Vector3(2,0,0))-Vector3.UP*.65
        await physics_frame;game.arena_features.hit_until.clear();game.arena_features.tick(.016)
        check(p.push.is_zero_approx() and p.velocity.y==0,"paper knockback immunity still works")
        p.buff_left=0
    for entry in game.arena_features.movers:check(float(entry.node.get_meta("period"))<4.4,"moving platform travel period reduced")
    var mover=game.arena_features.movers[0];game.elapsed=0;game.arena_features.tick(.016)
    p.position=mover.node.global_position+Vector3.UP*.03;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
    await settle(p);var offset=p.position-mover.node.global_position;var start_pos=p.position
    for i in 30:
        await physics_frame;game.elapsed+=1./60;game.arena_features.tick(1./60);p.simulate(1./60,true)
    check(p.position.distance_to(start_pos)>.1 and (p.position-mover.node.global_position-offset).length()<.25,"faster moving platform carries player without drifting")
    game.load_map("小白客厅");game.mode=3;p.position=Vector3(0,0,8);p.push=Vector3.ZERO
    for character in ["maodie","naifrog"]:
        p.set_character(character);game.vfx.clear_all();p.death_origin=p.position;p.death_version+=1;game.vfx.death(p,"hit")
        var pieces=game.vfx.particles.filter(func(item):return item.get("collide",false))
        check(pieces.size()==12 and pieces.filter(func(item):return item.get("retain",false)).size()==2,"death produces twelve small pieces, only two retained")
        for item in pieces:
            var size=item.node.get_aabb().size*item.node.scale.abs()
            check(maxf(size.x,maxf(size.y,size.z))<=.301,"no oversized corpse pieces")
    for i in 12:p.death_version+=1;game.vfx.death(p,"hit")
    for frame in 600:game.vfx._process(1./60)
    check(game.vfx.residue.size()<=18,"many deaths cannot accumulate more than eighteen settled pieces")
    check(game.vfx.particles.filter(func(item):return not item.get("retain",false)).is_empty(),"transient fragments and sparks disappear")
    print("RESIDUE ",game.vfx.residue.size()," moving ",game.vfx.particles.size())
    game.vfx.clear_all();check(game.vfx.residue.is_empty() and game.vfx.particles.is_empty(),"round cleanup removes all corpse effects")
    game.leave_game();game.free();await create_timer(.2).timeout
    var report={"checks":checks,"failures":failures};FileAccess.open("res://tests/fixes_v25_report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("FIXES_V25 ",report);quit(0 if failures.is_empty() else 1)
