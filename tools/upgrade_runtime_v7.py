from pathlib import Path
R=Path(__file__).resolve().parents[1]
p=R/'scripts/main.gd';s=p.read_text(encoding='utf-8')
s=s.replace('var step_volume=.8','var mouse_sensitivity=1.0\nvar view_fov=82.0\nvar graphics_quality=1\nvar step_volume=.8')
a=s.index('    room=load(',s.index('func _world():'));b=s.index('    guardian=load(',a)
s=s[:a]+'''    room=load("res://scenes/maps/xiaobai_living_room.tscn").instantiate(); world.add_child(room)
'''+s[b:]
s=s.replace('event.relative.x*.0023','event.relative.x*.0023*mouse_sensitivity').replace('event.relative.y*.0023','event.relative.y*.0023*mouse_sensitivity')
a=s.index('func _room_materials(');b=s.index('func guardian_eye()',a)
s=s[:a]+'''func apply_graphics(quality: int):
    graphics_quality=clampi(quality,0,2)
    var environment=room.find_child("Environment",true,false).environment
    var forward=RenderingServer.get_current_rendering_method()=="forward_plus"
    environment.ssao_enabled=graphics_quality>0 and forward
    environment.ssil_enabled=graphics_quality==2 and forward
    environment.glow_enabled=graphics_quality>0
    get_viewport().msaa_3d=Viewport.MSAA_DISABLED if graphics_quality==0 else Viewport.MSAA_2X
    for light in room.find_children("*","Light3D",true,false):
        light.shadow_enabled=graphics_quality>0 and (light is SpotLight3D or str(light.name).begins_with("CeilingLight"))

'''+s[b:]
s=s.replace('    if lp:lp.feedback.sync_camera()','''    camera.fov=lerpf(camera.fov,view_fov,minf(1,delta*9))
    if lp:lp.feedback.sync_camera()''')
p.write_text(s,encoding='utf-8')
p=R/'scripts/furniture.gd';s=p.read_text(encoding='utf-8')
s=s.replace('var tv_material: Material','var tv_material: Material\nvar fridge_anchor: Marker3D\nvar tv_anchor: Marker3D\nvar tv_shader_material: ShaderMaterial')
s=s.replace('const TV_SWITCH=Vector3(17.0,3.3,-12)','''var TV_SWITCH: Vector3:
    get:return tv_anchor.global_position if is_instance_valid(tv_anchor) else Vector3(17.0,3.3,-12)''')
s=s.replace('game=get_parent(); position=FRIDGE; rotation.y=-PI/2','''game=get_parent()
    fridge_anchor=game.room.find_child("FridgeAnchor",true,false); tv_anchor=game.room.find_child("TVSwitch",true,false)
    if fridge_anchor:global_transform=fridge_anchor.global_transform
    else:position=FRIDGE; rotation.y=-PI/2
    var shader=Shader.new(); shader.code="shader_type spatial; render_mode unshaded; void fragment(){float bars=.65+.35*sin(UV.y*240.0+TIME*5.0); ALBEDO=vec3(.12,.34,.30)*bars; EMISSION=ALBEDO*.6;}"
    tv_shader_material=ShaderMaterial.new(); tv_shader_material.shader=shader''')
s=s.replace('func _physics_process(dt):','func _physics_process(dt):\n    if is_instance_valid(fridge_anchor):global_transform=fridge_anchor.global_transform')
a=s.index('        if tv_on:',s.index('func update_visuals'));b=s.index('\nfunc state()',a)
s=s[:a]+'''        tv.material_override=tv_shader_material if tv_on else tv_material'''+s[b:]
p.write_text(s,encoding='utf-8')
p=R/'scripts/abilities.gd';s=p.read_text(encoding='utf-8').replace('const PAPER_POS=Vector3(18.1,5.06,8.7)','''var paper_anchor: Marker3D
var PAPER_POS: Vector3:
    get:return paper_anchor.global_position if is_instance_valid(paper_anchor) else Vector3(18.1,5.06,8.7)''')
s=s.replace('    game=get_parent()','    game=get_parent()\n    paper_anchor=game.room.find_child("PaperSpawn",true,false)',1)
s=s.replace('func _process(_dt):','func _process(_dt):\n    paper.global_position=PAPER_POS')
p.write_text(s,encoding='utf-8')
p=R/'scripts/player.gd';s=p.read_text(encoding='utf-8')
s=s.replace('var was_grounded=false','var was_grounded=false\nvar jump_buffer=0.0\nvar coyote_time=0.0\nvar foot_distance=0.0\nvar previous_foot_position=Vector3.ZERO\nvar foot_position_ready=false')
s=s.replace('    if not is_on_floor(): velocity.y -= 23*delta\n    elif jump_queued and active: velocity.y = 8.0\n    else: velocity.y = -.1\n    jump_queued = false', '''    if jump_queued:jump_buffer=.10
    else:jump_buffer=maxf(0,jump_buffer-delta)
    coyote_time=.075 if is_on_floor() else maxf(0,coyote_time-delta)
    if jump_buffer>0 and coyote_time>0 and active:
        velocity.y=8.0; jump_buffer=0; coyote_time=0
    elif not is_on_floor():velocity.y-=23*delta
    else:velocity.y=-.1
    jump_queued=false''')
a=s.index('    foot_ticker+=delta');b=s.index('    was_grounded=grounded',a)
s=s[:a]+'''    foot_ticker+=delta
    if not foot_position_ready:previous_foot_position=position; foot_position_ready=true
    var travelled=Vector2(position.x-previous_foot_position.x,position.z-previous_foot_position.z).length()
    previous_foot_position=position
    if travelled>1.5:foot_distance=0
    elif walking and local:foot_distance+=travelled
    if not walking:foot_distance=0
    if walking and alive and foot_distance>(1.65 if sprint else 1.48) and foot_ticker>.18:
        play_footstep(local,false); foot_ticker=0; foot_distance=0
    if grounded and not was_grounded and alive and get_parent().phase=="playing" and step_time>.4:
        play_footstep(local,true); foot_ticker=0; foot_distance=0
'''+s[b:]
s=s.replace('    var surface=str(hit.collider.name).to_lower() if hit else ""','''    var surface=str(hit.collider.name).to_lower() if hit else ""
    if hit and position.y>=.3 and hit.collider.has_meta("foot_surface"):return str(hit.collider.get_meta("foot_surface"))''')
s=s.replace('randf_range(.93,1.01)*( .91 if landing else 1.0)','randf_range(.99,1.065)*(.96 if landing else 1.0)')
s=s.replace('+(2 if landing or sprint else 0)','+(1.5 if landing else (.8 if sprint else 0))')
p.write_text(s,encoding='utf-8')
# Accessible settings; preserve previous sound preferences.
p=R/'scripts/ui.gd';s=p.read_text(encoding='utf-8')
s=s.replace('    build_menu();', '''    game.mouse_sensitivity=clampf(float(settings.get_value("controls","sensitivity",1.0)),.3,2.0)
    game.view_fov=clampf(float(settings.get_value("display","fov",82)),65,100)
    game.apply_graphics(int(settings.get_value("display","quality",1)))
    build_menu();''',1)
s=s.replace('    label(pause_menu,"TAB 积分榜', '''    label(pause_menu,"TAB 积分榜''')
# Expanded settings alongside the existing pause card keeps the existing controls legible.
at=s.index('\nfunc build_scores():')
s=s[:at]+'''
    panel(pause_menu,Vector2(976,235),Vector2(370,425))
    label(pause_menu,"画面与视角",Vector2(1000,250),Vector2(310,40),25,GOLD)
    label(pause_menu,"画质",Vector2(1000,313),Vector2(290,30),18,MUTED)
    var quality=OptionButton.new();quality.position=Vector2(1000,351);quality.size=Vector2(310,42)
    for text in ["流畅","标准","精细"]:quality.add_item(text)
    quality.select(game.graphics_quality);pause_menu.add_child(quality)
    quality.item_selected.connect(func(value):game.apply_graphics(value);settings.set_value("display","quality",value);settings.save("user://settings.cfg"))
    var fov_label=label(pause_menu,"视野  %d°"%game.view_fov,Vector2(1000,422),Vector2(310,30),18,MUTED)
    var fov=HSlider.new();fov.position=Vector2(1000,465);fov.size=Vector2(310,24);fov.min_value=65;fov.max_value=100;fov.step=1;fov.value=game.view_fov;pause_menu.add_child(fov)
    fov.value_changed.connect(func(value):game.view_fov=value;fov_label.text="视野  %d°"%value;settings.set_value("display","fov",value);settings.save("user://settings.cfg"))
    var sensitivity_label=label(pause_menu,"鼠标灵敏度  %.2f"%game.mouse_sensitivity,Vector2(1000,520),Vector2(310,30),18,MUTED)
    var sensitivity=HSlider.new();sensitivity.position=Vector2(1000,567);sensitivity.size=Vector2(310,24);sensitivity.min_value=.3;sensitivity.max_value=2;sensitivity.step=.05;sensitivity.value=game.mouse_sensitivity;pause_menu.add_child(sensitivity)
    sensitivity.value_changed.connect(func(value):game.mouse_sensitivity=value;sensitivity_label.text="鼠标灵敏度  %.2f"%value;settings.set_value("controls","sensitivity",value);settings.save("user://settings.cfg"))
'''+s[at:]
p.write_text(s,encoding='utf-8')
print('RUNTIME_V7_OK')
