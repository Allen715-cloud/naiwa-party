extends SceneTree
var game
func _initialize():run.call_deferred()
func wait_frames():
    await physics_frame
    await physics_frame
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27914;game.selected_character="maodie"
    var args=OS.get_cmdline_user_args()
    if "--skill-host" not in args:
        game.join_game("127.0.0.1")
        var waited=0.0; var requested=false; var operated=false
        while game.phase!="ended" and waited<20:
            await create_timer(.05).timeout; waited+=.05
            var p=game.local_player()
            if p and game.phase=="playing" and not game.furniture.prompt(p).is_empty() and not operated:
                game._request_action("pickup"); operated=true
            if p and game.phase=="playing" and game.skills.can_pickup(p) and not requested:
                game._request_action("pickup"); requested=true
        if game.phase!="ended":push_error("client scenario timeout"); quit(2); return
        await create_timer(1).timeout; game.leave_game(); quit(); return
    game.host_game(0); game.set_physics_process(false)
    var waited=0
    while game.players.size()<3 and waited<100:
        await create_timer(.1).timeout; waited+=1
    if game.players.size()!=3:push_error("three peers required"); quit(2); return
    game.mode=1; game.round_number=1; game.round_epoch=1; game.time_left=90; game.phase="playing"
    game.skills.reset_round()
    var ids=game.players.keys(); var owner=game.players[ids[1]]; var victim=game.players[ids[2]]
    game.players[1].position=Vector3(-15,.1,20); owner.position=Vector3(15,0,14.8); victim.position=Vector3(0,.1,20)
    await wait_frames(); game._broadcast_snapshot(true)
    waited=0
    while not game.furniture.fridge_open and waited<100:
        await create_timer(.05).timeout; waited+=1
    if not game.furniture.fridge_open:push_error("remote refrigerator interaction failed"); quit(2); return
    owner.position=game.skills.PAPER_POS; await wait_frames(); game._broadcast_snapshot(true); waited=0
    while game.skills.pickups==0 and waited<100:
        await create_timer(.05).timeout; waited+=1
    if game.skills.pickups!=1:push_error("remote pickup failed"); quit(2); return
    owner.position=Vector3(0,.1,16); victim.position=Vector3(0,.1,15.1)
    await wait_frames()
    for i in range(8):game.skills.proc(owner,victim)
    var probe=RandomNumberGenerator.new()
    for seed_value in range(100):
        probe.seed=seed_value
        if probe.randf()<.9:game.rng.seed=seed_value; break
    game.skills.proc(owner,victim)
    if owner.alive or owner.revive_wait<=0:push_error("stress revival scenario failed"); quit(2); return
    game._broadcast_snapshot(true); await create_timer(.25).timeout
    victim.position=Vector3(9,.1,20); await wait_frames(); game.skills.tick(.9)
    game.phase="ended"; game._broadcast_snapshot(true); game._report()
    await create_timer(2).timeout; game.leave_game(); quit()
