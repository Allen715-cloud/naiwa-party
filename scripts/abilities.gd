extends Node
const Rules=preload("res://scripts/rules.gd")
var paper_anchor: Marker3D
var PAPER_POS: Vector3:
    get:return paper_anchor.global_position if is_instance_valid(paper_anchor) else Vector3(18.1,5.06,8.7)
var game
var paper_available=true
var paper: Node3D
var pair_next={}
var proc_total=0
var pickups=0
var revivals=0

func _ready():
    game=get_parent()
    paper_anchor=game.room.find_child("PaperSpawn",true,false)
    paper=load("res://assets/models/toilet_roll.glb").instantiate()
    game.world.add_child(paper); paper.position=PAPER_POS
func reset_round():
    paper_available=game.map_name==Rules.MAP_NAME; pair_next.clear()
    for p in game.players.values():
        p.buff_left=0; p.proc_count=0; p.revive_count=0; p.revive_wait=0; p.revive_grace=0
        p.last_push_by=0; p.last_push_time=-100; p.bomb_from=0
func can_pickup(p) -> bool:
    if not paper_available or game.map_name!=Rules.MAP_NAME or p.character_id!="maodie" or not p.alive or p.finished:return false
    var hand=p.position+Vector3.UP*.65
    if hand.distance_to(PAPER_POS+Vector3.UP*.30)>1.05:return false
    return game._ray(hand,PAPER_POS+Vector3.UP*.30,[p.get_rid()]).is_empty()
func pickup(p) -> bool:
    if not can_pickup(p):return false
    paper_available=false; pickups+=1
    p.buff_left=20; p.proc_count=0; p.revive_count=0
    game.effect.rpc("paper",p.position,p.position,p.pid)
    game.announce(p.nickname+" 拾取了手纸")
    game._broadcast_snapshot(true)
    return true
func _process(_dt):
    paper.global_position=PAPER_POS
    paper.visible=paper_available and game.map_name==Rules.MAP_NAME and game.phase in ["playing","loading","lobby"]
func tick(dt: float):
    for p in game.players.values():
        p.buff_left=maxf(0,p.buff_left-dt); p.revive_grace=maxf(0,p.revive_grace-dt)
        if p.revive_wait>0:
            p.revive_wait=maxf(0,p.revive_wait-dt)
            if p.revive_wait==0:_revive(p)
    for p in game.players.values():
        if not p.alive or p.finished or p.character_id!="maodie" or p.laugh_left>0:continue
        if game.mode==10:continue  # V108 车车爆: the 耄耋 skill is an active one there (V109), no passive slaps
        for target in game.players.values():
            if not p.alive:break
            if target==p or not target.alive or target.finished:continue
            var key=Vector2i(p.pid,target.pid)
            if game.elapsed<float(pair_next.get(key,-1)):continue
            if p.position.distance_to(target.position)>Rules.CONTACT_RANGE:continue
            var hit=game._ray(p.position+Vector3.UP,target.position+Vector3.UP,[p.get_rid()])
            if not hit or hit.collider!=target:continue
            pair_next[key]=game.elapsed+1.0
            if Rules.passive_success(game.rng.randf(),p.buff_left>0):proc(p,target)
func knockback(target,direction: Vector3,strength: float,attacker: int,lift: float=0) -> bool:
    if target.buff_left>0:return false
    target.push=direction.normalized()*strength
    if lift>0:target.velocity.y=lift
    target.last_push_by=attacker; target.last_push_time=game.elapsed
    return true
func proc(p,target):
    proc_total+=1
    if is_instance_valid(game.party):game.party.on_hit(p,target)
    game.effect.rpc("slap",p.position+Vector3.UP,target.position+Vector3.UP,p.pid)
    var dir=target.position-p.position; dir.y=0
    if dir.length_squared()<.001:dir=Vector3.FORWARD.rotated(Vector3.UP,p.yaw)
    knockback(target,dir,4.65,p.pid)
    if p.buff_left>0:
        p.proc_count+=1
        if p.proc_count>=9:game.eliminate(p.pid,p.nickname+" 应激死亡","stress")
func pending() -> bool:
    for p in game.players.values():
        if p.revive_wait>0:return true
    return false
func credit_kill(victim,attacker: int,kind: String):
    if attacker==0 and kind in ["laser","fall"] and game.elapsed-victim.last_push_time<3:attacker=victim.last_push_by
    if attacker==0 and kind=="bomb":attacker=victim.bomb_from
    var killer=game.players.get(attacker)
    if killer and killer!=victim and killer.alive and killer.buff_left>0:killer.buff_left+=5
func on_death(p,kind: String):
    if kind=="timeout":p.buff_left=0; return
    if p.buff_left>0 and Rules.can_revive(game.rng.randf(),p.proc_count,p.revive_count):p.revive_wait=.85
    else:p.buff_left=0; p.revive_wait=0
func _revive(p):
    p.revive_count+=1; revivals+=1; p.proc_count=0
    p.alive=true; p.finished=false; p.collision_layer=2; p.velocity=Vector3.ZERO; p.push=Vector3.ZERO; p.wish=Vector2.ZERO
    p.position=p.death_origin+Vector3.UP*.06; p.target_pos=p.position; p.revive_grace=.4
    if p.pid==game.local_id():game.death_camera_left=0
    game.effect.rpc("revive",p.position,p.position,p.pid)
    if game.mode==1 and game.time_left>0:game._ensure_bombs()
    game._broadcast_snapshot(true)
func settle_revives():
    for p in game.players.values():
        if p.revive_wait>0:p.revive_wait=0; _revive(p)
