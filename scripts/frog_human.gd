extends RefCounted
## V124: every third-person pose of the humanoid 奶蛙 candidate (tools/frog_human_v124.py), built from its bind
## pose - none of Meshy's clips. laugh_pose.gd hands the whole skeleton to this when the rig has knees, feet and
## fingers. The rules it keeps:
##   * the torso is one rigid piece: only the Hips bone moves it (bob, lean, twist). The spine never bends, so the
##     round belly cannot crease or go flat.
##   * the feet are planted: each foot travels back at exactly the ground speed while it is down (heel strike,
##     flat, toe-off rolling over the ball of the foot), the knees and hips follow by IK.
##   * arms by IK from the real shoulders, the hand set as a whole frame (no candy-wrapper wrists: the forearm
##     takes half of any twist), fingers curled on their own bones.
## Skeleton space: +z forward, +y up. Bones named "L" are the frog's own right side (-x), as on the V30 rig.
## Hand bones: y = wrist -> knuckles, x = back of the hand, z = thumb side on the right hand ("L"), little-finger
## side on the left - so a positive turn about z always curls the fingers into the palm.
const WALK_CADENCE=2.3    # strides a second at the walking speed (4.3 units/s): short legs take quick steps
const RUN_CADENCE=2.65
const PUNCH_LEN=.38
var lp
var actor
var sk:Skeleton3D
var bones:Dictionary
var rests:Dictionary
var body:=Transform3D.IDENTITY
var phase:=0.0
var move:=0.0
var run:=0.0
var air:=0.0
var land:=0.0
var was_air:=false
var curl={"L":.25,"R":.25}
var stand={}
var heel={}
var ball={}
var pivot:=Vector3.ZERO
var hands={}   # side -> the posed hand (skeleton space), for whoever puts something in it
var probe={}   # (tests) last frame's numbers
var faces=[]   # [MeshInstance3D, {blend shape name: index}]: the body's lips and jaw, the inside of the mouth
var face_bones={}   # "EyeL" .. "LidLoR" -> [bone, its rest in skeleton space]
var head_xf:=Transform3D.IDENTITY   # the head bone this frame (skeleton space)
## The face (tools/frog_human_v124.py build_face): blend shape Laugh opens the mouth along the model's own lips. The
## pupils turn on bones Eye<side> about the eyeball's centre (never further than GAZE_MAX from the eye's own axis, so
## the whole pupil stays on the open eye); the lids are shells on LidUp<side> / LidLo<side>, hinged through the eye's
## corners: they slide over the ball for a blink every few seconds and meet in a raised arc for the laugh.
const GAZE_MAX=22.0   # degrees
const LID_UP_OPEN=114.0   # where the middle of each lid's edge sits when the eye is open (degrees round the hinge)
const LID_LO_OPEN=-84.0
var blink_in:=2.0
var blink_t:=1.0   # 0..1 through a blink; 1 = not blinking
var gaze={"L":Vector3.UP,"R":Vector3.UP}   # where each pupil points, in its eye bone's own frame (y = straight out of the eye)
var head_turn:=Basis.IDENTITY   # the head's turn from rest this frame (skeleton space)
var rng:=RandomNumberGenerator.new()
const GAZE_REACH=9.0   # world units: someone this near gets looked at
var extra_target=null   # (tests / demos: one more point for the eyes to find, world space)
var stance:=0.0   # 0..1: turned side-on behind a long gun
const PARCEL_SMALL=Vector3(0,1.50,.52)   # body space: a small parcel held to the chest
const PARCEL_LARGE=Vector3(0,2.60,.0)   # a big one rides on the head, a hand up each side (these arms cannot get round it)
const BALL=Vector3(0,1.52,.64)
## V125 seats: in a 车车爆 car (driver / passenger) or a park bumper car the frog sits - hips on the cushion, back to
## the backrest, thighs forward, shins hanging - instead of the jump pose the empty "grounded" flag used to give.
## The driver's fists close on the car's own steering wheel (they follow it as it turns, up to WHEEL_FOLLOW);
## the passenger rests its hands on its belly. A passenger standing up through the sunroof stands as usual.
const SEAT_HIP=.17        # hip joints over the cushion (the seat of the body is this thick under them)
const SEAT_BACK=.52       # hip joints in front of the backrest (the back of the body)
const DRIVER_LEAN=.22     # radians forward, over the wheel (the car wheel is placed for this: tools/rally_cars_v108.py)
const WHEEL_GRIP=70.0     # degrees either side of the top of the wheel: just above "9 and 3"
const WHEEL_FOLLOW=.5     # radians: the fists turn with the wheel this far, then it turns under them (short arms)
const PALM=Vector3(-.05,.115,0)   # the fist's grip from the wrist (dark_mode.gd PALM_TP "naifrog_h")
var sit:=0.0              # 0..1 into the seated pose
var seat:={}              # this frame's seat (seat_info), kept while easing out of it
const PUSH_LEAN=.22       # V126: radians forward behind a supermarket cart
var push:=0.0             # 0..1 into the pushing pose
var handle:={}            # the cart being pushed (seat_info role "pusher"), kept while letting go
func parcel_point(large:bool)->Vector3:
	## World position for a carried parcel (party_modes.gd).
	return sk.global_transform*(body*(PARCEL_LARGE if large else PARCEL_SMALL))
func ball_point()->Vector3:
	return body*BALL

func setup(owner):
	lp=owner;actor=owner.actor;sk=owner.skeleton;bones=owner.bones;rests=owner.rests
	for side in ["L","R"]:
		var foot:Vector3=rests["Foot"+side].origin;var toe:Vector3=rests["Toe"+side].origin
		stand[side]=foot;heel[side]=Vector3(foot.x,0,foot.z-.12);ball[side]=Vector3(toe.x,0,toe.z)
	pivot=(rests["LegL"].origin+rests["LegR"].origin)*.5
	for mi in actor.visual.find_children("*","MeshInstance3D",true,false):
		var found={}
		var i=mi.find_blend_shape_by_name("Laugh")
		if i>=0:found["Laugh"]=i
		if not found.is_empty():faces.append([mi,found])
	for side in ["L","R"]:
		for bn in ["Eye","LidUp","LidLo"]:
			var b=sk.find_bone(bn+side)
			if b>=0:face_bones[bn+side]=[b,sk.get_bone_global_rest(b)]
	rng.seed=absi(actor.pid*7919+13);blink_in=rng.randf_range(1.0,4.0)

# ------------------------------------------------------------------ shared solvers (the first-person arm uses them too)
static func two_bone(a:Vector3,b:Vector3,pole:Vector3,l1:float,l2:float)->Array:
	var ray=b-a;var d=clampf(ray.length(),absf(l1-l2)+.02,(l1+l2)*.995);var fwd=ray.normalized()
	var bend:Vector3=pole-fwd*pole.dot(fwd)
	if bend.length()<.001:bend=fwd.cross(Vector3.RIGHT)
	bend=bend.normalized()
	var along=(l1*l1-l2*l2+d*d)/(2*d);var h=sqrt(maxf(0,l1*l1-along*along))
	return [a+fwd*along+bend*h,a+fwd*d]

static func solve_arm(s:Skeleton3D,b:Dictionary,r:Dictionary,side:String,shoulder:Vector3,wrist:Vector3,pole:Vector3,hand_y:Vector3,hand_back:Vector3,tube:=Vector3.ZERO,thumb:=1.0,max_bend:=.9)->Dictionary:
	## Shoulder -> elbow -> wrist by IK; then the hand as a whole frame: y along hand_y, the back of the hand toward
	## hand_back - or, with a grip axis (tube), the fist's tube along it with the thumb at its +end. The wrist never
	## bends past max_bend, and the forearm takes half of the twist the hand asks for.
	var U:Transform3D=r["Upper"+side];var F:Transform3D=r["Fore"+side];var H:Transform3D=r["Hand"+side]
	var l1=U.origin.distance_to(F.origin);var l2=F.origin.distance_to(H.origin)
	var j=two_bone(shoulder,wrist,pole,l1,l2);var elbow:Vector3=j[0];wrist=j[1]
	var ub:Basis=Basis(Quaternion(U.basis.y.normalized(),(elbow-shoulder).normalized()))*U.basis
	var f:Vector3=(wrist-elbow).normalized()
	# the upper arm turns in the shoulder until the elbow's hinge is square to the plane the arm bends in (bound as a
	# T-pose, palms down, the hinge is the model's up axis) - so the elbow folds like an elbow, never sideways
	var u:Vector3=(elbow-shoulder).normalized();var plane:Vector3=u.cross(f)
	if plane.length()>.05:
		plane=plane.normalized();var hinge:Vector3=ub*(U.basis.inverse()*(Vector3.UP*thumb))
		hinge=(hinge-u*hinge.dot(u)).normalized()
		ub=Basis(u,atan2(u.dot(hinge.cross(plane)),hinge.dot(plane)))*ub
	var fb:Basis=ub*U.basis.inverse()*F.basis;fb=Basis(Quaternion(fb.y.normalized(),f))*fb
	var y:Vector3=hand_y.normalized()
	if tube!=Vector3.ZERO:
		var t:Vector3=tube.normalized()
		var yp:Vector3=y-t*y.dot(t);var fp:Vector3=f-t*f.dot(t)
		if yp.length()<.05:yp=fp
		if yp.length()<.05:yp=t.cross(Vector3.RIGHT)
		yp=yp.normalized()
		if fp.length()>.2:
			fp=fp.normalized();var between=yp.angle_to(fp);var over=f.angle_to(yp)-max_bend
			if over>0 and between>.001:yp=yp.slerp(fp,clampf(over/between,0,1)).normalized()
		y=yp;hand_back=y.cross(t)*thumb
	else:
		var ang=f.angle_to(y)
		if ang>max_bend:y=f.slerp(y,max_bend/ang).normalized()
	var x:Vector3=hand_back-y*hand_back.dot(y)
	if x.length()<.01:x=y.cross(Vector3.UP)
	x=x.normalized()
	var hb:=Basis(x,y,x.cross(y))
	var nb:Basis=fb*F.basis.inverse()*H.basis   # the hand if the wrist did nothing
	var q:Quaternion=(hb*nb.inverse()).get_rotation_quaternion()
	var twist=2.0*atan2(Vector3(q.x,q.y,q.z).dot(f),q.w)
	twist=wrapf(twist,-PI,PI)
	# the forearm can turn from a little past palm-down to palm-up, no further: past that the hand gives instead
	var lim=clampf(twist*thumb,deg_to_rad(-35.0),deg_to_rad(150.0))*thumb
	if absf(lim-twist)>.001:
		hb=Basis(f,lim-twist)*hb;twist=lim
	fb=Basis(f,twist*.5)*fb
	s.set_bone_global_pose_override(b["Upper"+side],Transform3D(ub,shoulder),1,true)
	s.set_bone_global_pose_override(b["Fore"+side],Transform3D(fb,elbow),1,true)
	s.set_bone_global_pose_override(b["Hand"+side],Transform3D(hb,wrist),1,true)
	return {"shoulder":shoulder,"elbow":elbow,"wrist":wrist,"hand":Transform3D(hb,wrist),"fore":f,"twist":twist,"bend":f.angle_to(y)}

const FINGER_DEG=[72.0,88.0,62.0]
static func curl_hand(s:Skeleton3D,b:Dictionary,r:Dictionary,side:String,hand:Transform3D,amount:float,open:=0.0,thumb:=1.0):
	## Fingers on their own three joints, hinged across the palm; the thumb swings under and folds over them.
	var H:Transform3D=r["Hand"+side]
	var D:Transform3D=hand*H.affine_inverse()
	var xr:Vector3=H.basis.x.normalized();var yr:Vector3=H.basis.y.normalized();var zr:Vector3=H.basis.z.normalized()
	var k=amount*(1.0-.35*open)
	for finger in ["Index","Middle","Ring","Pinky"]:
		var acc:=Transform3D.IDENTITY
		for j in 3:
			var name=finger+side+str(j+1)
			if not b.has(name):break
			var R:Transform3D=r[name]
			acc=acc*about(R.origin,Basis(zr,deg_to_rad(FINGER_DEG[j])*k))
			s.set_bone_global_pose_override(b[name],D*acc*R,1,true)
	var acc:=Transform3D.IDENTITY
	for j in 3:
		var name="Thumb"+side+str(j+1)
		if not b.has(name):break
		var R:Transform3D=r[name]
		var rot:Basis=Basis(yr,-thumb*deg_to_rad(48.0)*k)*Basis(xr,-thumb*deg_to_rad(14.0)*k) if j==0 else Basis(xr,-thumb*deg_to_rad(30.0)*k)
		acc=acc*about(R.origin,rot)
		s.set_bone_global_pose_override(b[name],D*acc*R,1,true)
static func about(p:Vector3,rot:Basis)->Transform3D:
	return Transform3D(rot,p-rot*p)

const MOUTH_OPEN=Vector3(0,1.90,.31)   # model space: the middle of the laughing mouth (statues pour water from it)
static func still(root:Node,laugh:=0.0,lean:=0.0)->Transform3D:
	## A 奶蛙 model that is not a player (menu stage, statues, the rally crowd): out of its T-pose bind into the idle
	## stance - arms hanging - or, with laugh 1, the laugh held still: leaning by `lean`, hands on the belly, mouth open,
	## eyes shut. Returns the lean (model space), for whoever needs to know where the mouth went.
	var found=root.find_children("*","Skeleton3D",true,false)
	if found.is_empty():return Transform3D.IDENTITY
	var s:Skeleton3D=found[0];var b={};var r={}
	for i in s.get_bone_count():
		b[s.get_bone_name(i)]=i;r[s.get_bone_name(i)]=s.get_bone_global_rest(i)
	if not (b.has("Hips") and b.has("LegL") and b.has("UpperL") and b.has("HandL")):return Transform3D.IDENTITY
	var body:=about((r["LegL"].origin+r["LegR"].origin)*.5,Basis(Vector3.RIGHT,lean))
	s.set_bone_global_pose_override(b["Hips"],body*r["Hips"],1,true)
	for side in ["L","R"]:
		for part in ["Leg","Shin","Foot","Toe"]:   # (the legs stay standing under the lean)
			if b.has(part+side):s.set_bone_global_pose_override(b[part+side],r[part+side],1,true)
		var sg=-1.0 if side=="L" else 1.0;var thumb=-sg
		var wrist=Vector3(sg*.80,1.12,.06).lerp(Vector3(sg*.44,1.14,.44),laugh);var pole=Vector3(sg*.3,-.2,-1.0).lerp(Vector3(sg,-.3,-.2),laugh)
		var hy=Vector3(sg*.15,-1.0,.10).lerp(Vector3(-sg*.85,-.25,.45),laugh);var hb=Vector3(sg*.8,0,.6).lerp(Vector3(sg*.45,.1,.9),laugh)
		var out=solve_arm(s,b,r,side,body*r["Upper"+side].origin,body*wrist,body.basis*pole,body.basis*hy,body.basis*hb,Vector3.ZERO,thumb,.8)
		curl_hand(s,b,r,side,out.hand,lerpf(.25,.12,laugh),0.0,thumb)
		var shut=smoothstep(.05,.55,laugh)
		if b.has("LidUp"+side):s.set_bone_global_pose_override(b["LidUp"+side],body*r["LidUp"+side]*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(lerpf(LID_UP_OPEN,11.0,shut)-LID_UP_OPEN)),Vector3.ZERO),1,true)
		if b.has("LidLo"+side):s.set_bone_global_pose_override(b["LidLo"+side],body*r["LidLo"+side]*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(lerpf(LID_LO_OPEN,9.0,shut)-LID_LO_OPEN)),Vector3.ZERO),1,true)
		if b.has("Eye"+side):s.set_bone_global_pose_override(b["Eye"+side],body*r["Eye"+side],1,true)
	for mi in root.find_children("*","MeshInstance3D",true,false):
		var i=mi.find_blend_shape_by_name("Laugh")
		if i>=0:mi.set_blend_shape_value(i,laugh)
	return body

# ------------------------------------------------------------------ legs
func stance_pose(side:String,u:float,front:float,back:float,strike:float,toe_off:float)->Dictionary:
	var a0:Vector3=stand[side];var z=lerpf(front,-back,u)   # the sole's travel: exactly the ground speed
	var pitch=0.0;var pos:Vector3=a0+Vector3(0,0,z)
	if u<.22:
		pitch=strike*(1.0-u/.22)   # heel first, toes up, rolling flat
		pos=heel[side]+Vector3(0,0,z)+Basis(Vector3.RIGHT,pitch)*(a0-heel[side])
	elif u>.5:
		pitch=toe_off*smoothstep(.5,1.0,u)   # heel rises, the ball of the foot stays down
		pos=ball[side]+Vector3(0,0,z)+Basis(Vector3.RIGHT,pitch)*(a0-ball[side])
	return {"pos":pos,"pitch":pitch}
func gait(side:String,ph:float,st:float,travel:float)->Dictionary:
	var front=travel*.46;var back=travel*.54
	var strike=deg_to_rad(lerpf(-14.0,-5.0,run));var toe_off=deg_to_rad(lerpf(32.0,46.0,run))
	if ph<st:return stance_pose(side,ph/st,front,back,strike,toe_off)
	var p1=stance_pose(side,1.0,front,back,strike,toe_off);var p0=stance_pose(side,0.0,front,back,strike,toe_off)
	var u=(ph-st)/(1.0-st)
	var pos:Vector3=p1.pos.lerp(p0.pos,smoothstep(0.0,1.0,u));pos.y+=lerpf(.07,.17,run)*sin(PI*u)
	# the foot swings through: heel still high as it leaves (higher at a run), toes up again before it lands
	var pitch=lerpf(p1.pitch,p0.pitch,smoothstep(.2,.95,u))+deg_to_rad(22.0)*run*sin(PI*clampf(u*1.7,0,1))
	return {"pos":pos,"pitch":pitch}
func leg(side:String,hip:Vector3,ankle:Vector3,pitch:float,pole:Vector3):
	var L:Transform3D=rests["Leg"+side];var S:Transform3D=rests["Shin"+side];var Ft:Transform3D=rests["Foot"+side];var T:Transform3D=rests["Toe"+side]
	var j=two_bone(hip,ankle,pole,L.origin.distance_to(S.origin),S.origin.distance_to(Ft.origin));var knee:Vector3=j[0];ankle=j[1]
	var lb:Basis=Basis(Quaternion(L.basis.y.normalized(),(knee-hip).normalized()))*L.basis
	var sb:Basis=lb*L.basis.inverse()*S.basis;sb=Basis(Quaternion(sb.y.normalized(),(ankle-knee).normalized()))*sb
	var turn:=Basis(Vector3.RIGHT,pitch)
	sk.set_bone_global_pose_override(bones["Leg"+side],Transform3D(lb,hip),1,true)
	sk.set_bone_global_pose_override(bones["Shin"+side],Transform3D(sb,knee),1,true)
	sk.set_bone_global_pose_override(bones["Foot"+side],Transform3D(turn*Ft.basis,ankle),1,true)
	# the toes stay flat on the floor while the heel lifts
	sk.set_bone_global_pose_override(bones["Toe"+side],Transform3D(Basis(Vector3.RIGHT,minf(pitch,0.0))*T.basis,ankle+turn*(T.origin-Ft.origin)),1,true)
	probe["ankle"+side]=ankle;probe["knee"+side]=knee

# ------------------------------------------------------------------ the frame
static func key(keys:Array,t:float)->Array:
	## [time, values...] rows, eased between.
	var k0=keys[0];var k1=keys[0];var f=0.0
	for i in range(1,keys.size()):
		if t<=keys[i][0]:k0=keys[i-1];k1=keys[i];f=smoothstep(0.0,1.0,(t-k0[0])/maxf(.0001,k1[0]-k0[0]));break
		k0=keys[i];k1=keys[i]
	var out=[]
	for i in range(1,k0.size()):out.append(lerp(k0[i],k1[i],f))
	return out
## The punch (left button, empty-handed): the frog's right fist. Body-space rows: time, wrist, elbow pole, torso yaw,
## forward lean, hand direction, back of the hand. Chambered at the ribs with the shoulder drawn back, driven
## straight out as the hips and shoulders turn into it (the blow lands at .28, as before), held a beat, drawn back.
const PUNCH=[[0.0,Vector3(-.80,1.12,.06),Vector3(-.3,-.2,-1),0.0,0.0,Vector3(-.15,-1,.1),Vector3(-.8,0,.6)],
	[.16,Vector3(-.60,1.34,-.10),Vector3(-.6,-.5,-.8),-.30,-.02,Vector3(.1,.1,1),Vector3(-.9,.4,0)],
	[.28,Vector3(-.36,1.56,.52),Vector3(-.8,-.6,-.2),.34,.10,Vector3(.15,0,1),Vector3(-.2,1,0)],
	[.42,Vector3(-.36,1.55,.50),Vector3(-.8,-.6,-.2),.30,.09,Vector3(.15,0,1),Vector3(-.2,1,0)],
	[.70,Vector3(-.62,1.30,.10),Vector3(-.6,-.5,-.8),.06,.02,Vector3(.0,-.4,1),Vector3(-.9,.3,.2)],
	[1.0,Vector3(-.80,1.12,.06),Vector3(-.3,-.2,-1),0.0,0.0,Vector3(-.15,-1,.1),Vector3(-.8,0,.6)]]
## the other arm in the punch: a guard that draws back as the fist goes out
const GUARD=[[0.0,Vector3(.80,1.12,.06),Vector3(.3,-.2,-1)],[.16,Vector3(.62,1.36,.30),Vector3(.7,-.6,-.3)],[.28,Vector3(.60,1.30,.02),Vector3(.6,-.4,-.8)],
	[.42,Vector3(.60,1.30,.04),Vector3(.6,-.4,-.8)],[.70,Vector3(.70,1.20,.10),Vector3(.4,-.3,-.9)],[1.0,Vector3(.80,1.12,.06),Vector3(.3,-.2,-1)]]

func seat_info(game)->Dictionary:
	## Where this frog sits, if it rides something: {"role": driver / passenger / standing, "fwd": the seat's forward
	## (world), "top": a world point on the cushion under it, "back": one on the backrest's face, "wheel": {...} for a
	## driver - c (centre), u (in its plane toward the top), side (in its plane toward the car's right), R, turn, n}.
	if game.mode==10 and is_instance_valid(game.party) and game.party.rally.active and game.party.rally.seated(actor):
		var r=game.party.rally;var car=r.car_of(actor);var role=r.role(actor)
		if not is_instance_valid(car.node):return {}
		var tilt:Node3D=car.node.get_node("Tilt");var fwd:Vector3=-tilt.global_basis.z
		var out={"role":role,"fwd":fwd}
		if role=="standing":return out
		var marker=r.model_node(car,"SeatDriver" if role=="driver" else "SeatPassenger")
		if marker==null:return {}
		var m:Transform3D=marker.get_parent().global_transform
		var cushion=r.model_node(car,"CushionDriver" if role=="driver" else "CushionPassenger")   # (tools/rally_cars_v108.py V125)
		var top:Vector3=cushion.position if cushion else marker.position+Vector3(0,.55,0)
		out.top=m*top;out.back=m*(top+Vector3(0,.5,.62))   # (the backrest's face is .62 behind the seat's centre)
		var sw=r.model_node(car,"SteeringWheel")
		if role=="driver" and sw!=null:
			var rest:Basis=sw.get_meta("rest",sw.basis)
			var turn=(rest.inverse()*sw.basis).get_euler().y   # rally_mode spins it about its own axis
			var radius=(sw.get_aabb().size.x*.5-.075) if sw is MeshInstance3D else .44   # (the ring's middle: minus the tube)
			out.wheel=wheel_frame(sw.get_parent().global_transform*Transform3D(rest,sw.position),radius,turn,fwd,tilt.global_basis.x)
		return out
	if is_instance_valid(game.attractions) and game.attractions.bumper:
		var car=game.attractions.bumper.driving(actor)
		if not car.is_empty() and is_instance_valid(car.node):
			return bumper_seat(car.node)
	if is_instance_valid(game.attractions) and game.attractions.carts:
		# V126 supermarket carts (tools/mapkit_mart_v62.py push_cart: nose +x, basket floor 1.53, child seat's face
		# x -1.33, handle along z at (-2.15, 2.2)): the rider sits on the basket floor, its back to the child seat,
		# like a passenger; the pusher walks behind with both fists on the handle
		var carts=game.attractions.carts
		var cart=carts.riding(actor);var role="passenger"
		if cart.is_empty():cart=carts.pushing(actor);role="pusher"
		if cart.is_empty() or not is_instance_valid(cart.node) or cart.dead>0:return {}
		var n:Node3D=cart.node
		if role=="passenger":return {"role":role,"fwd":n.global_basis.x,"top":n.to_global(Vector3(-.6,1.53,0)),"back":n.to_global(Vector3(-1.33,2.5,0))}
		return {"role":role,"fwd":n.global_basis.x,"bar":n.global_basis.z.normalized(),
			"grips":{"L":n.to_global(Vector3(-2.15,2.2,.40)),"R":n.to_global(Vector3(-2.15,2.2,-.40))}}   # ("L" is the frog's right: the cart's right, +z)
	return {}
static func bumper_seat(n:Node3D)->Dictionary:
	## (tools/mapkit_park_v37.py bumper_car V125: nose +x, cushion top 1.55, backrest face x -.75, ring R .44 at (.89,2.33,0))
	var w:=Transform3D(Basis(Vector3.BACK,deg_to_rad(97.4)),Vector3(.89,2.33,0))
	return {"role":"driver","fwd":n.global_basis.x,"top":n.to_global(Vector3(-.75,1.55,0)),"back":n.to_global(Vector3(-.75,1.9,0)),
		"wheel":wheel_frame(n.global_transform*w,.44,0.0,n.global_basis.x,n.global_basis.z)}
static func wheel_frame(xf:Transform3D,radius:float,turn:float,fwd:Vector3,right:Vector3)->Dictionary:
	## A steering wheel whose axis is xf's y, in world space: the in-plane direction to its top (up and away from the
	## driver) and to the car's right.
	var n:Vector3=xf.basis.y.normalized()
	if n.dot(fwd)>0:n=-n   # (n faces the driver)
	var u:Vector3=Vector3.UP+fwd.normalized();u=(u-n*u.dot(n)).normalized()
	var side:Vector3=n.cross(u).normalized()
	if side.dot(right)<0:side=-side
	return {"c":xf.origin,"n":n,"u":u,"side":side,"R":radius*xf.basis.x.length(),"turn":turn}
func grip(w:Dictionary,g:float)->Dictionary:
	## Where a fist closes on the wheel (g = +1 the car's right side), world: the rim point and the rim's direction
	## there toward the top (the thumb's end of the fist).
	var a=deg_to_rad(WHEEL_GRIP);var t=clampf(float(w.turn),-WHEEL_FOLLOW,WHEEL_FOLLOW)
	var rot:=Basis(w.n,t)
	var out:Vector3=rot*((w.u as Vector3)*cos(a)+(w.side as Vector3)*g*sin(a))
	var up:Vector3=rot*((w.u as Vector3)*sin(a)-(w.side as Vector3)*g*cos(a))
	return {"p":(w.c as Vector3)+out*float(w.R),"tube":up.normalized(),"out":out.normalized()}

func pose(dt:float,laugh:float):
	var game=actor.get_parent();var v:Node3D=actor.visual
	# (player.gd squashes and tilts the whole model for crouch / steps / hits: this rig does those with its joints)
	v.position.y=0;v.rotation.x=0;v.rotation.z=0;v.scale=Vector3.ONE*actor.body_scale()
	sk.clear_bones_global_pose_override()
	var playing=game.phase=="playing"
	var now_seat=seat_info(game) if actor.alive else {}
	var role:String=now_seat.get("role","")
	var seated=role in ["driver","passenger"]
	if seated:seat=now_seat
	sit=move_toward(sit,1.0 if seated else 0.0,dt*5.0)
	if sit<=0:seat={}
	var pushing=role=="pusher"
	if pushing:handle=now_seat
	push=move_toward(push,1.0 if pushing else 0.0,dt*6.0)
	if push<=0:handle={}
	# seated (or pushing a cart), the body faces the way the seat does whatever the camera looks at (the player
	# node turns with the look)
	var facing:Dictionary=seat if seated else (now_seat if pushing else {})
	v.rotation.y=PI+(wrapf(atan2(-facing.fwd.x,-facing.fwd.z)-actor.rotation.y,-PI,PI) if not facing.is_empty() else 0.0)
	var speed=Vector2(actor.velocity.x,actor.velocity.z).length()
	var airborne=not actor.grounded and actor.alive and playing and role==""   # (riding: no floor contact, but no jump either)
	if was_air and not airborne:land=1.0
	was_air=airborne
	air=move_toward(air,1.0 if airborne else 0.0,dt*10)
	land=move_toward(land,0.0,dt*3.0)
	var moving=(actor.grounded or role=="pusher") and speed>.7   # (the pusher is set behind the handle each frame, walking at the cart's speed)
	move=move_toward(move,1.0 if moving else 0.0,dt*7)
	run=move_toward(run,1.0 if moving and actor.sprint and speed>5.2 else 0.0,dt*5)
	var cr:float=actor.crouch_blend*(1.0-laugh)*(1.0-sit)*(0.0 if role!="" else 1.0)   # (a car seat crouches the capsule, not the frog)
	var cadence=lerpf(WALK_CADENCE,RUN_CADENCE,run)*clampf(speed/lerpf(4.3,7.0,run),.5,1.25)
	if moving:phase=fposmod(phase+dt*cadence,1.0)
	var st=lerpf(.56,.36,run)   # share of a stride each foot is down: over half walking, a flight phase running
	var travel=(speed/actor.body_scale())*st/maxf(cadence,.1)
	var e=1.0-land;var squat=sin(PI*pow(e,.5))*(1.0 if land>0 else 0.0)   # landing: the knees give, then push back up

	# held item / punch
	var hold={};var kind=""
	var dark=game.party.dark if is_instance_valid(game.party) and game.party.dark else null
	if dark and actor.alive and not actor.finished and actor.laugh_left<=0 and playing:
		kind=dark.tp_kind(actor)
		if kind!="":hold=dark.tp_pose(actor,kind)
		if kind=="hammer":hold.erase("R")   # these arms are too short to share a handle: one hand, as in first person
	var long_gun=kind in ["rifle","bazooka"]
	stance=move_toward(stance,1.0 if long_gun else 0.0,dt*5.0)
	if long_gun:
		# Two hands on a long gun: the shoulders are wider than the arms are long, so the frog stands side-on (left
		# shoulder to the target, as a rifleman does), the gun across the chest pointing where it looks. Model space.
		var aim=Vector3(0,sin(actor.pitch),cos(actor.pitch));var grip=Vector3(-.23,1.50 if kind=="rifle" else 1.54,.24)-aim*.04*actor.recoil
		hold={"model":true,"a":aim,"L":{"p":grip,"h":(aim+Vector3(.12,0,0)).normalized(),"pole":Vector3(-1,-.8,-.3)},
			"R":{"p":grip+aim*.26+Vector3(0,-.035,0),"h":Vector3(-.93,-.05,.36),"pole":Vector3(.2,-1,.3)}}
	if kind=="basketball":
		# the ball against the chest, a hand low on each side of it
		hold.L={"p":BALL+Vector3(-.31,-.08,-.08),"h":Vector3(.25,.35,.9),"pole":Vector3(-1,-.7,-.3)}
		hold.R={"p":BALL+Vector3(.31,-.08,-.08),"h":Vector3(-.25,.35,.9),"pole":Vector3(1,-.7,-.3)}
	var punch=[]
	if actor.attack_left>0 and hold.is_empty() and laugh<.05:punch=key(PUNCH,clampf(1.0-actor.attack_left/PUNCH_LEN,0,1))

	# ---- torso: one rigid piece on the hips
	var bob=lerpf(-.012+.016*cos(TAU*2.0*(phase-st*.5)),-.02-.04*cos(TAU*2.0*(phase-.18)),run)*move
	var sway=-.03*sin(TAU*phase)*move*(1.0-.5*run)
	var roll=.035*sin(TAU*phase)*move
	var yaw=-.05*cos(TAU*phase)*move-.85*stance
	var turn=.85*stance   # the head looks down the gun, over the leading shoulder
	var head_up=0.0
	var pitch=(.05+.15*run)*move+.63*cr+.14*squat
	var drop=.49*cr+.13*squat
	var back=-.10*cr
	var breath=sin(game.elapsed*1.9)
	bob+=.006*breath*(1.0-move)
	if air>0:
		pitch+=air*lerpf(-.04,.10,smoothstep(-6.0,6.0,actor.velocity.y))
	if not punch.is_empty():
		yaw+=punch[2];pitch+=punch[3]
	var laugh_pitch=0.0
	if laugh>0:
		# the laugh: thrown back with the mouth to the sky, then doubled over with the knees giving, and back - shaking throughout
		var over=smoothstep(-.3,.9,sin(game.elapsed*1.9))
		laugh_pitch=lerpf(-.20,.34,over)*laugh
		pitch+=laugh_pitch;drop+=.10*over*laugh;bob+=.014*sin(game.elapsed*15)*laugh;head_up=lerpf(.34,.20,over)*laugh
	if kind=="basketball":pitch-=.06
	if actor.carry_kind==2 and hold.is_empty():pitch*=.4   # (steady under the big parcel)
	pitch+=-.35*actor.hit_react
	pitch+=PUSH_LEAN*push   # (leaning into the cart's handle)
	var offset=Vector3(sway,bob-drop,back)
	var seat_off:=Vector3.ZERO;var seat_pitch=0.0
	if sit>0:
		# on the cushion, the back of the body against the backrest; the driver leans a little toward the wheel, the
		# passenger a little back. The laugh still rocks the body (less: there is a wheel or a dashboard in front).
		var to_sk:Transform3D=sk.global_transform.affine_inverse()
		var top:Vector3=to_sk*(seat.top as Vector3);var rest_at:Vector3=to_sk*(seat.back as Vector3)
		seat_pitch=DRIVER_LEAN if seat.role=="driver" else -.05
		seat_off=Vector3(0,top.y+SEAT_HIP,rest_at.z+SEAT_BACK)-pivot
		offset=offset.lerp(seat_off+Vector3(0,bob,0),sit)
		var rock=laugh_pitch*.6 if seat.role=="driver" else maxf(laugh_pitch*.6,0.0)   # (the passenger's back is on the backrest: it only doubles over)
		pitch=lerpf(pitch,seat_pitch+rock-.2*actor.hit_react,sit);yaw=lerpf(yaw,0.0,sit);roll=lerpf(roll,0.0,sit)
	var ankles={};var pitches={}
	for side in ["L","R"]:
		var s=-1.0 if side=="L" else 1.0
		var g=gait(side,fposmod(phase+(0.0 if side=="L" else .5),1.0),st,travel)
		var ankle:Vector3=(stand[side] as Vector3).lerp(g.pos,move);var fp=float(g.pitch)*move
		if air>0:
			# in the air: knees come up toward the top of the jump (one a little ahead of the other), toes pointed on
			# the way up, legs reaching down and a little forward for the floor on the way down
			var vy:float=actor.velocity.y;var top=1.0-clampf(absf(vy)/9.0,0,1);var falling=smoothstep(4.0,-6.0,vy)
			var tuck=(.25+.75*top)*(1.0 if side=="L" else .72)
			var hip0:Vector3=rests["Leg"+side].origin
			var a_air=Vector3(stand[side].x*.92,hip0.y-.62*(1.0-.42*tuck)+bob,lerpf(-.16,.10,falling)+(.10 if side=="L" else -.04)*tuck)
			ankle=ankle.lerp(a_air,air);fp=lerpf(fp,lerpf(.55,-.12,falling),air)
		ankle.z+=(-.13 if side=="L" else .13)*stance*(1.0-move)   # side-on: the leading foot forward, the other back
		if sit>0:
			# seated: the thigh along the cushion, the shin hanging from the knee, the foot relaxed (toes a little down)
			var hip:Vector3=frame(seat_off,0,0,seat_pitch)*rests["Leg"+side].origin
			var l1=rests["Leg"+side].origin.distance_to(rests["Shin"+side].origin);var l2=rests["Shin"+side].origin.distance_to(rests["Foot"+side].origin)
			var a_seat=Vector3(hip.x+s*.03,maxf(hip.y-l2*.96,(stand[side] as Vector3).y),hip.z+l1*.93)
			if hip.y-l2*.96<(stand[side] as Vector3).y:
				# sitting on the floor itself (a cart's basket): the legs stretched out along it, knees a little up
				var dy=hip.y-a_seat.y;a_seat.z=hip.z+sqrt(maxf(0.0,pow((l1+l2)*.9,2)-dy*dy));a_seat.x=hip.x+s*.06
			ankle=ankle.lerp(a_seat,sit);fp=lerpf(fp,.18,sit)
		ankles[side]=ankle;pitches[side]=fp
	# the hips never ask a planted leg to stretch: come down until both reach
	for i in (1 if sit>0 else 3):
		body=frame(offset,yaw,roll,pitch)
		var need=0.0
		for side in ["L","R"]:
			var hip:Vector3=body*rests["Leg"+side].origin
			var reach=(rests["Leg"+side].origin.distance_to(rests["Shin"+side].origin)+rests["Shin"+side].origin.distance_to(rests["Foot"+side].origin))*.99
			var flat=Vector2(ankles[side].x-hip.x,ankles[side].z-hip.z).length()
			if flat<reach:need=maxf(need,hip.y-(ankles[side].y+sqrt(reach*reach-flat*flat)))
		if need<=.0005:break
		offset.y-=need
	sk.set_bone_global_pose_override(bones["Hips"],body*rests["Hips"],1,true)
	# the head stays up against a forward lean (a small turn, shared by the neck and the head, so the neck skin holds)
	var lift=clampf(clampf(pitch*.42,-.08,.26)+head_up,-.08,.44)
	if (absf(lift)>.004 or absf(turn)>.004) and bones.has("Neck") and bones.has("Head"):
		var step:=Basis(body.basis.y.normalized(),turn*.5)*Basis(body.basis.x.normalized(),-lift*.5)
		var nk:Transform3D=body*rests["Neck"];var n1:=about(nk.origin,step)
		sk.set_bone_global_pose_override(bones["Neck"],n1*nk,1,true)
		var hd:Transform3D=n1*body*rests["Head"]
		head_xf=about(hd.origin,step)*hd
		sk.set_bone_global_pose_override(bones["Head"],head_xf,1,true)
		head_turn=step*step*body.basis
	else:
		head_turn=body.basis
		if rests.has("Head"):head_xf=body*rests["Head"]
	face(dt,laugh,game)
	for side in ["L","R"]:
		var s=-1.0 if side=="L" else 1.0
		var pole=Vector3(s*.22,0,1).lerp(Vector3(s*1.0,.1,.55),cr).lerp(Vector3(s*.15,.6,1),sit)   # knees forward, a little out; right out in the squat; up in a seat
		leg(side,body*rests["Leg"+side].origin,ankles[side],pitches[side],pole)

	# ---- arms. Targets are body space (they ride the torso), built up from the hang and blended by what is going on.
	for side in ["L","R"]:
		var s=-1.0 if side=="L" else 1.0;var thumb=-s   # "L" is the right hand
		var ph=TAU*phase+(PI if side=="L" else 0.0)   # opposite the leg on the same side
		var sw=cos(ph)
		var wrist=Vector3(s*.80,1.12+.006*breath,.06);var pole=Vector3(s*.3,-.2,-1.0)
		var hy=Vector3(s*.15,-1.0,.10);var hb=Vector3(s*.8,0,.6);var fist=.25;var tube=Vector3.ZERO;var open=0.0
		# walking: a loose pendulum from the shoulder, the elbow giving a little as the hand comes forward
		var walk_w=Vector3(s*(.80-.05*maxf(sw,0)),1.12+.05*maxf(sw,0)+.02*maxf(-sw,0),.06+.20*sw)
		# running: elbows held near a right angle, fists pumping from the hip to in front of the chest
		var u=(sw+1.0)*.5
		var run_w=Vector3(s*.66,1.20,-.22).lerp(Vector3(s*.52,1.44,.34),u)
		var gait_w=walk_w.lerp(run_w,run)
		wrist=wrist.lerp(gait_w,move);pole=pole.lerp(Vector3(s*.55,-.35,-.8),move*run)
		hy=hy.lerp(Vector3(s*.1,-.85,.3).lerp(Vector3(-s*.25,.45,.85).lerp(Vector3(s*.1,-.5,.6),1.0-u),run),move)
		hb=hb.lerp(Vector3(s*.9,.1,.3),move);fist=lerpf(fist,lerpf(.35,.8,run),move)
		if cr>0:
			# the squat: hands down to the floor in front of the feet
			wrist=wrist.lerp(Vector3(s*.52,.92,.42),cr);pole=pole.lerp(Vector3(s*1.0,.3,-.4),cr);hy=hy.lerp(Vector3(0,-.75,.65),cr);hb=hb.lerp(Vector3(s*.3,.6,.7),cr)
		if air>0 or squat>0:
			# thrown up and out as the jump leaves, spread for balance coming down, down and forward as the knees give
			var falling=smoothstep(4.0,-6.0,actor.velocity.y)
			var up=Vector3(s*.84,1.74,.26).lerp(Vector3(s*.98,1.66,.02),falling)
			wrist=wrist.lerp(up,air);pole=pole.lerp(Vector3(s*.6,-.6,-.5),air);hy=hy.lerp(Vector3(s*.5,.8,.2).lerp(Vector3(s*.9,.3,.1),falling),air);hb=hb.lerp(Vector3(0,.2,-1).lerp(Vector3(0,1,-.2),falling),air);fist=lerpf(fist,.1,air)
			wrist=wrist.lerp(Vector3(s*.72,1.04,.30),squat*.8);hy=hy.lerp(Vector3(0,-.8,.6),squat*.8)
		if sit>0:
			var wheel:Dictionary=seat.get("wheel",{})
			if seat.role=="driver" and not wheel.is_empty():
				# both fists closed on the rim a little above 9 and 3, thumbs toward the top, knuckles over the far side
				var g=grip(wheel,-s)   # ("L" is the frog's right hand: the car's right side)
				var to_b:Transform3D=(sk.global_transform*body).affine_inverse()
				var tb:Vector3=(to_b.basis*(g.tube as Vector3)).normalized()
				var hw:Vector3=(to_b.basis*(-(wheel.n as Vector3)*.8-(g.out as Vector3)*.45)).normalized()
				hw=(hw-tb*hw.dot(tb)).normalized()
				var palm:Vector3=PALM
				var w_seat:Vector3=to_b*(g.p as Vector3)-hw*palm.y-hw.cross(tb)*thumb*palm.x
				wrist=wrist.lerp(w_seat,sit);pole=pole.lerp(Vector3(s*.8,-1,-.25),sit);hy=hy.lerp(hw,sit);fist=lerpf(fist,1.0,sit)
				if sit>.3:tube=tb
			else:
				# the passenger: hands resting on the round of the belly, low down
				wrist=wrist.lerp(Vector3(s*.50,1.00,.40),sit);pole=pole.lerp(Vector3(s,-.4,-.3),sit);hy=hy.lerp(Vector3(-s*.45,-.65,.6),sit);hb=hb.lerp(Vector3(s*.55,.2,.8),sit);fist=lerpf(fist,.2,sit)
		if push>0 and not handle.is_empty():
			# V126 pushing a cart: both fists over the handle, thumbs toward each other, elbows out and down
			var to_b:Transform3D=(sk.global_transform*body).affine_inverse()
			var bar:Vector3=handle.bar;var fwd:Vector3=handle.fwd
			var tb:Vector3=(to_b.basis*(-bar if side=="L" else bar)).normalized()   # (inward along the bar)
			var hw:Vector3=(to_b.basis*(fwd.normalized()*.9-Vector3.UP*.3)).normalized()
			hw=(hw-tb*hw.dot(tb)).normalized()
			var palm:Vector3=PALM
			var w_push:Vector3=to_b*(handle.grips[side] as Vector3)-hw*palm.y-hw.cross(tb)*thumb*palm.x
			wrist=wrist.lerp(w_push,push);pole=pole.lerp(Vector3(s*.9,-1,-.2),push);hy=hy.lerp(hw,push);fist=lerpf(fist,1.0,push)
			if push>.3:tube=tb
		if laugh>0:
			# hands on the belly, rocking back
			var lw=Vector3(s*(.44+.01*sin(game.elapsed*2.1)),1.14+.012*sin(game.elapsed*14+s*.3),.44)
			wrist=wrist.lerp(lw,laugh);pole=pole.lerp(Vector3(s,-.3,-.2),laugh);hy=hy.lerp(Vector3(-s*.85,-.25,.45),laugh);hb=hb.lerp(Vector3(s*.45,.1,.9),laugh);fist=lerpf(fist,.12,laugh)
		if not punch.is_empty():
			if side=="L":
				wrist=punch[0];pole=punch[1];hy=punch[4];hb=punch[5];fist=1.0
			else:
				var g=key(GUARD,clampf(1.0-actor.attack_left/PUNCH_LEN,0,1))
				wrist=wrist.lerp(g[0],.9);pole=g[1];hy=hy.lerp(Vector3(-.1,.6,.75),.8);fist=.9
		if actor.carry_kind>0 and laugh<.05 and hold.is_empty():
			if actor.carry_kind==2:   # the big parcel on the head: arms straight up, a palm flat on each side of it
				wrist=Vector3(s*.44,2.11,0);pole=Vector3(s*.3,0,1);hy=Vector3(0,1,0);hb=Vector3(s,0,0);fist=.08
			else:   # the small one held to the chest by its sides
				wrist=PARCEL_SMALL+Vector3(s*.22,-.03,-.11);pole=Vector3(s,-.6,-.2);hy=Vector3(-s*.15,.12,1);hb=Vector3(s,0,0);fist=.12
		if side=="R" and is_instance_valid(game.attractions) and game.attractions.drinking(actor.pid) and laugh<.05:
			var b=game.attractions.drink_blend(actor.pid)
			wrist=wrist.lerp(Vector3(.22,1.74,.40),b);pole=pole.lerp(Vector3(1,-.5,.1),b);hy=hy.lerp(Vector3(-.5,.6,.5),b);fist=lerpf(fist,.7,b)
		if hold.has(side):
			var t=hold[side];var palm:Vector3=dark.palm_of(actor)
			hy=(t.h as Vector3).normalized();pole=t.pole;open=float(preload("res://scripts/cat_feedback.gd").GRIP.get(kind,[Vector3.ZERO,0.0])[1])
			var a:Vector3=(hold.a as Vector3).normalized()
			if kind=="basketball":
				hb=Vector3(s,0,-.2);fist=.12
			else:
				tube=a
				if kind in ["pistol","rifle","bazooka"]:
					var gz=-a;var gx=Vector3.UP.cross(gz).normalized();tube=gz.cross(gx)   # a gun's grip runs along its up
					if side=="R":tube=Vector3.ZERO;hb=Vector3(0,-1,0);fist=.45   # the other hand cups it from below
				if tube!=Vector3.ZERO:
					fist=1.0;hy=(hy-tube*hy.dot(tube)).normalized()
			wrist=(t.p as Vector3)-hy*palm.y
			if tube!=Vector3.ZERO:wrist-=hy.cross(tube)*thumb*palm.x   # the grip sits in the palm, not on the wrist line
		curl[side]=move_toward(curl[side],fist,dt*9.0)
		var ride:Transform3D=Transform3D.IDENTITY if hold.get("model",false) and hold.has(side) else body   # (long guns are aimed in model space)
		var out=solve_arm(sk,bones,rests,side,body*rests["Upper"+side].origin,ride*wrist,ride.basis*pole,ride.basis*hy,ride.basis*hb,ride.basis*tube,thumb,1.0 if tube!=Vector3.ZERO else .8)
		curl_hand(sk,bones,rests,side,out.hand,curl[side],open,thumb)
		hands[side]=out;probe["miss"+side]=(out.wrist as Vector3).distance_to(ride*wrist)   # (tests: how far short of its target the hand fell)
	if dark:dark.tp_attach(actor,sk,bones)

func face(dt:float,laugh:float,game):
	for f in faces:f[0].set_blend_shape_value(f[1]["Laugh"],laugh)
	if face_bones.is_empty() or not rests.has("Head"):return
	# a blink every few seconds (now and then two together), a quick close and a slightly slower open
	blink_in-=dt
	if blink_in<=0 and blink_t>=1.0:
		blink_t=0.0;blink_in=rng.randf_range(2.2,5.5) if rng.randf()>.18 else .32
	if blink_t<1.0:blink_t=minf(1.0,blink_t+dt/.19)
	var squeeze=smoothstep(.05,.55,laugh)
	var shut=maxf(squeeze,(smoothstep(0.0,.35,blink_t) if blink_t<.35 else 1.0-smoothstep(.45,1.0,blink_t)) if blink_t<1.0 else 0.0)
	var meet=lerpf(-12.0,10.0,squeeze)   # where the lids meet: low for a blink (the upper lid does the work), a raised arc for the laugh
	var on_head:Transform3D=head_xf*rests["Head"].affine_inverse()
	for side in ["L","R"]:
		if face_bones.has("LidUp"+side):
			var e=face_bones["LidUp"+side]
			sk.set_bone_global_pose_override(e[0],on_head*e[1]*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(lerpf(LID_UP_OPEN,meet+1.0,shut)-LID_UP_OPEN)),Vector3.ZERO),1,true)
		if face_bones.has("LidLo"+side):
			var e=face_bones["LidLo"+side]
			sk.set_bone_global_pose_override(e[0],on_head*e[1]*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(lerpf(LID_LO_OPEN,meet-1.0,shut)-LID_LO_OPEN)),Vector3.ZERO),1,true)
	# the eyes: turned to the nearest other player (or the viewer) within reach; otherwise a slow idle drift
	var target=null
	if actor.alive and laugh<.3:
		var eye:Vector3=sk.global_transform*(head_xf.origin);var best=GAZE_REACH
		# Whom it looks at is worked out on each player's own machine and is never sent over the network, on purpose:
		# on YOUR screen another player's frog looks at YOU when you come near, and at nobody when you are far - so two
		# players can see the same frog looking two different ways. Your own frog looks at whoever is nearest to it.
		var spots=[]
		if actor.pid==game.local_id():
			for q in game.players.values():
				if q!=actor and q.alive and not q.finished:spots.append(q.global_position+Vector3.UP*q.eye_height())
		else:
			var me=game.local_player()
			if me!=null and is_instance_valid(me) and me.alive and not me.finished:spots.append(me.global_position+Vector3.UP*me.eye_height())
			elif is_instance_valid(game.camera):spots.append(game.camera.global_position)   # (watching as a spectator)
		if extra_target!=null:spots.append(extra_target)
		for spot in spots:
			var d=eye.distance_to(spot)
			if d<best and d>.05:
				var local:Vector3=head_turn.inverse()*(sk.global_transform.basis.orthonormalized().inverse()*(spot-eye))
				if local.z>-.35*d:best=d;target=spot   # (not someone behind its head)
	var drift:Vector3=head_xf.basis*Vector3(sin(game.elapsed*.61+actor.pid)*.16,sin(game.elapsed*.43+actor.pid*2.0)*.09,0)
	# Both eyes make the SAME turn (so they always move together, on the same path): one rotation, worked out for the head
	# as a whole - from "straight ahead" toward the target, no further than the pupils may go. Someone in front of the
	# face also draws both pupils in toward the nose by the same amount, which is what reads as being looked at.
	var together:=Quaternion.IDENTITY;var converge:=0.0
	var head_up:Vector3=on_head.basis.y.normalized();var head_fwd:Vector3=on_head.basis.z.normalized();var head_right:Vector3=on_head.basis.x.normalized()
	if target!=null and face_bones.has("EyeL") and face_bones.has("EyeR"):
		var between:Vector3=((on_head*face_bones["EyeL"][1]).origin+(on_head*face_bones["EyeR"][1]).origin)*.5
		var to:Vector3=(sk.global_transform.affine_inverse()*(target as Vector3)-between).normalized()
		var off_axis=head_fwd.angle_to(to)
		var ahead=1.0-smoothstep(deg_to_rad(15.0),deg_to_rad(65.0),off_axis)
		converge=deg_to_rad(GAZE_MAX)*.5*ahead
		var axis:Vector3=head_fwd.cross(to)
		if axis.length()>.0005:together=Quaternion(axis.normalized(),minf(off_axis,deg_to_rad(GAZE_MAX)-converge))
	for side in ["L","R"]:
		if not face_bones.has("Eye"+side):continue
		var e=face_bones["Eye"+side]
		var at_rest:Transform3D=on_head*e[1]
		var out_axis:Vector3=at_rest.basis.y.normalized()
		var want:Vector3=(at_rest.basis.inverse()*(out_axis+drift)).normalized()
		if target!=null:
			var inward:=Quaternion(head_up,-signf(out_axis.dot(head_right))*converge)
			want=(at_rest.basis.inverse()*(inward*(together*out_axis))).normalized()
		var off=Vector3.UP.angle_to(want)
		if off>deg_to_rad(GAZE_MAX):want=Vector3.UP.slerp(want,deg_to_rad(GAZE_MAX)/off).normalized()
		gaze[side]=(gaze[side] as Vector3).slerp(want,minf(1.0,dt*9.0)).normalized()
		var turn_q:=Quaternion(Vector3.UP,gaze[side]) if Vector3.UP.angle_to(gaze[side])>.0005 else Quaternion.IDENTITY
		sk.set_bone_global_pose_override(e[0],at_rest*Transform3D(Basis(turn_q),Vector3.ZERO),1,true)
func frame(offset:Vector3,yaw:float,roll:float,pitch:float)->Transform3D:
	var rot:=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	return Transform3D(rot,pivot+offset-rot*pivot)
