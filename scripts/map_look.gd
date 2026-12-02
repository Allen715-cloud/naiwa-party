extends RefCounted
## V118 art direction 「电影感写实 · 可读版」 (chosen 2026-11-14 from the V117–V119 lookdev tests).
## A map opts in with room meta "look"="cine" (set by tools/build_maps_v33.gd; only the depot so far).
## The static part of the look (sun, skylights, spot lights, probe, environment colours) is built into the map scene;
## this script does what depends on the graphics setting, plus the surface pass on the kit materials:
##   精细 (2): SDFGI bounce light + volumetric haze (light shafts) + screen-space reflections
##   标准 (1): volumetric haze, no GI (ambient fill raised to make up for the missing bounce)
##   流畅 (0): neither (fill raised more)
## The Compatibility renderer gets the quality-0 path whatever the setting.
const SHADER:="res://assets/materials/look/look_pbr.gdshader"
const MACRO:="res://assets/materials/look/noise_macro.png"
const DETAIL:="res://assets/materials/look/noise_detail.png"
# Ambient fill per quality: GI and haze add light at the top setting, so the cheaper settings get more fill.
const FILL:=[.42,.34,.26]
# Without SDFGI there is no warm bounce off the sunlit floor, so the cool fill alone turns the walls blue: neutralise it.
const FILL_COLOR:=[Color(.74,.73,.70),Color(.74,.73,.70),Color(.55,.65,.82)]
# Per-material surface: [roughness, metallic, macro tone, roughness breakup, bump, grime, dust, extra].
# "Lived-in, not dirty": the V117 gritty values scaled to about 60 % wear, with every paint's own colour kept.
const LOOK:={
	"V33_depot_floor":[.45,0.0,.14,.2,.10,0.0,0.0,{"puddles":.6,"scuffs":.6,"macro_scale":.012}],
	"V33_concrete":[.8,0.0,.25,.15,.35,.5,.2,{}],
	"V33_corrugated":[.48,.55,.18,.25,.0,.7,.0,{"corrugate":.09,"corrugate_period":.9,"no_tex":true,"albedo":Color(.68,.68,.66)}],  # neutral grey: blue-grey read as a blue wall without GI
	"V33_iron":[.55,.75,.30,.25,.20,.6,.3,{}],
	"V33_steel":[.4,.8,.18,.2,.10,.4,.3,{}],
	"V33_yellow":[.5,0.0,.22,.22,.15,.9,.4,{}],
	"V33_paint_white":[.55,0.0,.12,.2,.08,.35,.3,{}],
	"V33_paint_blue":[.48,0.0,.2,.2,.12,.8,.4,{}],
	"V33_paint_red":[.48,0.0,.2,.2,.12,.8,.4,{}],
	"V33_black":[.6,0.0,.2,.2,.1,.3,.5,{}],
	"V33_cardboard":[.86,0.0,.12,.08,.05,.15,.0,{"no_tex":true,"albedo":Color(.72,.54,.35)}],
	"V33_rubber":[.85,0.0,.15,.1,.1,.2,.4,{}],
	"V33_wood":[.78,0.0,.3,.15,.3,.5,.2,{}],
	"V33_oak":[.7,0.0,.25,.15,.25,.4,.2,{}],
	"V33_mustard":[.6,0.0,.2,.15,.1,.5,.3,{}],
	"V33_orange":[.5,0.0,.2,.2,.12,.7,.3,{}],
	"V33_chrome":[.22,1.0,.1,.15,.05,.2,.2,{}],
}
const SKIP:=["V33_water","V33_ice","V33_glass","V33_mirror","V33_screen","V33_lamp","V33_lantern"]
const FLOORS:=["V33_tile","V33_marble","V33_concrete","V33_stone_grey"]
const SOFT:=["V33_linen","V33_velvet","V33_sisal","V33_towel","V33_leather","V33_grass","V33_leaf","V33_cardboard"]

static func apply(game:Node, room:Node3D, quality:int) -> void:
	if room==null or room.get_meta("look","")!="cine":return
	var we:WorldEnvironment=room.find_child("Environment",true,false)
	if we==null:return
	var e:Environment=we.environment
	var forward:=RenderingServer.get_current_rendering_method()=="forward_plus"
	var q:=quality if forward else 0
	e.sdfgi_enabled=q>=2
	e.ssr_enabled=q>=2
	e.volumetric_fog_enabled=q>=1
	e.ssil_enabled=false  # the bounce comes from SDFGI; SSIL on top muddies the shadows
	# Fill: the map's own (精细) value, raised where GI / haze are off; neutral-warm below 精细.
	var base:float=room.get_meta("look_fill",.26)
	e.ambient_light_energy=base*FILL[q]/FILL[2];e.ambient_light_color=FILL_COLOR[q] if q<2 else room.get_meta("look_fill_color",FILL_COLOR[2])
	# Shadows are the expensive part: spots by their shadow tier, the sun with 4 cascades only at 精细.
	for n in room.find_children("*","Light3D",true,false):
		if n.has_meta("shadow_tier"):(n as Light3D).shadow_enabled=quality>=maxi(1,int(n.get_meta("shadow_tier")))
		elif n is DirectionalLight3D:
			var sun:=n as DirectionalLight3D
			sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q>=2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			# Indoors the roof's shadow is what keeps the strong sun to the skylight shafts: at 流畅 (all shadows off)
			# the whole room was sunlit through the ceiling. Keep the sun's shadow on indoors at every setting.
			if not room.get_meta("look_outdoor",false):sun.shadow_enabled=true
	if not room.get_meta("look_surfaces_done",false):
		room.set_meta("look_surfaces_done",true)
		surfaces(room)

static func surfaces(root:Node) -> void:
	## Swap the kit's flat triplanar materials for the world-space PBR surface (tone variation, wear, bump).
	var shader:Shader=load(SHADER);var macro:Texture2D=load(MACRO);var detail:Texture2D=load(DETAIL)
	var cache:={}
	for n in root.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=n
		if mi.mesh==null:continue
		if mi.material_override:
			var r=convert_mat(mi.material_override,cache,shader,macro,detail)
			if r:mi.material_override=r
			continue
		for s in mi.mesh.get_surface_count():
			var r=convert_mat(mi.get_active_material(s),cache,shader,macro,detail)
			if r:mi.set_surface_override_material(s,r)

static func convert_mat(mat:Material, cache:Dictionary, shader:Shader, macro:Texture2D, detail:Texture2D) -> Material:
	if mat==null or not (mat is StandardMaterial3D):return null
	if cache.has(mat):return cache[mat]
	var sm:StandardMaterial3D=mat
	var key:=sm.resource_name
	if sm.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled or not sm.uv1_triplanar or not key.begins_with("V33_") or key in SKIP:
		cache[mat]=null;return null
	var floor:=key.contains("floor") or key in FLOORS
	var look:Array=[clampf(sm.roughness,.35,.9),sm.metallic,.11,.18,.11,.26,.12,{}]
	if LOOK.has(key):
		var L:Array=LOOK[key]
		look=[L[0],L[1],L[2]*.7,L[3],L[4]*.8,L[5]*.6,L[6]*.5,(L[7] as Dictionary).duplicate()]
	var extra:Dictionary=look[7]
	if floor:
		look[2]=.07;look[5]=0.0;look[6]=0.0
		extra["puddles"]=.4 if key=="V33_depot_floor" else .18;extra["scuffs"]=.28;extra["macro_scale"]=.012
		if key.contains("wood"):
			# V121: a home's wood floor is worn, not wet; and an even satin sheen - roughness breakup on a glossy floor
			# turned the ceiling's reflection into dark/light blotches.
			extra["puddles"]=0.0;extra["scuffs"]=.12;look[0]=maxf(look[0],.58);look[3]=.05;look[4]=.04
	if key in SOFT:look[0]=.88;look[4]=.04
	var sh:=ShaderMaterial.new();sh.shader=shader;sh.resource_name=key+"_look"
	sh.set_shader_parameter("albedo",extra.get("albedo",sm.albedo_color))
	if sm.albedo_texture and not extra.get("no_tex",false):sh.set_shader_parameter("albedo_tex",sm.albedo_texture)
	sh.set_shader_parameter("tex_scale",sm.uv1_scale.x)
	sh.set_shader_parameter("roughness",look[0]);sh.set_shader_parameter("metallic",look[1])
	sh.set_shader_parameter("macro_strength",look[2]);sh.set_shader_parameter("rough_var",look[3])
	sh.set_shader_parameter("bump",look[4]*.12);sh.set_shader_parameter("detail_scale",.16)
	sh.set_shader_parameter("grime_strength",look[5]);sh.set_shader_parameter("dust",look[6])
	sh.set_shader_parameter("macro_noise",macro);sh.set_shader_parameter("detail_noise",detail)
	for k in ["puddles","scuffs","corrugate","corrugate_period","macro_scale","grime_height"]:
		if extra.has(k):sh.set_shader_parameter(k,extra[k])
	cache[mat]=sh
	return sh
