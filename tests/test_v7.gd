extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1;push_error(label)
func frames(count=3):
    for i in count:await physics_frame
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27934;game.selected_character="maodie";game.host_game(1)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=1
    var p=game.local_player();var other=game.players[-1];other.position=Vector3(-12,0,20)
    var count=0
    for section in game.room.get_children():
        if section.name not in ["Lighting","Gameplay"]:count+=section.get_child_count()
    check(count==101,"101 individually placed modules in the playable scene")
    var sofa=game.room.find_child("sofa_0",true,false)
    check(sofa.scene_file_path.begins_with("res://scenes/modules/"),"furniture is a reusable scene instance")
    check(game.room.get_node("Gameplay").get_child_count()==17,"mode spawn anchors are editable in the map")
    var shelf=game.room.find_child("paper_shelf",true,false);var start=shelf.transform;var paper_start=game.skills.PAPER_POS
    shelf.position+=Vector3(-3,0,0);shelf.rotation.y=.1
    game.skills._process(0)
    check(game.skills.PAPER_POS.distance_to(paper_start)>2,"paper anchor follows translated and rotated shelf")
    check(game.skills.paper.global_position.distance_to(game.skills.PAPER_POS)<.001,"visible paper follows its gameplay anchor")
    p.position=game.skills.PAPER_POS;await frames()
    check(game.skills.can_pickup(p),"paper remains collectible after shelf rearrangement")
    shelf.transform=start;await frames()
    var fridge=game.room.find_child("fridge_shell",true,false);start=fridge.transform
    fridge.position+=Vector3(-2,0,-2);fridge.rotation.y=.2;game.furniture._physics_process(0)
    check(game.furniture.global_transform.is_equal_approx(game.furniture.fridge_anchor.global_transform),"fridge door and collision follow moved appliance")
    p.position=game.furniture.global_transform*Vector3(0,0,2.9)
    check("冰箱" in game.furniture.prompt(p),"moved appliance interaction uses local coordinates")
    fridge.transform=start;game.furniture._physics_process(0)
    var tv=game.room.find_child("tv_console",true,false);start=tv.transform;var before=game.furniture.TV_SWITCH
    tv.position+=Vector3(-2,0,0)
    check(game.furniture.TV_SWITCH.distance_to(before+Vector3(-2,0,0))<.001,"TV interaction follows its cabinet")
    tv.transform=start
    # Clone a module into a spare location: visuals and physics travel together.
    var sample=load("res://scenes/modules/stereo_cabinet.tscn").instantiate();game.world.add_child(sample);sample.position=Vector3(0,0,12);await frames()
    var hit=game._ray(Vector3(0,4,12),Vector3(0,.2,12),[])
    check(not hit.is_empty() and sample.is_ancestor_of(hit.collider),"duplicated prefab retains working collisions")
    sample.queue_free();await frames()
    var rug=game.room.find_child("rug_0",true,false);start=rug.transform
    rug.position=Vector3(0,0,12);p.position=Vector3(0,.09,12);await frames()
    check(p.foot_surface()=="fabric","footstep material follows a relocated rug")
    rug.transform=start;await frames()
    check(p.foot_surface()=="wood","former rug position returns to wooden floor audio")
    # Input arriving just before touchdown should jump on the next valid grounded frame.
    p.position=Vector3(0,.14,10);p.velocity=Vector3(0,-4,0);p.wish=Vector2.ZERO;p.coyote_time=0
    await frames();p.jump_queued=true
    var launched=false
    for i in 10:await physics_frame;p.simulate(1.0/60,true);launched=launched or p.velocity.y>6
    check(launched,"pre-landing input buffer launches after contact")
    p.jump_buffer=0;p.jump_queued=true;var before_v=p.velocity.y
    await physics_frame;p.simulate(1.0/60,true)
    check(p.velocity.y<before_v,"input buffer cannot become a midair double jump")
    p.position=Vector3(0,2,10);p.velocity=Vector3(0,-1,0);p.coyote_time=.06;p.jump_queued=true
    await physics_frame;p.simulate(1.0/60,true)
    check(p.velocity.y>7,"short ledge grace accepts a late jump")
    # A moving network velocity alone must not make footsteps while blocked by furniture.
    p.position=Vector3(0,0,10);p.grounded=true;p.velocity=Vector3(5,0,0);p.previous_foot_position=p.position;p.foot_position_ready=true;p.was_grounded=true;p.foot_distance=0
    var steps=p.foot_count
    for i in 80:p.animate(1.0/60,true,false,1,false,0)
    check(p.foot_count==steps,"stationary wall pushing cannot make repeated footsteps")
    for i in 40:p.position.x+=.09;p.animate(1.0/60,true,false,1,false,0)
    check(p.foot_count>steps,"actual ground travel produces local contacts")
    steps=other.foot_count;other.grounded=true;other.velocity=Vector3(5,0,0)
    for i in 40:other.position.x+=.09;other.animate(1.0/60,false,true,1,false,0)
    check(other.foot_count==steps,"remote ground travel remains silent")
    game.apply_graphics(0);check(not game.room.find_child("Environment",true,false).environment.ssao_enabled,"low graphics turns off costly occlusion")
    game.apply_graphics(1);check(game.graphics_quality==1,"standard graphics restores normally")
    game.ui.skill_overlay.hit_confirm=0;game.effect("confirm",Vector3.ZERO,Vector3.ONE,other.pid)
    check(game.ui.skill_overlay.hit_confirm==0,"remote attacks never display a local hit marker")
    game.effect("confirm",Vector3.ZERO,Vector3.ONE,p.pid)
    check(game.ui.skill_overlay.hit_confirm>0,"confirmed local hit displays brief feedback")
    p.position=Vector3(0,1,10);p.death_origin=p.position;p.visual.visible=true
    var previous=game.vfx.fragment_hits;game.vfx.death(p,"bomb")
    await create_timer(1.2).timeout
    check(game.vfx.fragment_hits>previous,"death fragments contact scene collision surfaces")
    game.vfx.clear_all();check(game.vfx.particles.is_empty() and game.vfx.effects.is_empty(),"round cleanup removes all cosmetic effects")
    var report={"checks":checks,"failures":failures,"modules":count}
    FileAccess.open("res://tests/v7_report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("V7_TESTS ",report);game.leave_game();game.queue_free();await create_timer(.2).timeout;quit(1 if failures else 0)
