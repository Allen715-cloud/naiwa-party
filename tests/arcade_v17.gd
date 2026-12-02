extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1;push_error(label)
func frames():
    for i in 3:await physics_frame
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27972;game.host_game(2);game.set_process(false);game.set_physics_process(false);game.party.set_process(false)
    game.phase="playing";game.mode=3;game.load_map("电玩城");game.party.reset();game.arcade.refresh()
    var a=game.arcade;var p=game.local_player();var victim=game.players[-1];var distant=game.players[-2]
    distant.position=Vector3(0,0,120);victim.position=Vector3(0,0,100)
    check(a.machines.size()==6,"six operable machines in map")
    var counts={}
    for key in a.machines.keys():
        var m=a.machines[key];counts[m.kind]=int(counts.get(m.kind,0))+1
        check(m.node.scene_file_path.begins_with("res://scenes/modules/"),"machine is an editable modular instance")
        p.position=Vector3(0,0,120);check(not a.interact(p),"remote E cannot activate machinery")
        var control=m.node.get_node("Control").global_position
        p.position=control+m.node.global_basis.z*.95-Vector3.UP*.95;await frames()
        p.laugh_left=1;check(not a.interact(p),"infected player cannot operate controls");p.laugh_left=0
        var before=a.activations;game._action(p.pid,"pickup",0,0)
        check(a.activations==before+1 and a.cycles.has(key),"actual E action activates "+m.kind)
        game._action(p.pid,"pickup",0,0);check(a.activations==before+1,"active machine cannot be restarted by spamming E")
        var start=game.elapsed
        if m.kind=="claw":
            victim.position=m.node.get_node("Emitter").global_position+m.node.global_basis.z*2-Vector3.UP*1.1
            victim.push=Vector3.ZERO;await frames();var contacts=a.contacts
            for i in 120:
                game.elapsed+=1./60;a.tick(1./60);await physics_frame
            check(a.balls.size()==3,"claw machine ejects three visible balls")
            check(a.contacts>contacts and victim.push.length()>0,"physical prize ball pushes nearby player")
        elif m.kind=="hockey":
            victim.position=m.node.to_global(Vector3(-3.6,3.55,.7));victim.push=Vector3.ZERO;await frames();var contacts=a.contacts
            for i in 110:
                game.elapsed+=1./60;a.tick(1./60);await physics_frame
            check(a.contacts>contacts,"moving puck hits player on table")
            check(m.puck.get_child(0).shape is CylinderShape3D,"puck has matching solid collision")
        else:
            victim.position=m.node.to_global(Vector3(2,.89,1.8));victim.push=Vector3.ZERO;await frames()
            game.elapsed=start+.4;a.tick(.01);check(victim.push==Vector3.ZERO,"dance tile warns before launch")
            game.elapsed=start+.8;a.tick(.01);check(victim.velocity.y==7.5 and victim.push.length()>3,"dance tile launches grounded player")
            victim.position.y+=2;victim.velocity=Vector3.ZERO;victim.push=Vector3.ZERO
            game.elapsed=start+2.2;a.tick(.01);check(victim.velocity==Vector3.ZERO and victim.push==Vector3.ZERO,"jumping above tile avoids pulse")
        check(distant.push==Vector3.ZERO,"distant player unaffected")
        game.elapsed=start+8;a.tick(.1);check(not a.cycles.has(key),"machine cycle completes without skill cooldown")
        for id in a.balls.keys():a.balls[id].node.free()
        a.balls.clear();victim.position=Vector3(0,0,100)
        # A wall between a nearby player and switch must prevent remote operation.
        var wall=StaticBody3D.new();var cs=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(2,3,.15);cs.shape=box;wall.add_child(cs);game.add_child(wall)
        wall.global_transform=m.node.global_transform;wall.global_position=control+m.node.global_basis.z*.45
        await frames();check(not a.interact(p),"wall blocks switch interaction");wall.free()
    check(counts=={"claw":3,"hockey":2,"dance":1},"three facility types distributed through arcade")
    var old_epoch=game.round_epoch;game.round_epoch+=1;a.refresh();check(a.cycles.is_empty() and a.balls.is_empty(),"new round clears machine effects")
    game.round_epoch=old_epoch;game.load_map("小白客厅");a.refresh();check(a.machines.is_empty(),"leaving arcade removes all machinery")
    FileAccess.open("res://tests/arcade_v17_report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures}));print("ARCADE_V17 ",checks," ",failures)
    game.leave_game();game.free();await create_timer(.4).timeout;quit(1 if failures else 0)
