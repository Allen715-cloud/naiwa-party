extends Node3D
## Camera-space arm and cosmetic fur. Gameplay always comes from replicated player state.
var actor
var rig: Node3D
var paw: Node3D
var skeleton: Skeleton3D
var left_rig: Node3D
var skeleton_l: Skeleton3D
var first_fur_l:Node3D
var bones={}
var rests={}
var arm_targets={}
var fur: Node3D
var first_fur:Node3D
var aura: MeshInstance3D
var shoulder=Vector3(.48,-.88,.02)
var elbow_point=Vector3.ZERO
var wrist=Vector3.ZERO

func part(mesh: Mesh, material: Material, parent: Node3D) -> MeshInstance3D:
    var n=MeshInstance3D.new(); n.mesh=mesh; n.material_override=material
    n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(n); return n

func setup(p):
    actor=p; rig=Node3D.new(); add_child(rig); rig.top_level=true
    var arm_path="res://assets/models/"+actor.character_id+"_right_viewarm_v26.scn"
    # V124: the 奶蛙 is the humanoid model, which brings its own arm (assets/models/naifrog_viewarm.glb, real fingers)
    var own_arm=(actor.model_path_override if not actor.model_path_override.is_empty() else "res://assets/models/"+actor.character_id+".glb").get_basename()+"_viewarm.glb"
    human=ResourceLoader.exists(own_arm)
    if human:arm_path=own_arm
    var arms=load(arm_path).instantiate();rig.add_child(arms)
    skeleton=arms.find_children("*","Skeleton3D",true,false)[0]
    for n in arms.find_children("*","MeshInstance3D",true,false):n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.extra_cull_margin=3.0
    for i in skeleton.get_bone_count():
        var name=skeleton.get_bone_name(i);bones[name]=i;rests[name]=skeleton.get_bone_global_rest(i)
    paw=Node3D.new(); rig.add_child(paw)
    left_rig=Node3D.new(); left_rig.scale=Vector3(-1,1,1); rig.add_child(left_rig)
    var arms_l=load(arm_path).instantiate();left_rig.add_child(arms_l)
    skeleton_l=arms_l.find_children("*","Skeleton3D",true,false)[0]
    for n in arms_l.find_children("*","MeshInstance3D",true,false):n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.extra_cull_margin=3.0
    if actor.character_id=="naifrog" and not human:
        for a in [arms,arms_l]:frog_arm_material(a)
        for n in arms.find_children("*","MeshInstance3D",true,false):
            if n.material_override is ShaderMaterial:arm_mats.append([n,n.material_override,skeleton])
        for n in arms_l.find_children("*","MeshInstance3D",true,false):
            if n.material_override is ShaderMaterial:arm_mats.append([n,n.material_override,skeleton_l])
    first_fur_l=arms_l.find_child("BuffFur",true,false)
    if is_instance_valid(first_fur_l):first_fur_l.hide()
    left_rig.hide()
    if actor.character_id=="maodie":
        fur=actor.visual.find_child("BuffFur",true,false)
        first_fur=arms.find_child("BuffFur",true,false)
    if not is_instance_valid(fur):fur=Node3D.new();actor.visual.add_child(fur)
    if is_instance_valid(first_fur):first_fur.hide()
    var ring=TorusMesh.new(); ring.inner_radius=.51; ring.outer_radius=.545; ring.rings=40; ring.ring_segments=8
    var gold=StandardMaterial3D.new(); gold.albedo_color=Color(1,.65,.18,.48); gold.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    gold.emission_enabled=true; gold.emission=Color(1,.45,.06); gold.emission_energy_multiplier=1.6
    aura=part(ring,gold,self); aura.position.y=.07; fur.hide(); aura.hide(); rig.hide()

func frog_arm_material(arms:Node):
    ## V81/V83: the 奶蛙 view arm's bake has dark streaks a punch turns to the camera (armpit shading, streaky lines
    ## below the hand's brown fade); this shader keeps the bake but cleans those (assets/materials/frog_viewarm.gdshader).
    for n in arms.find_children("*","MeshInstance3D",true,false):
        var base=n.mesh.surface_get_material(0)
        if not base is BaseMaterial3D or base.albedo_texture==null:continue
        var m=ShaderMaterial.new();m.shader=preload("res://assets/materials/frog_viewarm.gdshader")
        m.set_shader_parameter("albedo_tex",base.albedo_texture);m.set_shader_parameter("roughness_value",base.roughness)
        m.set_shader_parameter("skin",arms.get_meta("skin_color",Color(.95,.78,.3)))
        n.material_override=m
func bone_segment(name:String,a:Vector3,b:Vector3,sk:Skeleton3D=null):
    if sk==null:sk=skeleton
    var rest:Transform3D=rests[name]
    var q=Quaternion(rest.basis.y.normalized(),(b-a).normalized())
    sk.set_bone_global_pose_override(bones[name],Transform3D(Basis(q)*rest.basis,a),1,true)

func transported_segment(name:String,origin:Vector3,target:Vector3,parent_pose:Basis,parent_rest:Basis,sk:Skeleton3D=null)->Basis:
    # Carry the parent's roll into the next segment. Independent shortest-arc
    # rotations can disagree by almost half a turn and collapse blended wrists.
    if sk==null:sk=skeleton
    var basis=parent_pose*parent_rest.inverse()*rests[name].basis
    basis=Basis(Quaternion(basis.y.normalized(),(target-origin).normalized()))*basis
    sk.set_bone_global_pose_override(bones[name],Transform3D(basis,origin),1,true)
    return basis

## 奶蛙 arm roll (degrees about the upper arm). V83: the view arm is now the model's real right arm (it used to be its
## left, shown mirrored - thumb on the wrong side), and -30 shows the back of the hand with the thumb inward; the old
## +65 folded the upper arm into dark creases in a punch.
var frog_roll:=-30.0
var hold_roll:=0.0   # V96: extra roll while a mode 9 item is in hand (set in update_pose from HOLD_ROLL)
var roll_test=null   # (tests only: overrides HOLD_ROLL)
const HOLD_ROLL={"maodie":-90.0,"naifrog":-90.0}   # the hand on its side, thumb up (picked from tests/hold_roll_sweep_v96.gd)
## V124 the humanoid candidate's arm: the hand is set as a whole frame (frog_human.gd solve_arm) - its fingers along
## `finger`, the back of the hand toward h_back, or the fist's tube along h_tube - and the fingers curl on their bones.
var human:=false
var h_back:=Vector3.ZERO
var h_tube:=Vector3.ZERO
const H_GRIP=Vector3(-.05,.115,0)   # the middle of the closed fist, in the hand bone's frame
## empty-handed: time, wrist, shoulder, hand direction, back of the hand, elbow pole. A straight punch - chambered,
## driven out to the crosshair with the fist turning palm-down, held, drawn back.
const H_PUNCH=[[0.0,Vector3(.34,-.37,-.56),Vector3(.52,-.66,.02),Vector3(-.25,.30,-.9),Vector3(.75,.65,0),Vector3(1,-.8,.2)],
    [.16,Vector3(.42,-.36,-.42),Vector3(.56,-.64,.14),Vector3(-.2,.25,-.9),Vector3(.8,.6,0),Vector3(1,-.6,.4)],
    [.28,Vector3(.10,-.22,-.74),Vector3(.34,-.60,-.40),Vector3(-.12,.05,-1),Vector3(.2,1,0),Vector3(1,-.7,.1)],
    [.42,Vector3(.11,-.23,-.72),Vector3(.34,-.60,-.38),Vector3(-.12,.05,-1),Vector3(.2,1,0),Vector3(1,-.7,.1)],
    [.72,Vector3(.36,-.36,-.50),Vector3(.54,-.65,.08),Vector3(-.22,.28,-.9),Vector3(.75,.65,0),Vector3(1,-.7,.3)],
    [1.0,Vector3(.34,-.37,-.56),Vector3(.52,-.66,.02),Vector3(-.25,.30,-.9),Vector3(.75,.65,0),Vector3(1,-.8,.2)]]
## Swung items: time, wrist, pitch of the fist-and-item (degrees; + tips the item back over the shoulder), yaw (+ turns
## it in toward the middle), elbow pole. The fist and the item turn together as one piece, driven by the elbow and
## shoulder, so the forearm never has to twist through the swing: up beside the head, down through the crosshair, on.
const H_CHOP=[[0.0,Vector3(.30,-.26,-.52),-12.0,0.0,Vector3(1,-.9,.1),Vector3(.50,-.42,.20)],[.18,Vector3(.42,-.02,-.36),50.0,-6.0,Vector3(1,-.1,.4),Vector3(.54,-.24,.20)],
    [.31,Vector3(.22,-.24,-.66),-46.0,14.0,Vector3(1,.1,.2),Vector3(.62,-.28,-.06)],[.55,Vector3(.12,-.42,-.62),-78.0,22.0,Vector3(1,0,.2),Vector3(.60,-.36,-.08)],[1.0,Vector3(.30,-.26,-.52),-12.0,0.0,Vector3(1,-.9,.1),Vector3(.50,-.42,.20)]]
const H_SLEDGE=[[0.0,Vector3(.30,-.26,-.52),-8.0,0.0,Vector3(1,-.9,.1),Vector3(.50,-.42,.20)],[.22,Vector3(.44,.06,-.32),62.0,-8.0,Vector3(1,0,.4),Vector3(.56,-.18,.22)],[.30,Vector3(.45,.09,-.31),68.0,-8.0,Vector3(1,0,.4),Vector3(.56,-.16,.22)],
    [.385,Vector3(.18,-.26,-.66),-50.0,12.0,Vector3(1,.1,.2),Vector3(.62,-.28,-.06)],[.60,Vector3(.06,-.48,-.62),-84.0,20.0,Vector3(1,0,.2),Vector3(.58,-.38,-.08)],[1.0,Vector3(.30,-.26,-.52),-8.0,0.0,Vector3(1,-.9,.1),Vector3(.50,-.42,.20)]]
func human_melee(k:String,t:float)->Array:
    var P:Vector3;var pitch:float;var yaw:float;var pole:Vector3;var sh:=Vector3(.50,-.42,.20)
    if k=="dagger":
        # a thrust: the blade tips forward as the fist drives straight out
        var s=sin(t*PI) if t>=0 else 0.0
        P=Vector3(.30,-.24,-.50).lerp(Vector3(.16,-.24,-.74),s);pitch=lerpf(-30.0,-62.0,s);yaw=lerpf(0.0,8.0,s);pole=Vector3(1,-.9,.1).lerp(Vector3(1,.2,.2),s);sh=Vector3(.50,-.42,.20).lerp(Vector3(.60,-.36,-.04),s)
    else:
        var row=preload("res://scripts/frog_human.gd").key(H_SLEDGE if k=="hammer" else H_CHOP,maxf(t,0.0))
        P=row[0];pitch=row[1];yaw=row[2];pole=row[3];sh=row[4]
    var turn:=Basis(Vector3.UP,deg_to_rad(yaw))*Basis(Vector3.RIGHT,deg_to_rad(pitch))
    return [P,turn*Vector3(-.15,-.05,-1).normalized(),turn*Vector3.UP,sh,pole]
func arm_h(start:Vector3,target:Vector3,finger:Vector3,sk:Skeleton3D,pole:Vector3):
    var HM=preload("res://scripts/frog_human.gd")
    var own=sk==null or sk==skeleton
    if sk==null:sk=skeleton
    var l1=rests["UpperR"].origin.distance_to(rests["ForeR"].origin);var l2=rests["ForeR"].origin.distance_to(rests["HandR"].origin)
    if start.distance_to(target)>(l1+l2)*.96:start=target+(start-target).normalized()*(l1+l2)*.93
    if pole==Vector3.ZERO:pole=Vector3(1,-.8,.25)
    var out=HM.solve_arm(sk,bones,rests,"R",start,target,pole,finger,h_back if h_back!=Vector3.ZERO else Vector3(.5,1,0),h_tube,1.0,1.0 if h_tube!=Vector3.ZERO else .7)
    HM.curl_hand(sk,bones,rests,"R",out.hand,curl if own else minf(curl,.45),grip_open,1.0)   # (the supporting hand cups, it does not clench)
    if own:
        arm_targets["R"]={"shoulder":start,"elbow":out.elbow,"wrist":out.wrist,"lengths":Vector2(l1,l2),"hand_dir":out.hand.basis.y.normalized(),"bend":out.bend,"twist":out.twist}
        elbow_point=out.elbow;paw.position=out.wrist
func arm(side:String,start:Vector3,target:Vector3,finger:Vector3,sk:Skeleton3D=null,wrist_bend:=18.0,pole:=Vector3.ZERO):
    if human:
        if side=="R":arm_h(start,target,finger,sk,pole)
        return
    var upper:Transform3D=rests["Upper"+side];var fore:Transform3D=rests["Fore"+side];var hand:Transform3D=rests["Hand"+side]
    var l1=upper.origin.distance_to(fore.origin);var l2=fore.origin.distance_to(hand.origin)
    # V69: a hold point beyond reach (rifle forestock, the far side of a big parcel) brings the shoulder in
    # along the same line, still below and behind the hand where the camera can't see it.
    if start.distance_to(target)>(l1+l2)*.96:start=target+(start-target).normalized()*(l1+l2)*.93
    var ray=target-start;var d=clampf(ray.length(),absf(l1-l2)+.01,l1+l2-.002);var forward=ray.normalized();target=start+forward*d
    if pole==Vector3.ZERO:pole=Vector3(1 if side=="R" else -1,-.8,.25)
    var bend=(pole-forward*pole.dot(forward)).normalized()
    var along=(l1*l1-l2*l2+d*d)/(2*d);var height=sqrt(maxf(0,l1*l1-along*along))
    var joint=start+forward*along+bend*height
    bone_segment("Upper"+side,start,joint,sk)
    var upper_basis=Basis(Quaternion(upper.basis.y.normalized(),(joint-start).normalized()))*upper.basis
    # Present the broad back of the hand rather than its thin side edge (奶蛙). V96: holding a Chaos Crate Brawl item
    # the hand turns on its side, thumb up (hold_roll, both characters). Roll the whole chain together, never just
    # the hand at the wrist.
    var roll=(frog_roll if actor.character_id=="naifrog" else 0.0)+hold_roll
    if roll!=0.0:
        upper_basis=Basis((joint-start).normalized(),deg_to_rad(roll))*upper_basis
        (sk if sk else skeleton).set_bone_global_pose_override(bones["Upper"+side],Transform3D(upper_basis,start),1,true)
    var fore_basis=transported_segment("Fore"+side,joint,target,upper_basis,upper.basis,sk)
    var hand_basis=fore_basis*fore.basis.inverse()*hand.basis
    var natural=hand_basis.y.normalized();var desired=finger.normalized()
    # Keep a small wrist bend, rather than holding the palm fixed in camera
    # space while the forearm swings underneath it. No scaling of the mesh.
    var angle=natural.angle_to(desired)
    var direction=natural.slerp(desired,minf(1.0,deg_to_rad(wrist_bend)/maxf(angle,.0001)))
    transported_segment("Hand"+side,target,target+direction,fore_basis,fore.basis,sk)
    if sk==null or sk==skeleton:
        arm_targets[side]={"shoulder":start,"elbow":joint,"wrist":target,"lengths":Vector2(l1,l2),"hand_dir":direction.normalized()}
        if side=="R":elbow_point=joint;paw.position=target

func mirror(v:Vector3)->Vector3:return Vector3(-v.x,v.y,v.z)
func left_arm(start:Vector3,target:Vector3,finger:Vector3,wrist_bend:float,pole:Vector3):
    ## V69: the view model only has a right arm; the left hand is a mirrored copy (left_rig, scale x -1)
    ## posed with mirrored targets, shown only for two-handed holds.
    arm("R",mirror(start),mirror(target),mirror(finger),skeleton_l,wrist_bend,mirror(pole))

func held_kind(mode:int)->String:
    ## V69: what the first-person hands are holding this frame.
    var game=actor.get_parent()
    if game.holds_rifle(actor) and actor.attack_left<=0 and game.can_aim():return "rifle"
    if mode in [9,10] and is_instance_valid(game.party):
        var k=game.party.dark.item_of(actor.pid)   # V89: the item in hand (the basketball stays the arcade's below); V109 车车爆 too
        if k!="" and k!="basketball" and k!="rifle":return "dk_"+k
    if actor.carry_kind>0:return "parcel_large" if actor.carry_kind==2 else "parcel"
    if is_instance_valid(game.attractions) and game.attractions.drinking(actor.pid):return "drink"
    if actor.holding_bomb:return "bomb"
    if is_instance_valid(game.arcade) and game.arcade.held.has(actor.pid):return "basketball"  # V79
    if mode==7 and is_instance_valid(game.party) and game.party.ice.field!=null:return "snowball"
    return ""
func hold_targets(kind:String)->Dictionary:
    ## Rig-space holds for two-handed items, per hand: wrist, finger direction, shoulder, elbow pole, wrist bend.
    ## The shoulder sets which way the forearm comes in (from outside and below), the wrist bend lets the
    ## fingers wrap the grip / run along the parcel side. One-handed items ride the right palm instead.
    if kind.begins_with("dk_"):return dark_hold(kind.substr(3))
    match kind:
        "rifle":
            var g:Transform3D=actor.get_parent().rifle_view_offset(actor)
            return {"R":{"w":g*Vector3(-.01,-.03,.25),"f":g.basis*Vector3(-.15,-.75,-.6),"s":g*Vector3(.30,-.55,.65),"pole":Vector3(1,-.6,.2),"bend":70.0},
                    "L":{"w":g*Vector3(-.05,-.10,-.36),"f":g.basis*Vector3(.45,.55,-.7),"s":g*Vector3(-.35,-.95,.55),"pole":Vector3(-1,-.7,.1),"bend":45.0}}
        "parcel","parcel_large":
            var large=kind=="parcel_large";var box:Transform3D=parcel_offset(large)
            var size=Vector3(1.15,1.05,.9) if large else Vector3(.5,.45,.45)
            var out={}
            for side in ["R","L"]:
                var s=1.0 if side=="R" else -1.0
                out[side]={"w":box*Vector3(s*(size.x*.5+.09),size.y*(.12 if large else -.12),size.z*.30),"f":Vector3(-s*.02,.06,-1),
                    "s":box*Vector3(s*(size.x*.5+.40),-size.y*.5-.40,size.z*.5+.45),"pole":Vector3(s,-.8,.3),"bend":80.0}
            return out
        "basketball":
            # V79: held out in front with both hands on its sides, ready to throw.
            var ball=Transform3D(Basis.IDENTITY,BALL_AT);var r=.45
            var out={"item":ball}
            for side in ["R","L"]:
                var s=1.0 if side=="R" else -1.0
                out[side]={"w":ball*Vector3(s*(r+.05),-.08,.10),"f":Vector3(-s*.35,.35,-1),"s":ball*Vector3(s*(r+.45),-r-.45,r+.55),"pole":Vector3(s,-.8,.3),"bend":70.0}
            return out
        "drink":
            # The bottle comes up from low right and tips toward the mouth; the hand wraps its lower half.
            var b=clampf(actor.get_parent().attractions.drink_blend(actor.pid),0,1)
            var bottle=Transform3D(Basis(Vector3.RIGHT,2.05*b).scaled(Vector3.ONE*.62),Vector3(.24,-.40,-.66).lerp(Vector3(.05,-.02,-.38),b))
            return {"item":bottle,"R":{"w":bottle*Vector3(.17,-.16,.02),"f":bottle.basis*Vector3(-.6,.8,0),"s":bottle*Vector3(.9,-1.2,.6),"pole":Vector3(1,-.7,.2),"bend":60.0}}
    return {}
const BALL_AT=Vector3(0,-.52,-1.15)  # camera space: the held basketball, low in the view
# ---------------------------------------------------------------- V95 mode 9 items in first person
## Camera space. Per moment of a swing: where the palm goes (P), which way the hand points (H: wrist -> knuckles) and
## which way the item points (A: the business end / the barrel). The arm is IK'd so the palm reaches P with a small
## wrist bend (no twisted wrists), then the item is put where the palm actually is (attach_item) - always in the hand.
const PALM_FP=.075
## V98: the 奶蛙's fist is its own hand with the fingers bent at three joints in the shader (frog_viewarm.gdshader,
## the same numbers as CURL_*); the item goes through the fist's tube, which runs along the hand bone's z (thumb side).
## The arm is rolled each frame until that axis lines up with the item's grip axis (solve_roll). GRIP: per item, the
## point of the model that sits in the fist (model space, before FP_SCALE) and how far the fist opens round it.
const GRIP={"stick":[Vector3.ZERO,.3],"hammer":[Vector3(0,-.02,0),.3],"guitar":[Vector3(0,.22,0),0.0],"dagger":[Vector3.ZERO,0.0],
    "pistol":[Vector3(0,-.085,.045),.5],"tea":[Vector3(0,.15,0),1.0],"popsicle":[Vector3(0,-.04,0),.4],"betel":[Vector3(0,-.09,0),.35],
    "c4":[Vector3(0,0,-.10),.45],"rock":[Vector3.ZERO,1.0],"bazooka":[Vector3.ZERO,0.0]}
const CURL_JOINT_Y=Vector3(.193,.24,.278)   # in the frame tilted GRIP_TILT from the hand's z (the shader's grip_tilt)
const GRIP_TILT=20.0
const CURL_DEG=Vector3(80,95,100)
const CURL_PIVOT_X=-.075
const GRIP_Z=-.055   # across the hand: the middle of the four fingers
const FIST_BEND=34.0   # V100: a near-natural wrist round a fist grip (60 hooked the hand off the forearm)
var tube_sign:=1.0   # V99: the item's top / business end comes out on the hand's +z side, the thumb side (a real grip)
var roll_gain:=1.0  # (sign of the roll that turns the hand's z one way; tests/fist_probe_v98.gd)
var arm_mats=[]   # [MeshInstance3D, ShaderMaterial, its Skeleton3D] of the 奶蛙's view arms
var curl:=0.0
var grip_open:=0.0
var solved_roll:=-90.0
func curl_bend(p:Vector2,y0:float,a:float)->Vector2:
    var d=Vector2(p.x-CURL_PIVOT_X,p.y-y0);var c=cos(a);var s=sin(a)
    return Vector2(CURL_PIVOT_X+c*d.x-s*d.y,y0+s*d.x+c*d.y)
func grip_centre(open:float)->Vector3:
    ## The fist's tube centre in the hand bone's frame: the circle through the three finger joints (palm side), bent.
    if human:return H_GRIP
    var k=1.0-.35*open;var a=Vector3(deg_to_rad(CURL_DEG.x),deg_to_rad(CURL_DEG.y),deg_to_rad(CURL_DEG.z))*k
    var p1=Vector2(CURL_PIVOT_X,CURL_JOINT_Y.x)
    var p2=curl_bend(Vector2(CURL_PIVOT_X,CURL_JOINT_Y.y),CURL_JOINT_Y.x,a.x)
    var p3=curl_bend(curl_bend(Vector2(CURL_PIVOT_X,CURL_JOINT_Y.z),CURL_JOINT_Y.y,a.y),CURL_JOINT_Y.x,a.x)
    var d=2.0*(p1.x*(p2.y-p3.y)+p2.x*(p3.y-p1.y)+p3.x*(p1.y-p2.y))
    if absf(d)<1e-6:return Vector3(CURL_PIVOT_X-.03,CURL_JOINT_Y.x+.03,GRIP_Z)
    var s1=p1.length_squared();var s2=p2.length_squared();var s3=p3.length_squared()
    var cx=(s1*(p2.y-p3.y)+s2*(p3.y-p1.y)+s3*(p1.y-p2.y))/d;var cy=(s1*(p3.x-p2.x)+s2*(p1.x-p3.x)+s3*(p2.x-p1.x))/d
    var tc=cos(deg_to_rad(GRIP_TILT));var ts=sin(deg_to_rad(GRIP_TILT));var zc=.205*ts+GRIP_Z*tc   # back out of the tilted frame
    return Vector3(cx,cy*tc+zc*ts,zc*tc-cy*ts)
func solve_roll(h:Dictionary,g:Vector3):
    ## Roll the whole arm chain (no wrist twist) until the hand's z - the fist's tube - runs along the grip axis g.
    ## Starts from last frame's answer, so it settles in a step or two.
    hold_roll=solved_roll
    for i in 4:
        arm("R",h.s,h.w,h.f.normalized()*.17,null,h.bend,h.pole)
        var bb:Basis=skeleton.get_bone_global_pose(bones["HandR"]).basis.orthonormalized()
        var gp:Vector3=g-bb.y*g.dot(bb.y)
        if gp.length()<.05:break
        gp=gp.normalized();var ang=atan2(bb.y.dot(bb.z.cross(gp)),bb.z.dot(gp))
        if absf(ang)<.005:break
        hold_roll=wrapf(hold_roll+roll_gain*rad_to_deg(ang),-180.0,180.0)
    solved_roll=hold_roll
func fist_grip(spec:Dictionary)->bool:return actor.character_id=="naifrog" and spec.k!="bazooka"
const FP_SWING=[[0.0,Vector3(.30,-.34,-.60),Vector3(-.55,.25,-.8),Vector3(-.1,.72,-.68)],[.28,Vector3(.42,-.20,-.50),Vector3(-.3,.5,-.8),Vector3(.35,.8,.5)],
    [.5,Vector3(.05,-.30,-.75),Vector3(-.7,0,-.7),Vector3(-.6,.15,-.8)],[.72,Vector3(-.15,-.45,-.62),Vector3(-.8,-.3,-.5),Vector3(-.6,-.6,-.5)],
    [1.0,Vector3(.30,-.34,-.60),Vector3(-.55,.25,-.8),Vector3(-.1,.72,-.68)]]
const FP_SCALE={"guitar":.74,"hammer":.70,"tea":.62,"stick":.76,"rock":.55,"betel":.8}
## V103: the sledgehammer is heavy: hauled up high behind the shoulder, a beat at the top, then a fast drop that lands
## as the blow does (MELEE.hammer delay / len = .376) and carries on low across the body before it is lifted back.
const FROG_HAMMER=[[0.0,Vector3(.30,-.24,-.54),Vector3(-.2,-.6,-.77),Vector3.UP,Vector3(.50,-.20,.10),FROG_POLE],
    [.22,Vector3(.50,.14,-.34),Vector3(.2,.85,-.48),Vector3.UP,Vector3(.56,.02,.24),FROG_ELBOW_UP],[.30,Vector3(.52,.20,-.32),Vector3(.28,.88,-.38),Vector3.UP,Vector3(.56,.05,.26),FROG_ELBOW_UP],
    [.385,Vector3(.12,-.28,-.66),Vector3(-.3,-.85,-.42),Vector3.UP,Vector3(.46,.04,-.10),FROG_ELBOW_UP],[.60,Vector3(-.06,-.62,-.60),Vector3(-.45,-.85,-.25),Vector3.UP,Vector3(.42,-.06,-.10),FROG_ELBOW_UP],
    [1.0,Vector3(.30,-.24,-.54),Vector3(-.2,-.6,-.77),Vector3.UP,Vector3(.50,-.20,.10),FROG_POLE]]
const CAT_HAMMER=[[0.0,Vector3(.30,-.34,-.60),Vector3(-.55,.25,-.8),Vector3(-.1,.72,-.68)],[.22,Vector3(.50,-.04,-.42),Vector3(-.2,.6,-.75),Vector3(.45,.68,.58)],
    [.30,Vector3(.52,.02,-.40),Vector3(-.15,.65,-.72),Vector3(.5,.62,.6)],[.385,Vector3(.02,-.34,-.80),Vector3(-.7,-.1,-.7),Vector3(-.55,-.1,-.82)],
    [.60,Vector3(-.24,-.60,-.60),Vector3(-.8,-.4,-.45),Vector3(-.6,-.7,-.4)],[1.0,Vector3(.30,-.34,-.60),Vector3(-.55,.25,-.8),Vector3(-.1,.72,-.68)]]
func swing_pose(t:float,k:="")->Array:
    var keys=FROG_SWING if actor.character_id=="naifrog" else FP_SWING
    if k=="hammer":keys=FROG_HAMMER if actor.character_id=="naifrog" else CAT_HAMMER
    var k0=keys[0];var k1=keys[0];var f=0.0
    if t>=0:
        for i in range(1,keys.size()):
            if t<=keys[i][0]:k0=keys[i-1];k1=keys[i];f=smoothstep(0,1,(t-k0[0])/(k1[0]-k0[0]));break
    var out=[k0[1].lerp(k1[1],f),k0[2].lerp(k1[2],f).normalized(),k0[3].lerp(k1[3],f).normalized()]
    if k0.size()>4:out.append(k0[4].lerp(k1[4],f));out.append(k0[5].lerp(k1[5],f))
    return out
## V100 奶蛙: a real chop. The shoulder is where a shoulder is (just below and right of the eye, FROG_SHOULDER), so the
## forearm comes in from the lower right and the wrist stays near neutral: raised with the item back over the shoulder,
## then down through the crosshair with the forearm driving forward and down, and on past it.
const FROG_SHOULDER=Vector3(.50,-.42,.20)
const FROG_POLE=Vector3(1,-.9,.1)
const FROG_HOLD_SHIFT=Vector3(.10,-.07,0)
const FROG_MELEE_ROLL=78.0   # the forearm doesn't turn in a chop: elbow and wrist do the work, the item follows the fist
const FROG_ELBOW_UP=Vector3(1,.45,.2)   # the elbow raised: the forearm drives down through the chop
const FROG_SWING=[[0.0,Vector3(.30,-.24,-.54),Vector3(-.2,-.6,-.77),Vector3(-.02,.95,-.3),Vector3(.50,-.20,.10),FROG_POLE],[.28,Vector3(.42,-.04,-.44),Vector3(.1,.7,-.7),Vector3(.2,.72,.66),Vector3(.50,-.14,.20),FROG_ELBOW_UP],
    [.5,Vector3(.16,-.20,-.60),Vector3(-.25,-.85,-.46),Vector3(-.2,.1,-.97),Vector3(.52,-.02,-.08),FROG_ELBOW_UP],[.72,Vector3(.06,-.34,-.58),Vector3(-.3,-.9,-.3),Vector3(-.35,-.55,-.76),Vector3(.50,-.08,-.08),FROG_ELBOW_UP],
    [1.0,Vector3(.30,-.24,-.54),Vector3(-.2,-.6,-.77),Vector3(-.02,.95,-.3),Vector3(.50,-.20,.10),FROG_POLE]]
func dark_hold(k:String)->Dictionary:
    ## The right hand's target for mode 9's item k and how the item sits in it ("attach"); attach_item finishes it.
    var dark=actor.get_parent().party.dark;var t=dark.swing_phase(actor.pid);var s=float(FP_SCALE.get(k,1.0))
    var P:Vector3;var H:Vector3;var A:Vector3;var kind="melee";var left=null;var frog_s=FROG_SHOULDER;var frog_pole=FROG_POLE
    match k:
        "pistol":
            P=Vector3(.24,-.36,-.56)+Vector3(0,.02,.06)*actor.recoil;H=Vector3(-.45,-.25,-.85);A=Vector3(0,.35*actor.recoil,-1);kind="gun"
        "bazooka":
            P=Vector3(.28,-.44,-.18)+Vector3(0,0,.06)*actor.recoil;H=Vector3(-.45,-.2,-.85);A=Vector3(0,.12*actor.recoil,-1);kind="gun";left=Vector3(0,-.13,-.45)
        "dagger":
            var stab=sin(t*PI) if t>=0 else 0.0
            P=Vector3(.28,-.36,-.58).lerp(Vector3(.12,-.30,-.92),stab);H=Vector3(-.5,.15,-.85);A=Vector3(-.08,.55,-.83).lerp(Vector3(-.02,.25,-.97),stab)
            if actor.character_id=="naifrog":   # V100: blade forward, thumb on top, the forearm driving it straight in
                P=Vector3(.30,-.21,-.52).lerp(Vector3(.14,-.20,-.80),stab);H=Vector3(-.2,-.4,-.9).lerp(Vector3(-.2,-.75,-.63),stab);frog_s=Vector3(.50,-.20,.10).lerp(Vector3(.46,-.22,.05),stab)
        "stick","guitar","hammer":
            var pose=swing_pose(t,k);P=pose[0];H=pose[1];A=pose[2]
            if pose.size()>3:frog_s=pose[3];frog_pole=pose[4]
            if k!="stick" and actor.character_id!="naifrog":P+=Vector3(.05,-.08,-.02)
            if k=="guitar":A=(A+Vector3(.6,.35,.35)).normalized()   # the body out to the right, not across the view
        _:
            # rock, c4, popsicle, betel, tea: V98 gripped in the hand (not resting on the palm); raised to the mouth
            # and tipped while used; the rock is punched forward. A = which way the item's top points.
            var u=dark.use_blend(actor.pid);P=Vector3(.26,-.40,-.58).lerp(Vector3(.05,-.20,-.36),u);H=Vector3(-.35,-.1,-.9);kind="grip"
            A=Vector3.UP
            if k=="tea":
                # gripped round its middle: higher at rest (it would run off the screen), and drunk from low on the right,
                # the arm staying out of the view
                A=Basis(Vector3.RIGHT,1.7*u)*Vector3.UP;P=Vector3(.26,-.30,-.58).lerp(Vector3(.40,-.20,-.46),u)
            elif k=="popsicle":
                A=Basis(Vector3.UP,.15 if human else .4)*Basis(Vector3.RIGHT,(.55 if human else -.7)*u)*Vector3.UP   # V124 (user): the chocolate end comes to the mouth, not the stick
                if human:P+=Vector3(.03,-.15,-.14)*u   # (lower, so the chocolate ends at the bottom middle of the view - the mouth - not off the top)
            elif k=="betel":A=Basis(Vector3.RIGHT,(.6 if human else -.35)*u)*Vector3.UP   # V124: the open top toward the mouth
            if k=="rock" and t>=0:P=P.lerp(Vector3(.0,-.28,-.92),sin(t*PI))
    if human and k in ["stick","guitar","hammer","dagger"]:
        var m=human_melee(k,t);P=m[0];H=m[1];A=m[2];frog_s=m[3];frog_pole=m[4]
    # the grip axis the fist's tube should run along: a gun's grip (its up), anything else its handle / top (A)
    var G:Vector3=A.normalized()
    if kind=="gun":
        var z=-A.normalized();var x=Vector3.UP.cross(z).normalized();G=z.cross(x)
    var spec={"k":k,"kind":kind,"a":A,"g":G,"s":s,"left":left,"open":float(GRIP.get(k,[Vector3.ZERO,0.0])[1])}
    var bend=28.0;var shoulder=Vector3(.58,-.98,.28);var pole=Vector3(1,-.8,.25)
    if fist_grip(spec):
        # the fingers wrap across the grip, which lies GRIP_TILT off square
        var tilt=deg_to_rad(GRIP_TILT);bend=FIST_BEND;pole=frog_pole
        # V101: everything held sits further to the lower right, out of the middle of the view (not while at the mouth)
        var shift:Vector3=FROG_HOLD_SHIFT*(1.0-clampf(dark.use_blend(actor.pid),0,1))
        if kind=="grip" and k!="tea":shift.y+=.09*(1.0-clampf(dark.use_blend(actor.pid),0,1))   # (these already sit low: keep them on screen)
        P+=shift;shoulder=frog_s+shift
        if kind!="melee":H=(H-G*H.dot(G)).normalized()*cos(tilt)+G*sin(tilt)
    var out={"R":{"w":P-H.normalized()*PALM_FP,"f":H.normalized()*.17,"s":shoulder,"pole":pole,"bend":bend},
        "attach":spec}
    return out
func attach_item(hold:Dictionary):
    ## After the right arm is posed: the item in the palm as it actually is; the left hand onto its second grip.
    var spec=hold.attach;var a_t=arm_targets.get("R")
    if a_t==null:return
    var hd:Vector3=a_t.hand_dir.normalized();var palm:Vector3=a_t.wrist+hd*PALM_FP;var A:Vector3=spec.a.normalized();var s=float(spec.s);var b:Basis
    var grip:Vector3=GRIP.get(spec.k,[Vector3.ZERO,0.0])[0];var at:Vector3
    if spec.kind=="gun":
        var z=-A;var x=Vector3.UP.cross(z).normalized();b=Basis(x,z.cross(x),z)
    if fist_grip(spec):
        # V98 奶蛙: through the fist - its tube centre and axis (hand bone z) from the hand as it is posed
        var hb:Transform3D=skeleton.get_bone_global_pose(bones["HandR"]);var bb:Basis=hb.basis.orthonormalized()
        var c:Vector3=hb*grip_centre(spec.open)
        if not human:bb=bb*Basis(Vector3.RIGHT,-deg_to_rad(GRIP_TILT))   # V100: the tube's own frame, diagonal across the palm
        if spec.k=="guitar":b=Basis(bb.x,bb.z,-bb.y)   # V101: the strings toward you
        elif spec.kind=="melee":b=Basis(-bb.x,bb.z,bb.y)
        elif spec.k=="c4":b=Basis(-bb.x,-bb.y,bb.z)   # held at one end, standing up out of the fist, timer to the camera
        elif spec.kind!="gun":b=Basis(bb.x,bb.z,-bb.y)   # top up out of the fist, its front to the camera
        at=c-(b*grip)*s
    elif spec.kind=="gun":
        at=palm+b.y*.06   # the hand wraps the grip below the gun's origin
    elif spec.kind=="melee":
        var x=A.cross(hd)
        if x.length()<.05:x=Vector3.RIGHT
        x=x.normalized();b=Basis(x,A,x.cross(A))   # the handle across the palm
        if spec.k=="guitar":b=Basis(-b.x,b.y,-b.z)   # V101: the strings toward you
        at=palm-(b*grip)*s
    else:
        # V98 耄耋: palm things held in the paw too (top along A, front to the camera), not resting on it
        var z:Vector3=-hd-A*(-hd).dot(A);z=z.normalized() if z.length()>.05 else Vector3.BACK
        b=Basis(A.cross(z),A,z)
        if spec.k=="c4":b=Basis(-b.x,b.z,b.y)
        at=palm-(b*grip)*s
    var item=Transform3D(b.scaled(Vector3.ONE*s),at)
    hold.item=item
    if spec.left!=null:
        var g:Vector3=item*spec.left;var lh=Vector3(.45,-.2,-.85).normalized() if spec.kind=="gun" else (b.x*-1.0).normalized()
        hold.L={"w":g-lh*PALM_FP,"f":lh*.17,"s":Vector3(-.5,-1.0,.15),"pole":Vector3(-1,-.8,.25),"bend":28.0}
func parcel_offset(large:bool)->Transform3D:
    ## Camera-space parcel placement (party_modes puts the local player's carried parcel here).
    return Transform3D(Basis.IDENTITY,Vector3(0,-.70,-1.20) if large else Vector3(0,-.40,-.82))
func hand_item_local(kind:String)->Transform3D:
    ## Rig-space transform for an item resting in the right palm (snowball, bomb), from the posed hand.
    var a=arm_targets.get("R")
    if a==null:return Transform3D.IDENTITY
    var d:Vector3=a.hand_dir;var up=Vector3.UP-d*d.dot(Vector3.UP)
    up=up.normalized() if up.length()>.01 else Vector3.UP
    var size={"snowball":.09,"bomb":.15,"drink":.0}.get(kind,.1)
    var along={"snowball":.11,"bomb":.12,"drink":.07}.get(kind,.1)*(1.25 if actor.character_id=="naifrog" else 1.0)
    var at:Vector3=a.wrist+d*along+up*size
    return Transform3D(Basis.IDENTITY,at)
var items={}
func item_node(kind:String)->Node3D:
    if items.has(kind) and is_instance_valid(items[kind]):return items[kind]
    var n:Node3D
    if kind.begins_with("dk_"):
        n=actor.get_parent().party.dark.model(kind.substr(3));rig.add_child(n);items[kind]=n;return n   # V89
    match kind:
        "bomb":
            n=Node3D.new();var body=SphereMesh.new();body.radius=.15;body.height=.30
            var m=StandardMaterial3D.new();m.albedo_color=Color("292e30");m.metallic=.7;m.roughness=.3
            part(body,m,n)
            var fuse=CylinderMesh.new();fuse.top_radius=.012;fuse.bottom_radius=.016;fuse.height=.10
            var fm=StandardMaterial3D.new();fm.albedo_color=Color("c9b48a");var f=part(fuse,fm,n);f.position=Vector3(0,.18,0);f.rotation.z=.3
            var spark=SphereMesh.new();spark.radius=.025;spark.height=.05
            var sm=StandardMaterial3D.new();sm.albedo_color=Color("ffd27a");sm.emission_enabled=true;sm.emission=Color("ff9a2a");sm.emission_energy_multiplier=3.0
            var s=part(spark,sm,n);s.position=Vector3(-.016,.235,0)
        "snowball":
            n=Node3D.new();var ball=SphereMesh.new();ball.radius=.09;ball.height=.18;ball.radial_segments=12;ball.rings=6
            var m=StandardMaterial3D.new();m.albedo_color=Color("f4f8ff");m.roughness=.9;part(ball,m,n)
        "drink":
            n=load("res://assets/models/iced_tea_v24.glb").instantiate()
            for mi in n.find_children("*","MeshInstance3D",true,false):mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        "basketball":
            n=Node3D.new();var ball=SphereMesh.new();ball.radius=.45;ball.height=.9;ball.radial_segments=24;ball.rings=12
            var m=StandardMaterial3D.new();m.albedo_color=Color("e07a2c");m.roughness=.6;part(ball,m,n)
            for rot in [0.0,PI/2]:
                var seam=TorusMesh.new();seam.inner_radius=.44;seam.outer_radius=.465
                var sm=StandardMaterial3D.new();sm.albedo_color=Color("1d1410");var s=part(seam,sm,n);s.rotation.x=rot
        "parcel","parcel_large":
            n=Node3D.new();var size=Vector3(1.15,1.05,.9) if kind=="parcel_large" else Vector3(.5,.45,.45)
            for spec in [[Vector3.ZERO,size,"b99763"],[Vector3(-.24*size.x,0,0),Vector3(.065,size.y+.013,size.z+.018),"dfc9a3"],[Vector3(.24*size.x,0,0),Vector3(.065,size.y+.013,size.z+.018),"dfc9a3"],[Vector3(0,size.y*.08,size.z*.5+.01),Vector3(size.x*.38,size.y*.25,.01),"f2e7cd"]]:
                var box=BoxMesh.new();box.size=spec[1];var m=StandardMaterial3D.new();m.albedo_color=Color(spec[2]);m.roughness=.8
                var piece=part(box,m,n);piece.position=spec[0]
    rig.add_child(n);items[kind]=n;return n
func sync_items(kind:String,first_person:bool,hold:={}):
    for k in items:
        if is_instance_valid(items[k]):items[k].visible=false
    if not first_person or kind in ["","rifle"]:return
    var n=item_node(kind);n.visible=true
    if hold.has("item"):n.transform=hold.item
    elif kind.begins_with("parcel"):
        var box:Transform3D=parcel_offset(kind=="parcel_large");n.transform=box
    else:n.transform=hand_item_local(kind)
func update_pose(local: bool,third: bool,mode: int):
    var game=actor.get_parent()
    var kind=held_kind(mode)
    rig.visible=local and not third and actor.alive and not actor.finished and (mode!=2 or actor.attack_left>0 or kind=="rifle") and game.phase=="playing" and game.death_camera_left<=0 and not game.scoped()
    if mode==10 and game.party.rally.seated(actor) and kind=="":rig.visible=false  # V108: no view arms in a car seat (V109: unless an item is in hand, out of the sunroof)
    var t=clampf(1-actor.attack_left/.38,0,1)
    var rest=Vector3(.36,-.40,-.71)
    var wind=Vector3(.46,-.33,-.56)
    var contact=Vector3(-.08,-.10,-.94)
    var follow=Vector3(-.25,-.26,-.79)
    if actor.attack_left<=0:wrist=rest
    elif t<.18:wrist=rest.lerp(wind,smoothstep(0,.18,t))
    elif t<.29:wrist=wind.lerp(contact,smoothstep(.18,.29,t))
    elif t<.53:wrist=contact.lerp(follow,smoothstep(.29,.53,t))
    else:wrist=follow.lerp(rest,smoothstep(.53,1,t))
    if actor.carry_kind>0:wrist=Vector3(.54,-.53,-1.08) if actor.carry_kind==2 else Vector3(.39,-.40,-.73)
    if actor.attack_left<=0 and actor.grounded and Vector2(actor.velocity.x,actor.velocity.z).length()>.7:
        wrist+=Vector3(sin(actor.step_time*TAU)*.009,absf(sin(actor.step_time*TAU))*.012,0)
    if actor.character_id=="maodie" and is_instance_valid(actor.laugh_pose):
        wrist+=Vector3(.025,.10,-.035)*actor.laugh_pose.cat_air
        wrist.y-=.04*actor.laugh_pose.cat_landing
    if actor.character_id=="maodie" and actor.laugh_left>0:
        wrist=Vector3(.23,-.49+sin(game.elapsed*14)*.015,-.64)
    var punch=sin(t*PI) if actor.attack_left>0 else 0.0
    var finger_r=Vector3(-.018,.025,-.17);var finger_l=Vector3(.02,.015,-.17)
    var left=Vector3(-.46,-.52,-.62)
    if actor.carry_kind>0:left=Vector3(-wrist.x,wrist.y,wrist.z)
    # V69: hands go where the item is held (both hands on the rifle and the parcel; palm under the bomb,
    # snowball and drink).
    var hold=hold_targets(kind)
    if kind in ["bomb","snowball"] and actor.attack_left<=0:
        wrist=Vector3(.30,-.44,-.62);finger_r=Vector3(-.06,.07,-.17)
    # grips only: things carried on the open palm (tea, popsicle, betel, C4) stay palm-up
    hold_roll=(float(roll_test) if roll_test!=null else float(HOLD_ROLL.get(actor.character_id,0.0))) if hold.has("attach") else 0.0
    if human:
        # V124: fingers on their own bones - a fist round a grip and when empty, a loose hand under anything carried
        var want=.3;var open_h=0.0
        if hold.has("attach"):want=1.0;open_h=float(hold.attach.open)
        elif kind=="":want=1.0
        var step=get_process_delta_time()*8.0
        curl=move_toward(curl,want,step);grip_open=move_toward(grip_open,open_h,step)
        h_tube=Vector3.ZERO;h_back=Vector3(1,.3,0) if kind in ["parcel","parcel_large","basketball"] else Vector3(.5,1,0)
        if hold.has("attach"):h_tube=hold.attach.g
        if kind=="rifle" and hold.has("R"):
            # the right hand closes round the rifle's grip like a pistol's: fist along the stock, thumb side up
            var g:Transform3D=game.rifle_view_offset(actor);var up:Vector3=g.basis.y.normalized();var along:Vector3=(g.basis*Vector3(-.22,.05,-.97)).normalized()
            hold.R.w=g*Vector3(.0,-.075,.21)-along*H_GRIP.y-along.cross(up)*H_GRIP.x;hold.R.f=along;h_tube=up
            curl=move_toward(curl,1.0,step*2.0)
    if human and not hold.has("R"):
        var k=H_PUNCH[0]
        if actor.attack_left>0:
            var row=actor.laugh_pose.human.key(H_PUNCH,t) if is_instance_valid(actor.laugh_pose) and actor.laugh_pose.human!=null else [k[1],k[2],k[3],k[4],k[5]]
            k=[t,row[0],row[1],row[2],row[3],row[4]]
        var bobbing=wrist-rest if actor.attack_left<=0 else Vector3.ZERO   # (the walk bob / carry offsets worked out above)
        h_back=k[4];arm_h(k[2]+bobbing,k[1]+bobbing,k[3],null,k[5])
    elif hold.has("R"):
        var h=hold.R
        if human:pass
        elif hold.has("attach") and fist_grip(hold.attach) and roll_test==null:
            if hold.attach.kind=="melee":hold_roll=FROG_MELEE_ROLL   # V100
            else:solve_roll(h,hold.attach.g*tube_sign)
        arm("R",h.s,h.w,h.f.normalized()*.17,null,h.bend,h.pole)
    else:arm("R",shoulder+Vector3(-.04,.02,-.50)*punch,wrist,finger_r)
    if hold.has("attach"):attach_item(hold)   # V95: mode 9 items go where the palm actually is
    arm("L",Vector3(-.54,-.96,.02),left,finger_l)
    left_rig.visible=hold.has("L")
    if hold.has("L"):
        var h=hold.L
        if human:h_tube=Vector3.ZERO;h_back=Vector3(1,.3,0) if kind in ["parcel","parcel_large","basketball"] else Vector3(.2,-1,0)   # (mirrored space: a right hand)
        left_arm(h.s,h.w,h.f.normalized()*.17,h.bend,h.pole)
    sync_items(kind,rig.visible,hold)
    if not arm_mats.is_empty():
        # V98: the 奶蛙's right hand closes into a fist round a grip and when empty (walking, punching); it stays
        # open under the basketball / parcel / bomb / snowball / drink, and on the rifle and the bazooka.
        var target=0.0;var open=0.0
        if hold.has("attach") and fist_grip(hold.attach):target=1.0;open=float(hold.attach.open)
        elif kind=="":target=1.0;open=-.3   # nothing inside: a little tighter
        var dt=get_process_delta_time()
        curl=move_toward(curl,target,dt*7.0);grip_open=move_toward(grip_open,open,dt*7.0)
        var hb:Transform3D=skeleton.get_bone_global_pose(bones["HandR"])
        for pair in arm_mats:
            var to_model:Transform3D=pair[0].global_transform.affine_inverse()*skeleton.global_transform*hb
            pair[1].set_shader_parameter("hand_to_model",Projection(to_model));pair[1].set_shader_parameter("model_to_hand",Projection(to_model.affine_inverse()))
            pair[1].set_shader_parameter("curl",curl);pair[1].set_shader_parameter("grip_open",grip_open)
    if kind=="dk_bazooka" and items.has(kind):
        # V89: the warhead sits in the launcher's mouth only while it is loaded.
        var d=game.party.dark;var id=d.held_id(actor.pid);var loaded=id>=0 and int(d.items[id].a)>0
        for w in items[kind].find_children("Warhead*","MeshInstance3D",true,false):w.visible=loaded
    var empowered=actor.buff_left>0 and actor.alive and game.phase=="playing"
    fur.visible=empowered; aura.visible=empowered and (not local or third)
    if is_instance_valid(first_fur):first_fur.visible=empowered
    if is_instance_valid(first_fur_l):first_fur_l.visible=empowered
    # Skinned raised coat follows the same limb bones; no unskinned spikes.
    aura.scale=Vector3.ONE*(1+sin(actor.step_time*7)*.045)

func sync_camera():
    if rig.visible:rig.global_transform=actor.get_parent().camera.global_transform
