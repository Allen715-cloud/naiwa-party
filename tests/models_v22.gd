extends SceneTree
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,text):
    checks+=1
    if not ok:failures+=1;push_error(text)
func run():
    var viewer=load("res://scenes/character_showroom.tscn").instantiate();root.add_child(viewer)
    for i in 8:await process_frame
    viewer.set_process(false)
    check(viewer.actors.size()==2,"comparison has two real actors")
    for character in ["naifrog","maodie"]:
        viewer.setup_pair(character)
        check(viewer.actors[0].model_path_override.contains("compare_v"),"left actor is preserved historical asset")
        check(viewer.actors[1].model_path_override.is_empty(),"right actor is current gameplay asset")
        var p=viewer.actors[1];var rig=p.laugh_pose
        check(rig.bones.has("Spine"),"new anatomical rig is loaded")
        if character=="naifrog":
            var glints=p.visual.find_children("OpenCatchlight*","MeshInstance3D",true,false)
            check(glints.size()==4,"two restrained catchlights per eye are present")
            check(is_instance_valid(rig.smile_mesh),"laugh facial morph exported into gameplay mesh")
            for n in p.visual.find_children("*","MeshInstance3D",true,false):
                check(not str(n.name).contains("UpperLip") and not str(n.name).contains("LowerLip") and not str(n.name).begins_with("LaughLip"),"raised lips removed")
        for i in 90:
            viewer.game.elapsed=i/30.;viewer.frame_delta=1./30.;viewer.pose(.7,true)
            for side in ["L","R"]:
                var arm=rig.arm_targets[side]
                check(arm.wrist.is_finite() and arm.elbow.is_finite(),"finite IK")
                check(absf(arm.shoulder.distance_to(arm.elbow)-arm.lengths.x)<.002 and absf(arm.elbow.distance_to(arm.wrist)-arm.lengths.y)<.002,"connected two-bone arm throughout laugh")
            if character=="naifrog" and i>10:
                check(rig.arm_targets.L.wrist.z>.59 and rig.arm_targets.R.wrist.z>.59,"hands remain outside belly")
                check(not rig.open_face[0].visible and rig.closed_face[0].visible and rig.laugh_face[0].visible,"closed eyes and open mouth active")
                check(rig.body_pose.basis.get_euler().x>.4,"laugh bends from spine")
        if character=="naifrog":
            check(rig.smile_mesh.get_blend_shape_value(0)>.99,"laugh facial morph reaches full pose")
            for glint in p.visual.find_children("OpenCatchlight*","MeshInstance3D",true,false):check(not glint.visible,"catchlight hidden when laughing with eyes closed")
        for i in 20:viewer.pose(0,false)
        check(rig.laugh_blend==0,"pose fully returns after laugh ends")
        if character=="naifrog":check(rig.open_face[0].visible and not rig.laugh_face[0].visible,"neutral face restored")
        if character=="naifrog":
            for glint in p.visual.find_children("OpenCatchlight*","MeshInstance3D",true,false):check(glint.visible,"catchlight restored with open eyes")
        check(not p.slap_arm.visible and not p.slap_paw.visible,"no detached attack props")
    var motion=InputEventMouseMotion.new();motion.relative=Vector2(60,0);viewer.dragging=true;viewer._unhandled_input(motion)
    check(viewer.angle>.4,"comparison orbit input works")
    var wheel=InputEventMouseButton.new();wheel.button_index=MOUSE_BUTTON_WHEEL_UP;wheel.pressed=true
    var size=viewer.game.camera.size;viewer._unhandled_input(wheel);check(viewer.game.camera.size<size,"comparison zoom works")
    viewer.free();await create_timer(.2).timeout
    var report={"checks":checks,"failures":failures};FileAccess.open("res://tests/models_v22_report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("MODELS_V22 ",report);quit(1 if failures else 0)
