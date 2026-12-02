extends Node3D
const VFX = preload("res://scripts/vfx.gd")
const FINISH_Z=-21.3
const ARENA_HALF=Vector2(19.5,25.5)
# V37: maps can be larger than 40 x 52; these follow the loaded map's markers.
var finish_z=FINISH_Z
var arena_half=ARENA_HALF
const Player = preload("res://scripts/player.gd")
const UI = preload("res://scripts/ui.gd")
const Rules = preload("res://scripts/rules.gd")
const Abilities=preload("res://scripts/abilities.gd")
const Maps=preload("res://scripts/map_catalog.gd")
var party
var arcade
var attractions
var guardian_audio_state=-1
var guardian_audio:AudioStreamPlayer
var guardian_cues=[]
var arena_features
var mirrors
var skills
var laughter
var selected_character="maodie"
var round_maps=[]
const PARK_NAME="奶蛙游乐园"
var map_name=Rules.MAP_NAME
var pending_melee=[]
var mouse_sensitivity=1.0
var view_fov=82.0
var graphics_quality=1
var window_mode=0  # V72: 0 window, 1 borderless fullscreen
var step_volume=.8
var hiss_volume=.9
var furniture
var players: Dictionary = {}
var bombs: Dictionary = {}
var drops: Dictionary = {}
var drop_visuals: Dictionary = {}
var phase = "menu"
var phase_time = 0.0
var mode = 0
var round_number = 0
var round_modes: Array = []
var duration = 90.0
var time_left = 90.0
var light_state = 0
var light_timer = 0.0
var red_elapsed = 0.0
var finish_count = 0
var result_reason = ""
var rng = RandomNumberGenerator.new()
var port = 27888
var paused = false
var third_person = false
var aiming=false
var aim_blend=0.0
var camera_yaw = 0.0
var camera_pitch = 0.0
var net_clock = 0.0
var ui_clock = 0.0
var feed: Array[String] = []
var ui
var camera: Camera3D
var room: Node3D
var guardian: Node3D
var lamp: OmniLight3D
var world: Node3D
var spectate_index = 0
var elapsed = 0.0
var bot_tick = 0.0
var fast_test = false
var auto_start = false
# V48 character select: 30 s to pick; once everyone has locked in, 4 s to round 1.
const SELECT_TIME=30.0
const READY_TIME=4.0
var auto_lock=false
var auto_start_players = 1
var capture_kind = ""
var captured = false
var connect_elapsed = 0.0
var connecting = false
var last_phase = "menu"
var round_epoch = 0
var last_snapshot = -1
var snapshot_id = 0
var partial_snapshots={}
var received_snapshots = 0
var smoke_report = ""
var round_history: Array = []
var exercise_net=false
var exercise_clock=0.0
var input_messages=0
var action_messages=0
var exit_after=-1.0
var vfx
var death_camera_left=0.0
var death_camera_origin=Vector3.ZERO
var death_camera_start=Vector3.ZERO
var death_seen={}
var camera_shake=0.0
var demo_death=false
var demo_triggered=false
var fixed_mode=-1
# V74 训练营: one player alone on a shared map - no bots, no clock, no hats, no round end; Esc → 离开训练营.
var training=false
const TRAINING_MODE=3
var guardian_eyes: Array=[]
var redlight_props=[]
var guardian_bodies=[]  # V68: the guardian model's own collision, solid only while it stands (木头人)
var guardian_signals=[]

func _ready():
    rng.randomize()
    _inputs(); _world()
    vfx=VFX.new(); add_child(vfx)
    skills=Abilities.new(); add_child(skills)
    laughter=preload("res://scripts/laughter.gd").new();add_child(laughter)
    bot_nav=preload("res://scripts/bot_nav.gd").new();bot_nav.setup(self)
    furniture=preload("res://scripts/furniture.gd").new(); add_child(furniture)
    party=preload("res://scripts/party_modes.gd").new();add_child(party)
    arcade=preload("res://scripts/arcade.gd").new();add_child(arcade)
    arena_features=preload("res://scripts/arena_features.gd").new();add_child(arena_features)
    attractions=preload("res://scripts/attractions.gd").new();add_child(attractions)
    mirrors=preload("res://scripts/mirrors.gd").new();add_child(mirrors)  # V76: live mirrors in the mirror maze
    guardian_audio=AudioStreamPlayer.new();add_child(guardian_audio);guardian_audio.volume_db=-9
    for cue in ["guardian_away","guardian_turn","guardian_watch"]:guardian_cues.append(load("res://assets/audio/"+cue+".wav"))
    ui = UI.new(); add_child(ui)
    multiplayer.peer_disconnected.connect(_disconnected)
    multiplayer.connected_to_server.connect(_connected)
    multiplayer.connection_failed.connect(func():_connection_error("无法连接房主：请检查 IP、UDP 27888 和网络。"))
    multiplayer.server_disconnected.connect(func():_connection_error("房主已离开，房间已关闭。"))
    var args=OS.get_cmdline_user_args()
    fast_test="--fast" in args
    auto_start="--auto-start" in args
    auto_lock=auto_start or fast_test or "--auto-lock" in args
    exercise_net="--exercise" in args
    demo_death="--demo-death" in args
    for a in args:
        if a.begins_with("--wait-players="):auto_start_players=clampi(int(a.get_slice("=",1)),1,12)
        if a.begins_with("--character="):selected_character="naifrog" if a.get_slice("=",1)=="naifrog" else "maodie"
        if a.begins_with("--mode="):fixed_mode=int(a.get_slice("=",1))
        if a.begins_with("--port="):port=int(a.get_slice("=",1))
        if a.begins_with("--capture="):capture_kind=a.get_slice("=",1)
        if a.begins_with("--report="):smoke_report=a.get_slice("=",1)
    if fast_test:duration=3.0
    if "--auto-host" in args:
        var bots=3
        for a in args:
            if a.begins_with("--bots="):bots=int(a.get_slice("=",1))
        host_game(bots)
    if "--auto-join" in args:join_game("127.0.0.1")

func _inputs():
    var keys={"left":KEY_A,"right":KEY_D,"forward":KEY_W,"back":KEY_S,"sprint":KEY_SHIFT,"jump":KEY_SPACE,"pickup":KEY_E,"push":KEY_F,"view":KEY_V,"scoreboard":KEY_TAB,"crouch":KEY_C}
    for action in keys:
        if not InputMap.has_action(action):InputMap.add_action(action)
        var e=InputEventKey.new(); e.physical_keycode=keys[action]; InputMap.action_add_event(action,e)

func _world():
    world=Node3D.new(); world.name="World"; add_child(world)
    room=load("res://scenes/maps/xiaobai_living_room.tscn").instantiate(); world.add_child(room)
    guardian=load("res://assets/models/guardian.glb").instantiate(); guardian.position=Vector3(0,1.7,-23.0); world.add_child(guardian); guardian_bodies=guardian.find_children("*","StaticBody3D",true,false)
    var plinth=StaticBody3D.new(); world.add_child(plinth); plinth.position=Vector3(0,.85,-23)
    var plinth_mesh=MeshInstance3D.new(); var plinth_box=BoxMesh.new(); plinth_box.size=Vector3(5,1.7,2.4); plinth_mesh.mesh=plinth_box
    var stone=StandardMaterial3D.new(); stone.albedo_color=Color("303b32"); stone.roughness=.7; plinth_mesh.material_override=stone; plinth.add_child(plinth_mesh)
    var plinth_col=CollisionShape3D.new(); var plinth_shape=BoxShape3D.new(); plinth_shape.size=plinth_box.size; plinth_col.shape=plinth_shape; plinth.add_child(plinth_col)
    for x in [-.19,.26]:
        var eye=MeshInstance3D.new(); var orb=SphereMesh.new(); orb.radius=.045; orb.height=.09; eye.mesh=orb; eye.position=Vector3(x,2.78,.60)
        var glow=StandardMaterial3D.new(); glow.emission_enabled=true; glow.emission=Color("cfff72"); glow.emission_energy_multiplier=4; glow.albedo_color=Color("b4f77c"); eye.material_override=glow
        guardian.add_child(eye); guardian_eyes.append(eye)
    lamp=OmniLight3D.new(); lamp.position=Vector3(0,4.3,-22.2); lamp.omni_range=7; lamp.light_energy=2.6; world.add_child(lamp)
    var finish=MeshInstance3D.new(); var b=BoxMesh.new(); b.size=Vector3(38,.02,.16); finish.mesh=b; finish.position=Vector3(0,.07,FINISH_Z)
    var m=StandardMaterial3D.new(); m.albedo_color=Color("f1c97e"); m.emission_enabled=true; m.emission=Color("d5a54c"); finish.material_override=m; world.add_child(finish)
    var sign=Label3D.new(); sign.text="终 点  /  FINISH"; sign.position=Vector3(0,6.2,-25.2); sign.font_size=90; sign.pixel_size=.016; sign.modulate=Color("e9c186"); world.add_child(sign)
    redlight_props=[plinth,finish,sign]
    for x in [-18.5,18.5]:
        for z in [-16,0,17]:
            var signal_lens=MeshInstance3D.new();var lens=SphereMesh.new();lens.radius=.15;lens.height=.30;signal_lens.mesh=lens;signal_lens.position=Vector3(x,3.4,z)
            var material=StandardMaterial3D.new();material.emission_enabled=true;material.emission_energy_multiplier=1.4;signal_lens.material_override=material;world.add_child(signal_lens)
            guardian_signals.append(signal_lens);redlight_props.append(signal_lens)
            var post=MeshInstance3D.new();var post_mesh=CylinderMesh.new();post_mesh.top_radius=.035;post_mesh.bottom_radius=.08;post_mesh.height=3.26;post.mesh=post_mesh;post.position=Vector3(x,1.63,z)
            var post_material=StandardMaterial3D.new();post_material.albedo_color=Color("343e3e");post_material.metallic=.5;post_material.roughness=.55;post.material_override=post_material;world.add_child(post);redlight_props.append(post)
    layout_redlight()
    camera=Camera3D.new(); camera.fov=82; camera.far=100; camera.position=Vector3(9,6,13); add_child(camera); camera.look_at(Vector3(0,2,0)); camera.current=true

func load_map(next_name:String):
    if next_name not in Maps.NAMES:next_name=Rules.MAP_NAME
    if map_name==next_name:return
    map_name=next_name
    if is_instance_valid(furniture):furniture.free()
    if is_instance_valid(party):party.map_changed()
    room.free()
    room=load(Maps.scene_path(next_name)).instantiate();world.add_child(room)
    skills.paper_anchor=room.find_child("PaperSpawn",true,false)
    furniture=preload("res://scripts/furniture.gd").new();add_child(furniture)
    if is_instance_valid(party):party.map_changed()
    layout_redlight()
    camera.far=150.0 if next_name=="快递分拣中心" else (1700.0 if next_name=="高原赛道" else 100.0)  # V108: the mountains around the rally track
    apply_graphics(graphics_quality)

func layout_redlight():
    var hs:Vector2=room.get_meta("half_size",Vector2(20,26));arena_half=hs-Vector2(.5,.5)
    var spot=room.get_node_or_null("Gameplay/GuardianSpot");var gz=spot.global_position.z if spot else -23.0;var gy=spot.global_position.y if spot else 0.0
    var line=room.get_node_or_null("Gameplay/RedlightFinish");finish_z=line.global_position.z if line else FINISH_Z
    guardian.position=Vector3(0,1.7+gy,gz);lamp.position=Vector3(0,4.3+gy,gz+.8)
    redlight_props[0].position=Vector3(0,.85+gy,gz)
    redlight_props[1].position=Vector3(0,.07,finish_z);redlight_props[1].mesh.size.x=hs.x*2-2
    redlight_props[2].position=Vector3(0,6.2,-hs.y+.8)
    for i in range(3,redlight_props.size()-1,2):
        var j=(i-3)/2;var x=(hs.x-1.5)*(-1 if j<3 else 1);var z=[-.62,0.0,.65][j%3]*hs.y
        redlight_props[i].position=Vector3(x,3.4,z);redlight_props[i+1].position=Vector3(x,1.63,z)

func apply_window_mode(mode:int):
    ## V72: 0 = window (1280 x 800, centred), 1 = borderless fullscreen (covers the screen, no exclusive mode switch).
    window_mode=clampi(mode,0,1)
    if DisplayServer.get_name()=="headless":return
    if window_mode==1:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    else:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED);DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,false)
        var screen=DisplayServer.window_get_current_screen();var size=Vector2i(1280,800)
        DisplayServer.window_set_size(size);DisplayServer.window_set_position(DisplayServer.screen_get_position(screen)+(DisplayServer.screen_get_size(screen)-size)/2)
func toggle_view():
    ## V key / pause menu: first <-> third person; V72 remembers the choice.
    aiming=false;aim_blend=0;third_person=not third_person
    if is_instance_valid(ui) and ui.settings:ui.settings.set_value("display","third_person",third_person);ui.settings.save("user://settings.cfg")
func apply_graphics(quality: int):
    graphics_quality=clampi(quality,0,2)
    var environment=room.find_child("Environment",true,false).environment
    var forward=RenderingServer.get_current_rendering_method()=="forward_plus"
    environment.ssao_enabled=graphics_quality>0 and forward
    environment.ssil_enabled=graphics_quality>0 and forward
    environment.glow_enabled=graphics_quality>0
    get_viewport().msaa_3d=Viewport.MSAA_DISABLED if graphics_quality==0 else Viewport.MSAA_2X
    for light in room.find_children("*","Light3D",true,false):
        light.shadow_enabled=graphics_quality>0 and (light is SpotLight3D or light is DirectionalLight3D or light.get_meta("quality_shadow",false) or str(light.name).begins_with("CeilingLight"))
    preload("res://scripts/map_look.gd").apply(self,room,graphics_quality)  # V118: maps built in the new art direction

func guardian_eye() -> Vector3:
    return guardian.global_transform*Vector3(.035,2.78,.61)

func is_host() -> bool:
    return multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.is_server()
func local_id() -> int:
    return multiplayer.get_unique_id() if multiplayer.multiplayer_peer else 1
func local_player():return players.get(local_id())
func host_address() -> String:
    for a in IP.get_local_addresses():
        if a.begins_with("192.168.") or a.begins_with("10."):return a
    return "127.0.0.1（本机）"

func host_game(bot_count: int):
    if phase!="menu":return
    var peer=ENetMultiplayerPeer.new()
    var err=peer.create_server(port,11)
    if err!=OK:
        ui.menu_error.text="建房失败：端口 %d 被占用，或网络不可用。" % port; return
    # All gameplay is server-authoritative; clients never send RPCs to each other.
    # Disable ENet's client relay so simultaneous disconnects don't forward to closed channels.
    multiplayer.server_relay=false
    multiplayer.multiplayer_peer=peer
    _add_player(1,ui.name_input.text,false,selected_character)
    for i in range(clampi(bot_count,0,11)):_add_player(-i-1,["隔壁老耄","奶蛙陪练","手纸守护者","公园常客","哈气练习生","路过甩个锅","真的没在动","夜宵常客","帽子收藏家","快递员","通宵选手"][i],true,"naifrog" if i%2==1 else "maodie")
    _set_phase("lobby",0)
    print("HOST_READY port=",port)

func start_training(next_map: String):
    ## V74 训练营: a private one-player room (the same host-authoritative path as a hosted game, so every map
    ## feature, ride and skill behaves as in a match), straight onto the chosen shared map. V84: the 冲冲榜 and 速递
    ## maps too, played in their own mode (Maps.TRAINING_FIXED) - still no clock, and the round never ends.
    if phase!="menu" or next_map not in Maps.training_maps():return
    var peer=ENetMultiplayerPeer.new();var err=ERR_CANT_CREATE
    for i in 8:
        err=peer.create_server(port+i,1)
        if err==OK:break
    if err!=OK:
        ui.menu_error.text="训练营打不开：本机端口被占用。";return
    multiplayer.server_relay=false;multiplayer.multiplayer_peer=peer
    training=true
    _add_player(1,ui.name_input.text,false,selected_character);players[1].locked=true;players[1].score=0
    round_number=0;round_history.clear();round_modes=[Maps.TRAINING_FIXED.get(next_map,TRAINING_MODE)];round_maps=[];feed.clear()
    load_map(next_map)
    _next_round();_begin_round()
func join_game(address: String):
    if phase!="menu" or connecting:return
    var peer=ENetMultiplayerPeer.new(); var err=peer.create_client(address,port)
    if err!=OK:ui.menu_error.text="地址无效，无法发起连接。"; return
    multiplayer.multiplayer_peer=peer; connecting=true; connect_elapsed=0; ui.menu_error.text="正在连接房主…"

func _connected():
    register_player.rpc_id(1,ui.name_input.text,selected_character)
@rpc("any_peer","call_remote","reliable")
func register_player(nickname: String,character:String="maodie"):
    if not is_host():return
    var id=multiplayer.get_remote_sender_id()
    if phase!="lobby":reject_join.rpc_id(id,"对局已开始，请等待房主回到房间。"); return
    if players.has(id):return
    if players.size()>=12:
        for p in players.values():
            if p.bot:_remove_player(p.pid); break
    if players.size()>=12:reject_join.rpc_id(id,"房间已满（12 人）。"); return
    _add_player(id,nickname,false,character)
    _broadcast_snapshot(true)
    print("CLIENT_REGISTERED ",id)
@rpc("authority","call_remote","reliable")
func reject_join(message: String):_connection_error(message)

func _add_player(id: int, nickname: String, bot: bool,character:String="maodie"):
    var p=Player.new(); p.pid=id; p.name="Actor_%s" % str(id).replace("-","b"); p.nickname=nickname.strip_edges().left(12)
    if p.nickname.is_empty():p.nickname="无名耄耋"
    p.character_id=character if character in ["maodie","naifrog"] else "maodie"
    p.bot=bot; add_child(p); players[id]=p; p.position=Vector3((players.size()-4)*1.25,.15,12); p.target_pos=p.position
    return p
func _remove_player(id: int):
    if is_instance_valid(party):party.removed(id)
    if players.has(id):players[id].queue_free(); players.erase(id)
    bombs.erase(id)
func _disconnected(id: int):
    if is_host():
        if players.has(id):announce(players[id].nickname+" 离开房间")
        _remove_player(id)
        if phase=="playing" and mode==1:_ensure_bombs()
        _broadcast_snapshot(true)
func _connection_error(message: String):
    leave_game(); ui.menu_error.text=message

func leave_game():
    arcade.clear_all()
    arena_features.clear_fx()
    for audio in find_children("*","AudioStreamPlayer",true,false)+find_children("*","AudioStreamPlayer3D",true,false):
        audio.stop()
        if audio.get_parent()==self and audio!=guardian_audio:audio.queue_free()
    var previous_peer=multiplayer.multiplayer_peer
    multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
    if previous_peer:previous_peer.close()
    for id in players.keys():_remove_player(id)
    bombs.clear(); drops.clear(); _sync_drops(); vfx.clear_all(); death_camera_left=0; death_seen.clear(); phase="menu"; paused=false; connecting=false; training=false
    round_number=0; last_snapshot=-1;partial_snapshots.clear(); feed.clear(); Input.mouse_mode=Input.MOUSE_MODE_VISIBLE; ui.show_phase(phase)
func return_lobby():
    if not is_host() or phase!="ended":return
    _set_phase("lobby",0); _broadcast_snapshot(true)

func start_match():
    if not is_host() or phase!="lobby":return
    # V48: everyone picks a character first (duplicates allowed), then round 1 loads.
    for p in players.values():
        p.score=0;p.locked=false
        if p.bot:p.set_meta("lock_at",rng.randf_range(1.2,7.5))
    _set_phase("select",.35 if fast_test else SELECT_TIME)
    _broadcast_snapshot(true)
func _select_tick(delta:float):
    phase_time-=delta
    var spent=SELECT_TIME-phase_time
    for p in players.values():
        if p.bot and not p.locked and spent>=float(p.get_meta("lock_at",0.0)):
            p.set_character("naifrog" if rng.randf()<.5 else "maodie");p.locked=true;_broadcast_snapshot(true)
    if phase_time>READY_TIME and players.values().all(func(p):return p.locked):
        phase_time=READY_TIME;_broadcast_snapshot(true)
    if phase_time<=0:_finish_select()
func choose_character(id:String,lock:bool):
    selected_character=id if id in ["maodie","naifrog"] else "maodie"
    if is_host():_pick(local_id(),selected_character,lock)
    elif multiplayer.multiplayer_peer:pick_character.rpc_id(1,selected_character,lock)
@rpc("any_peer","call_remote","reliable")
func pick_character(id:String,lock:bool):
    if is_host():_pick(multiplayer.get_remote_sender_id(),id,lock)
func _pick(pid:int,id:String,lock:bool):
    if phase!="select" or not players.has(pid) or players[pid].locked:return
    players[pid].set_character(id);players[pid].locked=lock
    _broadcast_snapshot(true)
func _finish_select():
    for p in players.values():p.locked=true
    arcade.activations=0;arcade.contacts=0
    skills.proc_total=0; skills.pickups=0; skills.revivals=0
    round_number=0; round_history.clear(); round_modes=Rules.schedule(rng);
    if fixed_mode>=0:
        round_modes[0]=clampi(fixed_mode,0,Rules.MODE_NAMES.size()-1)
    round_maps=Maps.schedule(round_modes,rng)
    feed.clear(); _next_round()
func _next_round():
    round_number+=1; round_epoch+=1; mode=round_modes[round_number-1]
    if round_maps.size()==8:load_map(round_maps[round_number-1])
    if Maps.FIXED.has(mode):load_map(Maps.FIXED[mode])
    elif map_name in Maps.FIXED.values() and mode not in Maps.MODES_FOR.get(map_name,[]):load_map("小白客厅")  # (V89: mode 9 may play on the depot)
    laughter.reset()
    bombs.clear(); drops.clear(); _sync_drops(); vfx.clear_all(); death_seen.clear(); death_camera_left=0; finish_count=0
    pending_melee.clear(); skills.reset_round(); furniture.reset_round();party.reset()
    var ids=players.keys(); ids.shuffle()
    if mode==9:party.dark.plan_spawns(ids.size())  # V89: everyone somewhere random, spread out
    if mode==10:ids=party.rally.plan(ids)  # V108: teams of two, one car each (may add a bot partner)
    var index=0
    for id in ids:
        var p=players[id]; p.alive=true; p.finished=false; p.ammo=5; p.action_cd=0; p.hiss_cd=0; p.velocity=Vector3.ZERO; p.push=Vector3.ZERO; p.wish=Vector2.ZERO; p.collision_layer=2; p.collision_mask=3
        p.jump_buffer=0;p.coyote_time=0;p.jump_queued=false;p.foot_distance=0;p.foot_position_ready=false
        if p.crouching:p.crouching=false;p.apply_body()
        p.team=index%2 if mode==2 else (index%party.team_count if mode==5 else (party.rally.team_for(id) if mode==10 else -1))
        if mode==10:p.position=party.rally.spawn_for(id)
        elif mode==0:p.position=redlight_slot(index,ids.size())
        elif mode==2:p.position=spawn_at(index,p.team)
        elif mode==5 and party.depot.active:p.position=party.depot.spawn_point(p.team,int(index/maxi(party.team_count,1)))
        elif mode==9:p.position=party.dark.spawn_for(index)
        else:p.position=spawn_at(index,-1)
        p.yaw=PI if mode==2 and p.team==1 else 0; p.pitch=0; p.target_pos=p.position
        p.look_ready=false;p.look_moved=false;p.red_body_yaw=p.yaw;p.attack_left=0;p.hiss_time=0;p.hit_react=0;p.recoil=0
        index+=1
    _set_phase("loading",.35 if fast_test else 6.0)
    _broadcast_snapshot(true)
func _begin_round():
    if not fast_test:duration={1:120.0,3:150.0,4:180.0,7:120.0,8:90.0,9:63.0,10:240.0}.get(mode,90.0)  # V112 车车爆 4:00 (the user, longer course); V71: 传传爆 2:00, 抢夺帽子 2:30; V89 mode 9: 3 s countdown + a 60 s round
    if training:duration=0.0  # no clock (the round never ends by time, see _physics_process)
    time_left=duration; light_state=0; light_timer=rng.randf_range(2,4); red_elapsed=0
    if mode==1:_ensure_bombs()
    if not training:party.begin()  # (抢夺帽子 hands out the hats here)
    _set_phase("playing",0); announce("训练营：随便逛，按 Esc 离开" if training else "第 %d 回合：%s" % [round_number,Rules.MODE_NAMES[mode]])
    _broadcast_snapshot(true)
func _set_phase(next: String, seconds: float):
    phase=next; phase_time=seconds; paused=false
    ui.show_phase(phase)
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if phase=="playing" else Input.MOUSE_MODE_VISIBLE
    if phase=="playing" or phase=="loading":
        var p=local_player()
        if p:camera_yaw=p.yaw; camera_pitch=p.pitch
    if phase=="select" and auto_lock:choose_character.call_deferred(selected_character,true)
    if phase in ["results","ended"]:
        if death_camera_left>0:ui.show_phase("playing")
        else:ui.show_result(phase=="ended")

func _physics_process(delta: float):
    elapsed+=delta
    if exit_after>=0:
        exit_after-=delta
        if exit_after<=0:
            leave_game(); get_tree().quit(); return
    if connecting:
        connect_elapsed+=delta
        if connect_elapsed>9:_connection_error("连接超时。请确认双方在同一局域网 / 虚拟局域网，且房主已开房。")
    if auto_start and is_host() and phase=="lobby" and elapsed>2 and players.size()>=auto_start_players:
        auto_start=false; start_match()
    if is_host():
        if phase=="select":_select_tick(delta)
        if phase in ["loading","results"]:
            phase_time-=delta
            if phase_time<=0:
                if phase=="loading":_begin_round()
                elif round_number<8:_next_round()
                else:_set_phase("ended",0); _broadcast_snapshot(true); _report()
        if phase=="playing":
            time_left=maxf(0,time_left-delta)
            _local_input()
            bot_tick+=delta
            if bot_tick>.11:
                bot_tick=0; _bots()
            if mode==4:party.tick(delta)
            arena_features.tick(delta);arcade.tick(delta);attractions.tick(delta);party.depot.motion(delta)
            for p in players.values():
                if not p.bot and p.pid!=1 and elapsed-p.last_input>.6:p.wish=Vector2.ZERO; p.sprint=false
                p.simulate(delta,true)
            _melee_tick(delta)
            skills.tick(delta)
            laughter.tick(delta)
            if mode==0:_redlight(delta)
            elif mode==1:_bomb_tick(delta)
            elif mode==2:_team_tick()
            elif mode in [3,5,6,7,8,9,10]:party.tick(delta)
            if phase=="playing" and not training:
                if time_left<=0:_end_round("时间到")
                elif _active_ids().is_empty() and not skills.pending():_end_round("本轮结束")
        net_clock+=delta
        if net_clock>=.05:
            net_clock=0; _broadcast_snapshot(false)
    elif phase=="playing":
        arena_features.tick(delta);arcade.tick(delta);attractions.tick(delta);party.depot.motion(delta)
        net_clock+=delta
        if net_clock>=.033:
            net_clock=0; _local_input()
        for p in players.values():
            p.position=p.position.lerp(p.target_pos,minf(delta*22,1)); p.rotation.y=p.yaw
        if exercise_net:
            exercise_clock+=delta
            if exercise_clock>.7:
                exercise_clock=0; _request_action("primary")
                if time_left<duration-1.2:_request_action("laugh")
    if fast_test and elapsed>80 and phase!="ended":
        push_error("SMOKE_TIMEOUT phase="+phase); _report(); get_tree().quit(2)

func _local_input():
    var p=local_player()
    if not p:return
    var direction=Input.get_vector("left","right","forward","back") if not paused else Vector2.ZERO
    if exercise_net:direction=Vector2(sin(elapsed)*.3,-.5)
    var running=Input.is_action_pressed("sprint") and not paused
    var jump=Input.is_action_just_pressed("jump") and not paused
    var crouch=Input.is_action_pressed("crouch") and not paused
    var body_yaw=camera_yaw
    var in_car=mode==10 and is_instance_valid(party) and party.rally.seated(p)  # V108: WASD go to the car as they are
    if not rifle_first_person() and not in_car:
        body_yaw=p.yaw
        if direction.length_squared()>.001:
            body_yaw=wrapf(camera_yaw+atan2(-direction.x,-direction.y),-PI,PI)
            direction=Vector2(0,-direction.length())
    if is_host():_apply_input(p,direction,body_yaw,camera_pitch,running,jump,camera_yaw,crouch)
    else:submit_input.rpc_id(1,direction,body_yaw,camera_pitch,running,jump,camera_yaw,crouch)
@rpc("any_peer","call_remote","unreliable_ordered",1)
func submit_input(direction: Vector2, yaw: float, pitch: float, running: bool, jump: bool, view_yaw:float, crouch:bool=false):
    if not is_host() or phase!="playing":return
    var p=players.get(multiplayer.get_remote_sender_id())
    if p:input_messages+=1; _apply_input(p,direction,yaw,pitch,running,jump,view_yaw,crouch)
func _apply_input(p, direction: Vector2,yaw: float,pitch: float,running: bool,jump: bool,view_yaw:float=NAN,crouch:bool=false):
    p.crouch_wish=crouch
    if not direction.is_finite() or not is_finite(yaw) or not is_finite(pitch):return
    if is_nan(view_yaw):view_yaw=yaw
    if not is_finite(view_yaw):return
    if p.look_ready and (absf(angle_difference(p.look_yaw,view_yaw))>.0015 or absf(p.look_pitch-pitch)>.0015):p.look_moved=true
    p.look_yaw=wrapf(view_yaw,-PI,PI);p.look_pitch=pitch;p.look_ready=true
    if p.laugh_source and p.laugh_left>0 and (direction.length_squared()>.001 or jump) and not (mode==10 and party.rally.seated(p)):
        laughter.cancel(p)
        _broadcast_snapshot(true)
    p.wish=direction.limit_length(1); p.yaw=wrapf(yaw,-PI,PI); p.pitch=clampf(pitch,-1.35,1.35); p.sprint=running; p.jump_queued=p.jump_queued or jump; p.last_input=elapsed

func _unhandled_input(event: InputEvent):
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_Q and phase=="playing" and not paused:_request_action("laugh");return
        if event.keycode==KEY_ESCAPE and phase=="playing":toggle_pause(); return
        if event.physical_keycode==KEY_V:toggle_view()
        if event.keycode==KEY_LEFT:spectate_index-=1
        if event.keycode==KEY_RIGHT:spectate_index+=1
    if phase!="playing" or paused:return
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        var sensitivity=mouse_sensitivity*lerpf(1.0,.32,aim_blend)   # V101: steady through the scope's zoom
        camera_yaw-=event.relative.x*.0023*sensitivity; camera_pitch=clampf(camera_pitch-event.relative.y*.0023*sensitivity,-1.3,1.3)
    if event is InputEventMouseButton and event.pressed:
        if event.button_index==MOUSE_BUTTON_LEFT:
            var p=local_player()
            if p and (not p.alive or p.finished) and death_camera_left<=0:spectate_index+=1
            else:_request_action("primary_scoped" if scoped() else "primary")
        if event.button_index==MOUSE_BUTTON_RIGHT:toggle_aim()
    if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT and mode==10:_request_action("release")
    if event.is_action_pressed("push"):_request_action("push")
    if mode==10 and is_instance_valid(party) and party.rally.active:  # V113 车车爆: tap E = pick a seat, hold E = repair; 1 / 2 in the seat chooser
        if event.is_action_pressed("pickup") and party.rally.local_e(true):return
        if event.is_action_released("pickup") and party.rally.local_e(false):return
        if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2,KEY_KP_1,KEY_KP_2] and party.rally.local_key(1 if event.keycode in [KEY_1,KEY_KP_1] else 2):return
    if event.is_action_pressed("pickup"):_request_action("pickup")
    # Reliable jump event avoids losing a one-frame edge between network sends.
    if event.is_action_pressed("jump"):_request_action("jump")
func toggle_pause():
    paused=not paused; ui.pause_menu.visible=paused
    if not paused:ui.settings_layer.hide()
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
func _request_action(action: String):
    if action=="push":aiming=false
    if is_host():_action(local_id(),action,camera_yaw,camera_pitch)
    else:submit_action.rpc_id(1,action,camera_yaw,camera_pitch)
@rpc("any_peer","call_remote","reliable",2)
func submit_action(action: String,yaw: float,pitch: float):
    if is_host():action_messages+=1; _action(multiplayer.get_remote_sender_id(),action,yaw,pitch)

func _action(id: int,action: String,yaw: float,pitch: float):
    if phase!="playing" or not players.has(id):return
    if not is_finite(yaw) or not is_finite(pitch):return
    var p=players[id]
    if not p.alive or p.finished:return
    p.steady=action=="primary_scoped"   # V101: a shot through the scope goes where the reticle is
    if p.steady:action="primary"
    if action=="release":
        if mode==10:party.rally.release(p)  # V108: letting go of the left button (repairs are held)
        return
    if mode==10 and action.begins_with("rl_"):party.rally.client_action(p,action);return  # V113: hold-E repair, seat choice
    if mode==10 and action=="jump":return  # (space does nothing in a car race)
    if action=="jump" and p.laugh_source:laughter.cancel(p);_broadcast_snapshot(true)
    if p.laugh_left>0:return
    if action=="laugh" and mode==10 and not party.rally.can_use_skill(p):return  # V108: only out of the sunroof
    if action=="laugh" and mode==10 and p.character_id=="maodie":party.rally.items.cast_barrier(p);return  # V109: the 耄耋 wind barrier
    if action=="laugh":laughter.start(p);return
    p.yaw=wrapf(yaw,-PI,PI); p.pitch=clampf(pitch,-1.35,1.35)
    if action=="jump":p.jump_queued=true; return
    if action=="hiss":return
    if action=="pickup":
        if party.interact(p):return
        if attractions.interact(p):return
        if arcade.interact(p):return
        if skills.pickup(p):return
        if furniture.interact(p):return
        if mode!=2 or p.ammo>=5:return
        for key in drops.keys():
            if p.position.distance_to(drops[key].p)<2.2:
                var take=mini(5-p.ammo,int(drops[key].ammo)); p.ammo+=take; drops[key].ammo-=take
                if drops[key].ammo<=0:drops.erase(key)
                effect.rpc("bolt",p.position,p.position,id); _sync_drops(); return
        return
    if mode==10:
        if action=="primary":party.rally.primary(p)  # V108: hold to repair (no punches in a car race)
        return
    if action not in ["primary","push"] or p.action_cd>0:return
    if p.carry_kind>0:return
    if action=="primary" and arcade.throw(p):return  # V79: a basketball in your hands is thrown, not swung
    if mode==2 and action=="primary":_shoot(p); return
    if mode==7 and action=="primary":party.ice.throw(p); return
    if mode==9 and action=="primary" and party.dark.primary(p):return  # V89: the item in hand (bare paws swipe as usual)
    p.action_cd=.46
    effect.rpc("swing",p.position+Vector3.UP,p.position+Vector3.FORWARD.rotated(Vector3.UP,p.yaw),id)
    pending_melee.append({"id":id,"left":.095})

func _melee_tick(dt: float):
    for i in range(pending_melee.size()-1,-1,-1):
        var item=pending_melee[i]; item.left-=dt
        if item.left>0:continue
        pending_melee.remove_at(i)
        var p=players.get(item.id)
        if p and p.alive and not p.finished and p.laugh_left<=0:_strike(p)

func _strike(p):
    var id=p.pid
    var origin=p.position+Vector3(0,p.body_height()*.45,0)
    var forward=Vector3.FORWARD.rotated(Vector3.UP,p.yaw)
    var target=null; var nearest=2.0
    for other in players.values():
        if other==p or not other.alive or other.finished:continue
        var offset=other.position-p.position
        if offset.length()<nearest and forward.dot(offset.normalized())>.38:
            var hit=_ray(origin,other.position+Vector3(0,other.body_height()*.45,0),[p.get_rid()])
            if hit and hit.collider==other:target=other; nearest=offset.length()
    if target:
        party.on_hit(p,target)
        skills.knockback(target,forward,9.0,id,1.3)
        effect.rpc("impact",origin,target.position+Vector3.UP,target.pid)
        effect.rpc("confirm",origin,target.position+Vector3.UP,id)
        if mode==1 and bombs.has(id) and not bombs.has(target.pid):
            bombs.erase(id); bombs[target.pid]=Rules.fuse(time_left,duration)
            target.bomb_from=id
            announce("%s 将炸弹传给 %s" % [p.nickname,target.nickname]); effect.rpc("tick",target.position,target.position,target.pid)

func _shoot(p):
    if p.ammo<=0:return
    p.ammo-=1; p.action_cd=1.8
    var aim=Vector3(0,sin(p.pitch),-cos(p.pitch)).rotated(Vector3.UP,p.yaw)
    # Intentional clumsy handling: subtle deterministic authority-side spread.
    if not p.steady:aim=aim.rotated(Vector3.UP,rng.randf_range(-.012,.012)).normalized()
    var origin=p.position+Vector3(0,p.eye_height(),0)
    var hit=_ray(origin,origin+aim*80,[p.get_rid()])
    var end: Vector3=hit.position if hit else origin+aim*60
    effect.rpc("shot",origin,end,p.pid)
    if hit and hit.collider is CharacterBody3D:
        var victim=hit.collider
        if victim.alive and victim.team!=p.team:
            effect.rpc("confirm",origin,end,p.pid)
            eliminate(victim.pid,p.nickname+" 击杀了 "+victim.nickname,"rifle",p.pid)

func _ray(from: Vector3,to: Vector3,exclude: Array=[])->Dictionary:
    var q=PhysicsRayQueryParameters3D.create(from,to,3,exclude)
    return get_world_3d().direct_space_state.intersect_ray(q)
func _active_ids() -> Array:
    var ids=[]
    for p in players.values():
        if p.alive and not p.finished:ids.append(p.pid)
    return ids

func _redlight(delta: float):
    light_timer-=delta
    if light_timer<=0:
        light_state=(light_state+1)%3
        light_timer=rng.randf_range(2.0,4.0) if light_state==0 else (.65 if light_state==1 else rng.randf_range(1.1,2.8))
        red_elapsed=0
        # Distinct phase audio is driven from synchronized light_state on every peer.
    if light_state==2:red_elapsed+=delta
    var doomed=[]
    for id in _active_ids():
        var p=players[id]
        var turned=p.look_moved or absf(angle_difference(p.red_body_yaw,p.yaw))>.0015
        p.look_moved=false;p.red_body_yaw=p.yaw
        if p.revive_grace>0:continue
        if p.position.z < finish_z:
            p.finished=true; finish_count+=1; p.score+=Rules.finish_points(finish_count,players.size(),round_number); p.collision_layer=0
            announce("%s 第 %d 个到达终点！" % [p.nickname,finish_count]); effect.rpc("win",p.position,p.position,id); continue
        if light_state!=2 or red_elapsed<.13:continue
        var animating=p.attack_left>0 or p.hiss_time>0 or p.laugh_left>0 or p.hit_react>0 or p.recoil>.01
        if not turned and not animating and Vector2(p.velocity.x,p.velocity.z).length()<.16 and absf(p.velocity.y)<.35:continue
        var eye=guardian_eye()
        var hit=_ray(eye,p.position+Vector3(0,p.body_height()*.5,0))
        if hit and hit.collider==p:
            doomed.append(id); effect.rpc("laser",eye,p.position+Vector3.UP,id)
    for id in doomed:eliminate(id,players[id].nickname+" 被淘汰","laser")

func _ensure_bombs():
    var candidates=_active_ids()
    if candidates.is_empty():return
    # Once one survivor remains after explosions, let them keep their earned safety.
    if candidates.size()==1 and players.size()>1:return
    var desired=2 if candidates.size()>=6 else 1
    candidates.shuffle()
    for id in candidates:
        if bombs.size()>=desired:break
        if not bombs.has(id):bombs[id]=Rules.fuse(time_left,duration)
func _bomb_tick(delta: float):
    var exploded=[]
    for id in bombs.keys():
        bombs[id]-=delta
        if bombs[id]<=0:exploded.append(id)
    for id in exploded:
        if players.has(id):effect.rpc("boom",players[id].position,players[id].position,id); eliminate(id,players[id].nickname+" 被炸弹淘汰","bomb")
    if not exploded.is_empty():_ensure_bombs()
func _team_tick():
    var count=[0,0]
    for id in _active_ids():count[players[id].team]+=1
    # A single human without bots can inspect weapons for a full round.
    if players.size()>1 and (count[0]==0 or count[1]==0) and not skills.pending():_end_round("一队已全员淘汰")
func eliminate(id: int, reason: String, kind: String="timeout",killer_id: int=0):
    if not players.has(id):return
    var p=players[id]
    if not p.alive or p.finished:return
    p.death_kind=kind; p.death_origin=p.position; p.death_version+=1
    _show_death(p)
    party.removed(id)
    p.alive=false; p.wish=Vector2.ZERO; p.velocity=Vector3.ZERO; p.collision_layer=0;laughter.cancel(p)
    skills.credit_kill(p,killer_id,kind); skills.on_death(p,kind)
    bombs.erase(id)
    if mode==2 and p.ammo>0:drops[id]={"p":p.position+Vector3(0,.25,0),"ammo":p.ammo}; p.ammo=0; _sync_drops()
    announce(reason)
    _broadcast_snapshot(true)

func _show_death(p):
    var key="%d:%d:%d" % [round_epoch,p.pid,p.death_version]
    if death_seen.has(key):return
    death_seen[key]=true
    if p.death_kind!="timeout":vfx.death(p,p.death_kind)
    if p.pid==local_id():
        death_camera_left=2.2; death_camera_origin=p.death_origin+Vector3.UP*.7
        death_camera_start=camera.global_position; camera_shake=.35
        ui.show_phase("playing")

func _end_round(reason: String):
    if phase!="playing" or training:return  # V84: 训练营 never ends (on the race map, reaching the top doesn't either)
    result_reason=reason
    skills.settle_revives()
    if mode==1:
        for id in bombs.keys():
            if players.has(id):effect.rpc("boom",players[id].position,players[id].position,id); eliminate(id,players[id].nickname+" 被炸弹淘汰","bomb")
        skills.settle_revives()
        for p in players.values():
            if p.alive:p.score+=Rules.survival_points(round_number)
        result_reason="幸存者得分"
    elif mode==2:
        var count=[0,0]
        for id in _active_ids():count[players[id].team]+=1
        var winner=Rules.team_result(count[0],count[1])
        if winner==-1:result_reason="双方平局 · 本轮不加分"
        else:
            result_reason=("红队" if winner==0 else "蓝队")+"获胜 · 全队加分"
            for p in players.values():
                if p.team==winner:p.score+=Rules.survival_points(round_number)
    elif mode>=3:party.settle()
    else:
        for p in players.values():
            if not p.finished and p.alive:eliminate(p.pid,p.nickname+" 未在时限内到达")
        result_reason="%d 人到达终点" % finish_count
    bombs.clear(); round_history.append({"round":round_number,"mode":mode,"map":map_name,"reason":result_reason})
    _set_phase("results",.35 if fast_test else 6.0); _broadcast_snapshot(true)

func _bots():
    for p in players.values():
        if not p.bot or not p.alive or p.finished:continue
        if mode==10:party.rally.bot(p);continue  # V108: drive, board, repair
        # V60: a bot's own laugh lasts about 3 s (players end theirs by moving), and it laughs now and then rather
        # than whenever someone is near, so a crowd of bots doesn't keep itself frozen.
        if p.laugh_left>0:
            if p.laugh_source and elapsed-float(bot_laugh_at.get(p.pid,elapsed))>3.0:laughter.cancel(p)
            continue
        if mode in [1,2] and p.character_id=="naifrog" and p.laugh_cooldown<=0 and time_left<duration-3 and elapsed>float(bot_laugh_next.get(p.pid,0)) and rng.randf()<.02:
            for other in players.values():
                if other!=p and other.alive and p.position.distance_to(other.position)<7:
                    if laughter.start(p):bot_laugh_at[p.pid]=elapsed;bot_laugh_next[p.pid]=elapsed+15.0
                    break
            if p.laugh_left>0:continue
        var target=p.position
        p.sprint=true; p.pitch=0
        if mode>=3:
            target=party.bot_target(p)
        elif mode==0:
            if light_state!=0:p.wish=Vector2.ZERO; continue
            target=_redlight_bot_target(p)
        else:
            var nearest=null; var dist=1000.0
            for other in players.values():
                if other==p or not other.alive or other.finished:continue
                if mode==2 and p.team==other.team:continue
                var d=p.position.distance_to(other.position)
                if d<dist:nearest=other; dist=d
            if not nearest:p.wish=Vector2.ZERO; continue
            target=nearest.position
            if mode==1 and not bombs.has(p.pid):target=p.position+(p.position-nearest.position).normalized()*5
            if mode==2:
                var diff=nearest.position-p.position; p.pitch=atan2(diff.y,Vector2(diff.x,diff.z).length())
                var hit=_ray(p.position+Vector3(0,p.eye_height(),0),nearest.position+Vector3(0,nearest.body_height()*.45,0),[p.get_rid()])
                if hit and hit.collider==nearest and rng.randf()<.065:
                    p.yaw=atan2(-diff.x,-diff.z); _action(p.pid,"primary",p.yaw,p.pitch)
                if dist<7:target=p.position+(p.position-nearest.position).normalized()*2
                if p.ammo==0:
                    for drop in drops.values():target=drop.p; break
                    _action(p.pid,"pickup",p.yaw,p.pitch)
            if mode==1 and dist<1.9:
                var d=nearest.position-p.position; p.yaw=atan2(-d.x,-d.z); _action(p.pid,"primary",p.yaw,0)
        var routed=mode in [1,2,3,9] and bot_nav.ready()
        if routed:
            # On mapped maps a bot on the run heads for a far waypoint (maybe the other floor), not just 5 units away.
            var threat=null;var td=INF
            for o in players.values():
                if o==p or not o.alive or o.finished:continue
                var danger=(mode==1 and bombs.has(o.pid)) or (mode==3 and not party.hats.has(o.pid))
                if danger and o.position.distance_to(p.position)<td:threat=o;td=o.position.distance_to(p.position)
            var running=(mode==1 and not bombs.has(p.pid)) or (mode==3 and party.hats.has(p.pid))
            if running and threat and td<16:target=bot_nav.flee(p,threat.position)
            elif running:target=bot_nav.wander(p)
            target=bot_nav.steer(p,target)
        # Waypoints are inside the map already (a stair foot can be right by a wall): only clamp free targets.
        if not routed:target.x=clampf(target.x,-arena_half.x+1.5,arena_half.x-1.5); target.z=clampf(target.z,-arena_half.y+2.5,arena_half.y-2.5)
        var delta_pos=target-p.position
        if delta_pos.length()>.3:p.yaw=atan2(-delta_pos.x,-delta_pos.z); p.wish=Vector2(0,-1)
        else:p.wish=Vector2.ZERO
        # Simple obstacle avoidance. Bots are test partners, not competitive AI.
        var ahead=Vector3.FORWARD.rotated(Vector3.UP,p.yaw)
        var obstacle=_ray(p.position+Vector3(0,.6,0),p.position+Vector3(0,.6,0)+ahead*1.4,[p.get_rid()])
        if obstacle and not obstacle.collider is CharacterBody3D and not (mode==4 or mode==5 or mode==0 or routed):
            p.yaw+=.9 if p.pid%2==0 else -.9
            if rng.randf()<.18:p.jump_queued=true

var bot_detour={}
var bot_laugh_at={}
var bot_laugh_next={}
var bot_nav  # V60: waypoint navigation for chase bots on maps with nav routes (scripts/bot_nav.gd)
func _redlight_bot_target(p)->Vector3:
    ## 木头人 bots head north; anything solid in front (walkable slopes aside) is passed with a short
    ## committed sidestep to whichever side is clear, so they don't press against a statue's edge.
    var d=bot_detour.get(p.pid)
    if d and elapsed<float(d.until):return Vector3(float(d.x),p.position.y,p.position.z-(2.0 if absf(p.position.x-float(d.x))<.4 else .2))
    for off in [0.0,-.42,.42]:
        var o=p.position+Vector3(off,.6,0)
        var hit=_ray(o,o+Vector3.FORWARD*1.7,[p.get_rid()])
        if hit.is_empty() or hit.collider is CharacterBody3D or hit.normal.y>.6:continue
        var first=1.0 if (p.pid+int(elapsed/9.0))%2==0 else -1.0;var best=0.0
        for side in [first,-first]:
            for dist in [1.4,2.4,3.4,4.6]:
                var q=p.position+Vector3(side*dist,.6,0)
                if _ray(p.position+Vector3(0,.6,0),q,[p.get_rid()]).is_empty() and _ray(q,q+Vector3.FORWARD*2.4,[p.get_rid()]).is_empty():best=side*dist;break
            if best!=0.0:break
        if best==0.0:best=first*2.0
        bot_detour[p.pid]={"x":p.position.x+best,"until":elapsed+1.4}
        return Vector3(p.position.x+best,p.position.y,p.position.z-.2)
    # Keep a little apart: bunched up, a 耄耋's passive slap would set two of them moving under the guardian's eye.
    var spread=0.0
    for o in players.values():
        if o!=p and o.alive and not o.finished and o.position.distance_to(p.position)<2.4:spread+=signf(p.position.x-o.position.x+(.01 if p.pid>o.pid else -.01))*2.0
    return Vector3(p.position.x+sin(elapsed+p.pid)*.5+spread,p.position.y,finish_z-1)

func _broadcast_snapshot(reliable: bool):
    if not is_host():return
    snapshot_id+=1
    var actors={}
    for id in players:actors[id]=players[id].state()
    var state={"seq":snapshot_id,"epoch":round_epoch,"actors":actors,"phase":phase,"pt":phase_time,"mode":mode,"round":round_number,"left":time_left,"duration":duration,"light":light_state,"bombs":bombs,"drops":drops,"feed":feed,"reason":result_reason,"map":map_name,"paper":skills.paper_available,"furniture":furniture.state(),"party":party.state(),"arcade":arcade.state(),"attractions":attractions.state(),"elapsed":elapsed}
    var packed=var_to_bytes(state).compress(FileAccess.COMPRESSION_DEFLATE)
    # Several peers may close on the same frame. ENet can still list a peer whose
    # channels have already been released, so broadcast only to connected peers.
    for peer_id in multiplayer.get_peers():
        var peer=multiplayer.multiplayer_peer.get_peer(peer_id)
        if peer==null or peer.get_state()!=ENetPacketPeer.STATE_CONNECTED:continue
        if reliable:sync_transition.rpc_id(peer_id,packed)
        elif packed.size()<=1000:sync_snapshot.rpc_id(peer_id,packed)
        else:
            var count=int(ceil(packed.size()/1000.0))
            for part in count:sync_snapshot_part.rpc_id(peer_id,snapshot_id,part,count,packed.slice(part*1000,mini((part+1)*1000,packed.size())))
@rpc("authority","call_remote","reliable",0)
func sync_transition(packed: PackedByteArray):_receive_state(bytes_to_var(packed.decompress_dynamic(262144,FileAccess.COMPRESSION_DEFLATE)))
@rpc("authority","call_remote","unreliable_ordered",0)
func sync_snapshot(packed: PackedByteArray):_receive_state(bytes_to_var(packed.decompress_dynamic(262144,FileAccess.COMPRESSION_DEFLATE)))
@rpc("authority","call_remote","unreliable_ordered",0)
func sync_snapshot_part(sequence:int,index:int,count:int,data:PackedByteArray):
    if sequence<=last_snapshot or count<1 or count>16 or index<0 or index>=count or data.size()>1000:return
    if not partial_snapshots.has(sequence):partial_snapshots[sequence]={"count":count,"parts":{}}
    var entry=partial_snapshots[sequence]
    if entry.count!=count:return
    entry.parts[index]=data
    if entry.parts.size()==count:
        var packed=PackedByteArray()
        for i in count:packed.append_array(entry.parts[i])
        partial_snapshots.erase(sequence)
        _receive_state(bytes_to_var(packed.decompress_dynamic(262144,FileAccess.COMPRESSION_DEFLATE)))
    for old in partial_snapshots.keys():
        if old<=last_snapshot or old<sequence-4:partial_snapshots.erase(old)
func _receive_state(state: Dictionary):
    if state.seq<=last_snapshot:return
    last_snapshot=state.seq; received_snapshots+=1; connecting=false
    var changed=phase!=state.phase; var new_round=round_epoch!=state.epoch
    if new_round:
        vfx.clear_all(); death_seen.clear(); death_camera_left=0
    round_epoch=state.epoch
    load_map(state.get("map",Rules.MAP_NAME)); skills.paper_available=state.get("paper",false)
    furniture.apply_state(state.get("furniture",{}))
    for id in players.keys():
        if not state.actors.has(id):_remove_player(id)
    for id in state.actors:
        var fresh=not players.has(id)
        if fresh:_add_player(id,state.actors[id].n,state.actors[id].bot,state.actors[id].get("char","maodie"))
        var old_death=players[id].death_version
        players[id].apply_state(state.actors[id],fresh or new_round or changed)
        if not players[id].alive or (not new_round and players[id].death_version>old_death):_show_death(players[id])
        if id==local_id() and players[id].alive:death_camera_left=0
    mode=state.mode; round_number=state.round; time_left=state.left; light_state=state.light; bombs=state.bombs; drops=state.drops; feed.assign(state.feed); result_reason=state.reason
    duration=state.get("duration",duration)
    elapsed=state.get("elapsed",elapsed)
    party.apply_state(state.get("party",{}))
    arcade.apply_state(state.get("arcade",{}))
    attractions.apply_state(state.get("attractions",{}))
    if changed:_set_phase(state.phase,state.pt)
    phase_time=state.pt
    _sync_drops()
    if changed and phase=="ended":_report()

@rpc("authority","call_local","reliable",2)
func effect(kind: String,from: Vector3,to: Vector3,id: int):
    if kind.begins_with("dk_") or kind.begins_with("gtr_"):party.dark.effect(kind,from,to,id);return  # V89 mode 9
    if kind.begins_with("rl_"):party.rally.items.effect(kind,from,to,id);return  # V109 车车爆 items
    if kind=="confirm":
        if id==local_id():ui.skill_overlay.hit_confirm=.18
        return
    if kind in ["swing","slap"] and players.has(id):
        players[id].attack_left=.38; players[id].attack_dir=(to-from).normalized()
    if kind=="slap" and players.has(id):
        players[id].hiss_time=.7
        vfx.hiss(from,to)
        if id==local_id():ui.skill_overlay.pulse=.65
    if kind=="paper":
        vfx.paper_burst(to)
        if id==local_id():ui.skill_overlay.pickup=1.1
    if kind=="impact" and players.has(id):
        players[id].hit_react=.2
        if camera.position.distance_to(from)<2:camera_shake=maxf(camera_shake,.09)
    if kind=="revive":vfx.ball(to+Vector3.UP,.6,Color(.9,.8,.5,.25),.6,1.2)
    if kind=="hiss" and players.has(id):players[id].hiss_time=1.4
    if kind in ["shot","punch"] and players.has(id):players[id].recoil=1.0
    var sound={"laser":"shot","slap":"hiss","impact":"punch","sip":"drink_sip","spring":"spring_launch","car_boom":"boom","dance_note":"dance_note","swing":"swish","paper":"paper","revive":"paper"}.get(kind,kind)
    var path="res://assets/audio/%s.wav" % sound
    if kind in ["hiss","slap"]:path="res://assets/audio/cat_hiss_active.wav"
    if kind=="slap" and players.has(id):
        if elapsed-players[id].last_hiss_audio<.7:path=""
        else:players[id].last_hiss_audio=elapsed
    if kind in ["hiss","slap"] and hiss_volume<=0:path=""
    if not path.is_empty() and ResourceLoader.exists(path):
        var own_hiss=kind in ["hiss","slap"] and id==local_id()
        var audio=AudioStreamPlayer.new() if own_hiss else AudioStreamPlayer3D.new()
        audio.stream=load(path)
        if audio is AudioStreamPlayer3D:
            audio.position=from; audio.max_distance=18 if kind in ["slap","hiss","swing","impact"] else 45; audio.unit_size=4
        audio.volume_db=(-5+linear_to_db(hiss_volume)) if kind in ["hiss","slap"] else (-17 if kind=="swing" else -11)
        add_child(audio); audio.play(); audio.finished.connect(audio.queue_free)
    if kind=="laser":
        vfx.laser(from,to); camera_shake=maxf(camera_shake,.12 if camera.position.distance_to(to)<10 else 0)
    if kind=="shot":
        var tracer=MeshInstance3D.new(); var cylinder=CylinderMesh.new(); var distance=from.distance_to(to)
        cylinder.top_radius=.014 if kind=="shot" else .04; cylinder.bottom_radius=cylinder.top_radius; cylinder.height=maxf(distance,.01); tracer.mesh=cylinder
        var material=StandardMaterial3D.new(); material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; material.albedo_color=Color("f3d89f") if kind=="shot" else Color("ff493e"); tracer.material_override=material
        add_child(tracer); tracer.position=(from+to)/2
        if distance>.01:tracer.quaternion=Quaternion(Vector3.UP,(to-from).normalized())
        get_tree().create_timer(.15).timeout.connect(tracer.queue_free)
    if kind=="boom":
        camera_shake=maxf(camera_shake,.4 if camera.position.distance_to(from)<14 else .05)
    if kind=="arcade_start":vfx.sparks(from,Vector3.UP,18,Color(1,.82,.3),3.2)   # V86: a machine's start button / lever
    # V55 除除冰: snowballs, ice cracking and breaking.
    if kind=="snowball":
        party.ice.spawn_visual(from,to,id)
        if players.has(id):players[id].attack_left=.38;players[id].attack_dir=to.normalized()
    if kind=="snow_hit":vfx.sparks(from,to,16,Color(.97,.98,1),3.5)
    if kind=="ice_shards":vfx.sparks(from+Vector3.UP*.2,Vector3.UP,22,Color(.72,.92,1),4.5)
    if kind=="ice_break":
        vfx.sparks(from+Vector3.UP*.2,Vector3.UP,34,Color(.72,.92,1),5.0);vfx.flash(from,Color(.7,.9,1),2.0,.2)
        camera_shake=maxf(camera_shake,.12 if camera.position.distance_to(from)<8 else 0)
    if kind=="glass_break":
        # V47: a fragile pane of the glass bridge shatters.
        vfx.sparks(from,Vector3.DOWN,36,Color(.8,.96,1),5.5);vfx.flash(from,Color(.75,.92,1),2.5,.18)
        camera_shake=maxf(camera_shake,.18 if camera.position.distance_to(from)<10 else 0)
    if kind=="photo_flash":vfx.flash(from,Color(1,.98,.95),14.0,.16)  # V65 photo booth
    if kind=="car_boom":
        # V45: a crashed-out bumper car blows up.
        vfx.ball(from,1.4,Color(1,.62,.22,.9),.55,7.0);vfx.flash(from,Color(1,.7,.35),9.0,.45);vfx.sparks(from,Vector3.UP,28,Color(1,.6,.2),10.0)
        camera_shake=maxf(camera_shake,.45 if camera.position.distance_to(from)<16 else .06)
func announce(message: String):
    feed.push_front(message)
    while feed.size()>5:feed.pop_back()

func _sync_drops():
    for id in drop_visuals.keys():
        if not drops.has(id):drop_visuals[id].queue_free(); drop_visuals.erase(id)
    for id in drops:
        if drop_visuals.has(id):continue
        var n=Node3D.new(); add_child(n); n.position=drops[id].p; drop_visuals[id]=n
        var mesh=MeshInstance3D.new(); var b=BoxMesh.new(); b.size=Vector3(.18,.16,.85); mesh.mesh=b; n.add_child(mesh)
        var mat=StandardMaterial3D.new(); mat.albedo_color=Color("98633c"); mat.emission_enabled=true; mat.emission=Color("7a5c27"); mesh.material_override=mat
        var label=Label3D.new(); label.text="弹药"; label.position.y=.5; label.font_size=32; label.pixel_size=.008; label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; n.add_child(label)

func can_aim() -> bool:
    var p=local_player()
    return phase=="playing" and p!=null and holds_rifle(p) and p.alive and not p.finished and p.laugh_left<=0 and death_camera_left<=0
func holds_rifle(p)->bool:
    ## 谁是狙神 always; V89: in mode 9 only while the bolt-action rifle is in hand.
    return mode==2 or (mode==9 and is_instance_valid(party) and party.dark.item_of(p.pid)=="rifle")
func toggle_aim():
    if not paused and can_aim():aiming=not aiming
func scoped()->bool:
    ## V101: right click brings the rifle's scope to the eye; from here on the view is through it (ui.gd overlay, zoom).
    return aim_blend>=.80 and can_aim()
func rifle_first_person() -> bool:
    var p=local_player()
    if p and p.alive and p.laugh_left>0:return false
    return not third_person or aiming or aim_blend>.001
func rifle_view_offset(p)->Transform3D:
    ## Camera-space rifle pose (hip / sights, reload dip, recoil); V69 the view hands grip it from this too.
    var hip=Vector3(.30,-.32,-.73);var sight=Vector3(0,-.158,-.30)   # V101: the scope's eyepiece comes up to the eye
    var reload=sin(clampf((1.8-p.action_cd)/1.8,0,1)*PI) if p.action_cd>0 else 0.0
    var offset=hip.lerp(sight,aim_blend)+Vector3(0,-reload*.08,p.recoil*.025)
    var tilt=Basis.from_euler(Vector3(p.recoil*.10,0,reload*.18))
    return Transform3D(tilt,offset)
func sync_rifle_view(p):
    if not can_aim() or not rifle_first_person():return
    p.gun.top_level=true
    p.gun.global_transform=camera.global_transform*rifle_view_offset(p)
func _process(delta: float):
    if not can_aim():aiming=false;aim_blend=0
    aim_blend=move_toward(aim_blend,1.0 if aiming else 0.0,delta*5.5)
    guardian.visible=mode==0 and phase in ["playing","loading"]
    # V58 彼岸参道 has its own cues: keep only the guardian's seat (plinth) and the finish line there.
    var shrine=room.get_meta("redlight_style","")=="shrine"
    for i in redlight_props.size():
        var prop=redlight_props[i]
        prop.visible=guardian.visible and (not shrine or i<=1)
        if prop is StaticBody3D:prop.collision_layer=1 if guardian.visible else 0
    for body in guardian_bodies:body.collision_layer=1 if guardian.visible else 0
    guardian.rotation.y=lerp_angle(guardian.rotation.y,0.0 if light_state>=1 else PI,minf(delta*10,1))
    lamp.light_color=[Color("78bba1"),Color("e5a448"),Color("db6553")][light_state]
    lamp.light_energy=[1.1,1.8,2.0][light_state];lamp.omni_range=24
    if mode==0 and phase=="playing":
        if guardian_audio_state!=light_state:
            guardian_audio_state=light_state;guardian_audio.stream=guardian_cues[light_state];guardian_audio.play()
    else:guardian_audio_state=-1;guardian_audio.stop()
    lamp.visible=guardian.visible
    for signal_lens in guardian_signals:
        signal_lens.material_override.albedo_color=lamp.light_color;signal_lens.material_override.emission=lamp.light_color
    for eye in guardian_eyes:
        eye.visible=light_state>=1;eye.material_override.emission=lamp.light_color;eye.material_override.albedo_color=lamp.light_color
        eye.scale=Vector3.ONE*(1+sin(elapsed*12)*.045)
    var lp=local_player()
    for p in players.values():p.animate(delta,p==lp,not rifle_first_person(),mode,bombs.has(p.pid),float(bombs.get(p.pid,0)))
    if phase=="playing" and death_camera_left<=0:
        var focus=lp
        if lp and (not lp.alive or lp.finished):focus=_spectated()
        if focus:
            if mode==10 and lp:camera_yaw+=party.rally.follow_yaw(lp)  # V108: the view turns with your car
            var yaw=camera_yaw
            var pitch=camera_pitch
            var head=focus.position+Vector3(0,focus.eye_height(),0)
            var cart_view=attractions.carts.view_point(focus)  # V78: pushing a cart, the eye is above its handle
            if cart_view!=null:head=cart_view
            camera.rotation=Vector3(pitch,yaw,0)
            var rally_view=party.rally.camera_point(focus,yaw,pitch,rifle_first_person() and focus==lp) if mode==10 else null
            if rally_view!=null:camera.global_position=rally_view  # V108: in a car (behind it, or the seat's eye)
            elif not rifle_first_person() or focus!=lp:
                var desired=head+(Vector3(0,.7,3.2)*focus.body_scale()).rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
                var hit=_ray(head,desired,[focus.get_rid()])
                camera.global_position=hit.position+(head-hit.position).normalized()*.2 if hit else desired
            else:camera.position=head
        else:
            camera.position=Vector3(0,10,12); camera.look_at(Vector3(0,0,0))
    if death_camera_left>0:
        death_camera_left=maxf(0,death_camera_left-delta)
        var t=1.0-death_camera_left/2.2
        var offset=Vector3(2.4,1.7,3.3).rotated(Vector3.UP,camera_yaw+t*.22)
        var desired=death_camera_origin+offset
        var obstruction=_ray(death_camera_origin+Vector3.UP*.5,desired)
        if obstruction:desired=obstruction.position+(death_camera_origin-obstruction.position).normalized()*.25
        camera.position=death_camera_start.lerp(desired,smoothstep(0,.32,t))
        if camera.position.distance_to(death_camera_origin)>.1:camera.look_at(death_camera_origin)
        ui.crosshair.hide(); ui.bomb_label.text="已淘汰 · 正在进入观战"
        if death_camera_left<=0 and phase in ["results","ended"]:ui.show_result(phase=="ended")
    camera_shake=move_toward(camera_shake,0,delta*.7)
    if camera_shake>0:camera.h_offset=sin(elapsed*97)*camera_shake*.05; camera.v_offset=cos(elapsed*83)*camera_shake*.04
    else:camera.h_offset=0; camera.v_offset=0
    if demo_death and phase=="playing" and elapsed>11 and not demo_triggered:
        demo_triggered=true
        var p=local_player()
        if p:effect.rpc("laser",guardian_eye(),p.position+Vector3.UP,p.pid); eliminate(p.pid,"激光演示","laser")
    if phase in ["menu","lobby","select"]:
        camera.position=Vector3(9+sin(elapsed*.12)*1.5,6,13); camera.look_at(Vector3(0,2,0))
    camera.fov=lerpf(camera.fov,lerpf(view_fov,view_fov*.30,smoothstep(.5,1.0,aim_blend)),minf(1,delta*14))   # V101: the scope's zoom
    if lp:lp.feedback.sync_camera();sync_rifle_view(lp)
    ui_clock+=delta
    if ui_clock>.1:
        ui_clock=0; ui.refresh()
    ui.scores.visible=phase=="playing" and Input.is_action_pressed("scoreboard") and not paused
    if capture_kind!="" and not captured:
        var ready_capture=(capture_kind=="menu" and elapsed>2) or (capture_kind=="select" and phase=="select" and elapsed>4) or (capture_kind=="loading" and phase=="loading" and elapsed>3) or (capture_kind=="game" and phase=="playing" and elapsed>10) or (capture_kind=="death" and demo_triggered and death_camera_left<1.75 and death_camera_left>1.5)
        if ready_capture:
            captured=true; _capture.call_deferred()

func _capture():
    await RenderingServer.frame_post_draw
    var path="res://captures/%s.png" % capture_kind
    get_viewport().get_texture().get_image().save_png(path)
    print("CAPTURE_SAVED ",path); get_tree().quit()
func _spectated():
    var candidates=[]
    for p in players.values():
        if p.alive and not p.finished:candidates.append(p)
    if candidates.is_empty():return null
    return candidates[posmod(spectate_index,candidates.size())]
func spectated_name()->String:
    var p=_spectated(); return p.nickname if p else "全景"
func status_text()->String:
    if mode==0 or training:return ""
    if mode>=3:return party.hud_text()
    if mode==1:return "当前引信 %.1f 秒" % Rules.fuse(time_left,duration)
    var count=[0,0]
    for p in players.values():
        if p.alive and p.team>=0:count[p.team]+=1
    return "红队 %d  :  %d 蓝队   ·   剩余存活" % count
func winner_names()->String:
    var best=-1; var names=[]
    for p in players.values():
        if p.score>best:best=p.score; names=[p.nickname]
        elif p.score==best:names.append(p.nickname)
    return "%d 人并列第一" % names.size() if names.size()>2 else "、".join(names)+" 获胜"
func _report():
    if smoke_report.is_empty():return
    var actor_scores={}
    for id in players:actor_scores[str(id)]=players[id].score
    var file=FileAccess.open(smoke_report,FileAccess.WRITE)
    var ability_states={}
    for id in players:
        var p=players[id]; ability_states[str(id)]={"buff":p.buff_left,"procs":p.proc_count,"revives":p.revive_count,"alive":p.alive,"character":p.character_id}
    var foot_counts={}
    for id in players:foot_counts[id]=players[id].foot_count
    file.store_string(JSON.stringify({"phase":phase,"round":round_number,"scores":actor_scores,"snapshots":received_snapshots,"history":round_history,"players":players.size(),"input_messages":input_messages,"action_messages":action_messages,"death_effects":vfx.death_count,"paper_available":skills.paper_available,"abilities":ability_states,"furniture":furniture.state(),"local_peer":local_id(),"footsteps":foot_counts,"laugh_casts":laughter.casts,"infections":laughter.infections,"party":party.state(),"arcade":arcade.state(),"attractions":attractions.state()},"  "))
    print("SMOKE_REPORT ",smoke_report)
    if fast_test:exit_after=2.0


func redlight_slot(index:int,count:int)->Vector3:
    # V35 maps carry twelve collision-checked start slots; older maps use the start row.
    var slot=room.get_node_or_null("Gameplay/RedlightSpawn%d"%index)
    if slot:return slot.global_position
    return room.get_node("Gameplay/RedlightStart").to_global(Vector3((index-(count-1)*.5)*1.25,0,0))
func spawn_at(index:int,team:int)->Vector3:
    if map_name=="攀登顶峰" and team<0:return Vector3(-10+(index%3)*10+(-.7 if int(index/3)%2==0 else .7),.08,22+int(index/6)*1.7)
    if players.size()>8 and map_name in Maps.NAMES.slice(0,2):
        if team>=0:return Vector3((int(index/2)-2.5)*1.2,.08,19 if team==0 else -19)
    var marker_name="Team%dSpawn%d"%[team,int(index/2)] if team>=0 else "BombSpawn"+str(index)
    var marker=room.find_child(marker_name,true,false)
    if marker:return marker.global_position
    if team>=0:return Vector3((int(index/2)-2.5)*1.2,.08,19 if team==0 else -19)
    return Vector3(-2.2 if index%2==0 else 2.2,.08,18-int(index/2)*6.8)
