extends SceneTree
var game
var p
var checks=[]
func _initialize():run.call_deferred()
func check(ok,label):checks.append({"ok":ok,"label":label});print("INTERACTION ",ok," ",label)
func settle(count=12):
    for i in count:await physics_frame;p.simulate(1./60,true)
func reset(pos):
    p.alive=true;p.finished=false;p.position=pos;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.carry_kind=0;p.laugh_left=0;p.buff_left=0;p.jump_queued=false;p.collision_layer=2
    await settle()
func run():
    Engine.physics_ticks_per_second=240;Engine.time_scale=4
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28295;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.step_volume=0;game.ui.hide();p=game.local_player();p.set_character("maodie")
    game.load_map("小白客厅");game.skills.reset_round();await physics_frame
    await reset(game.skills.PAPER_POS+Vector3.UP*.035);check(game.skills.can_pickup(p),"paper reachable on the last shelf");check(game.skills.pickup(p),"paper buff pickup works")
    p.buff_left=0;game.elapsed=2
    await reset(game.furniture.to_global(Vector3(0,.02,3.0)));check(game.furniture.interact(p) and game.furniture.fridge_open,"scaled fridge door opens")
    game.elapsed+=1;await reset(game.furniture.TV_SWITCH+Vector3(1.5,-2.75,0));check(game.furniture.interact(p) and game.furniture.tv_on and game.furniture.video_player.is_playing() and game.furniture.tv.material_override==game.furniture.tv_video_material,"remote on the coffee table turns the TV on and plays the clip")
    game.load_map("奶蛙游乐园");game.attractions.refresh();await physics_frame
    var wheel=game.attractions.wheels[0];var cabin=wheel.get_node("Cabins").get_child(0)
    game.elapsed=(PI*1.5-float(cabin.get_meta("phase")))/.19;game.attractions.tick(0);await physics_frame;await physics_frame
    var seat=cabin.to_global(Vector3(0,.08,.20));await reset(seat)
    var relative=cabin.to_local(p.position);var before=p.position
    for i in 60:
        await physics_frame;game.elapsed+=1./60;game.attractions.tick(1./60);p.simulate(1./60,true)
    check(p.position.distance_to(before)>.2 and cabin.to_local(p.position).distance_to(relative)<.15,"scaled wheel carries a standing rider")
    var carousel=game.attractions.carousels.filter(func(c):return str(c.get_meta("module_key",""))=="carousel")[0];game.elapsed=0;game.attractions.tick(0);await physics_frame
    # (V83: between two poles - deck-local (2, 0, 0) is the pole at angle 0, solid since V82)
    var deck=carousel.get_node("Deck");await reset(deck.to_global(Vector3(1.73,.70,1.0)));relative=deck.to_local(p.position);before=p.position
    for i in 50:
        await physics_frame;game.elapsed+=1./60;game.attractions.tick(1./60);p.simulate(1./60,true)
    check(p.position.distance_to(before)>.3 and deck.to_local(p.position).distance_to(relative)<.2,"carousel carries its rider")
    game.load_map("电玩城");game.attractions.refresh();game.arcade.refresh();await physics_frame
    for key in game.arcade.machines:
        var machine=game.arcade.machines[key];var n=machine.node;var control=n.get_node("Control");var used=false
        for offset in [Vector3(0,0,1.1),Vector3(1.1,0,0),Vector3(-1.1,0,0),Vector3(0,0,-1.1)]:
            var pos=control.global_position+n.global_basis*offset;pos.y=0.05;await reset(pos);game.elapsed+=1
            if game.arcade.interact(p):used=true;break
        check(used,"reachable E control: "+machine.kind)
        if machine.kind=="dance":
            var notes=game.arcade.notes_played
            for spot in [Vector3(-2,.94,.5),Vector3(2,.94,3.1)]:
                await reset(n.to_global(spot));game.arcade.tick(.016)
            check(game.arcade.notes_played>=notes+2,"different dance pads trigger distinct steps")
    var failed=checks.filter(func(c):return not c.ok)
    FileAccess.open("res://captures/maps_v35/interactions.json",FileAccess.WRITE).store_string(JSON.stringify(checks,"  "))
    print("INTERACTIONS_V35 ",checks.size()," checks, ",failed.size()," failures");game.free();await process_frame;quit()
