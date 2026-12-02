extends Node3D
var game
var fridge_open=false
var fridge_angle=0.0
var tv_on=false
var last_use=-10.0
var hinge: AnimatableBody3D
var cold_light: OmniLight3D
var tv: MeshInstance3D
var tv_material: Material
var fridge_anchor: Marker3D
var tv_anchor: Marker3D
var tv_shader_material: ShaderMaterial
# V42: the TV plays the 奶蛙 clip (assets/video/naifrog_tv.ogv) on its screen, with sound.
var video_viewport: SubViewport
var video_player: VideoStreamPlayer
var tv_video_material: ShaderMaterial
# V63 easter egg: while the TV is on, now and then the picture breaks up (static + noise), then one of the
# three 耄耋 clips cuts in; afterwards the programme carries on. Clips go 1, 2, 3, each once per round.
# The host runs it; peers follow tv_fx / egg_clip from the snapshot.
const EGG_CLIPS=["res://assets/video/maodie_egg_1.ogv","res://assets/video/maodie_egg_2.ogv","res://assets/video/maodie_egg_3.ogv"]
const EGG_LENGTH=[6.06,5.85,17.37]
const GLITCH_TIME=1.15
# V69: more often - 4 s after the TV goes on, 20% a second, and never later than 12 s past the wait.
const EGG_FIRST_WAIT=4.0
const EGG_NEXT_WAIT=8.0
const EGG_LATEST=12.0
var egg_chance=.20  # per second once the wait is over
var tv_fx=0  # 0 programme, 1 glitch, 2 耄耋 clip
var egg_clip=0
var egg_done=0
var fx_until=0.0
var egg_ready_at=0.0
var egg_roll_at=0.0
var egg_player: VideoStreamPlayer
var glitch_rect: ColorRect
var glitch_audio: AudioStreamPlayer
var shown_fx=0
var shown_clip=-1
const FRIDGE=Vector3(18,0,17)
var TV_SWITCH: Vector3:
    get:return tv_anchor.global_position if is_instance_valid(tv_anchor) else Vector3(17.0,3.3,-12)
func _ready():
    game=get_parent()
    fridge_anchor=_anchor("FridgeAnchor"); tv_anchor=_anchor("TVSwitch")
    if fridge_anchor:global_transform=fridge_anchor.global_transform
    else:position=FRIDGE; rotation.y=-PI/2
    var shader=Shader.new(); shader.code="shader_type spatial; render_mode unshaded; void fragment(){float bars=.65+.35*sin(UV.y*240.0+TIME*5.0); ALBEDO=vec3(.12,.34,.30)*bars; EMISSION=ALBEDO*.6;}"
    tv_shader_material=ShaderMaterial.new(); tv_shader_material.shader=shader
    # The viewport matches the screen's 1.64 aspect; the clip is zoomed 1.4x past its own black margins.
    video_viewport=SubViewport.new(); video_viewport.size=Vector2i(788,480); video_viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS; video_viewport.disable_3d=true; add_child(video_viewport)
    var backdrop=ColorRect.new(); backdrop.color=Color.BLACK; backdrop.size=Vector2(788,480); video_viewport.add_child(backdrop)
    video_player=VideoStreamPlayer.new(); video_player.stream=load("res://assets/video/naifrog_tv.ogv"); video_player.loop=true; video_player.expand=true; video_player.position=Vector2(-54,-96); video_player.size=Vector2(896,672); video_player.volume_db=-18.0; video_viewport.add_child(video_player)
    # The 耄耋 clips are already framed for the screen (portrait clip on a blurred fill).
    egg_player=VideoStreamPlayer.new(); egg_player.expand=true; egg_player.size=Vector2(788,480); egg_player.visible=false; egg_player.volume_db=-18.0; video_viewport.add_child(egg_player)
    glitch_rect=ColorRect.new(); glitch_rect.size=Vector2(788,480); glitch_rect.visible=false; video_viewport.add_child(glitch_rect)
    var glitch_shader=Shader.new(); glitch_shader.code="shader_type canvas_item; float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);} void fragment(){vec2 uv=UV; float band=floor(uv.y*26.0+TIME*31.0); float tear=(h(vec2(band,floor(TIME*21.0)))-.5)*.34*step(.55,h(vec2(band*1.7,floor(TIME*13.0)))); uv.x=fract(uv.x+tear); float snow=h(floor(uv*vec2(197.0,120.0))+floor(TIME*45.0)*vec2(3.1,7.7)); vec3 bars=vec3(step(.5,fract(uv.x*3.5)),step(.5,fract(uv.x*1.75+.25)),step(.5,fract(uv.x*7.0))); float flash=step(.72,h(vec2(floor(TIME*9.0),2.0))); vec3 col=mix(vec3(snow),bars*.85,flash*.75); col.g*=.8+.4*h(vec2(band,1.0)); float roll=smoothstep(0.0,.05,abs(fract(uv.y-TIME*1.6)-.5)); COLOR=vec4(col*(.55+.45*roll),1.0);}"
    var glitch_material=ShaderMaterial.new(); glitch_material.shader=glitch_shader; glitch_rect.material=glitch_material
    glitch_audio=AudioStreamPlayer.new(); glitch_audio.stream=load("res://assets/audio/tv_glitch.wav"); glitch_audio.volume_db=-12.0; add_child(glitch_audio)
    # The CRT glass has a box-unwrap atlas, so the picture is projected from its local front face instead.
    var video_shader=Shader.new(); video_shader.code="shader_type spatial; render_mode unshaded; uniform sampler2D screen_tex:source_color; uniform vec3 box_pos; uniform vec3 box_size; varying vec2 suv; void vertex(){suv=vec2((VERTEX.x-box_pos.x)/box_size.x,1.0-(VERTEX.y-box_pos.y)/box_size.y);} void fragment(){vec2 uv=clamp(suv,0.0,1.0); ALBEDO=texture(screen_tex,uv).rgb*(.93+.07*sin(uv.y*900.0));}"
    tv_video_material=ShaderMaterial.new(); tv_video_material.shader=video_shader; tv_video_material.set_shader_parameter("screen_tex",video_viewport.get_texture())
    hinge=AnimatableBody3D.new(); hinge.position=Vector3(-1.43,.16,1.37); hinge.sync_to_physics=false; add_child(hinge)
    var model=load("res://assets/models/fridge_door.glb").instantiate(); hinge.add_child(model)
    for body in model.find_children("*","StaticBody3D",true,false):body.collision_layer=0
    var cs=CollisionShape3D.new(); var box=BoxShape3D.new(); box.size=Vector3(2.86,3.96,.18); cs.shape=box; cs.position=Vector3(1.43,1.98,0); hinge.add_child(cs)
    cold_light=OmniLight3D.new(); cold_light.position=Vector3(0,2.5,.3); cold_light.light_color=Color(.72,.85,1); cold_light.omni_range=4; cold_light.light_energy=.6; add_child(cold_light)
    visible=fridge_anchor!=null; hinge.collision_layer=1 if fridge_anchor else 0
    for mesh in game.world.find_children("*","MeshInstance3D",true,false):
        if "crtglass" in str(mesh.name).to_lower().replace("_","").replace(" ",""):
            tv=mesh; tv_material=tv.get_active_material(0); break
    update_visuals()
    relink.call_deferred()
func _anchor(name:String):
    # The gameplay marker wins over any same-named node inside a furniture model.
    var n=game.room.get_node_or_null("Gameplay/"+name)
    return n if n else game.room.find_child(name,true,false)
func relink():
    # Called after every map load: the room (and its anchors) is rebuilt each time.
    fridge_anchor=_anchor("FridgeAnchor"); tv_anchor=_anchor("TVSwitch")
    set_physics_process(fridge_anchor!=null)
    # Maps without a fridge must not keep an invisible door collider at the fallback spot.
    visible=fridge_anchor!=null; hinge.collision_layer=1 if fridge_anchor else 0
    if fridge_anchor:global_transform=fridge_anchor.global_transform
    tv=null
    for mesh in game.world.find_children("*","MeshInstance3D",true,false):
        if "crtglass" in str(mesh.name).to_lower().replace("_","").replace(" ",""):
            tv=mesh; tv_material=tv.get_active_material(0); break
    update_visuals()
func reset_round():
    fridge_open=false; fridge_angle=0; tv_on=false; last_use=-10
    tv_fx=0; egg_clip=0; egg_done=0; egg_ready_at=0.0; egg_roll_at=0.0
    update_visuals()
func prompt(p) -> String:
    if not is_instance_valid(fridge_anchor) or not p.alive or p.finished:return ""
    var local=to_local(p.position+Vector3.UP)
    if local.z>1.3 and local.distance_to(Vector3(0,1.5,1.6))<3.0:return "E  关闭冰箱" if fridge_open else "E  打开冰箱"
    if is_instance_valid(tv) and (p.position+Vector3.UP).distance_to(TV_SWITCH)<2.8:return "E  用遥控器关电视" if tv_on else "E  用遥控器开电视"
    return ""
func interact(p) -> bool:
    var hint=prompt(p)
    if hint.is_empty():return false
    if game.elapsed-last_use<.65:return true
    var end=global_transform*Vector3(0,1.6,1.6) if "冰箱" in hint else TV_SWITCH
    var hit=game._ray(p.position+Vector3.UP,end,[p.get_rid()])
    if hit and not is_ancestor_of(hit.collider):return false
    last_use=game.elapsed
    if "冰箱" in hint:fridge_open=not fridge_open
    else:set_tv(not tv_on)
    game.effect.rpc("fridge_latch",p.position,end,p.pid); update_visuals(); game._broadcast_snapshot(true); return true
func set_tv(on:bool):
    tv_on=on; tv_fx=0
    if on:egg_ready_at=game.elapsed+EGG_FIRST_WAIT
func tick_egg():
    ## Host: roll for the glitch while the programme is on, then run glitch -> clip -> programme.
    var before=[tv_fx,egg_clip]
    if not tv_on or not is_instance_valid(tv):tv_fx=0
    elif tv_fx==0:
        if egg_done<EGG_CLIPS.size() and game.elapsed>=egg_ready_at and game.elapsed>=egg_roll_at:
            egg_roll_at=game.elapsed+1.0
            if game.rng.randf()<egg_chance or game.elapsed>=egg_ready_at+EGG_LATEST:tv_fx=1; egg_clip=egg_done; egg_done+=1; fx_until=game.elapsed+GLITCH_TIME
    elif tv_fx==1 and game.elapsed>=fx_until:tv_fx=2; fx_until=game.elapsed+float(EGG_LENGTH[egg_clip])+.2
    elif tv_fx==2 and game.elapsed>=fx_until:tv_fx=0; egg_ready_at=game.elapsed+EGG_NEXT_WAIT
    if before!=[tv_fx,egg_clip]:update_visuals(); game._broadcast_snapshot(true)
func blocked(angle: float) -> bool:
    var candidate=global_transform*Transform3D(Basis(Vector3.UP,angle),hinge.position)
    for p in game.players.values():
        if not p.alive:continue
        var q=candidate.affine_inverse()*(p.position+Vector3.UP*.78)
        if q.x>-.38 and q.x<3.24 and absf(q.z)<.48 and q.y>-.7 and q.y<4.7:return true
    return false
func _physics_process(dt):
    if not is_instance_valid(fridge_anchor):return
    global_transform=fridge_anchor.global_transform
    if game.is_host() and game.phase=="playing":
        var next=move_toward(fridge_angle,-1.65 if fridge_open else 0,dt*1.9)
        if not blocked(next):fridge_angle=next
    hinge.rotation.y=fridge_angle; cold_light.visible=absf(fridge_angle)>.2
func update_visuals():
    if not is_instance_valid(hinge):return
    hinge.rotation.y=fridge_angle; cold_light.visible=absf(fridge_angle)>.2
    var playing=tv_on and is_instance_valid(tv)
    var fx=tv_fx if playing else 0
    if is_instance_valid(tv):
        var box=tv.get_aabb(); tv_video_material.set_shader_parameter("box_pos",box.position); tv_video_material.set_shader_parameter("box_size",box.size)
        tv.material_override=tv_video_material if playing else tv_material
    if is_instance_valid(video_player):
        if playing and not video_player.is_playing():video_player.play()
        elif not playing and video_player.is_playing():video_player.stop()
        # The programme holds its place while the glitch and the clip run, then carries on.
        video_player.paused=playing and fx!=0
    if is_instance_valid(glitch_rect):
        glitch_rect.visible=fx==1
        if fx==1 and shown_fx!=1:glitch_audio.play()
        elif fx!=1 and glitch_audio.playing:glitch_audio.stop()
    if is_instance_valid(egg_player):
        if fx==2 and (shown_fx!=2 or shown_clip!=egg_clip):
            egg_player.stream=load(EGG_CLIPS[egg_clip]); egg_player.visible=true; egg_player.play()
        elif fx!=2 and egg_player.visible:egg_player.stop(); egg_player.visible=false
    shown_fx=fx; shown_clip=egg_clip if fx==2 else -1
func _process(_dt):
    if game.is_host() and game.phase=="playing" and (tv_on or tv_fx!=0):tick_egg()
    # The clip's sound fades with the local camera's distance from the TV.
    if is_instance_valid(video_player) and video_player.is_playing() and is_instance_valid(tv) and is_instance_valid(game.camera):
        var d=game.camera.global_position.distance_to(tv.global_position)
        var db=linear_to_db(clampf(1.2-d/36.0,.02,1.0))
        video_player.volume_db=db-16.0; egg_player.volume_db=db-12.0; glitch_audio.volume_db=db-10.0
func state() -> Dictionary:return {"open":fridge_open,"angle":fridge_angle,"tv":tv_on,"fx":tv_fx,"clip":egg_clip,"done":egg_done}
func apply_state(s: Dictionary):
    var changed=tv_on!=s.get("tv",false) or tv_fx!=int(s.get("fx",0)) or egg_clip!=int(s.get("clip",0))
    fridge_open=s.get("open",false); fridge_angle=s.get("angle",0); tv_on=s.get("tv",false)
    tv_fx=int(s.get("fx",0)); egg_clip=int(s.get("clip",0)); egg_done=int(s.get("done",0))
    if changed:update_visuals()
