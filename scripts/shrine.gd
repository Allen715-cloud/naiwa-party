extends Node3D
## V58 木头人 on its own map (彼岸参道). Owned by party_modes.gd as party.shrine.
## Atmosphere tied to the guardian: a huge eye in the northern sky opens when the guardian turns and
## glares while it watches; tentacles rise out of the black pools beside the hall and sink again when it
## looks away (decoration only - they touch no one); the mist reddens with the eye. Ghost fires drift
## over the approach and paper money falls. Gameplay: wading in the shallows is slow.
const WADE=.55
var game
var active=false
var root_fx:Node3D
var eye_ball:Node3D
var eye_lid:MeshInstance3D
var iris_mat:StandardMaterial3D
var eye_light:OmniLight3D
var eye_open=0.0
var rise=0.0
var tentacles=[]
var fires=[]
var shallows:Node3D
var waters=[]  # V60: every wading water on the map (river shallows, sunken pools)
var steam_fx:Node3D
var env:Environment
var fog_base=Color()
var mats={}

func setup(owner_game):game=owner_game
func mat(key:String,color:Color,glow:=0.0,rough:=.5)->StandardMaterial3D:
	if mats.has(key):return mats[key]
	var m=StandardMaterial3D.new();m.albedo_color=color;m.roughness=rough
	if glow>0:m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=glow
	mats[key]=m;return m
func sphere(parent:Node3D,pos:Vector3,size:Vector3,m:Material)->MeshInstance3D:
	var n=MeshInstance3D.new();var s=SphereMesh.new();s.radius=.5;s.height=1;s.radial_segments=24;s.rings=12;n.mesh=s;n.position=pos;n.scale=size;n.material_override=m;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(n);return n
func map_changed(room:Node3D):
	if is_instance_valid(root_fx):root_fx.free()
	tentacles.clear();fires.clear();eye_open=0.0;rise=0.0;waters.clear()
	if is_instance_valid(steam_fx):steam_fx.free()
	steam_fx=Node3D.new();steam_fx.name="SteamFx";add_child(steam_fx)
	for n in room.find_children("*","Node3D",true,false):
		if n.has_meta("shallows"):waters.append(n)
		# V60: steam over hot water and from sauna stoves (markers SteamVent*).
		if n.has_meta("steam"):add_steam(n.global_position,n.get_meta("pool_half_size"))
		if str(n.name).begins_with("SteamVent"):add_steam(n.global_position,Vector2(1.6,1.6))
	active=room.get_meta("redlight_style","")=="shrine"
	if not active:return
	shallows=room.find_child("Shallows",true,false)
	var we=room.get_node_or_null("Lighting/Environment");env=we.environment if we else null
	if env:fog_base=env.fog_light_color
	root_fx=Node3D.new();root_fx.name="ShrineFx";add_child(root_fx)
	var hs:Vector2=room.get_meta("half_size",Vector2(24,44))
	build_eye(Vector3(0,30,-hs.y+.7))
	var pool=[Vector3(-15,0,-35.5),Vector3(-20.5,0,-40.5),Vector3(-18.5,0,-31.8),Vector3(15,0,-35.5),Vector3(20.5,0,-40.5),Vector3(18.5,0,-31.8)]
	for i in pool.size():build_tentacle(pool[i],i)
	var r=RandomNumberGenerator.new();r.seed=58
	for i in 12:
		var home=Vector3(r.randf_range(-20,20),r.randf_range(2.2,4.4),r.randf_range(-20,36))
		var f=sphere(root_fx,home,Vector3.ONE*.42,mat("fire",Color("62ffd9"),3.2))
		sphere(f,Vector3.ZERO,Vector3.ONE*1.9,mat("fire_halo",Color(.38,1,.85,.12),1.0)).material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		if i%3==0:
			var l=OmniLight3D.new();l.light_color=Color("62ffd9");l.light_energy=.7;l.omni_range=7;f.add_child(l)
		fires.append({"node":f,"home":home,"phase":r.randf()*TAU})
	var money=CPUParticles3D.new();money.name="PaperMoney";money.amount=70;money.lifetime=16;money.preprocess=16;money.local_coords=false
	money.position=Vector3(0,17,6);money.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;money.emission_box_extents=Vector3(21,1,36)
	money.direction=Vector3(.2,-1,0);money.spread=25;money.initial_velocity_min=.3;money.initial_velocity_max=.8;money.gravity=Vector3(0,-.9,0)
	money.angular_velocity_min=-90;money.angular_velocity_max=90;money.angle_max=360;money.particle_flag_rotate_y=false
	var q=QuadMesh.new();q.size=Vector2(.36,.36);money.mesh=q
	var pm=StandardMaterial3D.new();pm.albedo_color=Color("e8dfc6");pm.cull_mode=BaseMaterial3D.CULL_DISABLED;pm.roughness=.9;money.material_override=pm
	root_fx.add_child(money)
func add_steam(at:Vector3,half:Vector2):
	var p=CPUParticles3D.new();p.amount=int(clampf(half.x*half.y*2.4,30,90));p.lifetime=5.0;p.preprocess=5.0;p.local_coords=false;p.position=at+Vector3.UP*.2
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;p.emission_box_extents=Vector3(half.x,.1,half.y);p.direction=Vector3.UP;p.spread=12
	p.initial_velocity_min=.5;p.initial_velocity_max=1.1;p.gravity=Vector3(0,.12,0);p.scale_amount_min=2.8;p.scale_amount_max=5.5
	var curve=Curve.new();curve.add_point(Vector2(0,.4));curve.add_point(Vector2(.5,1));curve.add_point(Vector2(1,1.4));p.scale_amount_curve=curve
	var ramp=Gradient.new();ramp.set_color(0,Color(1,1,1,0));ramp.add_point(.35,Color(1,1,1,.07));ramp.set_color(1,Color(1,1,1,0));p.color_ramp=ramp
	var q=QuadMesh.new();q.size=Vector2(1.6,1.6);p.mesh=q
	var m=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.vertex_color_use_as_albedo=true;m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES;m.albedo_color=Color(.95,.95,.92,.22);m.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	var g=GradientTexture2D.new();var gg=Gradient.new();gg.set_color(0,Color(1,1,1,1));gg.set_color(1,Color(1,1,1,0));g.gradient=gg;g.fill=GradientTexture2D.FILL_RADIAL;g.fill_from=Vector2(.5,.5);g.fill_to=Vector2(1,.5);m.albedo_texture=g
	p.material_override=m;p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;steam_fx.add_child(p)
func build_eye(at:Vector3):
	var eye=Node3D.new();eye.name="SkyEye";eye.position=at;root_fx.add_child(eye)
	sphere(eye,Vector3(0,0,-.6),Vector3(17,8.6,1.2),mat("socket",Color("170810"),0.0,.8))
	eye_lid=MeshInstance3D.new();var lb=BoxMesh.new();lb.size=Vector3(14,.25,.2);eye_lid.mesh=lb;eye_lid.position=Vector3(0,0,.1);eye_lid.material_override=mat("lid",Color("6b1220"),1.2);eye.add_child(eye_lid)
	eye_ball=Node3D.new();eye_ball.name="Ball";eye.add_child(eye_ball)
	sphere(eye_ball,Vector3.ZERO,Vector3(14,7,1.3),mat("sclera",Color("d8c3a6"),.55,.4))
	for k in 6:
		var v=MeshInstance3D.new();var vb=BoxMesh.new();vb.size=Vector3(3.2,.08,.05);v.mesh=vb;v.material_override=mat("vein",Color("9a1620"),.6)
		var side=-1.0 if k<3 else 1.0;v.position=Vector3(side*(4.6+(k%3)*.5),(k%3-1)*1.4,.66);v.rotation.z=side*(k%3-1)*.35;eye_ball.add_child(v)
	iris_mat=mat("iris",Color("ff3a22"),2.6,.3)
	sphere(eye_ball,Vector3(0,0,.42),Vector3(5.6,5.6,1.0),iris_mat)
	var pupil=MeshInstance3D.new();var pb=BoxMesh.new();pb.size=Vector3(.9,4.6,.3);pupil.mesh=pb;pupil.position=Vector3(0,0,.95);pupil.material_override=mat("pupil",Color("050203"),0.0,.2);eye_ball.add_child(pupil)
	eye_light=OmniLight3D.new();eye_light.position=at+Vector3(0,-2,6);eye_light.light_color=Color("ff3a22");eye_light.omni_range=80;eye_light.omni_attenuation=.6;eye_light.light_energy=0;root_fx.add_child(eye_light)
func build_tentacle(base:Vector3,i:int):
	var root=Node3D.new();root.position=base+Vector3.DOWN*22;root.rotation.y=i*1.3;root_fx.add_child(root)
	var segs=[];var parent=root;var radius=1.15
	for k in 12:
		var pivot=Node3D.new();pivot.position=Vector3(0,1.6 if k>0 else 0,0);parent.add_child(pivot)
		var m=MeshInstance3D.new();var c=CylinderMesh.new();c.bottom_radius=radius;c.top_radius=radius*.86;c.height=1.7;c.radial_segments=12;m.mesh=c;m.position.y=.8;m.material_override=mat("tentacle",Color("2a1834"),.0,.28);m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;pivot.add_child(m)
		sphere(pivot,Vector3(0,.8,radius*.82),Vector3(radius*.55,radius*.55,radius*.25),mat("sucker",Color("b78aa6"),.25,.4))
		segs.append(pivot);parent=pivot;radius*=.86
	tentacles.append({"root":root,"segs":segs,"base":base,"phase":i*1.7})
func wade(p):
	## Host, before each move: walking in shallow water (river or pool) is slow; a swirl pool's current
	## carries you round its centre.
	for w in waters:
		if not is_instance_valid(w):continue
		var hs:Vector2=w.get_meta("pool_half_size");var l=w.to_local(p.position)
		if absf(l.x)<hs.x+.3 and absf(l.z)<hs.y+.3 and l.y<-.12 and l.y>-float(w.get_meta("pool_depth",1.0))-.6:
			p.velocity.x*=WADE;p.velocity.z*=WADE
			var swirl=float(w.get_meta("swirl",0.0))
			if swirl>0 and Vector2(l.x,l.z).length()>.4:
				var tangent=w.global_basis*Vector3(-l.z,0,l.x).normalized();p.velocity.x+=tangent.x*swirl;p.velocity.z+=tangent.z*swirl
			return
func in_water(p)->bool:
	if not active or not is_instance_valid(shallows):return false
	var hs:Vector2=shallows.get_meta("pool_half_size");var l=shallows.to_local(p.position)
	return absf(l.z)<hs.y and l.y<-.12
func _process(dt:float):
	if not active or not is_instance_valid(root_fx):return
	var playing=game.mode==0 and game.phase in ["playing","loading","results"]
	var target=0.0
	if playing and game.phase=="playing":target=[0.0,.45,1.0][game.light_state]
	eye_open=move_toward(eye_open,target,dt*(5.0 if target>eye_open else 2.5))
	eye_ball.scale=Vector3(1,maxf(eye_open,.02),1);eye_ball.visible=eye_open>.03;eye_lid.visible=eye_open<.3
	var look=Vector3(sin(game.elapsed*.7)*.8,cos(game.elapsed*.5)*.4,0)
	if eye_ball.get_child_count()>7:eye_ball.get_child(7).position=Vector3(look.x,look.y,.42);eye_ball.get_child(8).position=Vector3(look.x,look.y,.95)
	iris_mat.emission_energy_multiplier=1.6+eye_open*2.6+sin(game.elapsed*9.0)*.3*eye_open
	eye_light.light_energy=eye_open*1.6
	if env:env.fog_light_color=fog_base.lerp(Color("6a1418"),eye_open*.7)
	rise=move_toward(rise,1.0 if target>0 else 0.0,dt*(.9 if target>0 else .45))
	var e=smoothstep(0,1,rise)
	for t in tentacles:
		t.root.visible=e>.01
		t.root.position=t.base+Vector3.DOWN*lerpf(22.0,1.5,e)
		for k in t.segs.size():
			var s:Node3D=t.segs[k];var w=float(k)/t.segs.size()
			s.rotation.z=sin(game.elapsed*1.1+k*.45+t.phase)*.16+w*.07*sin(game.elapsed*.4+t.phase)
			s.rotation.x=cos(game.elapsed*.9+k*.5+t.phase)*.11-.03*w
	for f in fires:
		var ph=f.phase+game.elapsed
		f.node.position=f.home+Vector3(sin(ph*.37)*1.6,sin(ph*1.3)*.35,cos(ph*.29)*1.6)
		f.node.scale=Vector3.ONE*(.42*(1+sin(ph*5.0)*.12))
