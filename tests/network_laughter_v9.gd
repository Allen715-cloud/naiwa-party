extends SceneTree
var game
var saw_source=false
var saw_infected=false
var saw_sound=false
var silent_infected=true
func _initialize():run.call_deferred()
func observe():
    for p in game.players.values():
        if p.laugh_left>0 and p.laugh_source:saw_source=true;saw_sound=saw_sound or p.laugh_pose.audio_player.playing
        if p.laugh_left>0 and not p.laugh_source:saw_infected=true;silent_infected=silent_infected and not p.laugh_pose.audio_player.playing
func report(path):
    var states={}
    for p in game.players.values():states[str(p.pid)]={"character":p.character_id,"source":p.laugh_source,"left":p.laugh_left,"version":p.laugh_version}
    var cancelled=false
    for p in game.players.values():
        if p.character_id=="naifrog":cancelled=p.laugh_left==0 and not p.laugh_source and not p.laugh_pose.audio_player.playing and p.laugh_cooldown==0
    FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify({"map":game.map_name,"source":saw_source,"infected":saw_infected,"sound":saw_sound,"silent_infected":silent_infected,"cancelled":cancelled,"states":states},"  "))
func run():
    var args=OS.get_cmdline_user_args();var host="--scenario-host" in args;var frog="--frog-client" in args;var path=""
    for a in args:
        if a.begins_with("--result="):path=a.get_slice("=",1)
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27952;game.selected_character="naifrog" if frog else "maodie"
    if not host:
        game.join_game("127.0.0.1");var sent=false;var moved=false;var timer=0.0
        while game.phase!="ended" and timer<20:
            await create_timer(.05).timeout;timer+=.05;observe()
            if frog and game.phase=="playing" and not sent:game._request_action("laugh");sent=true
            if frog and game.time_left==89 and not moved:Input.action_press("right");moved=true
        if game.phase!="ended":push_error("laughter client timeout");quit(2);return
        Input.action_release("right");report(path);await create_timer(.75).timeout;game.leave_game();quit();return
    game.host_game(0);game.set_physics_process(false)
    var timeout=0
    while game.players.size()<3 and timeout<100:await create_timer(.1).timeout;timeout+=1
    if game.players.size()!=3:push_error("missing peers");quit(2);return
    game.load_map(game.PARK_NAME);game.phase="playing";game.mode=1;game.round_number=1;game.round_epoch=1;game.time_left=90
    var source
    var i=0
    for p in game.players.values():
        if p.character_id=="naifrog":source=p;p.position=Vector3(0,.04,10)
        else:p.position=Vector3(.78 if i==0 else -.78,.04,10);i+=1
    game._broadcast_snapshot(true);timeout=0
    while not source.laugh_source and timeout<100:await create_timer(.05).timeout;timeout+=1
    if not source.laugh_source:push_error("remote Q was not accepted");quit(2);return
    var rng=RandomNumberGenerator.new()
    for seed_value in 10000:
        rng.seed=seed_value
        if rng.randf()<.5 and rng.randf()<.5:game.rng.seed=seed_value;break
    game.laughter.tick(1.0);game._broadcast_snapshot(true)
    for f in 20:await create_timer(.05).timeout;observe()
    game.time_left=89;game._broadcast_snapshot(true);timeout=0
    while source.laugh_left>0 and timeout<100:await create_timer(.05).timeout;timeout+=1
    if source.laugh_left>0:push_error("remote movement did not cancel laughter");quit(3);return
    await create_timer(.4).timeout
    report(path);game.phase="ended";game._broadcast_snapshot(true);await create_timer(1).timeout;game.leave_game();quit()
