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
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27961;game.host_game(11);game.set_process(false);game.set_physics_process(false)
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
        if map in game.Maps.NAMES.slice(2):
            check(game.party.platforms.size()>=4,map+" flood platforms registered")
            check(game.room.find_children("ClimbWaypoint*","Marker3D",true,false).size()==24,map+" four six-step climbs")
            check(game.room.find_child("VenueSwitch",true,false)!=null,map+" interactive route gate")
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
    a.sprint=true;a.wish=Vector2(0,-1);a.simulate(.016,true);check(Vector2(a.velocity.x,a.velocity.z).length()>6.9,"small package retains sprint")
    a.position=game.party.destination;game.party.courier_tick(.1);check(game.party.totals[a.team]==2 and a.carry_kind==0,"small delivery pays team two points")
    game.party.packages[0].carrier=a.pid;a.carry_kind=2;game.party.courier_tick(.1);check(game.party.totals[a.team]==7,"large delivery pays five points")
    game.party.courier_tick(.1);check(game.party.totals[a.team]==7,"delivery cannot score twice")
    var old=game.party.destination;game.time_left=22;game.party.courier_tick(.1);check(game.party.switched and game.party.destination.distance_to(old)>30,"last quarter switches destination")
    b.team=a.team;b.alive=false;game.party.settle();check(a.score==7 and b.score==7,"all teammates share delivery points even eliminated")
    setup_mode(4);game.time_left=90;game.party.tick(.1)
    var last=-1.0
    for i in 101:
        var level=game.party.tide_target(minf(i/100.0,.9999));check(level>=last-.001,"water stages never recede");last=level
    var float_key="";var sink_key=""
    game.load_map("奶蛙洗浴中心");setup_mode(4);await frames()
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
    var report={"checks":checks,"failures":failures};FileAccess.open("res://tests/v13_report.json",FileAccess.WRITE).store_string(JSON.stringify(report));print("V13_TESTS ",report)
    game.leave_game();game.queue_free();await create_timer(.4).timeout;Node.print_orphan_nodes();quit(1 if failures else 0)
