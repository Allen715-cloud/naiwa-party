extends "res://tools/lookdev_real_v119.gd"
## V119 style test (not shipped): "readable cinematic realism" — between the V118 cinematic pass (moody but murky)
## and the V119 clean pass (readable but flat). Keeps the film tools — warm low sun against cool shadow fill,
## light shafts in haze, wear, contrast — but every shadow keeps its colour and the haze never veils the subject.
## Run windowed: Godot --path HaqiParty -s res://tools/lookdev_cine_v119.gd [-- --only=<file>]
## Writes res://captures/lookdev_v117/c3_<file>_<shot>.png

func run():
	pre="c3_"
	expo_scale=.95
	amb_scale=.62
	sun_turn=100.0  # outdoors: side light, so forms get one lit and one shaded face (more depth than front light)
	sun_y=-.38     # lower sun = longer shadows, late-afternoon feel
	expo_mul={"naifrog_park":.9,"mini_mart":.86,"frog_bathhouse":.86}  # white-heavy rooms and the sunny park sit a little lower
	await super.run()

func relight(room:Node3D):
	super.relight(room)
	var env:Environment=room.find_child("Environment",true,false).environment
	var sky_mat:=env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat:
		sky_mat.sky_top_color=Color(.28,.46,.76);sky_mat.sky_horizon_color=Color(.84,.82,.76);sky_mat.sky_energy_multiplier=1.15
	# Warm key, cool fill: the classic film contrast. The fill is strong enough that shadows keep their colour.
	env.ambient_light_color=Color(.55,.65,.82)
	env.ssao_intensity=1.6;env.ssao_light_affect=.05
	# Haze: enough for depth and visible shafts, thin enough that it never sits in front of the subject as a veil.
	env.volumetric_fog_density=.0024 if outdoor else .0052
	env.volumetric_fog_albedo=Color(.96,.92,.86);env.volumetric_fog_anisotropy=.6;env.volumetric_fog_gi_inject=.2
	env.glow_intensity=.35;env.glow_hdr_threshold=1.0;env.glow_bloom=.03
	# AgX rolls highlights off like film (no hard clipping), but bleaches bright colours; a post-tonemap saturation lift brings them back.
	env.tonemap_mode=Environment.TONE_MAPPER_AGX;env.tonemap_agx_contrast=1.35
	env.adjustment_contrast=1.0;env.adjustment_saturation=1.2
	var sun:DirectionalLight3D=room.find_child("Sun",true,false)
	sun.light_color=Color(1.0,.83,.62) if outdoor else Color(1.0,.86,.68);sun.light_energy=4.2;sun.light_angular_distance=.6
	sun.light_volumetric_fog_energy=.9 if outdoor else 2.4
	for sp in room.find_children("*_spot","SpotLight3D",true,false):
		sp.light_color=Color(.9,.94,1.0)  # cool practicals against the warm sun
		if sp.global_position.y>=10.0:sp.light_volumetric_fog_energy=.45

func convert_mat(mat:Material,cache:Dictionary) -> Material:
	## Lived-in, not dirty: about 60 % of the V118 wear, original colours, faint damp patches on hard floors.
	if mat==null or not (mat is StandardMaterial3D):return null
	if cache.has(mat):return cache[mat]
	var sm:StandardMaterial3D=mat
	var key=sm.resource_name
	if sm.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled or not sm.uv1_triplanar or not key.begins_with("V33_") \
		or key in ["V33_water","V33_ice","V33_glass","V33_mirror","V33_screen","V33_lamp","V33_lantern"]:
		cache[mat]=null;return null
	var floor=key.contains("floor") or key in ["V33_tile","V33_marble","V33_concrete","V33_stone_grey"]
	var soft=key in ["V33_linen","V33_velvet","V33_sisal","V33_towel","V33_leather","V33_grass","V33_leaf","V33_cardboard"]
	var look=[clampf(sm.roughness,.35,.9),sm.metallic,.11,.18,.11,.26,.12,{}]
	if LOOK.has(key):
		var L=LOOK[key]
		look=[L[0],L[1],L[2]*.7,L[3],L[4]*.8,L[5]*.6,L[6]*.5,L[7].duplicate()]
		look[7].erase("albedo")
	if key=="V33_corrugated":look[7]["albedo"]=Color(.64,.68,.71)
	if key=="V33_cardboard":look[7]["albedo"]=Color(.72,.54,.35)
	if floor:
		look[2]=.07;look[5]=0.0;look[6]=0.0
		look[7]["puddles"]=.4 if key=="V33_depot_floor" else .18;look[7]["scuffs"]=.28;look[7]["macro_scale"]=.012
	if soft:look[0]=.88;look[4]=.04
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
