extends Node3D
var game
var actors=[]
var title:Label
var status:Label
var stage:Node3D
var old_label:Label
var new_label:Label
var angle=0.0
var laughing=false
var spinning=false
var dragging=false
var character="naifrog"
var frame_delta=.016
func _ready():run.call_deferred()
func label(text,pos,size):
    var l=Label.new();l.text=text;l.position=pos;l.add_theme_font_size_override("font_size",size);l.add_theme_color_override("font_color",Color("d9d6cb"));l.theme=game.ui.menu.theme;game.ui.add_child(l);return l
func setup_pair(character):
    old_label.text="上版 V21" if character=="naifrog" else "旧版 V17"
    new_label.text="正式 V23" if character=="naifrog" else "重建 V18"
    game.camera.size=2.7 if character=="maodie" else 3.10
    game.camera.position=Vector3(0,1.20 if character=="maodie" else 1.42,7)
    game.camera.look_at(Vector3(0,.94 if character=="maodie" else 1.13,0))
    for p in actors:p.free()
    actors.clear();game.players.clear()
    for i in 2:
        var p=game.Player.new();p.pid=1 if i==0 else -1;p.character_id=character;p.nickname="";p.bot=true
        if i==0:p.model_path_override=("res://assets/models/compare_v21/" if character=="naifrog" else "res://assets/models/compare_v17/")+character+".glb"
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
        p.rotation.y=PI+angle;p.yaw=PI+angle;p.laugh_left=12 if laugh else 0;p.laugh_source=false;p.animate(frame_delta,false,true,1,false,0);p.tag.hide()
func shot(path):
    for i in 12:await get_tree().process_frame
    RenderingServer.force_draw();get_viewport().get_texture().get_image().save_png(path);print("SAVED ",path)
func run():
    game=load("res://main.tscn").instantiate();add_child(game);game.set_process(false);game.set_process_unhandled_input(false);game.set_physics_process(false);game.phase="playing";game.mode=1;game.world.hide();game.ui.menu.hide();game.ui.lobby.hide();game.ui.hud.hide();game.ui.skill_overlay.hide()
    stage=Node3D.new();game.add_child(stage)
    var env=game.room.find_child("Environment",true,false)
    if env:env.environment=null
    var world=WorldEnvironment.new();var e=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(.024,.027,.029);e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("c8cbd0");e.ambient_light_energy=.32;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.ssao_enabled=true;e.ssao_intensity=1.2;world.environment=e;stage.add_child(world)
    for data in [[Vector3(-3,4,4),Color("fff0d9"),3.0],[Vector3(3,3,2),Color("d9e9ef"),1.5],[Vector3(1,3,-3),Color("eeeeed"),2.5]]:
        var light=OmniLight3D.new();light.position=data[0];light.light_color=data[1];light.light_energy=data[2]*.65;light.omni_range=12;light.light_size=.55;light.shadow_enabled=true;stage.add_child(light)
    var floor=MeshInstance3D.new();var plane=PlaneMesh.new();plane.size=Vector2(200,200);floor.mesh=plane;var mat=StandardMaterial3D.new();mat.albedo_color=Color(.065,.070,.073);mat.roughness=.82;floor.material_override=mat;floor.position.y=-.015;stage.add_child(floor)
    game.camera.projection=Camera3D.PROJECTION_ORTHOGONAL;game.camera.size=4.4;game.camera.position=Vector3(0,1.42,7);game.camera.look_at(Vector3(0,1.12,0))
    title=label("耄耋 / 正面",Vector2(42,25),28);old_label=label("旧版 V17",Vector2(240,89),23);new_label=label("重建 V18",Vector2(875,89),23)
    for l in [old_label,new_label]:l.custom_minimum_size.x=300;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    status=label("同灯光 · 同镜头 · 同比例 · 实际游戏模型",Vector2(42,845),19)
    game.elapsed=1.1
    setup_pair(character)
    title.text="角色模型对比"
    status.text="拖动旋转 · 滚轮缩放 · 左旧版 / 右重建版"
    button("奶蛙",Vector2(640,22),func():character="naifrog";setup_pair(character))
    button("耄耋",Vector2(755,22),func():character="maodie";setup_pair(character))
    button("普通 / 大笑",Vector2(870,22),func():laughing=not laughing)
    button("自动旋转",Vector2(1040,22),func():spinning=not spinning)
    button("退出",Vector2(1195,22),func():get_tree().quit())
func button(text,pos,action):
    var b=Button.new();b.text=text;b.position=pos;b.custom_minimum_size=Vector2(100,42);b.theme=game.ui.menu.theme;game.ui.add_child(b);b.pressed.connect(action)
func _process(dt):
    if actors.is_empty():return
    frame_delta=minf(dt,.05);game.elapsed+=dt
    if spinning:angle+=dt*.30
    pose(angle,laughing)
func _unhandled_input(event):
    if not game:return
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_LEFT:dragging=event.pressed
        if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:game.camera.size=maxf(2.2,game.camera.size-.12)
        if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:game.camera.size=minf(4.5,game.camera.size+.12)
    if event is InputEventMouseMotion and dragging:angle+=event.relative.x*.008
