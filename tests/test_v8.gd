extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1;push_error(label)
func land(p,pos):
    p.position=pos;p.velocity=Vector3.ZERO;p.wish=Vector2.ZERO;p.yaw=0
    for i in 22:await physics_frame;p.simulate(1.0/60,true)
func hop(p,target,label):
    p.jump_queued=true
    for i in 90:
        await physics_frame
        var d=Vector2(target.x-p.position.x,target.z-p.position.z);p.wish=d.limit_length(1) if d.length()>.04 else Vector2.ZERO;p.simulate(1.0/60,true)
    check(p.is_on_floor() and absf(p.position.y-target.y)<.15 and Vector2(p.position.x-target.x,p.position.z-target.z).length()<.3,label+str(p.position))
func animate(frames=35):
    for i in frames:game._process(1.0/60)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27940;game.selected_character="maodie";game.host_game(1)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=1;game.round_number=1
    var p=game.local_player();var other=game.players[-1];other.position=Vector3(0,0,22)
    var cabinets=[]
    for n in game.room.get_node("Parkour").get_children():
        if str(n.name).begins_with("west_") or str(n.name).begins_with("east_") or str(n.name).begins_with("tv_upper"):cabinets.append(n)
    check(cabinets.size()==4,"high cabinet count reduced from 17 to four")
    for n in cabinets:
        var bounds=AABB();var first=true
        for mesh in n.find_children("*","MeshInstance3D",true,false):
            var a=mesh.global_transform*mesh.get_aabb();bounds=a if first else bounds.merge(a);first=false
        var gap=minf(absf(bounds.position.x+19.8),absf(bounds.end.x-19.8))
        check(gap<.15,"cabinet back against wall "+str(n.name))
    check(game.room.find_child("rear_display_m13",true,false)==null,"back wall cabinet barrier removed")
    await land(p,Vector3(-14.9,.1,-3.5));p.sprint=true
    for t in [Vector3(-16.7,1.15,-3.5),Vector3(-17,2.2,-5.2),Vector3(-18.55,3.3,-7.4),Vector3(-18.85,4.4,-9.5),Vector3(-18.85,5.5,-11.6),Vector3(-18.85,6.6,-13.7),Vector3(-18.1,7.35,-16)]:await hop(p,t,"west wall climb ")
    await land(p,Vector3(18,5.46,-11.3))
    await hop(p,Vector3(18.4,6.5,-14.8),"TV to wall cabinet ")
    await hop(p,Vector3(18.2,7.35,-17),"wall cabinet to wardrobe ")
    await land(p,Vector3(18.23,.39,-1.25));p.sprint=false
    for t in [Vector3(18.23,.9,.3),Vector3(18.23,1.95,2.4),Vector3(18.23,3,4.5),Vector3(18.23,4.05,6.6),Vector3(18.23,5.1,8.7)]:await hop(p,t,"contained shelf walking-speed jump ")
    check(game.skills.can_pickup(p),"paper can be reached at final internal shelf")
    var shelf=game.room.find_child("paper_shelf",true,false)
    var within=true
    for mesh in shelf.find_children("*","MeshInstance3D",true,false):
        var a=mesh.global_transform*mesh.get_aabb()
        if a.position.x<16.8-.03 or a.end.x>19.8+.03:within=false
    check(within,"all shelf geometry stays within its furniture depth")
    p.position=Vector3(0,.06,10);await physics_frame;await physics_frame
    check(p.foot_surface()=="wood","main room floor reports wooden footstep surface")
    var floor_module=game.room.find_child("floor_tile_m5_6p5",true,false)
    check(floor_module.scene_file_path=="res://scenes/modules/floor_tile.tscn" and floor_module.get_child_count()>0,"wooden floor retains reusable prefab geometry and collision")
    game.mode=2;game.third_person=false;game.camera_yaw=0;game.camera_pitch=0;p.action_cd=0;p.recoil=0
    var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_RIGHT;click.pressed=true
    game._unhandled_input(click);animate()
    check(game.aiming and game.aim_blend>.99,"right mouse enters iron sights")
    check(game.camera.fov<game.view_fov*.82 and not game.ui.crosshair.visible,"iron sight view narrows and hides floating crosshair")
    var front=p.gun.find_child("FrontSight",true,false);var top=front.global_transform*Vector3(0,.034,0)
    var aim_local=game.camera.to_local(top)
    check(absf(aim_local.x)<.002 and absf(aim_local.y)<.003 and aim_local.z<-.5,"physical front post tip is centered on the firing axis")
    var axis=game.camera.global_transform.basis.z*-1
    var shot=Vector3(0,sin(p.pitch),-cos(p.pitch)).rotated(Vector3.UP,p.yaw)
    check(axis.dot(shot)>.999,"camera and authoritative shot direction agree")
    game._unhandled_input(click);animate()
    check(not game.aiming and game.aim_blend<.001 and absf(game.camera.fov-game.view_fov)<.1,"second right mouse restores normal view")
    game.third_person=true;game.toggle_aim();animate();check(not p.visual.visible and game.rifle_first_person(),"third person temporarily enters first-person iron sight")
    game.toggle_aim();animate();check(p.visual.visible and not p.gun.top_level,"exiting iron sight restores third-person weapon")
    game.third_person=false;game.toggle_aim();animate();p.alive=false;animate(1)
    check(not game.aiming and not p.gun.visible,"death cancels iron sights")
    p.alive=true;game.mode=1;game.toggle_aim();check(not game.aiming,"non-rifle modes ignore right mouse")
    game.mode=2;game.paused=true;game.toggle_aim();check(not game.aiming,"pause menu cannot toggle aiming");game.paused=false
    game.toggle_aim();game._set_phase("loading",6);animate(1);check(not game.aiming,"round transition clears aim state")
    var report={"checks":checks,"failures":failures}
    FileAccess.open("res://tests/v8_report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("V8_TESTS ",report);game.leave_game();game.queue_free();await create_timer(.2).timeout;quit(1 if failures else 0)
