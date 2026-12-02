extends SceneTree
var game
var actors=[]
var title:Label
var status:Label
var stage:Node3D
var old_label:Label
var new_label:Label
func _initialize():run.call_deferred()
func label(text,pos,size):
    var l=Label.new();l.text=text;l.position=pos;l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",Color("d9d6cb"));l.theme=game.ui.menu.theme;game.ui.add_child(l);return l
func setup_pair(character):
    game.camera.size=2.7 if character=="maodie" else 3.10
    game.camera.position=Vector3(0,1.20 if character=="maodie" else 1.42,7)
    game.camera.look_at(Vector3(0,.94 if character=="maodie" else 1.13,0))
    for p in actors:p.free()
    actors.clear();game.players.clear()
    for i in 2:
        var p=game.Player.new();p.pid=1 if i==0 else -1;p.character_id=character;p.nickname="";p.bot=true
        if i==0:p.model_path_override=("res://assets/models/compare_v18/" if character=="naifrog" else "res://assets/models/compare_v17/")+character+".glb"
        game.players[p.pid]=p;game.add_child(p);p.position=Vector3(-.98 if i==0 else .98,0,0);p.yaw=PI;p.rotation.y=PI;p.tag.hide();actors.append(p)
        # Historical models use the same vertex-colour import interpretation as V17.
        for n in p.visual.find_children("*","MeshInstance3D",true,false):
            for surface in n.mesh.get_surface_count():
                var m=n.mesh.surface_get_material(surface)
                if m is BaseMaterial3D and n.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]!=null:
                    m.vertex_color_use_as_albedo=not "baked" in m.resource_name.to_lower();m.vertex_color_is_srgb=false
    old_label.position.x=game.camera.unproject_position(actors[0].position).x-150
    new_label.position.x=game.camera.unproject_position(actors[1].position).x-150
func pose(angle,laugh):
    for p in actors:
        p.rotation.y=PI+angle;p.yaw=PI+angle;p.laugh_left=12 if laugh else 0;p.laugh_source=false;p.animate(.25,false,true,1,false,0);p.tag.hide()
func shot(path):
    for i in 12:await process_frame
    RenderingServer.force_draw();root.get_texture().get_image().save_png(path);print("SAVED ",path)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.set_process(false);game.set_process_unhandled_input(false);game.set_physics_process(false);game.phase="playing";game.mode=1;game.world.hide();game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.ui.skill_overlay.hide()
    stage=Node3D.new();game.add_child(stage)
    var env=game.room.find_child("Environment",true,false)
    if env:env.environment=null
    var world=WorldEnvironment.new();var e=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(.024,.027,.029);e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("c8cbd0");e.ambient_light_energy=.32;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.ssao_enabled=true;e.ssao_intensity=1.2;world.environment=e;stage.add_child(world)
    for data in [[Vector3(-3,4,4),Color("fff0d9"),3.0],[Vector3(3,3,2),Color("d9e9ef"),1.5],[Vector3(1,3,-3),Color("eeeeed"),2.5]]:
        var light=OmniLight3D.new();light.position=data[0];light.light_color=data[1];light.light_energy=data[2]*.65;light.omni_range=12;light.light_size=.55;light.shadow_enabled=true;stage.add_child(light)
    var floor=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(200,200);floor.mesh=plane;var mat=StandardMaterial3D.new();mat.albedo_color=Color(.065,.070,.073);mat.roughness=.82;floor.material_override=mat;floor.position.y=-.015;stage.add_child(floor)
    game.camera.projection=Camera3D.PROJECTION_ORTHOGONAL;game.camera.size=4.4;game.camera.position=Vector3(0,1.42,7);game.camera.look_at(Vector3(0,1.12,0))
    title=label("耄耋 / 正面",Vector2(42,25),28);old_label=label("上版 V18",Vector2(240,89),23);new_label=label("重建 V19",Vector2(875,89),23)
    for l in [old_label,new_label]:l.custom_minimum_size.x=300;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    status=label("同灯光 · 同镜头 · 同比例 · 实际游戏模型",Vector2(42,845),19)
    game.elapsed=1.1
    for character in ["naifrog"]:
        setup_pair(character)
        for data in [[0.0,"front","正面"],[PI/2,"side","侧面"],[PI*.80,"back","背面"]]:
            title.text=("耄耋" if character=="maodie" else "奶蛙")+" / "+data[2];pose(data[0],false);await shot("res://captures/compare_"+character+"_"+data[1]+"_v19.png")
        if character=="naifrog":
            for data in [[0.0,"laugh_front","捧腹大笑 · 正面"],[PI/2,"laugh_side","捧腹大笑 · 侧面"],[.5,"laugh_threequarter","捧腹大笑 · 四分之三"]]:
                title.text="奶蛙 / "+data[2];pose(data[0],true);await shot("res://captures/compare_naifrog_"+data[1]+"_v19.png")
    game.free();await create_timer(.3).timeout;quit()
