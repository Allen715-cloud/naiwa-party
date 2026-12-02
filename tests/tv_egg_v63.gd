extends SceneTree
## V63 TV easter egg: with the TV on, the picture breaks up (glitch overlay + noise), then the 耄耋 clips play
## in file order 1, 2, 3, each once per round, the programme carrying on in between; snapshots carry it to peers.
var game
var fur
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("TVEGG ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;await physics_frame
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28641;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.load_map("小白客厅");game.phase="playing";game.mode=1;await physics_frame;await physics_frame
	fur=game.furniture;fur.relink();await process_frame
	check(is_instance_valid(fur.tv) and ResourceLoader.exists("res://assets/video/maodie_egg_1.ogv") and ResourceLoader.exists("res://assets/video/maodie_egg_3.ogv") and ResourceLoader.exists("res://assets/audio/tv_glitch.wav"),"the TV, the three clips and the glitch sound are in place")
	# Nothing before the first wait, even at 100% chance.
	fur.egg_chance=1.0;fur.set_tv(true);fur.update_visuals();await step(60*3)
	check(fur.tv_fx==0 and fur.video_player.is_playing() and not fur.video_player.paused,"the programme plays normally at first","fx %d"%fur.tv_fx)
	# Run the whole round's worth: record every phase change.
	var seen=[];var last=[fur.tv_fx,fur.egg_clip];var glitch_ok=true;var clip_ok=true;var resumed=0
	for i in 60*80:
		await step(1)
		var now=[fur.tv_fx,fur.egg_clip]
		if now!=last:
			seen.append(now.duplicate())
			if fur.tv_fx==1:glitch_ok=glitch_ok and fur.glitch_rect.visible and fur.glitch_audio.playing and fur.video_player.paused and not fur.egg_player.visible
			if fur.tv_fx==2:clip_ok=clip_ok and fur.egg_player.visible and fur.egg_player.is_playing() and fur.egg_player.stream.resource_path.ends_with("maodie_egg_%d.ogv"%(fur.egg_clip+1)) and not fur.glitch_rect.visible and fur.video_player.paused
			if fur.tv_fx==0 and last[0]==2 and not fur.video_player.paused and fur.video_player.is_playing() and not fur.egg_player.visible:resumed+=1
			last=now
	var clips=seen.filter(func(x):return x[0]==2).map(func(x):return x[1])
	check(glitch_ok and seen.size()>0 and seen[0]==[1,0],"the egg starts with the screen breaking up and the noise, programme paused","first %s"%[str(seen.slice(0,1))])
	check(clip_ok and clips==[0,1,2],"then the clips cut in, in file order 1, 2, 3","clips %s"%str(clips))
	check(resumed==3,"after each clip the normal programme carries on","resumed %d"%resumed)
	check(fur.egg_done==3 and fur.tv_fx==0,"each clip plays once per round (no fourth egg)","done %d"%fur.egg_done)
	# A new round starts the count again; switching the TV off in the middle stops the clip.
	fur.reset_round();check(fur.egg_done==0 and not fur.tv_on and fur.tv_fx==0,"a new round resets the egg")
	fur.set_tv(true);fur.update_visuals();await step(60*10)
	var in_clip=false
	for i in 60*4:
		await step(1)
		if fur.tv_fx==2:in_clip=true;break
	fur.set_tv(false);fur.update_visuals();await step(4)
	check(in_clip and fur.tv_fx==0 and not fur.egg_player.visible and not fur.video_player.is_playing(),"turning the TV off stops the clip","in clip %s"%in_clip)
	# V69: at the normal odds the first egg comes soon after the TV goes on - never later than 16 s.
	var waits=[]
	for trial in 20:
		fur.reset_round();fur.egg_chance=.20;fur.set_tv(true);fur.update_visuals();var t0=game.elapsed
		for i in 60*30:
			await step(1)
			if fur.tv_fx==1:break
		waits.append(snappedf(game.elapsed-t0,.1))
	check(waits.max()<=fur.EGG_FIRST_WAIT+fur.EGG_LATEST+1.0,"at the normal odds the first egg always comes within about 16 s of switching the TV on (rolled once a second)","waits %s, mean %.1f s"%[str(waits),waits.reduce(func(a,b):return a+b,0.0)/waits.size()])
	fur.reset_round();fur.set_tv(true);fur.update_visuals();await step(60*120)
	check(fur.egg_done==3,"in a two-minute round with the TV on all three clips play","done %d in 120 s"%fur.egg_done)
	# Peers follow the snapshot (host tick off: this node plays the peer).
	game.phase="results";fur.reset_round();fur.apply_state({"open":false,"angle":0.0,"tv":true,"fx":2,"clip":1,"done":2});await process_frame
	check(fur.egg_player.visible and fur.egg_player.is_playing() and fur.egg_player.stream.resource_path.ends_with("maodie_egg_2.ogv"),"a peer shows the clip the host is playing")
	fur.apply_state({"open":false,"angle":0.0,"tv":true,"fx":1,"clip":2,"done":3});await process_frame
	check(fur.glitch_rect.visible and not fur.egg_player.visible,"a peer shows the glitch too")
	var fails=results.filter(func(x):return not x.ok)
	print("TV_EGG_V63 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
