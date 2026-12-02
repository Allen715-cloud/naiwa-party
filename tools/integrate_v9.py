from pathlib import Path
R=Path(__file__).resolve().parents[1]
def edit(file,pairs):
 p=R/file;s=p.read_text(encoding='utf-8')
 for old,new in pairs:
  assert old in s,(file,old[:80]);s=s.replace(old,new)
 p.write_text(s,encoding='utf-8')
edit('scripts/player.gd',[
 ('var character_id="maodie"','var character_id="maodie"\nvar laugh_left=0.0\nvar laugh_cooldown=0.0\nvar laugh_recovery=0.0\nvar laugh_pulse=0.0\nvar laugh_source=false\nvar laugh_version=0\nvar laugh_pose'),
 ('load("res://assets/models/maodie.glb").instantiate()','load("res://assets/models/"+character_id+".glb").instantiate()'),
 ('gun.add_child(load("res://assets/models/rifle.glb").instantiate())','gun.add_child(load("res://assets/models/rifle.glb").instantiate())\n    laugh_pose=preload("res://scripts/laugh_pose.gd").new();add_child(laugh_pose);laugh_pose.setup(self)'),
 ('if active else Vector3.ZERO','if active and laugh_left<=0 else Vector3.ZERO'),
 ('if jump_queued:jump_buffer=.10','if laugh_left>0:jump_queued=false;jump_buffer=0\n    if jump_queued:jump_buffer=.10'),
 ('gun.rotation.z = sin(step_time*4)*.02 + (.25 if action_cd > .6 else 0)','gun.rotation.z = sin(step_time*4)*.02 + (.25 if action_cd > .6 else 0)\n    laugh_pose.pose(delta)'),
 ('"char":character_id}','"char":character_id,"laugh":laugh_left,"laugh_cd":laugh_cooldown,"laugh_src":laugh_source,"laugh_ver":laugh_version,"laugh_recovery":laugh_recovery}'),
 ('character_id=s.get("char","maodie")','set_character(s.get("char","maodie"))\n    laugh_left=s.get("laugh",0);laugh_cooldown=s.get("laugh_cd",0);laugh_source=s.get("laugh_src",false);laugh_version=s.get("laugh_ver",0);laugh_recovery=s.get("laugh_recovery",0)'),
 ('func _gun_part(','''func set_character(id:String):
    if id not in ["maodie","naifrog"]:id="maodie"
    if id==character_id:return
    character_id=id
    if not is_node_ready():return
    if is_instance_valid(laugh_pose):laugh_pose.audio_player.free();laugh_pose.free()
    feedback.free();visual.free();limb_nodes.clear()
    visual=load("res://assets/models/"+id+".glb").instantiate();add_child(visual);visual.rotation.y=PI
    for limb in ["ArmL","ArmR","LegL","LegR"]:limb_nodes.append(visual.find_child(limb,true,false))
    hiss_mouth=MeshInstance3D.new();var sphere=SphereMesh.new();sphere.radius=.065;sphere.height=.12;hiss_mouth.mesh=sphere;hiss_mouth.position=Vector3(0,1.21,.40);hiss_mouth.scale.z=.26
    var m=StandardMaterial3D.new();m.albedo_color=Color("432326");hiss_mouth.material_override=m;visual.add_child(hiss_mouth);hiss_mouth.hide()
    feedback=preload("res://scripts/cat_feedback.gd").new();add_child(feedback);feedback.setup(self);view_paw=feedback.paw
    laugh_pose=preload("res://scripts/laugh_pose.gd").new();add_child(laugh_pose);laugh_pose.setup(self)

func _gun_part(''')])
edit('scripts/cat_feedback.gd',[
 ('fur=load("res://assets/models/maodie_bristles.glb").instantiate(); actor.visual.add_child(fur)','''fur=load("res://assets/models/maodie_bristles.glb").instantiate() if actor.character_id=="maodie" else Node3D.new(); actor.visual.add_child(fur)
    if actor.character_id=="naifrog":
        var skin=StandardMaterial3D.new();skin.albedo_color=Color("ce9a24");skin.roughness=.75
        for mesh in rig.find_children("*","MeshInstance3D",true,false):mesh.material_override=skin''')])
edit('scripts/vfx.gd', [('load("res://assets/models/maodie_fragments.glb")','load("res://assets/models/"+p.character_id+"_fragments.glb")')])
edit('scripts/abilities.gd', [('if not p.alive or p.finished or p.character_id!="maodie":continue','if not p.alive or p.finished or p.character_id!="maodie" or p.laugh_left>0:continue')])
edit('scripts/furniture.gd',[
 ('if fridge_anchor:global_transform=fridge_anchor.global_transform','if not fridge_anchor:set_physics_process(false);return\n    if fridge_anchor:global_transform=fridge_anchor.global_transform'),
 ('if not p.alive or p.finished:return ""','if not is_instance_valid(fridge_anchor) or not p.alive or p.finished:return ""'),
 ('if tv:\n        tv.material_override','if is_instance_valid(tv):\n        tv.material_override')])
edit('scripts/main.gd',[
 ('var skills\n','var skills\nvar laughter\nvar selected_character="maodie"\nvar round_maps=[]\nconst PARK_NAME="奶蛙公园"\n'),
 ('skills=Abilities.new(); add_child(skills)','skills=Abilities.new(); add_child(skills)\n    laughter=preload("res://scripts/laughter.gd").new();add_child(laughter)'),
 ('if a.begins_with("--mode="):','if a.begins_with("--character="):selected_character="naifrog" if a.get_slice("=",1)=="naifrog" else "maodie"\n        if a.begins_with("--mode="):'),
 ('func apply_graphics(quality: int):','''func load_map(next_name:String):
    if next_name not in [Rules.MAP_NAME,PARK_NAME]:next_name=Rules.MAP_NAME
    if map_name==next_name:return
    map_name=next_name
    if is_instance_valid(furniture):furniture.free()
    room.free()
    room=load("res://scenes/maps/naifrog_park.tscn" if next_name==PARK_NAME else "res://scenes/maps/xiaobai_living_room.tscn").instantiate();world.add_child(room)
    skills.paper_anchor=room.find_child("PaperSpawn",true,false)
    furniture=preload("res://scripts/furniture.gd").new();add_child(furniture)
    apply_graphics(graphics_quality)

func apply_graphics(quality: int):'''),
 ('_add_player(1,ui.name_input.text,false)','_add_player(1,ui.name_input.text,false,selected_character)'),
 ('register_player.rpc_id(1,ui.name_input.text)','register_player.rpc_id(1,ui.name_input.text,selected_character)'),
 ('func register_player(nickname: String):','func register_player(nickname: String,character:String="maodie"):'),
 ('_add_player(id,nickname,false)','_add_player(id,nickname,false,character)'),
 ('func _add_player(id: int, nickname: String, bot: bool):','func _add_player(id: int, nickname: String, bot: bool,character:String="maodie"):'),
 ('p.bot=bot; add_child(p);','p.character_id=character if character in ["maodie","naifrog"] else "maodie"\n    p.bot=bot; add_child(p);'),
 ('round_number=0; round_history.clear(); round_modes=Rules.schedule(rng);','round_number=0; round_history.clear(); round_modes=Rules.schedule(rng);\n    round_maps=[Rules.MAP_NAME,PARK_NAME,Rules.MAP_NAME,PARK_NAME,Rules.MAP_NAME,PARK_NAME,Rules.MAP_NAME,PARK_NAME];round_maps.shuffle()'),
 ('round_number+=1; round_epoch+=1; mode=round_modes[round_number-1]','round_number+=1; round_epoch+=1; mode=round_modes[round_number-1]\n    if round_maps.size()==8:load_map(round_maps[round_number-1])\n    laughter.reset()'),
 ('skills.tick(delta)\n','skills.tick(delta)\n            laughter.tick(delta)\n'),
 ('if event.button_index==MOUSE_BUTTON_RIGHT:toggle_aim()','if event.button_index==MOUSE_BUTTON_RIGHT:toggle_aim()'),
 ('if event.keycode==KEY_ESCAPE and phase=="playing":','if event.keycode==KEY_Q and phase=="playing" and not paused:_request_action("laugh");return\n        if event.keycode==KEY_ESCAPE and phase=="playing":'),
 ('if not p.alive or p.finished:return\n    p.yaw=','if not p.alive or p.finished or p.laugh_left>0:return\n    if action=="laugh":laughter.start(p);return\n    p.yaw='),
 ('if p and p.alive and not p.finished:_strike(p)','if p and p.alive and not p.finished and p.laugh_left<=0:_strike(p)'),
 ('map_name=state.get("map",Rules.MAP_NAME); skills.paper_available','load_map(state.get("map",Rules.MAP_NAME)); skills.paper_available'),
 ('_add_player(id,state.actors[id].n,state.actors[id].bot)','_add_player(id,state.actors[id].n,state.actors[id].bot,state.actors[id].get("char","maodie"))'),
 ('func rifle_first_person() -> bool:\n    return','func rifle_first_person() -> bool:\n    var p=local_player()\n    if p and p.alive and p.laugh_left>0:return false\n    return'),
 ('return phase=="playing" and mode==2 and p!=null and p.alive and not p.finished and death_camera_left<=0','return phase=="playing" and mode==2 and p!=null and p.alive and not p.finished and p.laugh_left<=0 and death_camera_left<=0'),
 ('if lp:lp.feedback.sync_camera();sync_rifle_view(lp)','if lp:lp.feedback.sync_camera();sync_rifle_view(lp)')])
edit('project.godot',[('config/name="哈气大乱斗 · 小白客厅"','config/name="咪哈游"')])
print('V9_INTEGRATED')
