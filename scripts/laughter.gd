extends Node
const DURATION=12.5
const COOLDOWN=0.0
const INFECTED_DURATION=2.5
const RECOVERY=1.0
const RANGE=80.0
var game
var attempts=0
var infections=0
var casts=0
func _ready():game=get_parent()
static func audibility(distance:float)->float:
    if distance>=RANGE:return 0.0
    var floor_gain=pow(1.0+(RANGE-.8)/5.0,-1.4)
    return clampf((pow(1.0+maxf(0,distance-.8)/5.0,-1.4)-floor_gain)/(1.0-floor_gain),0,1)
static func chance(distance:float)->float:
    return 0.0 if distance>=RANGE else .05+.40*audibility(distance)
func start(p)->bool:
    if game.phase!="playing" or not p.alive or p.finished or p.character_id!="naifrog" or p.laugh_left>0:return false
    p.laugh_left=DURATION;p.laugh_cooldown=COOLDOWN;p.laugh_source=true;p.laugh_version+=1;p.laugh_pulse=1.0
    casts+=1
    p.wish=Vector2.ZERO;p.jump_queued=false;p.jump_buffer=0;p.attack_left=0
    game._broadcast_snapshot(true);return true
func reset():
    for p in game.players.values():p.laugh_left=0;p.laugh_source=false;p.laugh_cooldown=0;p.laugh_recovery=0;p.laugh_pulse=0
func cancel(p):
    p.laugh_left=0;p.laugh_source=false;p.laugh_recovery=RECOVERY
    if is_instance_valid(p.laugh_pose):p.laugh_pose.audio_player.stop()
func tick(dt):
    var sources=[]
    for p in game.players.values():
        p.laugh_cooldown=maxf(0,p.laugh_cooldown-dt)
        if not p.alive or p.finished:cancel(p);continue
        if p.laugh_left<=0:p.laugh_recovery=maxf(0,p.laugh_recovery-dt);continue
        p.laugh_left=maxf(0,p.laugh_left-dt)
        if p.laugh_left<=0:cancel(p);continue
        if not p.laugh_source:continue
        p.laugh_pulse-=dt
        if p.laugh_pulse>0:continue
        p.laugh_pulse+=1.0
        sources.append(p)
    # Apply infections after all timers have advanced, independent of actor iteration order.
    for p in sources:
        for target in game.players.values():
            if target==p or not target.alive or target.finished or target.laugh_left>0 or target.laugh_recovery>0:continue
            # V108 车车爆: only enemies, and only within 5 ice tiles (a circle 10 tiles across)
            if game.mode==10 and (target.team==p.team or p.position.distance_to(target.position)>18.0):continue
            var probability=chance(p.position.distance_to(target.position))
            if probability<=0:continue
            attempts+=1
            if game.rng.randf()<probability:
                target.laugh_left=INFECTED_DURATION;target.laugh_source=false;target.laugh_version+=1
                target.jump_queued=false;target.jump_buffer=0;target.attack_left=0;infections+=1
