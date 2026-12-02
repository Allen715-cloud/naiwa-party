extends SceneTree
## V117 lookdev sample (not shipped): the depot map before/after a lighting + material pass.
## Run windowed: Godot --path HaqiParty -s res://tools/lookdev_depot_v117.gd [-- --only-after]
## Writes res://captures/lookdev_v117/{before,after}_<shot>.png
const OUT="res://captures/lookdev_v117/"
const SHOTS={
	"cover":[Vector3(3,16,26),Vector3(-2,5,-30),64.0],
	"floor":[Vector3(14,2.7,18),Vector3(-6,6,-34),70.0],
	"chars":[Vector3(-0.6,3.3,38.5),Vector3(-0.2,2.1,29.0),46.0],
}
const SHADER="res://assets/materials/lookdev/lookdev_pbr.gdshader"
# Per-material look: [roughness, metallic, macro, rough_var, bump, grime, dust, extra dict]
const LOOK={
	"V33_depot_floor":[.45,0.0,.14,.2,.10,0.0,0.0,{"puddles":.6,"scuffs":.6,"macro_scale":.012,"albedo":Color(.56,.58,.56)}],
	"V33_concrete":[.8,0.0,.25,.15,.35,.5,.2,{}],
	"V33_corrugated":[.48,.55,.18,.25,.0,.7,.0,{"corrugate":.09,"corrugate_period":.9,"no_tex":true,"albedo":Color(.58,.61,.62)}],
	"V33_iron":[.55,.75,.30,.25,.20,.6,.3,{}],
	"V33_steel":[.4,.8,.18,.2,.10,.4,.3,{}],
	"V33_yellow":[.5,0.0,.22,.22,.15,.9,.4,{"albedo":Color(.80,.58,.16)}],
	"V33_paint_white":[.55,0.0,.12,.2,.08,.35,.3,{"albedo":Color(.80,.80,.77)}],
	"V33_paint_blue":[.48,0.0,.2,.2,.12,.8,.4,{"albedo":Color(.16,.33,.55)}],
	"V33_paint_red":[.48,0.0,.2,.2,.12,.8,.4,{"albedo":Color(.62,.15,.10)}],
	"V33_black":[.6,0.0,.2,.2,.1,.3,.5,{}],
	"V33_cardboard":[.86,0.0,.12,.08,.05,.15,.0,{"no_tex":true,"albedo":Color(.60,.45,.29)}],
	"V33_rubber":[.85,0.0,.15,.1,.1,.2,.4,{}],
	"V33_wood":[.78,0.0,.3,.15,.3,.5,.2,{}],
	"V33_oak":[.7,0.0,.25,.15,.25,.4,.2,{}],
	"V33_mustard":[.6,0.0,.2,.15,.1,.5,.3,{}],
	"V33_orange":[.5,0.0,.2,.2,.12,.7,.3,{}],
	"V33_chrome":[.22,1.0,.1,.15,.05,.2,.2,{}],
}
var game
var macro_tex:ImageTexture
var detail_tex:ImageTexture

func _initialize():run.call_deferred()

func run():
	var only_after="--only-after" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size=Vector2i(1920,1200);root.content_scale_size=Vector2i(1920,1200)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28358;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	game.local_player().hide()
	var name=game.Maps.NAMES[game.Maps.FILES.find("depot")]
	game.load_map(name);game.apply_graphics(2);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=5;game.party.team_count=4;game.party.depot.team_count=4;game.party.depot.layout_key="";game.party.depot.ensure_layout()
	place_characters()
	if "--plan" in OS.get_cmdline_user_args():
		game.camera.projection=Camera3D.PROJECTION_ORTHOGONAL;game.camera.size=110;game.camera.far=200
		game.camera.position=Vector3(0,29,0);game.camera.rotation=Vector3(-PI/2,0,0)
		for i in 20:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT+"plan.png");print("SHOT plan")
		game.free();await process_frame;quit();return
	if "--perf" in OS.get_cmdline_user_args():
		# Average frame time at 1920x1200, vsync off, from the eye-level view.
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		await shot("perf_before","floor",30);print("PERF before ms=",await frame_ms())
		apply_lookdev(game.room);await shot("perf_after","floor",90);print("PERF after ms=",await frame_ms())
		character_pass();await shot("perf_after2","chars",30);print("PERF after+chars ms=",await frame_ms())
		game.free();await process_frame;print("LOOKDEV_V117_COMPLETE");quit();return
	if not only_after:
		for key in SHOTS:await shot("before",key)
	apply_lookdev(game.room)
	if "--probe-fog" in OS.get_cmdline_user_args():
		# Which light makes the haze (and the dark patch above the middle door)?
		var env:Environment=game.room.find_child("Environment",true,false).environment
		await shot("fog_all","cover",90)
		for l in game.room.find_children("*_spot","SpotLight3D",true,false):l.light_volumetric_fog_energy=0.0
		await shot("fog_nospot","cover",60)
		game.room.find_child("Sun",true,false).light_volumetric_fog_energy=0.0
		await shot("fog_none","cover",60)
		env.volumetric_fog_gi_inject=0.0
		await shot("fog_nogi","cover",60)
		game.free();await process_frame;print("LOOKDEV_V117_COMPLETE");quit();return
	for key in SHOTS:await shot("after",key,90)
	character_pass()
	await shot("after2","chars",40)
	game.free();await process_frame;print("LOOKDEV_V117_COMPLETE");quit()

func shot(tag:String,key:String,frames:=24):
	var v=SHOTS[key]
	game.camera.position=v[0];game.camera.look_at(v[1]);game.camera.fov=v[2];game.camera.far=220
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+tag+"_"+key+".png")
	print("SHOT ",tag," ",key)

func place_characters():
	# Both player characters, posed side by side at their in-game scale, facing the "chars" camera.
	var spots={"naifrog":Vector3(-1.9,0,29.0),"maodie":Vector3(1.3,0,29.4)}
	for id in spots:
		var m:Node3D=load("res://assets/models/"+id+".glb").instantiate()
		var s=[1.370,1.462][0 if id=="naifrog" else 1]
		m.scale=Vector3.ONE*s;m.position=spots[id];m.rotation.y=deg_to_rad(10 if id=="naifrog" else -20)
		m.name="Lookdev_"+id
		game.room.add_child(m)

func frame_ms() -> float:
	for i in 30:await process_frame
	var t0=Time.get_ticks_usec()
	for i in 240:await process_frame
	return snappedf((Time.get_ticks_usec()-t0)/240000.0,.01)

func character_pass():
	## Material-only experiment on the two characters: wet glossy frog eyes + softer skin, shell fur on the cat.
	var frog:Node3D=game.room.get_node("Lookdev_naifrog")
	for n in frog.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=n
		var m:StandardMaterial3D=mi.get_active_material(0).duplicate()
		if str(mi.name).begins_with("OpenEye"):
			m.roughness=.04;m.clearcoat_enabled=true;m.clearcoat=1.0;m.clearcoat_roughness=.02
		elif str(mi.name) in ["Body","OpenFacePatch"]:
			m.roughness=.42;m.subsurf_scatter_strength=.35;m.rim_enabled=true;m.rim=.1;m.rim_tint=.5
			m.clearcoat_enabled=true;m.clearcoat=.18;m.clearcoat_roughness=.3
		mi.material_override=m
	var cat:Node3D=game.room.get_node("Lookdev_maodie")
	var img=Image.create(512,512,false,Image.FORMAT_L8)
	var rng=RandomNumberGenerator.new();rng.seed=31
	for y in 512:
		for x in 512:img.set_pixel(x,y,Color(rng.randf(),0,0))
	var strands=ImageTexture.create_from_image(img)
	for n in cat.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=n
		if str(mi.name)=="BuffFur":mi.hide();continue
		if str(mi.name)!="CatSculpt":continue
		var base:StandardMaterial3D=mi.get_active_material(0).duplicate()
		base.albedo_color=Color(.62,.6,.58)
		var last:Material=base
		for i in range(1,19):
			var sh=ShaderMaterial.new();sh.shader=load("res://assets/materials/lookdev/shell_fur.gdshader")
			sh.set_shader_parameter("base_tex",base.albedo_texture);sh.set_shader_parameter("strands",strands)
			sh.set_shader_parameter("shell",i/18.0);sh.set_shader_parameter("fur_len",.075)
			last.next_pass=sh;last=sh
		mi.material_override=base

func noise_tex(seed:int,freq:float,octaves:int,size:int) -> ImageTexture:
	var n=FastNoiseLite.new();n.seed=seed;n.frequency=freq;n.fractal_octaves=octaves;n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var img=n.get_seamless_image(size,size)
	img.convert(Image.FORMAT_L8);img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func apply_lookdev(room:Node3D):
	macro_tex=noise_tex(117,.012,5,512)
	detail_tex=noise_tex(911,.035,6,512)
	open_skylights(room)
	relight(room)
	retexture(room)

func open_skylights(room:Node3D):
	## The skylight strips become real openings so the sun can shine in; ribs across them cast striped shafts.
	var ceiling:MeshInstance3D=room.get_node("Architecture/Ceiling")
	var mat=ceiling.get_active_material(0)
	ceiling.hide()
	var y=ceiling.global_transform*ceiling.get_aabb().get_center()
	var slabs=[[-40,-16,-52,52],[-12,12,-52,52],[16,40,-52,52],[-16,-12,-52,-30],[-16,-12,46,52],[12,16,-52,-30],[12,16,46,52]]
	for s in slabs:
		# 4 units thick: a thin slab lets the sun leak into the volumetric fog through shadow bias.
		var b=MeshInstance3D.new();var bm=BoxMesh.new();bm.size=Vector3(s[1]-s[0],4.0,s[3]-s[2]);b.mesh=bm
		b.position=Vector3((s[0]+s[1])*.5,y.y+1.85,(s[2]+s[3])*.5);b.material_override=mat;room.add_child(b)
	for sk in room.find_children("Skylight*","MeshInstance3D",true,false):sk.hide()
	var rib_mat=StandardMaterial3D.new();rib_mat.albedo_color=Color(.12,.13,.14);rib_mat.metallic=.6;rib_mat.roughness=.5
	for x0 in [-16.0,12.0]:
		var z=-30.0
		while z<=46.0:
			var r=MeshInstance3D.new();var rm=BoxMesh.new();rm.size=Vector3(4,1.2,.22);r.mesh=rm
			r.position=Vector3(x0+2,y.y+.4,z);r.material_override=rib_mat;room.add_child(r);z+=2.6
		var rail=MeshInstance3D.new();var rl=BoxMesh.new();rl.size=Vector3(.22,.35,76);rail.mesh=rl
		rail.position=Vector3(x0+2,y.y-.1,8);rail.material_override=rib_mat;room.add_child(rail)

func relight(room:Node3D):
	var env:Environment=room.find_child("Environment",true,false).environment
	var sky_mat:=env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat:
		sky_mat.sky_top_color=Color(.32,.48,.72);sky_mat.sky_horizon_color=Color(.86,.80,.70)
		sky_mat.sky_energy_multiplier=1.4
	env.tonemap_mode=Environment.TONE_MAPPER_AGX;env.tonemap_exposure=1.15
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.50,.58,.70);env.ambient_light_energy=.16
	env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
	env.sdfgi_enabled=true;env.sdfgi_use_occlusion=true;env.sdfgi_cascades=4;env.sdfgi_min_cell_size=.4
	env.sdfgi_bounce_feedback=.55;env.sdfgi_energy=1.1;env.sdfgi_read_sky_light=true
	env.ssil_enabled=false
	env.ssao_enabled=true;env.ssao_radius=1.6;env.ssao_intensity=1.8;env.ssao_detail=.6;env.ssao_light_affect=.1
	env.ssr_enabled=true;env.ssr_max_steps=96;env.ssr_fade_in=.12;env.ssr_fade_out=2.5;env.ssr_depth_tolerance=.5
	env.fog_enabled=false
	env.volumetric_fog_enabled=true;env.volumetric_fog_density=.0075;env.volumetric_fog_albedo=Color(.92,.88,.82)
	env.volumetric_fog_anisotropy=.55;env.volumetric_fog_length=140;env.volumetric_fog_detail_spread=2.0
	env.volumetric_fog_gi_inject=.35;env.volumetric_fog_ambient_inject=.0;env.volumetric_fog_sky_affect=0.0
	env.glow_enabled=true;env.glow_intensity=.55;env.glow_bloom=.04;env.glow_hdr_threshold=1.0;env.glow_strength=1.0
	env.adjustment_enabled=true;env.adjustment_contrast=1.06;env.adjustment_saturation=1.0;env.adjustment_brightness=1.0
	var sun:DirectionalLight3D=room.find_child("Sun",true,false)
	sun.global_transform=Transform3D(Basis.looking_at(Vector3(.62,-.76,.16).normalized(),Vector3.UP),Vector3.ZERO)
	sun.light_color=Color(1.0,.84,.62);sun.light_energy=4.2;sun.light_angular_distance=.6
	sun.shadow_enabled=true;sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance=220;sun.shadow_blur=1.2;sun.light_volumetric_fog_energy=3.0
	for l in room.find_children("PracticalLight*","OmniLight3D",true,false):
		var o:OmniLight3D=l
		var sp=SpotLight3D.new();sp.name=str(o.name)+"_spot"
		sp.light_color=Color(.92,.95,1.0);sp.light_energy=o.light_energy*19.0;sp.spot_range=56;sp.spot_angle=48;sp.spot_angle_attenuation=.9
		sp.shadow_enabled=true;sp.light_volumetric_fog_energy=.5;sp.light_size=.6
		o.get_parent().add_child(sp);sp.global_position=o.global_position-Vector3(0,.4,0);sp.rotation=Vector3(-PI/2,0,0)
		o.hide()
	var probe=ReflectionProbe.new();probe.size=Vector3(80,32,104);probe.box_projection=true;probe.interior=true
	probe.update_mode=ReflectionProbe.UPDATE_ONCE;probe.max_distance=140;probe.position=Vector3(0,9,0);room.add_child(probe)
	game.camera.attributes=null
	root.use_taa=true;root.msaa_3d=Viewport.MSAA_2X;root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED

func retexture(room:Node3D):
	var cache={}
	for m in room.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=m
		if mi.mesh==null or str(mi.name).begins_with("Lookdev_"):continue
		if mi.material_override:
			var r=convert_mat(mi.material_override,cache)
			if r:mi.material_override=r
			continue
		for s in mi.mesh.get_surface_count():
			var r=convert_mat(mi.get_active_material(s),cache)
			if r:mi.set_surface_override_material(s,r)

func convert_mat(mat:Material,cache:Dictionary) -> Material:
	if mat==null or not (mat is StandardMaterial3D):return null
	if cache.has(mat):return cache[mat]
	var sm:StandardMaterial3D=mat
	var look=LOOK.get(sm.resource_name)
	if look==null or sm.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled or not sm.uv1_triplanar:
		cache[mat]=null;return null
	var extra:Dictionary=look[7]
	var sh=ShaderMaterial.new();sh.shader=load(SHADER)
	sh.set_shader_parameter("albedo",extra.get("albedo",sm.albedo_color))
	if sm.albedo_texture and not extra.get("no_tex",false):sh.set_shader_parameter("albedo_tex",sm.albedo_texture)
	sh.set_shader_parameter("tex_scale",sm.uv1_scale.x)
	sh.set_shader_parameter("roughness",look[0]);sh.set_shader_parameter("metallic",look[1])
	sh.set_shader_parameter("macro_strength",look[2]);sh.set_shader_parameter("rough_var",look[3])
	sh.set_shader_parameter("bump",look[4]*.12);sh.set_shader_parameter("detail_scale",.16);sh.set_shader_parameter("grime_strength",look[5]);sh.set_shader_parameter("dust",look[6])
	sh.set_shader_parameter("macro_noise",macro_tex);sh.set_shader_parameter("detail_noise",detail_tex)
	for k in ["puddles","scuffs","corrugate","corrugate_period","macro_scale","detail_scale","grime_height"]:
		if extra.has(k):sh.set_shader_parameter(k,extra[k])
	cache[mat]=sh
	return sh
