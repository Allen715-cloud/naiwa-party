extends SceneTree
var game
var layouts
var out="res://captures/maps_v35/"
var report={"maps":{},"warnings":[]}
func _initialize():run.call_deferred()
func v(a):return Vector3(a[0],a[1],a[2])
func ray(a,b):return game.room.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
func shot(path,pos,target):
    game.camera.position=pos;game.camera.look_at(target);game.camera.fov=75;game.camera.far=160
    for i in 15:await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(path)
func test_map(key,data):
    var result={"modules":game.room.get_node("Furniture").get_child_count(),"labels":0,"spawn_obstructions":[],"route_support_errors":[],"route_jump_errors":[],"props_support_errors":[],"spawn_positions":[]}
    for n in game.room.find_children("*","Label3D",true,false):result.labels+=1
    for n in game.room.get_node("Gameplay").get_children():
        if n is Marker3D and "Spawn" in n.name and n.name!="PaperSpawn":
            var q=PhysicsShapeQueryParameters3D.new();var s=CapsuleShape3D.new();s.radius=.42;s.height=1.6;q.shape=s;q.transform=Transform3D(Basis.IDENTITY,n.position+Vector3.UP*.84);q.collision_mask=1
            if not game.room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():result.spawn_obstructions.append(str(n.name))
            result.spawn_positions.append([n.position.x,n.position.y,n.position.z])
        if n.has_meta("delivery_route") or n.has_meta("tide_route"):
            for i in n.get_child_count():
                var p=n.get_child(i).global_position;var hit=ray(p+Vector3.UP*.07,p-Vector3.UP*.12)
                if hit.is_empty():result.route_support_errors.append({"route":str(n.name),"step":i,"p":str(p)})
                if i>0:
                    var a=n.get_child(i-1).global_position;var delta=p-a;var disc=64-46*delta.y
                    if disc<0 or Vector2(delta.x,delta.z).length()>6.5*((8+sqrt(maxf(0,disc)))/23)+.6:result.route_jump_errors.append({"route":str(n.name),"step":i,"delta":str(delta)})
    for n in game.room.get_node("Furniture").get_children():
        if n.has_meta("support_top"):
            var hit=ray(n.position+Vector3.UP*.014,n.position-Vector3.UP*.04)
            if hit.is_empty():result.props_support_errors.append(str(n.name)+str(n.position))
    report.maps[key]=result
    print("MAP_AUDIT ",key," ",JSON.stringify(result))
func run():
    layouts=JSON.parse_string(FileAccess.get_file_as_string("res://tools/map_layouts_v35.json"));DirAccess.make_dir_recursive_absolute(out)
    if "--pack" in OS.get_cmdline_user_args():assert(ProjectSettings.load_resource_pack("<RELEASE_DIR>/奶蛙派对.pck",true))
    root.size=Vector2i(1152,768);root.content_scale_size=root.size
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28291;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
    game.ui.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide();game.step_volume=0
    for n in game.redlight_props:n.hide()
    var actor=game.local_player();actor.set_character("maodie");actor.hide();actor.feedback.hide()
    var names={"xiaobai_living_room":"小白客厅","cat_night_market":"曼巴烧烤摊","night_cafe":"通宵网吧","frog_bathhouse":"奶蛙洗浴中心","naifrog_park":"奶蛙游乐园","arcade":"电玩城","climbing_summit":"攀登顶峰","glass_bridge":"玻璃桥","mini_mart":"小超市","ice_field":"雪地冰场","ice_plaza":"冰湖广场","depot":"快递分拣中心","yomi_shrine":"彼岸参道"}
    var only=''
    for a in OS.get_cmdline_user_args():
        if a.begins_with('--only='):only=a.substr(7)
    for key in layouts:
        if only!='' and key!=only:continue
        game.load_map(names[key]);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.elapsed=0;game.party.map_changed()
        if key=="depot":
            # Show the 速递 set-up with four teams: all four trucks painted, lines and pads laid.
            game.mode=5;game.party.team_count=4;game.party.depot.team_count=4;actor.team=0;game.party.depot.layout_key="";game.party.depot.ensure_layout()
        elif key=="yomi_shrine":
            # 木头人 at the moment the guardian watches: eye open, tentacles up.
            game.mode=0;game.light_state=2;game.guardian.show();game.guardian.rotation.y=0;game.redlight_props[1].show();game.party.shrine.eye_open=1.0;game.party.shrine.rise=1.0
        else:game.mode=3
        await physics_frame;await physics_frame
        test_map(key,layouts[key])
        if "--headless-check" in OS.get_cmdline_user_args():continue
        for spec in layouts[key].shots:
            var hidden=[]
            if spec.name=="overview":
                for n in game.room.get_node("Architecture").get_children()+game.room.get_node("Dressing").get_children()+game.room.get_node("Lighting").get_children():
                    for word in ["Wall","Ceiling","Wainscot","Chair rail","Window","Frosted","mullion","poster","Damp","Skirting","band","fixture","Diffuser","conduit","Acoustic"]:
                        if word in str(n.name) and n is Node3D:hidden.append(n);n.hide();break
            await shot(out+key+"_"+spec.name+".png",v(spec.pos),v(spec.at))
            for n in hidden:n.show()
        # True player-height view and the approved cat model for a common scale reference.
        if key=="cat_night_market":
            actor.show();actor.position=Vector3(.8,0,-1);actor.yaw=PI;actor.rotation.y=PI;actor.animate(0,true,true,3,false,0);actor.tag.hide();actor.feedback.hide()
            await shot(out+"market_character_scale.png",Vector3(4,3,2),Vector3(2,1.6,-3))
            actor.hide()
            for n in game.room.get_node("Furniture").get_children():
                if n.has_meta("food_variant") and n.get_meta("zone")=="cook":
                    await shot(out+"food_%d.png"%n.get_meta("food_variant"),n.to_global(Vector3(1.7,2.2,2.4)),n.to_global(Vector3(0,.1,0)))
        game.guardian.hide();game.redlight_props[1].hide();game.light_state=0
        print("MAP_RENDER ",key)
    FileAccess.open(out+"report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    game.free();await process_frame;print("MAP_RENDER_V35_COMPLETE");quit()
