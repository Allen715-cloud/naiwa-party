extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,message):
    checks+=1
    if not ok:failures+=1;push_error(message)
    else:print("PASS ",message)
func settle(p,frames=12):
    for i in frames:await physics_frame;p.simulate(1./60,true)
func map_to(name):
    game.load_map(name);game.round_epoch+=1;game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh()
    game.phase="playing";game.mode=3
    await physics_frame;await physics_frame
func run():
    Engine.physics_ticks_per_second=240
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27980;game.host_game(0)
    game.set_process(false);game.set_physics_process(false);game.party.set_process(false)
    var p=game.local_player();p.set_character("maodie");p.wish=Vector2.ZERO;p.sprint=false
    var cat=p.visual.find_child("CatSculpt",true,false)
    check(cat!=null,"runtime maodie is the latest sculpt, not primitive V17")
    game.phase="playing";game.mode=0;game.ui.show_phase("playing");game.ui.refresh()
    for state in 3:
        game.light_state=state;game._process(.016);game.ui.refresh()
        check(game.status_text().is_empty() and not game.ui.status_label.visible,"guardian phase has no instructional status text")
        check(game.guardian_audio.stream==game.guardian_cues[state],"guardian phase selects distinct nonverbal cue")
    check(not game.ui.hud.get_node("ModeStatusPanel").visible,"no empty mode-status banner in redlight mode")
    await map_to("奶蛙游乐园")
    var a=game.attractions
    check(a.wheels.size()==1 and a.carousels.size()==1 and a.slides.size()==1,"three operable modular park rides")
    check(game.room.find_children("*","DirectionalLight3D",true,false).size()==1,"duplicate sun removed")
    check(game.room.find_child("Environment",true,false).environment.tonemap_exposure<1.0,"park exposure reduced")
    for label in game.room.find_children("*","Label3D",true,false):check(not label.visible,"park has no facility text labels")
    var slide=a.slides[0];p.position=slide.to_global(Vector3(0,.14,-2.0));p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
    var start=p.position
    await settle(p,60)
    check(p.position.y<start.y-.65 and p.position.z>start.z+1.2,"standing on slope actually slides downhill")
    p.position=Vector3(-12,0,18);await settle(p)
    var w=a.wheels[0];game.elapsed=0;a.tick(.016);await physics_frame
    var cabin=w.get_node("Cabins").get_child(2);p.position=cabin.global_position+Vector3(0,.04,.25);p.velocity=Vector3.ZERO
    await settle(p,8);var origin=p.position;var offset=cabin.to_local(p.position)
    for i in 90:
        await physics_frame;game.elapsed+=1./60;a.tick(1./60);p.simulate(1./60,true)
    check(p.position.distance_to(origin)>.7,"ferris wheel carries standing player")
    check(cabin.to_local(p.position).distance_to(offset)<.4,"rider stays on level cabin floor")
    check(cabin.global_rotation.length()<.001,"cabin remains upright")
    var carousel=a.carousels[0].get_node("Deck");p.position=carousel.to_global(Vector3(1.2,.68,0));p.velocity=Vector3.ZERO
    await settle(p,8);origin=p.position
    for i in 65:await physics_frame;game.elapsed+=1./60;a.tick(1./60);p.simulate(1./60,true)
    check(p.position.distance_to(origin)>.2,"carousel carries player around spindle")
    await map_to("电玩城")
    check(a.pads.size()==2,"exactly two launch pads on reachable arcade facility")
    for angle in [0.0,PI/2]:
        var pad=a.pads[0];p.position=pad.global_position+Vector3.UP*.03;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
        p.look_ready=true;p.look_yaw=angle;a.launch_until.clear();a.flights.clear()
        await physics_frame;p.simulate(1./60,true)
        var direction=Vector3.FORWARD.rotated(Vector3.UP,angle)
        check(p.velocity.y>15 and Vector3(p.velocity.x,0,p.velocity.z).normalized().dot(direction)>.98,"jump pad launches in chosen view direction")
    p.position=Vector3(0,0,23);a.flights.clear();p.velocity=Vector3.ZERO
    var dance=null
    for m in game.arcade.machines.values():
        if m.kind=="dance":dance=m
    var notes=game.arcade.notes_played
    for q in [Vector3(-2,.90,0),Vector3(2,.90,0),Vector3(2,.90,3)]:
        p.position=dance.node.to_global(q);game.arcade.tick(.016)
    check(game.arcade.notes_played==notes+3,"stepping through dance pads plays rhythm notes")
    check(dance.node.find_child("AnimatedDisplay",true,false).material_override is ShaderMaterial,"dance screen has animated rhythm chart")
    await map_to("曼巴烧烤摊")
    check(a.bottles.size()==12,"drink cabinet contains twelve consumable tea bottles")
    var foods=game.room.find_children("*","Node3D",true,false).filter(func(n):return n.scene_file_path.ends_with("grill_food_v24.glb"))
    check(foods.size()>=3,"several actual grills have detailed food")
    var key=a.bottles.keys()[0];var bottle=a.bottles[key];var cooler=game.room.find_child("IcedTeaCooler",true,false)
    p.position=bottle.global_position+cooler.global_basis.z*.80-Vector3.UP*1.15;p.velocity=Vector3.ZERO
    await physics_frame;await physics_frame
    check(a.interact(p),"nearby player can pick tea from shelf")
    check(a.consumed.has(key) and a.drinking(p.pid),"tea is consumed once and drinking animation starts")
    check(not a.interact(p),"repeated pickup cannot consume another bottle mid-sip")
    p.animate(.1,true,true,3,false,0);game.elapsed+=2;a.tick(.016)
    check(not a.drinking(p.pid),"drinking completes without adding a skill cooldown")
    await map_to("通宵网吧")
    var screens=game.room.find_children("ScreenGlass*","MeshInstance3D",true,false)
    var variants={}
    for screen in screens:
        if screen.material_override is ShaderMaterial:variants[screen.material_override.get_shader_parameter("style")]=true
    check(variants.size()==2,"cafe has two original pixelated game homages")
    await map_to("攀登顶峰");game.mode=4
    check(game.arena_features.sweepers.size()==5,"summit now has five sweepers")
    for sweeper in game.arena_features.sweepers:
        check(absf(sweeper.get_meta("angular_speed"))>1,"sweeper rotation accelerated")
        var cs=sweeper.get_node("Arm/SolidPaddedBar")
        check(cs.shape is CapsuleShape3D and is_equal_approx(cs.shape.height,7.2),"beam collision matches full 7.2m padded rod")
    game.leave_game();await process_frame;await process_frame
    check(is_instance_valid(game.guardian_audio),"persistent guardian audio survives leaving a match")
    game.host_game(0);game.phase="playing";game.mode=0;game._process(.016)
    check(game.guardian_audio.stream!=null,"new match can play guardian cues again")
    FileAccess.open("res://tests/playgrounds_v24_report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"  "))
    game.leave_game();game.free();await create_timer(.3).timeout;print("PLAYGROUNDS_V24 ",checks," ",failures);quit(1 if failures else 0)
