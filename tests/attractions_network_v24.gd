extends SceneTree
var game
var host=false
var failures=0
var net_frame=0
func _initialize():run.call_deferred()
func verify(ok,message):
    if not ok:failures+=1;push_error(message)
func frame():
    await physics_frame;game.elapsed+=1./60
    game.attractions.tick(1./60)
    net_frame+=1
    if net_frame%3==0:game._broadcast_snapshot(false)
    if net_frame%40==0:print("HOST_SYNC ",net_frame," ",game.snapshot_id," peers=",game.multiplayer.get_peers()," ",Time.get_ticks_msec())
func stage(map_name):
    print("STAGE ",map_name," ",Time.get_ticks_msec())
    game.phase="loading"
    game.load_map(map_name);game.round_epoch+=1;game.attractions.refresh();game.arcade.refresh()
    for p in game.players.values():p.alive=true;p.finished=false;p.carry_kind=0;p.laugh_left=0;p.wish=Vector2.ZERO;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
    game._broadcast_snapshot(true)
    await create_timer(3.0).timeout
    game.phase="playing";game._broadcast_snapshot(true);await physics_frame;await physics_frame
func run():
    host="--server" in OS.get_cmdline_user_args()
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27984;game.set_process(false);game.set_physics_process(false)
    if host:game.host_game(0)
    else:game.join_game("127.0.0.1")
    for i in 600:
        await physics_frame
        if game.players.size()==2:break
    verify(game.players.size()==2,"two actual ENet processes join")
    if failures:quit(1);return
    if host:
        game.phase="playing";game.mode=3;game.round_number=1;game.time_left=90;game.duration=90
        var other=game.players.values().filter(func(p):return p.pid!=1)[0];var a=game.attractions
        await stage("奶蛙游乐园");a.tick(.016)
        var cabin=a.wheels[0].get_node("Cabins").get_child(2)
        other.position=cabin.global_position+Vector3(0,.035,.3);var start=other.position
        for i in 100:await frame();other.simulate(1./60,true)
        verify(other.position.distance_to(start)>.9 and absf(cabin.to_local(other.position).y)<.25,"remote player carried by ferris wheel")
        await stage("电玩城")
        other.position=Vector3(0,0,21)
        for i in 30:await frame()
        verify(absf(angle_difference(other.look_yaw,PI/2))<.01,"launch direction received from client input")
        other.position=a.pads[0].global_position+Vector3.UP*.03;other.velocity=Vector3.ZERO
        for i in 5:await frame();other.simulate(1./60,true)
        verify(a.launches==1 and other.velocity.x< -8 and other.velocity.y>12,"client-controlled launch resolved by host")
        for i in 30:await frame();other.simulate(1./60,true)
        await stage("曼巴烧烤摊")
        var bottle=a.bottles.values()[0];var cooler=game.room.find_child("IcedTeaCooler",true,false)
        other.position=bottle.global_position+cooler.global_basis.z*.8-Vector3.UP*1.15
        for i in 90:await frame()
        verify(a.sips==1 and a.consumed.size()==1 and a.drinking(other.pid),"client E picks exactly one bottle and starts drink")
        for i in 60:await frame()
        verify(not a.drinking(other.pid),"network drink completes")
        game.phase="ended";game._broadcast_snapshot(true)
        FileAccess.open("res://tests/attractions_net_host_v24.json",FileAccess.WRITE).store_string(JSON.stringify({"failures":failures,"launches":a.launches,"sips":a.sips,"consumed":a.consumed.size(),"input":game.input_messages,"actions":game.action_messages}))
        await create_timer(1.5).timeout
    else:
        var saw_wheel=false;var saw_launch=false;var saw_drink=false;var pressed=false;var wheel_start=Vector3.ZERO;var wheel_delta=0.0
        for i in 10800:
            await physics_frame
            if i%200==0:print("CLIENT_SYNC ",i," ",game.phase," ",game.map_name," seq=",game.last_snapshot," ",Time.get_ticks_msec())
            if game.phase=="playing":
                var a=game.attractions;a.tick(.016);var p=game.local_player()
                for actor in game.players.values():actor.position=actor.target_pos
                if game.map_name=="奶蛙游乐园":
                    if not saw_wheel:wheel_start=p.position;saw_wheel=true
                    wheel_delta=maxf(wheel_delta,p.position.distance_to(wheel_start))
                elif game.map_name=="电玩城":
                    game.submit_input.rpc_id(1,Vector2.ZERO,0.,0.,false,false,PI/2)
                    saw_launch=saw_launch or (a.launches==1 and p.velocity.x< -8)
                elif game.map_name=="曼巴烧烤摊":
                    if not pressed and a.bottles.values().any(func(b):return (p.position+Vector3.UP*1.15).distance_to(b.global_position)<1.5):game._request_action("pickup");pressed=true
                    saw_drink=saw_drink or a.drinking(p.pid)
            if game.phase=="ended":break
        print("CLIENT_END ",game.phase," snapshots=",game.received_snapshots," ",Time.get_ticks_msec())
        verify(game.phase=="ended" and saw_wheel and wheel_delta>.9 and saw_launch and saw_drink,"client receives ride motion, directed launch and drink")
        verify(game.attractions.consumed.size()==1 and game.attractions.sips==1,"consumed bottle synchronized")
        FileAccess.open("res://tests/attractions_net_client_v24.json",FileAccess.WRITE).store_string(JSON.stringify({"failures":failures,"wheel":saw_wheel,"wheel_delta":wheel_delta,"launch":saw_launch,"drink":saw_drink,"consumed":game.attractions.consumed.size(),"snapshots":game.received_snapshots}))
    game.leave_game();game.free();await create_timer(.2).timeout;print("ATTRACTIONS_ENET_V24 ",host," failures=",failures);quit(1 if failures else 0)
