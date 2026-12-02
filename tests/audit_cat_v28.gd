extends SceneTree
var game
var actor
var cat_audit=false
var out="<PROJECT_DIR>/captures/frog_audit_v25/"
var metrics={"frames":0,"max_bone_length_error":0.0,"invalid_pose_frames":0,"assets":{},"notes":[]}
func _initialize():run.call_deferred()
func camera_at(angle:float):
    game.camera.projection=Camera3D.PROJECTION_ORTHOGONAL;game.camera.size=2.3 if cat_audit else 2.9
    game.camera.position=Vector3(sin(angle)*6,1.25 if cat_audit else 1.55,cos(angle)*6);game.camera.look_at(Vector3(0,.83 if cat_audit else 1.09,0))
func frame(dt:float,first:bool):
    game.elapsed+=dt
    actor.animate(dt,true,not first,3,false,0);actor.tag.hide();actor.feedback.sync_camera()
    for rig in [actor.laugh_pose,actor.feedback]:
        for side in rig.arm_targets:
            var a=rig.arm_targets[side]
            if not a.elbow.is_finite() or not a.wrist.is_finite():metrics.invalid_pose_frames+=1
            metrics.max_bone_length_error=maxf(metrics.max_bone_length_error,maxf(absf(a.shoulder.distance_to(a.elbow)-a.lengths.x),absf(a.elbow.distance_to(a.wrist)-a.lengths.y)))
    metrics.frames+=1
func save(path):
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out+path)
func reset():
    actor.alive=true;actor.position=Vector3.ZERO;actor.rotation.y=PI;actor.yaw=PI;actor.velocity=Vector3.ZERO;actor.grounded=true;actor.sprint=false;actor.laugh_left=0;actor.laugh_source=false;actor.attack_left=0;actor.step_time=0
    actor.hiss_time=0;actor.buff_left=0
    game.vfx.clear_all()
    for i in 20:frame(1./60,false)
func run():
    var hands_only="--hands-only" in OS.get_cmdline_user_args()
    cat_audit="--cat-audit" in OS.get_cmdline_user_args()
    if "--source" not in OS.get_cmdline_user_args():
        metrics.published_pack=ProjectSettings.load_resource_pack("<WORKSPACE_DIR>/咪哈游_Play/咪哈游.pck",true)
        assert(metrics.published_pack)
    if hands_only:out="<PROJECT_DIR>/captures/arms_regression_v28/"
    if "--wrist-review" in OS.get_cmdline_user_args():out="<PROJECT_DIR>/captures/wrist_v27/"
    if cat_audit:out="<PROJECT_DIR>/captures/cat_audit_v28/"
    DirAccess.make_dir_recursive_absolute(out+"third");DirAccess.make_dir_recursive_absolute(out+"first")
    root.size=Vector2i(960,720);root.content_scale_size=Vector2i(960,720)
    game=load("res://main.tscn").instantiate();root.add_child(game);game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false);game.phase="playing";game.mode=3
    game.world.hide();game.ui.hide();game.vfx.set_process(false);game.step_volume=0
    for env in game.world.find_children("*","WorldEnvironment",true,false):env.environment=null
    for body in game.world.find_children("*","CollisionObject3D",true,false):body.collision_layer=0;body.collision_mask=0
    var stage=Node3D.new();game.add_child(stage)
    var we=WorldEnvironment.new();var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("b9bec1");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("eef2f4");env.ambient_light_energy=.42;env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.ssao_enabled=true;env.ssao_intensity=.7;we.environment=env;stage.add_child(we)
    var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-28,0);sun.light_color=Color("fff7e9");sun.light_energy=1.15;sun.shadow_enabled=true;sun.directional_shadow_max_distance=30;stage.add_child(sun)
    var fill=OmniLight3D.new();fill.position=Vector3(-3,3,4);fill.light_color=Color("eef3ff");fill.light_energy=.55;fill.omni_range=12;fill.light_size=2;stage.add_child(fill)
    var floor=StaticBody3D.new();stage.add_child(floor);floor.position.y=-.05
    var box=BoxMesh.new();box.size=Vector3(80,.1,80);var mesh=MeshInstance3D.new();mesh.mesh=box;floor.add_child(mesh);var mat=StandardMaterial3D.new();mat.albedo_color=Color("92999a");mat.roughness=.85;mesh.material_override=mat
    var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=box.size;col.shape=shape;floor.add_child(col)
    actor=game.Player.new();actor.pid=1;actor.character_id="maodie" if cat_audit else "naifrog";actor.nickname="";game.players[1]=actor;game.add_child(actor)
    metrics.assets.body="res://assets/models/"+actor.character_id+".glb";metrics.assets.first_person="res://assets/models/"+actor.character_id+"_right_viewarm_v26.scn"
    var materials={}
    for pair in [["third",actor.visual],["first",actor.feedback.rig]]:
        materials[pair[0]]={}
        for node in pair[1].find_children("*","MeshInstance3D",true,false):
            if not node.skin:continue
            for s in node.mesh.get_surface_count():
                var m=node.get_active_material(s)
                if m is BaseMaterial3D:
                    materials[pair[0]][m.resource_name]={"albedo":str(m.albedo_color),"roughness":m.roughness,"metallic":m.metallic,"normal_scale":m.normal_scale,"vertex_color":m.vertex_color_use_as_albedo,"texture":m.albedo_texture.resource_path if m.albedo_texture else ""}
    metrics.materials=materials
    if hands_only:
        for character in ["naifrog","maodie"]:
            actor.set_character(character);reset()
            for arm_mesh in actor.feedback.rig.find_children("*","MeshInstance3D",true,false):
                for surface in arm_mesh.mesh.get_surface_count():
                    var a=arm_mesh.mesh.surface_get_arrays(surface)
                    for index in a[Mesh.ARRAY_INDEX]:assert(a[0][index].x>0,"Only right arm triangles may render")
            for time in [0.0,.04,.10,.14,.20,.27,.34]:
                actor.rotation.y=0;actor.yaw=0;actor.attack_left=.38-time if time>0 else 0
                game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE;game.camera.fov=82;game.camera.position=Vector3(0,1.35,0);game.camera.rotation=Vector3.ZERO
                frame(0,true);await save("%s_first_%02d.png"%[character,int(time*100)])
            reset();camera_at(PI/4);frame(0,false);await save(character+"_third.png")
            if character=="naifrog":
                if "--wrist-review" in OS.get_cmdline_user_args():
                    reset();actor.rotation.y=0;actor.yaw=0;game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE;game.camera.fov=82;game.camera.position=Vector3(0,1.35,0);game.camera.rotation=Vector3.ZERO
                    DirAccess.make_dir_recursive_absolute(out+"cycle")
                    for i in 120:
                        actor.attack_left=maxf(0,.38-fmod(i/60.0,1.0)) if i>=30 else 0
                        frame(0,true);await save("cycle/%04d.png"%i)
                    reset();camera_at(PI/4)
                actor.laugh_left=10
                for i in 30:frame(1./60,false)
                await save("naifrog_laugh.png")
        print("RIGHT_ARM_RENDER_OK");game.free();await create_timer(.2).timeout;quit();return
    reset()
    for item in [["front",0.0],["quarter",PI/4],["side",PI/2],["back",PI]]:
        camera_at(item[1]);frame(0,false);await save(item[0]+".png")
    actor.laugh_left=10
    for i in 30:frame(1./60,false)
    for item in [["laugh_front",0.0],["laugh_quarter",PI/4],["laugh_side",PI/2],["laugh_back",PI]]:
        camera_at(item[1]);frame(0,false);await save(item[0]+".png")
    for pose_time in [.04,.09,.14,.20,.27,.34]:
        for angle in [0.0,PI/4,PI/2]:
            reset();actor.attack_left=.38-pose_time;camera_at(angle);frame(0,false)
            await save("punch_%02d_%02d.png"%[int(pose_time*100),int(rad_to_deg(angle))])
    if cat_audit:
        reset();actor.hiss_time=.7;actor.attack_left=.28;camera_at(PI/4);frame(0,false);await save("hiss_clean.png")
        reset();actor.buff_left=20;camera_at(PI/4);frame(0,false);await save("buff.png")
    if "--stills" in OS.get_cmdline_user_args():
        reset();actor.rotation.y=0;game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE;game.camera.fov=82;game.camera.position=Vector3(0,1.35,0);game.camera.rotation=Vector3.ZERO
        frame(0,true);await save("first_idle.png")
        actor.attack_left=.28;frame(0,true);await save("first_punch.png")
        actor.attack_left=0;actor.laugh_left=10;frame(.2,true);await save("first_laugh.png")
        actor.laugh_left=0;actor.buff_left=20;frame(.2,true);await save("first_buff.png")
        game.free();quit();return
    # Actual runtime animation controllers, deterministic 24 fps. Translation is
    # scripted for inspection; this does not claim to test input/network physics.
    for first in [false,true]:
        reset();camera_at(.45)
        var folder="first" if first else "third"
        for i in (624 if cat_audit else 528):
            var t=i/24.0;var segment="idle"
            actor.velocity=Vector3.ZERO;actor.grounded=true;actor.sprint=false;actor.laugh_left=0;actor.position=Vector3.ZERO;actor.buff_left=0
            if t>=2 and t<5:segment="walk";actor.velocity=Vector3(0,0,-3)
            elif t>=5 and t<8:segment="run";actor.velocity=Vector3(0,0,-6);actor.sprint=true
            elif t>=8 and t<10:
                segment="jump";var j=fmod(t-8,1.0);actor.position.y=maxf(0,8.0*j-11.5*j*j);actor.grounded=actor.position.y<=0;actor.velocity.y=8-23*j if not actor.grounded else 0
            elif t>=10 and t<13:
                segment="punch"
                if i%24==0:actor.attack_left=.38
            elif cat_audit and t>=13 and t<15:
                segment="hiss"
                if i%24==0:game.effect("slap",actor.position+Vector3.UP,actor.position+Vector3.UP+Vector3(0,0,-1.2 if first else 1.2),actor.pid)
            elif cat_audit and t>=15 and t<18:segment="buff";actor.buff_left=20
            elif (t>=18 and t<21) if cat_audit else (t>=13 and t<17):segment="laugh";actor.laugh_left=8
            elif t>=(22 if cat_audit else 18):
                segment="death"
                if i==(528 if cat_audit else 432):
                    actor.death_origin=actor.position;actor.death_version+=1;game.vfx.death(actor,"hit");actor.alive=false
                if not cat_audit:game.vfx._process(1./24)
            if cat_audit:game.vfx._process(1./24)
            if first:
                actor.yaw=0;actor.rotation.y=0;game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE;game.camera.fov=82;game.camera.position=actor.position+Vector3(0,1.35,0);game.camera.rotation=Vector3.ZERO
                if not actor.alive:game.camera.position=Vector3(2,1.5,3);game.camera.look_at(Vector3(0,.45,0))
            else:
                var angle=.45
                if t>=13 and t<17 and not cat_audit:angle=lerpf(0,PI/2,(t-13)/4)
                camera_at(angle)
                if t>=8 and t<10:game.camera.size=4.1;game.camera.position.y=2.1;game.camera.look_at(Vector3(0,1.65,0))
            frame(1./24,first)
            await save(folder+"/%04d.png"%i)
            if i%72==0:print("AUDIT ",folder," ",i," ",segment)
    FileAccess.open(out+"metrics.json",FileAccess.WRITE).store_string(JSON.stringify(metrics,"  "))
    game.free();await create_timer(.2).timeout;print("CAT_AUDIT_OK " if cat_audit else "FROG_AUDIT_OK ",metrics);quit()
