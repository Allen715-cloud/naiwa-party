extends "res://tools/lookdev_real_maps_v118.gd"
## V119 style test (not shipped): "clean realism" 鈥?the V117/V118 realistic pass without the old-film grade.
## Same real light (sun, GI, soft shadows, reflections, light haze) but neutral daylight, brighter fill,
## readable colours, much less grime. Depot + the four maps, same cameras as the earlier comparisons.
## Run windowed: Godot --path HaqiParty -s res://tools/lookdev_real_v119.gd [-- --only=<file>]
## Writes res://captures/lookdev_v117/r2_<file>_<shot>.png
const EXPO={
	# file: [exposure, ambient energy]
	"depot":[1.2,.42],
	"xiaobai_living_room":[1.5,.55],
	"naifrog_park":[1.0,.4],
	"mini_mart":[1.22,.42],
	"frog_bathhouse":[1.0,.38],
}
var cur_key=""
var outdoor:=false
# Knobs a subclass can change (the V119 cinematic variant reuses this script).
var pre:="r2_"
var expo_scale:=.68
var sun_turn:=40.0
var sun_y:=-.7
var amb_scale:=1.0
var expo_mul:={}

func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size=Vector2i(1920,1200);root.content_scale_size=Vector2i(1920,1200)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28362;game.host_game(0)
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
	for key in ["depot"]+MAPS.keys():
		if only!="" and key!=only:continue
		cur_key=key
		game.load_map(game.Maps.NAMES[game.Maps.FILES.find(key)]);game.apply_graphics(2)
		game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
		if key=="depot":
			game.mode=5;game.party.team_count=4;game.party.depot.team_count=4;game.party.depot.layout_key="";game.party.depot.ensure_layout()
			place_characters()
		else:
			game.mode=3;game.light_state=0;game.guardian.hide()
		outdoor=game.room.get_node_or_null("Architecture/Ceiling")==null
		apply_lookdev(game.room)
		var env:Environment=game.room.find_child("Environment",true,false).environment
		# ACES keeps saturated colours saturated (AgX bleaches bright yellows/reds toward white = the faded film look),
		# but it runs brighter, so the exposures are scaled down.
		env.tonemap_exposure=EXPO[key][0]*expo_scale*expo_mul.get(key,1.0);env.ambient_light_energy=EXPO[key][1]*amb_scale
		if key=="depot":
			velvet(game.room.get_node("Lookdev_naifrog"));fluff(game.room.get_node("Lookdev_maodie"))
			for s in ["cover","floor","chars"]:
				var v=SHOTS[s];await view(pre+"depot_"+s,v[0],v[1],v[2],s=="chars",90)
			continue
		var m=MAPS[key]
		await view(pre+key+"_cover",m[0],m[1],m[2],false,90)
		var spot=group_spot(game.room)
		if spot.is_empty():print("NO_GROUP_SPOT ",key);continue
		var p:Vector3=spot[0];var a:float=spot[1]
		place_group(p,a)
		await view(pre+key+"_group",p+Vector3(.8,3.4,10.5).rotated(Vector3.UP,a),p+Vector3(0,1.6,-.6).rotated(Vector3.UP,a),44.0,true,60)
	game.free();await process_frame;print("REAL2_COMPLETE");quit()

func view(tag:String,pos:Vector3,look:Vector3,fov:float,dof:bool,frames:int):
	game.camera.position=pos;game.camera.look_at(look);game.camera.fov=fov;game.camera.far=220
	# Only close-ups get a little depth of field; wide shots stay sharp so everything reads.
	var cam=CameraAttributesPractical.new();var focus=pos.distance_to(look)
	cam.dof_blur_far_enabled=dof;cam.dof_blur_far_distance=focus*1.6;cam.dof_blur_far_transition=focus*1.5;cam.dof_blur_amount=.025
	game.camera.attributes=cam
	if outdoor:
		# Outdoors the sun sits over the photographer's shoulder (3/4 front light), so colours read and shadows still model the forms.
		var fwd=look-pos;fwd.y=0;fwd=fwd.normalized().rotated(Vector3.UP,deg_to_rad(sun_turn))
		var sun:DirectionalLight3D=game.room.find_child("Sun",true,false)
		sun.global_transform=Transform3D(Basis.looking_at(Vector3(fwd.x*.8,sun_y,fwd.z*.8).normalized(),Vector3.UP),Vector3.ZERO)
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+tag+".png");print("SHOT ",tag)

func velvet(frog:Node3D):
	## 奶蛙 as satin vinyl: glossy eyes, no subsurface glow (in brighter light it made the body look lit from inside).
	for n in frog.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=n
		var m:StandardMaterial3D=mi.get_active_material(0).duplicate()
		if str(mi.name).begins_with("OpenEye"):
			m.roughness=.18;m.clearcoat_enabled=true;m.clearcoat=.45;m.clearcoat_roughness=.08
		elif str(mi.name) in ["Body","OpenFacePatch"]:
			m.roughness=.5;m.clearcoat_enabled=true;m.clearcoat=.12;m.clearcoat_roughness=.35
		mi.material_override=m

func open_skylights(room:Node3D):
	if cur_key!="depot":
		super.open_skylights(room);return
	# The depot keeps the V117 skylight layout (over its two existing skylight strips).
	var ceiling:MeshInstance3D=room.get_node("Architecture/Ceiling")
	var mat=ceiling.get_active_material(0)
	ceiling.hide()
	var y=ceiling.global_transform*ceiling.get_aabb().get_center()
	var slabs=[[-40,-16,-52,52],[-12,12,-52,52],[16,40,-52,52],[-16,-12,-52,-30],[-16,-12,46,52],[12,16,-52,-30],[12,16,46,52]]
	for s in slabs:
		var b=MeshInstance3D.new();var bm=BoxMesh.new();bm.size=Vector3(s[1]-s[0],4.0,s[3]-s[2]);b.mesh=bm
		b.position=Vector3((s[0]+s[1])*.5,y.y+1.85,(s[2]+s[3])*.5);b.material_override=mat;room.add_child(b)
	for sk in room.find_children("Skylight*","MeshInstance3D",true,false):sk.hide()
	var rib_mat=StandardMaterial3D.new();rib_mat.albedo_color=Color(.3,.32,.34);rib_mat.metallic=.6;rib_mat.roughness=.5
	for x0 in [-16.0,12.0]:
		var z=-30.0
		while z<=46.0:
			var r=MeshInstance3D.new();var rm=BoxMesh.new();rm.size=Vector3(4,1.2,.22);r.mesh=rm
			r.position=Vector3(x0+2,y.y+.4,z);r.material_override=rib_mat;room.add_child(r);z+=2.6

func relight(room:Node3D):
	## Clean daylight: near-white sun, bright neutral fill, thin haze, a touch more saturation.
	var env:Environment=room.find_child("Environment",true,false).environment
	var sky_mat:=env.sky.sky_material as ProceduralSkyMaterial
	if sky_mat:
		sky_mat.sky_top_color=Color(.30,.52,.86);sky_mat.sky_horizon_color=Color(.74,.84,.94);sky_mat.sky_energy_multiplier=1.2
	env.tonemap_mode=Environment.TONE_MAPPER_ACES;env.tonemap_exposure=1.3
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.70,.76,.86);env.ambient_light_energy=.42
	env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
	env.sdfgi_enabled=true;env.sdfgi_use_occlusion=true;env.sdfgi_cascades=4;env.sdfgi_min_cell_size=.4
	env.sdfgi_bounce_feedback=.7;env.sdfgi_energy=1.3;env.sdfgi_read_sky_light=true
	env.ssil_enabled=false
	env.ssao_enabled=true;env.ssao_radius=1.2;env.ssao_intensity=1.2;env.ssao_detail=.6;env.ssao_light_affect=.0
	env.ssr_enabled=true;env.ssr_max_steps=96;env.ssr_fade_in=.12;env.ssr_fade_out=2.5;env.ssr_depth_tolerance=.5
	env.fog_enabled=false
	env.volumetric_fog_enabled=true;env.volumetric_fog_density=.0006 if outdoor else .0028;env.volumetric_fog_albedo=Color(.96,.97,1.0)
	env.volumetric_fog_anisotropy=.45;env.volumetric_fog_length=140;env.volumetric_fog_detail_spread=2.0
	env.volumetric_fog_gi_inject=.12;env.volumetric_fog_ambient_inject=.0;env.volumetric_fog_sky_affect=0.0
	env.glow_enabled=true;env.glow_intensity=.3;env.glow_bloom=.02;env.glow_hdr_threshold=1.25;env.glow_strength=1.0
	env.adjustment_enabled=true;env.adjustment_contrast=1.0;env.adjustment_saturation=1.14;env.adjustment_brightness=1.0
	var sun:DirectionalLight3D=room.find_child("Sun",true,false)
	sun.global_transform=Transform3D(Basis.looking_at(Vector3(.62,-.76,.16).normalized(),Vector3.UP),Vector3.ZERO)
	sun.light_color=Color(1.0,.95,.87);sun.light_energy=3.4 if outdoor else 4.0;sun.light_angular_distance=1.0
	sun.shadow_enabled=true;sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance=220;sun.shadow_blur=1.4;sun.light_volumetric_fog_energy=.4 if outdoor else 1.6
	for l in room.find_children("PracticalLight*","OmniLight3D",true,false):
		var o:OmniLight3D=l
		var h=maxf(o.global_position.y,1.0)
		var sp=SpotLight3D.new();sp.name=str(o.name)+"_spot"
		sp.light_color=Color(1.0,.97,.92);sp.light_energy=o.light_energy*22.0*clampf(pow(h/29.0,2.0),.08,1.0);sp.spot_range=56;sp.spot_angle=55;sp.spot_angle_attenuation=.8
		sp.shadow_enabled=true;sp.light_volumetric_fog_energy=.3;sp.light_size=.8
		if h<10.0:sp.light_energy*=.35;sp.spot_angle=75;sp.spot_range=18
		o.get_parent().add_child(sp);sp.global_position=o.global_position-Vector3(0,.4,0);sp.rotation=Vector3(-PI/2,0,0)
		o.hide()
	for l in room.find_children("*","Light3D",true,false):
		if not (l is DirectionalLight3D) and l.global_position.y<10.0:l.light_volumetric_fog_energy=0.0
	var probe=ReflectionProbe.new();probe.size=Vector3(80,32,104);probe.box_projection=true;probe.interior=not outdoor
	probe.update_mode=ReflectionProbe.UPDATE_ONCE;probe.max_distance=140;probe.position=Vector3(0,9,0);room.add_child(probe)
	root.use_taa=true;root.msaa_3d=Viewport.MSAA_2X;root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED

func convert_mat(mat:Material,cache:Dictionary) -> Material:
	## Real surfaces, light wear: keep every material's own colour, a little tone variation, almost no dirt.
	if mat==null or not (mat is StandardMaterial3D):return null
	if cache.has(mat):return cache[mat]
	var sm:StandardMaterial3D=mat
	var key=sm.resource_name
	if sm.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled or not sm.uv1_triplanar or not key.begins_with("V33_") \
		or key in ["V33_water","V33_ice","V33_glass","V33_mirror","V33_screen","V33_lamp","V33_lantern"]:
		cache[mat]=null;return null
	var floor=key.contains("floor") or key in ["V33_tile","V33_marble","V33_concrete","V33_stone_grey"]
	var soft=key in ["V33_linen","V33_velvet","V33_sisal","V33_towel","V33_leather","V33_grass","V33_leaf","V33_cardboard"]
	var look=[clampf(sm.roughness,.35,.9),sm.metallic,.06,.12,.08,.12,.04,{}]
	if LOOK.has(key):
		var L=LOOK[key]
		look=[L[0],L[1],L[2]*.4,L[3],L[4]*.6,L[5]*.3,L[6]*.25,L[7].duplicate()]
		look[7].erase("albedo")  # V117 darkened the paints for the gritty look: keep the original colours
	if key=="V33_corrugated":look[7]["albedo"]=Color(.70,.75,.79)
	if key=="V33_cardboard":look[7]["albedo"]=Color(.78,.60,.40)
	if floor:
		look[2]=.05;look[5]=0.0;look[6]=0.0
		look[7]["puddles"]=.22 if key=="V33_depot_floor" else .0;look[7]["scuffs"]=.18;look[7]["macro_scale"]=.012
	if soft:look[0]=.88;look[4]=.03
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
