extends SceneTree
var game
var host=false
func _initialize():run.call_deferred()
func run():
    host="--server" in OS.get_cmdline_user_args()
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27974;game.set_process(false);game.set_physics_process(false)
    if host:game.host_game(0)
    else:game.join_game("127.0.0.1")
    for i in 1200:
        await physics_frame
        if game.players.size()==2:break
    assert(game.players.size()==2,"two ENet peers joined")
    if host:
        game.load_map("电玩城");game.round_epoch+=1;game.phase="playing";game.mode=3;game.round_number=1;game.time_left=90;game.duration=90;game.arcade.refresh()
        var other=game.players.values().filter(func(p):return p.pid!=1)[0];var victim=game.local_player()
        for key in game.arcade.machines:
            var m=game.arcade.machines[key];var control=m.node.get_node("Control").global_position
            other.position=control+m.node.global_basis.z*.95-Vector3.UP*.95;other.alive=true;other.finished=false;other.laugh_left=0
            if m.kind=="claw":victim.position=m.node.get_node("Emitter").global_position+m.node.global_basis.z*2-Vector3.UP*1.1
            elif m.kind=="hockey":victim.position=m.node.to_global(Vector3(-3.6,3.55,.7))
            else:victim.position=m.node.to_global(Vector3(2,.89,1.8))
            var before=game.arcade.activations
            for i in 220:
                await physics_frame;game.elapsed+=.04;game.arcade.tick(.04)
                if i%2==0:game._broadcast_snapshot(false)
                if game.arcade.activations>before and not game.arcade.cycles.has(key):break
            assert(game.arcade.activations==before+1,"client E activated exactly one complete cycle")
        assert(game.arcade.activations==6 and game.arcade.contacts>=6)
        game.phase="ended";game._broadcast_snapshot(true)
        FileAccess.open("res://tests/arcade_net_host_v17.json",FileAccess.WRITE).store_string(JSON.stringify({"activations":game.arcade.activations,"contacts":game.arcade.contacts,"actions":game.action_messages}))
        await create_timer(1.5).timeout
    else:
        var seen={};var peak_balls=0;var saw_puck=false
        for i in 4800:
            await physics_frame
            if game.phase=="playing":
                game.arcade.tick(.016)
                if i%18==0:game._request_action("pickup")
                for key in game.arcade.cycles:seen[key]=true
                peak_balls=maxi(peak_balls,game.arcade.balls.size())
                for m in game.arcade.machines.values():
                    if m.kind=="hockey" and m.puck.position.x>0:saw_puck=true
            if game.phase=="ended":break
        assert(game.phase=="ended" and seen.size()==6 and peak_balls>=3 and saw_puck)
        assert(game.arcade.activations==6 and game.arcade.contacts>=6 and game.received_snapshots>100)
        FileAccess.open("res://tests/arcade_net_client_v17.json",FileAccess.WRITE).store_string(JSON.stringify({"activations":game.arcade.activations,"contacts":game.arcade.contacts,"machines":seen.size(),"peak_balls":peak_balls,"puck":saw_puck,"snapshots":game.received_snapshots}))
    print("ARCADE_ENET_V17_OK ",host);game.leave_game();game.free();await create_timer(.2).timeout;quit()
