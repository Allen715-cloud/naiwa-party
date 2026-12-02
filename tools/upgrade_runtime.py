from pathlib import Path
R=Path(__file__).resolve().parents[1]
p=R/'scripts/main.gd'
s=p.read_text(encoding='utf-8-sig')
s=s.replace('const Player =', 'const VFX = preload("res://scripts/vfx.gd")\nconst FINISH_Z=-21.3\nconst ARENA_HALF=Vector2(19.5,25.5)\nconst Player =',1)
s=s.replace('var exit_after=-1.0','''var exit_after=-1.0
var vfx
var death_camera_left=0.0
var death_camera_origin=Vector3.ZERO
var death_camera_start=Vector3.ZERO
var death_seen={}
var camera_shake=0.0
var demo_death=false
var demo_triggered=false
var fixed_mode=-1''')
s=s.replace('_inputs(); _world()','_inputs(); _world()\n    vfx=VFX.new(); add_child(vfx)')
s=s.replace('exercise_net="--exercise" in args','exercise_net="--exercise" in args\n    demo_death="--demo-death" in args')
s=s.replace('if a.begins_with("--port=")','if a.begins_with("--mode="):fixed_mode=int(a.get_slice("=",1))\n        if a.begins_with("--port=")',1)
s=s.replace('env.ambient_light_energy=.32','env.ambient_light_energy=.24')
s=s.replace('env.glow_intensity=.3','env.glow_intensity=.8')
s=s.replace('env.fog_density=.0025','env.fog_density=.0035\n    env.volumetric_fog_enabled=true; env.volumetric_fog_density=.009; env.volumetric_fog_albedo=Color("58625b")')
s=s.replace('sun.light_energy=.65','sun.light_energy=.24')
s=s.replace('for z in [-11,0,10]:','for z in [-19,-7,7,20]:')
s=s.replace('light.light_energy=1.5; light.omni_range=16','light.light_energy=3.0; light.omni_range=20')
s=s.replace('for z in [-6,8]:','for z in [-14,11]:').replace('Vector3(-11,4.8,z)','Vector3(-18,4.8,z)')
s=s.replace('guardian=load("res://assets/models/maodie.glb").instantiate(); guardian.position=Vector3(0,1.7,-13.3); guardian.scale=Vector3.ONE*1.8;', 'guardian=load("res://assets/models/guardian.glb").instantiate(); guardian.position=Vector3(0,1.7,-23.0);')
s=s.replace('lamp.position=Vector3(0,4.3,-12.6)','lamp.position=Vector3(0,4.3,-22.2)')
s=s.replace('Vector3(25,.02,.16)','Vector3(38,.02,.16)').replace('Vector3(0,.07,-12.5)','Vector3(0,.07,FINISH_Z)')
s=s.replace('Vector3(0,5.7,-16.8)','Vector3(0,6.2,-25.2)')
s=s.replace('func is_host() -> bool:', '''func guardian_eye() -> Vector3:
    return guardian.global_transform*Vector3(0,2.12,.48)

func is_host() -> bool:''')
s=s.replace('bombs.clear(); drops.clear(); _sync_drops(); phase="menu";', 'bombs.clear(); drops.clear(); _sync_drops(); vfx.clear_all(); death_camera_left=0; death_seen.clear(); phase="menu";')
s=s.replace('round_modes=Rules.schedule(rng); feed.clear(); _next_round()','round_modes=Rules.schedule(rng);\n    if fixed_mode>=0:round_modes[0]=fixed_mode\n    feed.clear(); _next_round()')
s=s.replace('bombs.clear(); drops.clear(); _sync_drops(); finish_count=0','bombs.clear(); drops.clear(); _sync_drops(); vfx.clear_all(); death_seen.clear(); death_camera_left=0; finish_count=0')
s=s.replace('*.5)*1.25,.18,14.3)','*.5)*1.25,.18,23.5)')
s=s.replace('Vector2(-8,12),Vector2(0,10),Vector2(8,12),Vector2(8,0),Vector2(8,-12),Vector2(0,-10),Vector2(-8,-12),Vector2(-8,0)','Vector2(-13,20),Vector2(0,20),Vector2(13,20),Vector2(15,0),Vector2(13,-19),Vector2(0,-18),Vector2(-13,-19),Vector2(-15,0)')
s=s.replace('Vector3(-8+(index/2)*4,.18,12 if p.team==0 else -11)','Vector3(-12+(index/2)*7,.18,21 if p.team==0 else -19)')
s=s.replace('if phase in ["results","ended"]:ui.show_result(phase=="ended")','''if phase in ["results","ended"]:
        if death_camera_left>0:ui.show_phase("playing")
        else:ui.show_result(phase=="ended")''')
s=s.replace('if p.position.z < -12.5:', 'if p.position.z < FINISH_Z:')
s=s.replace('var eye=Vector3(0,4.18,-12.9)','var eye=guardian_eye()')
s=s.replace('Vector3(0,4,-13)','guardian_eye()')
s=s.replace('eliminate(victim.pid,p.nickname+" 一枪送走了 "+victim.nickname)','eliminate(victim.pid,p.nickname+" 一枪送走了 "+victim.nickname,"rifle")')
s=s.replace('eliminate(id,players[id].nickname+" 被发现还在动")','eliminate(id,players[id].nickname+" 被发现还在动","laser")')
s=s.replace('eliminate(id,players[id].nickname+" 把锅炖熟了")','eliminate(id,players[id].nickname+" 把锅炖熟了","bomb")')
s=s.replace('eliminate(id,players[id].nickname+" 没能及时甩锅")','eliminate(id,players[id].nickname+" 没能及时甩锅","bomb")')
s=s.replace('func eliminate(id: int, reason: String):','func eliminate(id: int, reason: String, kind: String="timeout"):')
s=s.replace('p.alive=false; p.wish=', 'p.death_kind=kind; p.death_origin=p.position; p.death_version+=1\n    _show_death(p)\n    p.alive=false; p.wish=')
s=s.replace('func _end_round(reason: String):','''func _show_death(p):
    var key="%d:%d:%d" % [round_epoch,p.pid,p.death_version]
    if death_seen.has(key):return
    death_seen[key]=true
    if p.death_kind!="timeout":vfx.death(p,p.death_kind)
    if p.pid==local_id():
        death_camera_left=2.2; death_camera_origin=p.death_origin+Vector3.UP*.7
        death_camera_start=camera.global_position; camera_shake=.35
        ui.show_phase("playing")

func _end_round(reason: String):''')
s=s.replace('p.position.y,-14)','p.position.y,FINISH_Z-1)')
s=s.replace('clampf(target.x,-11.5,11.5); target.z=clampf(target.z,-14.8,14.8)','clampf(target.x,-18,18); target.z=clampf(target.z,-23,23)')
s=s.replace('players[id].apply_state(state.actors[id],fresh or new_round or changed)','players[id].apply_state(state.actors[id],fresh or new_round or changed)\n        if not players[id].alive:_show_death(players[id])')
s=s.replace('if kind in ["shot","laser"]:', 'if kind=="laser":\n        vfx.laser(from,to); camera_shake=maxf(camera_shake,.12 if camera.position.distance_to(to)<10 else 0)\n    if kind=="shot":')
start=s.index('    if kind=="boom":\n',s.index('func effect('))
end=s.index('func announce(',start)
s=s[:start]+'''    if kind=="boom":
        camera_shake=maxf(camera_shake,.4 if camera.position.distance_to(from)<14 else .05)
'''+s[end:]
s=s.replace('0.0 if light_state==2 else PI','0.0 if light_state>=1 else PI')
s=s.replace('lamp.light_color=Color("ff5341") if light_state==2 else Color("a4ecb2")','lamp.light_color=Color("99ff39") if light_state>=1 else Color("346926")\n    lamp.light_energy=4.0+sin(elapsed*35)*1.2 if light_state>=1 else .7')
s=s.replace('if phase=="playing":\n        var focus=lp','if phase=="playing" and death_camera_left<=0:\n        var focus=lp')
s=s.replace('    if phase=="menu" or phase=="lobby":','''    if death_camera_left>0:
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
    if phase=="menu" or phase=="lobby":''')
s=s.replace('or (capture_kind=="game" and phase=="playing" and elapsed>10)','or (capture_kind=="game" and phase=="playing" and elapsed>10) or (capture_kind=="death" and demo_triggered and death_camera_left<1.75 and death_camera_left>1.5)')
p.write_text(s,encoding='utf-8')
p=R/'scripts/player.gd'; s=p.read_text(encoding='utf-8')
s=s.replace('var pid: int','var death_version=0\nvar death_kind="timeout"\nvar death_origin=Vector3.ZERO\nvar pid: int',1)
s=s.replace('"bot":bot}', '"bot":bot,"dv":death_version,"dk":death_kind,"dp":death_origin}')
s=s.replace('target_pos = s.p','death_version=s.get("dv",0); death_kind=s.get("dk","timeout"); death_origin=s.get("dp",s.p)\n    target_pos = s.p')
s=s.replace('hiss_mouth.position=Vector3(0,1.185,.43)','hiss_mouth.position=Vector3(0,1.21,.40)')
p.write_text(s,encoding='utf-8')
