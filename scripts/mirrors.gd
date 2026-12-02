extends Node3D
## V76 镜子迷宫: live planar mirrors. Each mirror panel (kit marker meta "mirror_panel") gets a quad; the few
## nearest panels facing the camera get a SubViewport whose camera is the main camera reflected in the panel's
## plane, with an off-axis frustum fitted to the panel and its near plane on the mirror (nothing behind the wall
## shows). Other panels keep the kit's plain silver. In first person your own body is drawn for the mirror
## cameras only (render layer BODY_LAYER); the first-person arms are kept out of the mirrors (ARMS_LAYER).
var game
var panels=[]  # {quad, centre, normal, right, size}
var views=[]   # {vp, cam}
var room_id=0
var live=0
const BODY_LAYER=20
const ARMS_LAYER=19
const ALL_LAYERS=0xFFFFF
const RANGE=16.0
const BUDGET=[1,2,3]          # live mirrors per graphics quality (流畅 / 标准 / 精细)
const HEIGHT_PX=[360,640,960]  # cap on a mirror picture's height; it follows the panel's size on screen
var mirror_env:Environment
var env_source:Environment

func _ready():
	game=get_parent();process_priority=100  # after the players' animate (we override the local body's visibility)
func refresh():
	if not is_instance_valid(game.room) or game.room.get_instance_id()==room_id:return
	room_id=game.room.get_instance_id()
	for p in panels:
		if is_instance_valid(p.quad):p.quad.queue_free()
	panels.clear()
	for n in game.room.find_children("*","Node3D",true,false):
		if not n.has_meta("mirror_panel"):continue
		var nv=n.get_meta("mirror_normal");var sv=n.get_meta("mirror_size")
		var normal:Vector3=(n.global_basis*Vector3(nv[0],nv[1],nv[2])).normalized();var size=Vector2(sv[0],sv[1])
		var q=MeshInstance3D.new();var qm=QuadMesh.new();qm.size=size;q.mesh=qm;add_child(q)
		q.global_transform=Transform3D(Basis.looking_at(-normal,Vector3.UP),n.global_position+normal*.015)  # QuadMesh faces +z = normal
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;q.hide()
		var m=ShaderMaterial.new();m.shader=preload("res://assets/materials/mirror_view.gdshader");q.material_override=m
		panels.append({"quad":q,"centre":n.global_position+normal*.015,"normal":normal,"right":Vector3.UP.cross(normal).normalized(),"size":size})
func view(i:int)->Dictionary:
	while views.size()<=i:
		var vp=SubViewport.new();vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;vp.msaa_3d=Viewport.MSAA_DISABLED;add_child(vp)
		var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_FRUSTUM;cam.keep_aspect=Camera3D.KEEP_HEIGHT;cam.current=true
		cam.cull_mask=ALL_LAYERS&~(1<<(ARMS_LAYER-1));vp.add_child(cam)
		views.append({"vp":vp,"cam":cam})
	return views[i]
func environment()->Environment:
	## The room's environment with a linear tonemap and no glow: the mirror picture is tonemapped once, on screen.
	var we=game.room.find_child("Environment",true,false)
	var src:Environment=we.environment if we else null
	if src!=env_source:
		env_source=src;mirror_env=src.duplicate() if src else null
		if mirror_env:mirror_env.tonemap_mode=Environment.TONE_MAPPER_LINEAR;mirror_env.tonemap_exposure=1.0;mirror_env.glow_enabled=false;mirror_env.ssr_enabled=false;mirror_env.sdfgi_enabled=false;mirror_env.volumetric_fog_enabled=false  # V119: no per-mirror GI / haze
	return mirror_env
func _process(_dt):
	refresh()
	var cam:Camera3D=game.camera;var chosen=[]
	# V89: no live mirrors in mode 9's dark (their cameras would show the room lit).
	if not panels.is_empty() and game.phase in ["playing","results"] and is_instance_valid(cam) and not game.party.dark.darkened:
		var cp=cam.global_position;var scored=[]
		for p in panels:
			var off:Vector3=cp-p.centre;var d=off.dot(p.normal)
			if d<.05:continue  # behind the mirror
			var side=maxf(0,absf(off.dot(p.right))-p.size.x/2);var up=maxf(0,absf(off.y)-p.size.y/2)
			var dist=Vector3(d,side,up).length()
			if dist>RANGE:continue
			var seen=cam.is_position_in_frustum(p.centre)
			for sx in [-.5,.5]:
				for sy in [-.5,.5]:seen=seen or cam.is_position_in_frustum(p.centre+p.right*p.size.x*sx+Vector3.UP*p.size.y*sy)
			if seen:scored.append([dist,p])
		scored.sort_custom(func(a,b):return a[0]<b[0])
		for s in scored.slice(0,BUDGET[clampi(game.graphics_quality,0,2)]):chosen.append(s[1])
	var env=environment() if not chosen.is_empty() else null
	for p in panels:p.quad.visible=false
	for i in views.size():views[i].vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for i in chosen.size():
		var p=chosen[i];var v=view(i);var mc:Camera3D=v.cam
		var cp=cam.global_position;var d=(cp-p.centre).dot(p.normal)
		# Picture height from how tall the panel looks on screen (crisp up close, cheap far away), in 64 px steps.
		var q=clampi(game.graphics_quality,0,2);var screen_h=float(get_viewport().get_visible_rect().size.y)
		var tall=screen_h*p.size.y/maxf(.1,2.0*d*tan(deg_to_rad(cam.fov)/2.0))
		var h=clampi(int(ceil(tall/64.0))*64,192,HEIGHT_PX[q]);var px=Vector2i(maxi(8,int(round(h*p.size.x/p.size.y))),h)
		if v.vp.size!=px:v.vp.size=px
		v.vp.msaa_3d=Viewport.MSAA_2X if q>0 else Viewport.MSAA_DISABLED
		mc.global_transform=Transform3D(Basis.looking_at(p.normal,Vector3.UP),cp-p.normal*2.0*d)  # looks out through the mirror
		var local=mc.global_transform.affine_inverse()*p.centre
		var near=d+.03;var k=near/d  # near plane just past the panel (its own quad is clipped), frustum scaled to it
		mc.set_frustum(p.size.y*k,Vector2(local.x,local.y)*k,near,cam.far)
		mc.environment=env
		v.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		var m:ShaderMaterial=p.quad.material_override
		m.set_shader_parameter("view",v.vp.get_texture());m.set_shader_parameter("centre",p.centre)
		m.set_shader_parameter("right",mc.global_basis.x);m.set_shader_parameter("up",mc.global_basis.y);m.set_shader_parameter("size",p.size)
		p.quad.visible=true
	live=chosen.size()
	# Your own body in the mirrors: in first person the main camera skips BODY_LAYER, the mirror cameras don't.
	var lp=game.local_player()
	if lp and is_instance_valid(lp.visual):
		for mi in lp.visual.find_children("*","VisualInstance3D",true,false):mi.layers=1<<(BODY_LAYER-1)
		if is_instance_valid(lp.feedback) and lp.feedback.rig:
			for mi in lp.feedback.rig.find_children("*","VisualInstance3D",true,false):mi.layers=1<<(ARMS_LAYER-1)
		if live>0 and not game.third_person:lp.visual.visible=lp.alive and not lp.finished
	if is_instance_valid(cam):cam.cull_mask=ALL_LAYERS&~(1<<(BODY_LAYER-1)) if live>0 and not game.third_person else ALL_LAYERS
