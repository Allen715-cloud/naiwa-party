extends SceneTree
const Rules=preload("res://scripts/rules.gd")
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
func setup_mode(mode):
    game.mode=mode;game.phase="playing";game.round_number=1;game.duration=90;game.time_left=90;game.party.reset()
    var i=0
    for p in game.players.values():
        p.alive=true;p.finished=false;p.collision_layer=2;p.buff_left=0;p.revive_wait=0;p.revive_grace=0;p.position=Vector3(-2 if i%2==0 else 2,0,20-int(i/2)*6);p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.score=0;p.carry_kind=0;p.team=i%game.party.team_count if mode==5 else -1;i+=1
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27961;game.host_game(11);game.set_process(false);game.set_physics_process(false);game.party.set_process(false)
    check(game.players.size()==12,"12 total slots including host")
    check(game.ui.bots_input.max_value==11,"menu permits eleven bots")
    for count in 12:
        check(Rules.hat_count(count+1)==int(ceil((count+1)/4.0)),"hat tier "+str(count+1))
        check(Rules.courier_teams(count+1)==int(ceil((count+1)/3.0)),"team tier "+str(count+1))
    for iteration in 20:
        var schedule=Rules.schedule(game.rng);var seen={}
        for i in schedule.size():
            seen[schedule[i]]=true
            if i>0:check(schedule[i]!=schedule[i-1],"no consecutive repeated mode")
        check(schedule.size()==8 and seen.size()==6,"eight rounds include all six modes")
    for map in game.Maps.NAMES:
        game.load_map(map);await frames();setup_mode(3)
        var floor_shape=CapsuleShape3D.new();floor_shape.radius=.36;floor_shape.height=1.5
        for i in 12:
            var pos=game.spawn_at(i,-1);var q=PhysicsShapeQueryParameters3D.new();q.shape=floor_shape;q.transform.origin=pos+Vector3.UP*.8;q.collision_mask=1
            check(game.get_world_3d().direct_space_state.intersect_shape(q).is_empty(),map+" clear spawn "+str(i))
        for mode in [0,2]:
            var positions=[]
            for i in 12:
                var pos=game.room.get_node("Gameplay/RedlightStart").to_global(Vector3((i-5.5)*1.25,0,0)) if mode==0 else game.spawn_at(i,i%2)
                var q=PhysicsShapeQueryParameters3D.new();q.shape=floor_shape;q.transform.origin=pos+Vector3.UP*.8;q.collision_mask=1
                check(game.get_world_3d().direct_space_state.intersect_shape(q).is_empty(),map+" mode %d spawn %d"%[mode,i])
                for previous in positions:check(pos.distance_to(previous)>.75,"twelve-player spawns do not overlap")
                positions.append(pos)
        if map=="攀登顶峰":
            check(game.party.tide_routes.size()==3,"three independently climbable summit routes")
            check(game.party.platforms.size()==12,"six floating and six load-limited platforms")
        elif map in game.Maps.NAMES.slice(2,5):
            check(game.party.platforms.is_empty(),map+" ordinary furniture is not flood machinery")
            check(game.room.find_children("ClimbWaypoint*","Marker3D",true,false).is_empty(),map+" artificial venue towers removed")
            check(game.room.find_child("VenueSwitch",true,false)==null,map+" isolated gate removed")
        if map!="攀登顶峰":
            check(game.party.delivery_routes.size()>=2,map+" multiple elevated delivery choices")
            var seen={}
            for i in 30:
                game.party.destination_index=-1;game.party.choose_destination();seen[game.party.destination_index]=true
                check(game.party.destination.y>2.0,map+" destination is above floor")
            check(seen.size()>=2,map+" random start varies destination")
    game.load_map("通宵网吧");await frames();setup_mode(3);game.party.begin()
    check(game.party.hats.size()==3,"12 players receive three hats")
    var owner=game.party.hats.keys()[0];var attacker=0
    for id in game.players:
        if not game.party.hats.has(id):attacker=id;break
    var a=game.players[attacker];var b=game.players[owner];var hat=game.party.hats[owner]
    game.party.tick(12);check(is_equal_approx(game.party.held[owner],12),"holder clock accumulates authority time")
    game.party.on_hit(a,b);check(game.party.hats.get(attacker,-1)==hat and not game.party.hats.has(owner),"hit transfers hat")
    var another=game.party.hats.keys()[1];game.party.on_hit(a,game.players[another]);check(game.party.hats.has(another) and game.party.hats.size()==3,"hat cannot stack or destroy another hat")
    game.party.tick(6);game.party.settle();var awarded=a.score;game.party.settle()
    check(a.score==awarded and a.score==1 and b.score==2,"hat held time settles once")
    game.party.removed(attacker);check(game.party.hats.size()==3 and not game.party.hats.has(attacker),"disconnect redistributes hat without duplicates")
    # Actual authority melee, including wall/angle validation.
    setup_mode(3);a.position=Vector3(0,0,16);b.position=Vector3(0,0,14.8);a.yaw=0;game.party.hats[b.pid]=0;await frames();game._strike(a)
    check(game.party.hats.has(a.pid),"effective connected melee steals hat")
    setup_mode(5);a=game.local_player();b=game.players[-1]
    check(game.party.team_count==4,"four courier teams at twelve players")
    var team_sizes=[0,0,0,0]
    for p in game.players.values():team_sizes[p.team]+=1
    check(team_sizes==[3,3,3,3],"courier teams are balanced")
    a.position=Vector3(0,0,16);game.party.packages[0].p=Vector3(0,0,15);await frames()
    check(game.party.interact(a) and a.carry_kind==2,"one large parcel picked up")
    a.sprint=true;a.wish=Vector2(0,-1);a.yaw=0;a.simulate(.016,true)
    check(Vector2(a.velocity.x,a.velocity.z).length()<=4.31,"large parcel disallows sprint")
    game.party.drop(a.pid);check(a.carry_kind==0 and game.party.packages[0].carrier==0,"manual drop releases parcel")
    b.position=game.party.packages[0].p+Vector3(.7,0,0);await frames();check(game.party.interact(b) and b.carry_kind==2,"another player can steal dropped parcel immediately")
    game.party.on_hit(a,b);check(b.carry_kind==0 and game.party.packages[0].carrier==0,"effective strike drops package")
    a.position=Vector3(0,0,16);game.party.packages[1].p=Vector3(0,0,15);game.party.packages[0].p=Vector3(8,0,10);await frames()
    check(game.party.interact(a) and a.carry_kind==1,"small package picked up")
    # Measure free movement above furniture; contact may legitimately reduce velocity in this dense map.
    a.position=Vector3(0,40,16);a.push=Vector3.ZERO
    a.sprint=true;a.wish=Vector2(0,-1);a.simulate(.016,true);check(Vector2(a.velocity.x,a.velocity.z).length()>5.7 and Vector2(a.velocity.x,a.velocity.z).length()<5.8,"small package retains reduced sprint in free space")
    a.position=game.party.destination;game.party.courier_tick(.1);check(game.party.totals[a.team]==2 and a.carry_kind==0,"small delivery pays team two points")
    game.party.packages[0].carrier=a.pid;a.carry_kind=2;game.party.courier_tick(.1);check(game.party.totals[a.team]==7,"large delivery pays five points")
    game.party.courier_tick(.1);check(game.party.totals[a.team]==7,"delivery cannot score twice")
    var old=game.party.destination;game.time_left=22;game.party.courier_tick(.1);check(game.party.switched and game.party.destination.distance_to(old)>3,"last quarter switches destination")
    b.team=a.team;b.alive=false;game.party.settle();check(a.score==7 and b.score==7,"all teammates share delivery points even eliminated")
    setup_mode(4);game.time_left=90;game.party.tick(.1)
    var last=-1.0
    for i in 101:
        var level=game.party.tide_target(minf(i/100.0,.9999));check(level>=last-.001,"water stages never recede");last=level
    var float_key="";var sink_key=""
    game.load_map("攀登顶峰");setup_mode(4);await frames()
    for key in game.party.platforms:
        if game.party.platforms[key].get_meta("platform_kind")=="float":float_key=key
        else:sink_key=key
    check(not float_key.is_empty() and not sink_key.is_empty(),"light and load-sensitive platforms exist")
    var n=game.party.platforms[sink_key];var top=n.get_meta("platform_top");var ids=game.players.keys()
    for i in 3:game.players[ids[i]].position=n.global_position+Vector3((i-1)*.65,top+.01,0);game.players[ids[i]].velocity=Vector3.ZERO
    var y=n.position.y;game.time_left=42;game.party.tick(.5)
    check(n.position.y<y and n.position.y>y-.2,"overloaded platform sinks gradually")
    check(game.party.platforms[float_key].position.y>game.party.platform_origins[float_key].y,"light furniture floats with rising water")
    a.position=Vector3(0,0,16);a.alive=true;a.buff_left=0;game.time_left=1
    for i in 14:game.party.tick(.1)
    check(not a.alive and a.death_kind=="tide","sustained submerged head eliminates player")
    var s=game.party.state().duplicate(true);game.party.apply_state(s)
    check(is_equal_approx(game.party.water_level,s.water),"water and platform state serialize")
    setup_mode(3);check(is_equal_approx(n.position.y,y),"next round restores platform height")
    for mode in [3,4,5]:
        game.mode=mode;game.phase="loading";game.ui.show_phase("loading");game.ui.refresh();check(game.ui.cover_title.text==Rules.MODE_NAMES[mode],"loading rules for mode "+str(mode))
    var actors={}
    for id in game.players:actors[id]=game.players[id].state()
    var payload={"seq":500,"epoch":game.round_epoch,"actors":actors,"phase":"loading","pt":3.0,"mode":3,"round":1,"left":90.0,"light":0,"bombs":{},"drops":{},"feed":[],"reason":"","map":game.map_name,"party":game.party.state()}
    var packed=var_to_bytes(payload).compress(FileAccess.COMPRESSION_DEFLATE);var half=int(packed.size()/2);var before=game.last_snapshot
    game.sync_snapshot_part(500,1,2,packed.slice(half));check(game.last_snapshot==before,"incomplete snapshot cannot partially mutate game")
    game.sync_snapshot_part(500,0,2,packed.slice(0,half));check(game.last_snapshot==500,"out-of-order complete snapshot assembled atomically")
    game.sync_snapshot_part(499,0,2,packed.slice(0,half));check(game.partial_snapshots.is_empty(),"stale snapshot chunks discarded")
    await redlight_checks()
    for i in 200:
        var modes=Rules.schedule(game.rng);var maps=game.Maps.schedule(modes,game.rng);var unique={}
        for j in 8:
            check((modes[j]==4)==(maps[j]=="攀登顶峰"),"tide and climbing map exclusively paired")
            unique[maps[j]]=true
        check(unique.size()==7,"eight rounds cover seven maps")
    game.load_map("通宵网吧");setup_mode(5);a=game.local_player();a.team=0
    game.party.packages[0].carrier=a.pid;a.carry_kind=2;a.position=Vector3(game.party.destination.x,0,game.party.destination.z)
    game.party.courier_tick(.1);check(game.party.totals[0]==0 and a.carry_kind==2,"cannot deliver through floor from beneath destination")
    a.position=game.party.destination;game.party.courier_tick(.1);check(game.party.totals[0]==5,"delivery on elevated surface succeeds")
    await effects_and_skin_checks()
    var report={"checks":checks,"failures":failures};FileAccess.open("res://tests/v18_report.json",FileAccess.WRITE).store_string(JSON.stringify(report));print("V18_TESTS ",report)
    game.leave_game();game.queue_free();await create_timer(.4).timeout;Node.print_orphan_nodes();quit(1 if failures else 0)

func redlight_checks():
    game.load_map("通宵网吧");await frames()
    var a=game.local_player()
    for p in game.players.values():p.alive=false;p.collision_layer=0
    for kind in ["idle","view_yaw","view_pitch","body","attack","hiss","laugh","reaction","recoil"]:
        a.alive=true;a.finished=false;a.collision_layer=2;a.revive_grace=0;a.buff_left=0;a.position=Vector3(0,.08,-19);a.velocity=Vector3.ZERO;a.yaw=0;a.red_body_yaw=0;a.look_ready=false;a.look_moved=false;a.attack_left=0;a.hiss_time=0;a.laugh_left=0;a.hit_react=0;a.recoil=0
        game.mode=0;game.light_state=2;game.light_timer=10;game.red_elapsed=1
        game._apply_input(a,Vector2.ZERO,0,0,false,false,0)
        if kind=="view_yaw":game._apply_input(a,Vector2.ZERO,0,0,false,false,.2)
        if kind=="view_pitch":game._apply_input(a,Vector2.ZERO,0,.2,false,false,0)
        if kind=="body":a.yaw=.2
        if kind=="attack":a.attack_left=.25
        if kind=="hiss":a.hiss_time=.6
        if kind=="laugh":a.laugh_left=1
        if kind=="reaction":a.hit_react=.2
        if kind=="recoil":a.recoil=.3
        await frames();game._redlight(.016)
        check(a.alive==(kind=="idle"),"redlight stationary test "+kind)
    a.alive=true;a.collision_layer=2;a.attack_left=0;a.hiss_time=0;a.laugh_left=0;a.hit_react=0;a.recoil=0;a.velocity=Vector3.ZERO;a.yaw=0;a.red_body_yaw=0;a.look_moved=true
    game.light_state=0;game.light_timer=10;game._redlight(.016)
    game.light_state=2;game.red_elapsed=1;game._redlight(.016)
    check(a.alive,"green-light turn is not remembered as red-light movement")
    var cover=StaticBody3D.new();cover.position=game.guardian_eye().lerp(a.position+Vector3.UP,.5);var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(3,5,1);col.shape=shape;cover.add_child(col);game.add_child(cover)
    a.look_moved=true;a.attack_left=.3;await frames();game._redlight(.016);check(a.alive,"solid cover still hides turns and animations")
    cover.free();a.look_moved=true;game.red_elapsed=0;await frames();game._redlight(.016);check(a.alive,"turn grace remains on guardian turn-around")

func effects_and_skin_checks():
    game.load_map("小白客厅");game.phase="playing";game.mode=1
    var a=game.local_player();var b=game.players[-1]
    a.position=Vector3(0,.1,10);b.position=Vector3(0,.1,11.15);a.alive=true;b.alive=true;b.buff_left=0
    check(Rules.CONTACT_RANGE==1.22,"passive contact radius increased to 1.22")
    game.skills.proc(a,b);check(is_equal_approx(b.push.length(),4.65),"passive knockback increased to 4.65")
    a.set_character("naifrog");a.laugh_left=12;a.laugh_source=true;a.alive=true
    for t in [0.2,1.0,2.0,3.5,5.0]:
        game.elapsed=t;a.animate(.2,true,true,1,false,0)
        for side in ["L","R"]:
            var arm=a.laugh_pose.arm_targets[side]
            check(arm.wrist.z>.59 and arm.wrist.y>1.05 and arm.wrist.y<1.25,"laugh wrists remain in front of belly")
            check(absf(arm.elbow.x)>.40,"laugh elbow stays on body flank")
    game.vfx.clear_all();game.vfx.set_process(false);a.laugh_left=0;a.death_origin=a.position;a.death_version+=1;a.animate(.3,true,true,1,false,0)
    game.vfx.death(a,"bomb");var spawned=game.vfx.particles.size()
    var retained=0
    for p in game.vfx.particles:
        if p.get("retain",false):retained+=1
    check(retained==8 and spawned>30,"death separates persistent chunks and temporary fragments")
    await frames()
    for i in 720:game.vfx._process(1./60)
    check(game.vfx.residue.size()==8,"eight body chunks settle and remain after twelve seconds")
    check(game.vfx.particles.is_empty(),"temporary fragments gradually disappear")
    for n in game.vfx.residue:check(n.position.y>=0,"persistent pieces stay above floor")
    game.vfx.clear_all();check(game.vfx.residue.is_empty(),"round reset clears all persistent remains")

