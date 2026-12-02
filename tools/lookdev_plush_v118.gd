extends "res://tools/lookdev_depot_v117.gd"
## V118 style test (not shipped): the depot in the "plush toy" direction, same cameras as the V117 realistic sample.
## Run windowed: Godot --path HaqiParty -s res://tools/lookdev_plush_v118.gd
## Writes res://captures/lookdev_v117/plush_<shot>.png (+ plush_swatches)
## Rules: soft bright daylight, soft shadows, colour bleed, clean saturated toy colours,
## lacquered plastic / felt / kraft paper, no grime, no puddles, tilt-shift depth of field.
const PLUSH={
	"V33_depot_floor":[.62,0.0,.05,.08,.02,0,0,{"albedo":Color(.82,.78,.71),"macro_scale":.01,"vcol":.3}],
	"V33_concrete":[.7,0.0,.05,.05,.03,0,0,{"albedo":Color(.80,.76,.71),"vcol":.3}],
	"V33_corrugated":[.5,0.0,.04,.05,.0,0,0,{"corrugate":.12,"corrugate_period":1.6,"no_tex":true,"albedo":Color(.60,.77,.90),"coat":.3,"vcol":.4}],
	"V33_iron":[.48,0.0,.04,.05,.02,0,0,{"albedo":Color(.24,.33,.56),"coat":.45,"vcol":.4}],
	"V33_steel":[.5,0.0,.04,.05,.02,0,0,{"albedo":Color(.82,.84,.87),"coat":.45,"vcol":.4}],
	"V33_yellow":[.5,0.0,.04,.05,.02,0,0,{"albedo":Color(1.0,.76,.20),"coat":.28,"vcol":.4}],
	"V33_paint_white":[.5,0.0,.03,.05,.02,0,0,{"albedo":Color(.97,.94,.88),"coat":.35,"vcol":.4}],
	"V33_paint_blue":[.5,0.0,.04,.05,.02,0,0,{"albedo":Color(.30,.56,.96),"coat":.28,"vcol":.4}],
	"V33_paint_red":[.5,0.0,.04,.05,.02,0,0,{"albedo":Color(.96,.36,.30),"coat":.28,"vcol":.4}],
	"V33_black":[.55,0.0,.03,.05,.02,0,0,{"albedo":Color(.25,.25,.30),"vcol":.4}],
	"V33_cardboard":[.88,0.0,.06,.05,.02,0,0,{"no_tex":true,"albedo":Color(.88,.65,.42),"soft_rim":.25,"vcol":.3}],
	"V33_rubber":[.8,0.0,.03,.03,.02,0,0,{"albedo":Color(.30,.30,.35),"soft_rim":.3,"vcol":.4}],
	"V33_wood":[.62,0.0,.08,.05,.03,0,0,{"albedo":Color(.95,.72,.48),"coat":.2,"vcol":.4}],
	"V33_oak":[.6,0.0,.08,.05,.03,0,0,{"albedo":Color(.92,.70,.46),"coat":.2,"vcol":.4}],
	"V33_mustard":[.5,0.0,.04,.05,.02,0,0,{"albedo":Color(.98,.72,.30),"coat":.4,"vcol":.4}],
	"V33_orange":[.5,0.0,.04,.05,.02,0,0,{"albedo":Color(1.0,.55,.26),"coat":.28,"vcol":.4}],
	"V33_chrome":[.28,.85,.02,.05,.0,0,0,{"vcol":.4}],
}
const SWATCHES=["V33_paint_red","V33_orange","V33_yellow","V33_paint_blue","V33_iron","V33_steel","V33_paint_white","V33_cardboard","V33_wood","V33_rubber"]
var by_name={}

func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size=Vector2i(1920,1200);root.content_scale_size=Vector2i(1920,1200)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28359;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	game.local_player().hide()
	var name=game.Maps.NAMES[game.Maps.FILES.find("depot")]
	game.load_map(name);game.apply_graphics(2);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=5;game.party.team_count=4;game.party.depot.team_count=4;game.party.depot.layout_key="";game.party.depot.ensure_layout()
	place_characters()
	apply_lookdev(game.room)
	character_pass()
	for key in SHOTS:await shot("plush",key,90)
	velvet_frog()
	await shot("plush_velvet","chars",40)
	for id in ["naifrog","maodie"]:game.room.get_node("Lookdev_"+id).hide()
	swatches()
	await shot("plush","swatch",40)
	game.free();await process_frame;print("LOOKDEV_V118_COMPLETE");quit()

func shot(tag:String,key:String,frames:=24):
	var views=SHOTS.duplicate();views["swatch"]=[Vector3(0,4.0,44.5),Vector3(0,.9,29.5),46.0]
	var v=views[key]
	game.camera.position=v[0];game.camera.look_at(v[1]);game.camera.fov=v[2];game.camera.far=220
	# Tilt-shift: a shallow depth of field makes the hall read as a miniature / toy set.
	var cam=CameraAttributesPractical.new()
	var focus=v[0].distance_to(v[1])
	cam.dof_blur_far_enabled=true;cam.dof_blur_far_distance=focus*1.25;cam.dof_blur_far_transition=focus*1.2
	cam.dof_blur_near_enabled=key!="floor";cam.dof_blur_near_distance=focus*.45;cam.dof_blur_near_transition=focus*.3
	cam.dof_blur_amount=.045
	game.camera.attributes=cam
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+tag+"_"+key+".png")
	print("SHOT ",tag," ",key)

func relight(room:Node3D):
	var env:Environment=room.find_child("Environment",true,false).environment
	var sky_mat:=env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat:
		sky_mat.sky_top_color=Color(.42,.64,.94);sky_mat.sky_horizon_color=Color(.92,.90,.84);sky_mat.sky_energy_multiplier=1.6
	env.tonemap_mode=Environment.TONE_MAPPER_AGX;env.tonemap_exposure=1.08
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.78,.84,.96);env.ambient_light_energy=.36
	env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
	env.sdfgi_enabled=true;env.sdfgi_use_occlusion=true;env.sdfgi_cascades=4;env.sdfgi_min_cell_size=.4
	env.sdfgi_bounce_feedback=.8;env.sdfgi_energy=1.35;env.sdfgi_read_sky_light=true
	env.ssil_enabled=false
	env.ssao_enabled=true;env.ssao_radius=2.6;env.ssao_intensity=2.2;env.ssao_detail=.4;env.ssao_light_affect=.25;env.ssao_power=1.3
	env.ssr_enabled=false
	env.fog_enabled=false
	env.volumetric_fog_enabled=true;env.volumetric_fog_density=.0022;env.volumetric_fog_albedo=Color(1,1,1)
	env.volumetric_fog_anisotropy=.3;env.volumetric_fog_length=140;env.volumetric_fog_gi_inject=.6;env.volumetric_fog_sky_affect=0.0
	env.glow_enabled=true;env.glow_intensity=.45;env.glow_bloom=.05;env.glow_hdr_threshold=1.05;env.glow_strength=1.0
	env.adjustment_enabled=true;env.adjustment_contrast=1.02;env.adjustment_saturation=1.18;env.adjustment_brightness=1.0
	var sun:DirectionalLight3D=room.find_child("Sun",true,false)
	sun.global_transform=Transform3D(Basis.looking_at(Vector3(.62,-.76,.16).normalized(),Vector3.UP),Vector3.ZERO)
	sun.light_color=Color(1.0,.95,.86);sun.light_energy=3.0;sun.light_angular_distance=4.0
	sun.shadow_enabled=true;sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance=220;sun.shadow_blur=2.0;sun.light_volumetric_fog_energy=1.2
	for l in room.find_children("PracticalLight*","OmniLight3D",true,false):
		var o:OmniLight3D=l
		var sp=SpotLight3D.new();sp.name=str(o.name)+"_spot"
		sp.light_color=Color(1.0,.96,.90);sp.light_energy=o.light_energy*11.0;sp.spot_range=56;sp.spot_angle=60;sp.spot_angle_attenuation=.7
		sp.shadow_enabled=true;sp.light_volumetric_fog_energy=.15;sp.light_size=2.5;sp.shadow_blur=2.0
		o.get_parent().add_child(sp);sp.global_position=o.global_position-Vector3(0,.4,0);sp.rotation=Vector3(-PI/2,0,0)
		o.hide()
	var probe=ReflectionProbe.new();probe.size=Vector3(80,32,104);probe.box_projection=true;probe.interior=true
	probe.update_mode=ReflectionProbe.UPDATE_ONCE;probe.max_distance=140;probe.position=Vector3(0,9,0);room.add_child(probe)
	root.use_taa=true;root.msaa_3d=Viewport.MSAA_2X;root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED

func convert_mat(mat:Material,cache:Dictionary) -> Material:
	if mat==null or not (mat is StandardMaterial3D):return null
	if cache.has(mat):return cache[mat]
	var sm:StandardMaterial3D=mat
	if not PLUSH.has(sm.resource_name) or sm.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled or not sm.uv1_triplanar:
		cache[mat]=null;return null
	var sh=make_mat(sm.resource_name,sm)
	cache[mat]=sh;by_name[sm.resource_name]=sh
	return sh

func make_mat(key:String,sm:StandardMaterial3D) -> ShaderMaterial:
	var look=PLUSH[key];var extra:Dictionary=look[7]
	var sh=ShaderMaterial.new();sh.shader=load(SHADER)
	sh.set_shader_parameter("albedo",extra.get("albedo",sm.albedo_color if sm else Color.WHITE))
	if sm and sm.albedo_texture and not extra.get("no_tex",false):sh.set_shader_parameter("albedo_tex",sm.albedo_texture)
	sh.set_shader_parameter("tex_scale",sm.uv1_scale.x if sm else 1.0)
	sh.set_shader_parameter("roughness",look[0]);sh.set_shader_parameter("metallic",look[1])
	sh.set_shader_parameter("macro_strength",look[2]);sh.set_shader_parameter("rough_var",look[3])
	sh.set_shader_parameter("bump",look[4]*.12);sh.set_shader_parameter("detail_scale",.16)
	sh.set_shader_parameter("grime_strength",look[5]);sh.set_shader_parameter("dust",look[6])
	sh.set_shader_parameter("macro_noise",macro_tex);sh.set_shader_parameter("detail_noise",detail_tex)
	sh.set_shader_parameter("vertex_color_amount",extra.get("vcol",1.0))
	sh.set_shader_parameter("soft_rim",extra.get("soft_rim",0.0));sh.set_shader_parameter("coat",extra.get("coat",0.0))
	for k in ["corrugate","corrugate_period","macro_scale"]:
		if extra.has(k):sh.set_shader_parameter(k,extra[k])
	return sh

func velvet_frog():
	## The plush option for 奶蛙: very short dense velvet shells over the same baked skin.
	var frog:Node3D=game.room.get_node("Lookdev_naifrog")
	var img=Image.create(512,512,false,Image.FORMAT_L8)
	var rng=RandomNumberGenerator.new();rng.seed=47
	for y in 512:
		for x in 512:img.set_pixel(x,y,Color(rng.randf(),0,0))
	var strands=ImageTexture.create_from_image(img)
	for n in frog.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=n
		if not (str(mi.name) in ["Body","OpenFacePatch"]):continue
		var base:StandardMaterial3D=mi.get_active_material(0).duplicate()
		base.clearcoat_enabled=false;base.subsurf_scatter_strength=.12;base.rim_enabled=true;base.rim=.5;base.rim_tint=.7;base.roughness=.9
		var last:Material=base
		for i in range(1,11):
			var sh=ShaderMaterial.new();sh.shader=load("res://assets/materials/lookdev/shell_fur.gdshader")
			sh.set_shader_parameter("base_tex",base.albedo_texture);sh.set_shader_parameter("strands",strands)
			sh.set_shader_parameter("shell",i/10.0);sh.set_shader_parameter("fur_len",.022)
			sh.set_shader_parameter("density",2.6);sh.set_shader_parameter("droop",0.0)
			last.next_pass=sh;last=sh
		mi.material_override=base

func swatches():
	## Material swatch line-up for the reference board: one ball per palette material on the play floor.
	for i in SWATCHES.size():
		var key=SWATCHES[i]
		var mat=by_name.get(key)
		if mat==null:mat=make_mat(key,null)
		var b=MeshInstance3D.new();var sm=SphereMesh.new();sm.radius=.75;sm.height=1.5;sm.radial_segments=48;sm.rings=24;b.mesh=sm
		b.material_override=mat;b.position=Vector3(-8.1+i*1.8,.75,29.5);b.name="Swatch_"+key
		game.room.add_child(b)
