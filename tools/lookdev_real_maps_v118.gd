extends "res://tools/lookdev_plush_maps_v118.gd"
## V118 style test (not shipped): the V117 "cinematic realism" pass (warm low sun, haze, grime, wet floors)
## on the same four maps as the plush test, so the two directions can be compared shot for shot.
## Run windowed: Godot --path HaqiParty -s res://tools/lookdev_real_maps_v118.gd [-- --only=<file>]
## Writes res://captures/lookdev_v117/rmap_<file>_<cover|group>.png
const REAL={
	# file: [exposure, ambient]
	"xiaobai_living_room":[1.2,.14],
	"naifrog_park":[.62,.1],
	"mini_mart":[1.1,.14],
	"frog_bathhouse":[1.1,.14],
}

func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size=Vector2i(1920,1200);root.content_scale_size=Vector2i(1920,1200)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28361;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	game.local_player().hide()
	var img=Image.create(512,512,false,Image.FORMAT_L8)
	var rng=RandomNumberGenerator.new();rng.seed=31
	for y in 512:
		for x in 512:img.set_pixel(x,y,Color(rng.randf(),0,0))
	strands_tex=ImageTexture.create_from_image(img)
	var only=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):only=a.substr(7)
	for key in MAPS:
		if only!="" and key!=only:continue
		game.load_map(game.Maps.NAMES[game.Maps.FILES.find(key)]);game.apply_graphics(2)
		game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
		game.mode=3;game.light_state=0;game.guardian.hide()
		var m=MAPS[key]
		apply_lookdev(game.room)
		var env:Environment=game.room.find_child("Environment",true,false).environment
		env.tonemap_exposure=REAL[key][0];env.ambient_light_energy=REAL[key][1]
		await view("rmap_"+key+"_cover",m[0],m[1],m[2],false,90)
		var spot=group_spot(game.room)
		if spot.is_empty():print("NO_GROUP_SPOT ",key);continue
		var p:Vector3=spot[0];var a:float=spot[1]
		place_group(p,a)
		await view("rmap_"+key+"_group",p+Vector3(.8,3.4,10.5).rotated(Vector3.UP,a),p+Vector3(0,1.6,-.6).rotated(Vector3.UP,a),44.0,false,45)
	game.free();await process_frame;print("REAL_MAPS_COMPLETE");quit()

func view(tag:String,pos:Vector3,look:Vector3,fov:float,near_blur:bool,frames:int):
	await super.view(tag,pos,look,fov,near_blur,frames)

func relight(room:Node3D):
	## Same recipe as the V117 depot sample, generalised.
	var env:Environment=room.find_child("Environment",true,false).environment
	var sky_mat:=env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat:
		sky_mat.sky_top_color=Color(.32,.48,.72);sky_mat.sky_horizon_color=Color(.86,.80,.70);sky_mat.sky_energy_multiplier=1.4
	env.tonemap_mode=Environment.TONE_MAPPER_AGX;env.tonemap_exposure=1.15
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.50,.58,.70);env.ambient_light_energy=.16
	env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
	env.sdfgi_enabled=true;env.sdfgi_use_occlusion=true;env.sdfgi_cascades=4;env.sdfgi_min_cell_size=.4
	env.sdfgi_bounce_feedback=.55;env.sdfgi_energy=1.1;env.sdfgi_read_sky_light=true
	env.ssil_enabled=false
	env.ssao_enabled=true;env.ssao_radius=1.6;env.ssao_intensity=1.8;env.ssao_detail=.6;env.ssao_light_affect=.1
	env.ssr_enabled=true;env.ssr_max_steps=96;env.ssr_fade_in=.12;env.ssr_fade_out=2.5;env.ssr_depth_tolerance=.5
	env.fog_enabled=false
	var outdoor=room.get_node_or_null("Architecture/Ceiling")==null
	env.volumetric_fog_enabled=true;env.volumetric_fog_density=.0035 if outdoor else .0075;env.volumetric_fog_albedo=Color(.92,.88,.82)
	env.volumetric_fog_anisotropy=.55;env.volumetric_fog_length=140;env.volumetric_fog_detail_spread=2.0
	env.volumetric_fog_gi_inject=.35;env.volumetric_fog_ambient_inject=.0;env.volumetric_fog_sky_affect=0.0
	env.glow_enabled=true;env.glow_intensity=.55;env.glow_bloom=.04;env.glow_hdr_threshold=1.0;env.glow_strength=1.0
	env.adjustment_enabled=true;env.adjustment_contrast=1.06;env.adjustment_saturation=1.0;env.adjustment_brightness=1.0
	var sun:DirectionalLight3D=room.find_child("Sun",true,false)
	# Outdoors a lower, later sun gives the long golden-hour shadows of the reference video.
	var dir=Vector3(.7,-.42,.3) if outdoor else Vector3(.62,-.76,.16)
	sun.global_transform=Transform3D(Basis.looking_at(dir.normalized(),Vector3.UP),Vector3.ZERO)
	sun.light_color=Color(1.0,.80,.56) if outdoor else Color(1.0,.84,.62);sun.light_energy=4.2;sun.light_angular_distance=.6
	sun.shadow_enabled=true;sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance=220;sun.shadow_blur=1.2;sun.light_volumetric_fog_energy=3.0
	for l in room.find_children("PracticalLight*","OmniLight3D",true,false):
		var o:OmniLight3D=l
		var h=maxf(o.global_position.y,1.0)
		var sp=SpotLight3D.new();sp.name=str(o.name)+"_spot"
		sp.light_color=Color(.92,.95,1.0);sp.light_energy=o.light_energy*19.0*clampf(pow(h/29.0,2.0),.06,1.0);sp.spot_range=56;sp.spot_angle=48;sp.spot_angle_attenuation=.9
		sp.shadow_enabled=true;sp.light_volumetric_fog_energy=.5;sp.light_size=.6
		if h<10.0:sp.light_energy*=.3;sp.spot_angle=75;sp.spot_range=18
		o.get_parent().add_child(sp);sp.global_position=o.global_position-Vector3(0,.4,0);sp.rotation=Vector3(-PI/2,0,0)
		o.hide()
	for l in room.find_children("*","Light3D",true,false):
		if not (l is DirectionalLight3D) and l.global_position.y<10.0:l.light_volumetric_fog_energy=0.0
	var probe=ReflectionProbe.new();probe.size=Vector3(80,32,104);probe.box_projection=true;probe.interior=true
	probe.update_mode=ReflectionProbe.UPDATE_ONCE;probe.max_distance=140;probe.position=Vector3(0,9,0);room.add_child(probe)
	root.use_taa=true;root.msaa_3d=Viewport.MSAA_2X;root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED

func convert_mat(mat:Material,cache:Dictionary) -> Material:
	if mat==null or not (mat is StandardMaterial3D):return null
	if cache.has(mat):return cache[mat]
	var sm:StandardMaterial3D=mat
	var key=sm.resource_name
	if sm.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled or not sm.uv1_triplanar or not key.begins_with("V33_") \
		or key in ["V33_water","V33_ice","V33_glass","V33_mirror","V33_screen","V33_lamp","V33_lantern"]:
		cache[mat]=null;return null
	var look=LOOK.get(key)
	var floor=key.contains("floor") or key in ["V33_tile","V33_marble","V33_concrete","V33_stone_grey"]
	var soft=key in ["V33_linen","V33_velvet","V33_sisal","V33_towel","V33_leather","V33_grass","V33_leaf","V33_cardboard"]
	if look==null:
		# Any other kit material: keep its own colour and roughness, add wear.
		look=[clampf(sm.roughness,.35,.9),sm.metallic,.1 if floor else .18,.2,.15,.0 if floor else .4,.0 if floor else .25,{}]
		if floor:look[7]={"puddles":.4,"scuffs":.3,"macro_scale":.012}
		if soft:look[0]=.88;look[4]=.05
	var extra:Dictionary=look[7]
	var sh=ShaderMaterial.new();sh.shader=load(SHADER)
	sh.set_shader_parameter("albedo",extra.get("albedo",sm.albedo_color))
	if sm.albedo_texture and not extra.get("no_tex",false):sh.set_shader_parameter("albedo_tex",sm.albedo_texture)
	sh.set_shader_parameter("tex_scale",sm.uv1_scale.x)
	sh.set_shader_parameter("roughness",look[0]);sh.set_shader_parameter("metallic",look[1])
	sh.set_shader_parameter("macro_strength",look[2]);sh.set_shader_parameter("rough_var",look[3])
	sh.set_shader_parameter("bump",look[4]*.12);sh.set_shader_parameter("detail_scale",.16)
	sh.set_shader_parameter("grime_strength",look[5]);sh.set_shader_parameter("dust",look[6])
	sh.set_shader_parameter("macro_noise",macro_tex);sh.set_shader_parameter("detail_noise",detail_tex)
	for k in ["puddles","scuffs","corrugate","corrugate_period","macro_scale","grime_height"]:
		if extra.has(k):sh.set_shader_parameter(k,extra[k])
	cache[mat]=sh;by_name[key]=sh
	return sh

func velvet(frog:Node3D):
	## Realistic direction keeps 奶蛙 as glossy vinyl (the V117 frog), not velvet.
	for n in frog.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=n
		var m:StandardMaterial3D=mi.get_active_material(0).duplicate()
		if str(mi.name).begins_with("OpenEye"):
			m.roughness=.18;m.clearcoat_enabled=true;m.clearcoat=.45;m.clearcoat_roughness=.08
		elif str(mi.name) in ["Body","OpenFacePatch"]:
			m.roughness=.42;m.subsurf_scatter_strength=.1;m.rim_enabled=true;m.rim=.1;m.rim_tint=.5
			m.clearcoat_enabled=true;m.clearcoat=.18;m.clearcoat_roughness=.3
		mi.material_override=m
