extends SceneTree
## V33 map assembly: modular kit (assets/models/mapkit_v33) + layouts (tools/map_layouts_v33.json).
## Writes reusable modules to scenes/modules/v33/ and the seven maps to scenes/maps/.
## Run: Godot --headless --path HaqiParty -s res://tools/build_maps_v33.gd
var mats={}
var catalog={}
var layouts={}
var packs={}
var room:Node3D
var half=Vector2(20,26)
# V118+ art direction 「电影感写实 · 可读版」 per theme (values from the lookdev tests): exposure, fill, sun direction /
# colour, haze density and how much the sun lights it, indoor or outdoor (indoor themes get skylights cut in the roof;
# outdoor: the reflection probe is not an interior one). scripts/map_look.gd does the graphics-setting part.
const CINE={
	"depot":{"exposure":1.14,"fill":.26,"sun":Vector3(.62,-.76,.16),"sun_color":Color(1.0,.86,.68),"haze":.0052,"sun_haze":2.4,"outdoor":false},
	# V119 乐园: a late-afternoon sun from behind the castle's right shoulder (lookdev cover shot), thin haze.
	# A little higher than the lookdev's (-.38): with one fixed sun, a lower one left the whole stair square in shade.
	"park":{"exposure":.855,"fill":.248,"sun":Vector3(-.578,-.56,.549),"sun_color":Color(1.0,.83,.62),"haze":.0024,"sun_haze":.9,"outdoor":true},
	# V120 小超市: sun through two skylights between the light rows, a little lower exposure for the white-heavy room.
	"store":{"exposure":1.0,"fill":.26,"sun":Vector3(.62,-.76,.16),"sun_color":Color(1.0,.86,.68),"haze":.0052,"sun_haze":2.4,"outdoor":false},
	# V121 小白客厅: dark wood and warm lamps, so a brighter exposure and more fill (the lookdev's darkest room).
	# V122 奶蛙洗浴中心: skylights over the open atrium, sun down to the pools; cream marble needs a lower exposure.
	"spa":{"exposure":.817,"fill":.236,"sun":Vector3(.62,-.76,.16),"sun_color":Color(1.0,.86,.68),"haze":.0052,"sun_haze":2.4,"outdoor":false},
	"home":{"exposure":1.425,"fill":.341,"sun":Vector3(.62,-.76,.16),"sun_color":Color(1.0,.86,.68),"haze":.0052,"sun_haze":2.4,"outdoor":false},
}
var legacy={
	"fridge":"res://scenes/modules/fridge_shell.tscn",
	"wheel":"res://scenes/modules/venues/frog_wheel_v24.tscn",
	"carousel":"res://scenes/modules/venues/frog_carousel_v24.tscn",
	"slide":"res://scenes/modules/venues/frog_slide_v24.tscn",
	"launch":"res://scenes/modules/venues/spring_board_v24.tscn",
	"tea_cooler":"res://scenes/modules/venues/tea_cooler_v24.tscn",
	"cabinet":"res://scenes/modules/venues/arcade_cabinet_v17.tscn",
	"claw":"res://scenes/modules/venues/claw_machine_v17.tscn",
	"hockey":"res://scenes/modules/venues/air_hockey_v17.tscn",
	"dance":"res://scenes/modules/venues/dance_machine_v24.tscn",
	"prize":"res://scenes/modules/venues/prize_rack_v17.tscn"}
func _initialize():call_deferred("run")
func v(a):return Vector3(float(a[0]),float(a[1]),float(a[2]))
func node(label):
	var n=Node3D.new();n.name=label;return n
func own(n,o):
	for c in n.get_children():
		c.owner=o
		if c.scene_file_path.is_empty():own(c,o)
func flatten(n):
	n.scene_file_path=""
	for c in n.get_children():flatten(c)

# ------------------------------------------------------------------ materials
func noise_tex(seed_value:int,freq:float,normal:bool,bump:float=.2,octaves:int=4,ramp:Gradient=null,size:int=512)->NoiseTexture2D:
	var n=FastNoiseLite.new();n.seed=seed_value;n.frequency=freq;n.fractal_octaves=octaves
	var t=NoiseTexture2D.new();t.width=size;t.height=size;t.seamless=true;t.noise=n
	if normal:t.as_normal_map=true;t.bump_strength=bump
	if ramp:t.color_ramp=ramp
	return t
func grad(a:Color,b:Color,c=null)->Gradient:
	var g=Gradient.new();g.set_color(0,a);g.set_color(1,b)
	if c!=null:g.add_point(.5,c)
	return g
func stripes(a:Color,b:Color,c:Color)->ImageTexture:
	## Faded vertical wallpaper stripes with water stains, generated once.
	var img=Image.create(256,256,false,Image.FORMAT_RGB8);var n=FastNoiseLite.new();n.seed=3390;n.frequency=.02
	for y in 256:
		for x in 256:
			var base=a if (x/16)%2==0 else b
			if x%16==0:base=c
			var stain=clampf(n.get_noise_2d(x,y)*.9,-.18,.18)
			img.set_pixel(x,y,base.darkened(maxf(0,stain)).lightened(maxf(0,-stain)*.25))
	img.generate_mipmaps();return ImageTexture.create_from_image(img)
func corrugated_tex()->ImageTexture:
	## Clean trapezoid sheet ribs (4 per tile), light grey-blue; no stains.
	var img=Image.create(64,8,false,Image.FORMAT_RGB8)
	for x in 64:
		var k=.5+.5*cos(TAU*x/16.0);var c=Color("7f8b93").lerp(Color("b4bec4"),clampf(k*1.4-.2,0,1))
		for y in 8:img.set_pixel(x,y,c)
	img.generate_mipmaps();return ImageTexture.create_from_image(img)
func hazard_tex()->ImageTexture:
	var img=Image.create(64,64,false,Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:img.set_pixel(x,y,Color("e2b62e") if ((x+y)/16)%2==0 else Color("1e1f20"))
	img.generate_mipmaps();return ImageTexture.create_from_image(img)
func material(key,color,rough=.6,metal=0.0,spec=.5)->StandardMaterial3D:
	var m=StandardMaterial3D.new();m.resource_name="V33_"+key;m.albedo_color=Color(color);m.roughness=rough;m.metallic=metal;m.metallic_specular=spec
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Baked contact grime / occlusion from the kit is multiplied over every surface.
	m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=false
	mats[key]=m;return m
func triplanar(m:StandardMaterial3D,scale_value:float):
	m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*scale_value
func scan(key,folder,color,scale_value,rough=.7,metal=0.0,normal_scale=.45,spec=.5)->StandardMaterial3D:
	var m=material(key,color,rough,metal,spec);m.albedo_texture=load(folder+"color.jpg");m.normal_enabled=true;m.normal_texture=load(folder+"normal.jpg");m.normal_scale=normal_scale
	m.roughness_texture=load(folder+"rough.jpg");m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;triplanar(m,scale_value);return m
func detail(m:StandardMaterial3D,seed_value:int,freq:float,bump:float,scale_value:float):
	m.normal_enabled=true;m.normal_texture=noise_tex(seed_value,freq,true,bump);m.normal_scale=1.0;triplanar(m,scale_value)
func mottle(m:StandardMaterial3D,seed_value:int,freq:float,a:Color,b:Color,scale_value:float):
	m.albedo_texture=noise_tex(seed_value,freq,false,0,4,grad(a,b));m.albedo_color=Color.WHITE;triplanar(m,scale_value)
func make_materials():
	var tex="res://assets/textures/"
	# Wood: scanned grain, matte with a soft sheen where hands wore it.
	# The scanned grain is reddish; tint it toward weathered brown timber.
	for data in [["wood","8a7a66",.74],["oak","c4ad8c",.70]]:
		var w=material(data[0],data[1],data[2],0,.35);w.albedo_texture=load(tex+"wood_color.jpg");w.normal_enabled=true;w.normal_texture=load(tex+"wood_normal.jpg");w.normal_scale=.5
		w.roughness_texture=load(tex+"wood_rough.jpg");w.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;triplanar(w,.3)
	var fw=material("floor_wood","b8a690",.72,0,.4);fw.albedo_texture=load(tex+"wood_color.jpg");fw.normal_enabled=true;fw.normal_texture=load(tex+"wood_normal.jpg");fw.normal_scale=.4
	fw.roughness_texture=load(tex+"wood_rough.jpg");fw.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;triplanar(fw,.18)
	scan("brick",tex+"v29/brick_wall_001/","a29c8f",.0833,.92,0,.6,.3)
	scan("plaster",tex+"grey_plaster/","c2c2b5",.125,.93,0,.25,.3);mats.plaster.albedo_texture=null;mats.plaster.roughness_texture=null
	scan("tile",tex+"floor_tiles_06/","b9c8c3",.18,.6,0,.45,.55)
	scan("cloth",tex+"fabric_pattern_05/","5f6f66",.7,.97,0,.6,.2)
	var tarp=material("tarp","ffffff",.8,0,.35);mottle(tarp,3370,.04,Color("1f3446"),Color("3e5a6e"),.35);detail(tarp,3371,.08,.25,.35)
	var sack=material("sack","ffffff",.97,0,.2);mottle(sack,3372,.09,Color("6e5c3e"),Color("a8926a"),1.4);detail(sack,3373,.35,.5,1.4)
	# Metals: rust is rough and only partly metallic; steel and chrome reflect.
	scan("weathered_metal",tex+"v29/metal_plate_02/","8a8d8c",.125,.62,.85,.6,.5)
	scan("rust",tex+"v29/metal_plate_02/","ffffff",.2,.85,.35,.8,.4)
	mottle(mats.rust,331,.06,Color("3b2418"),Color("7d4426"),.2);mats.rust.normal_texture=load(tex+"v29/metal_plate_02/normal.jpg")
	material("steel","a5aaa8",.32,.9,.5);detail(mats.steel,3301,.02,.12,1.5);mats.steel.uv1_scale=Vector3(6,40,6)
	material("iron","2e3436",.58,.7,.5);detail(mats.iron,3302,.05,.25,2.0)
	material("chrome","d7dadb",.14,1.0,.5)
	# Plastics: moulded, mildly glossy, a little grime.
	for data in [["plastic","b2442f"],["blueplastic","2f5e87"],["yellow","d8a83c"],["teal","3a706b"],["orange","c06a37"],["foam","4f8a87"]]:
		var p=material(data[0],data[1],.44 if data[0]!="foam" else .85,0,.55);detail(p,3310,.09,.08,6);p.clearcoat_enabled=data[0]!="foam";p.clearcoat=.15;p.clearcoat_roughness=.4
	var cardboard=material("cardboard","ffffff",.92,0,.25);mottle(cardboard,3320,.03,Color("7b5a35"),Color("b48c5c"),.8);cardboard.normal_enabled=true;cardboard.normal_texture=noise_tex(3321,.2,true,.15);cardboard.normal_scale=.6
	var concrete=material("concrete","ffffff",.74,0,.45);mottle(concrete,3360,.06,Color("45443e"),Color("5c5a52"),.22);concrete.normal_enabled=true;concrete.normal_texture=load(tex+"grey_plaster/normal.jpg");concrete.normal_scale=.7
	material("paper","dcd5c2",.88,0,.3);material("cream","cbc2a8",.55,0,.45);material("black","1b2023",.55,.1,.4)
	material("screen","2b4952",.25,0,.6);material("glass","4c6e66",.08,0,.8);mats.glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mats.glass.albedo_color=Color(.62,.8,.8,.26);mats.glass.vertex_color_use_as_albedo=false;mats.glass.cull_mode=BaseMaterial3D.CULL_DISABLED;material("bottle","2e5a37",.1,0,.8);material("rubber","262a2c",.95,0,.2);material("pf","ffffff",.82,0,.35);material("pf_metal","ffffff",.32,.65,.6)
	material("ceramic","e2e0d6",.16,0,.6);mats.ceramic.clearcoat_enabled=true;mats.ceramic.clearcoat=.6
	material("enamel","dfe3df",.3,0,.55)
	# Food: sticky glazes are glossy, charred bits are dead matte, everything mottled.
	var food=[["meat",Color("5b2a10"),Color("b5652c"),.36,.45],["corn",Color("b9822a"),Color("ecc35c"),.45,.2],["fish",Color("6b5232"),Color("c9a46a"),.3,.4],
		["mushroom",Color("8c6a42"),Color("dcc09a"),.4,.25],["purple",Color("2e1220"),Color("6d3445"),.32,.35],["noodle",Color("c9a868"),Color("f1dba0"),.5,.1],
		["egg",Color("e8d9b0"),Color("fff4d8"),.3,.2],["chili",Color("7e120a"),Color("d6331b"),.3,.4],["leaf",Color("3c5a22"),Color("8bb050"),.55,.1]]
	for f in food:
		var m=material(f[0],"ffffff",f[3],0,.55);mottle(m,3330+f[0].length(),.05,f[1],f[2],2.4);detail(m,3340,.12,.12,2.4);m.clearcoat_enabled=true;m.clearcoat=f[4];m.clearcoat_roughness=.3
		m.subsurf_scatter_enabled=f[0] in ["meat","fish","corn","egg"];m.subsurf_scatter_strength=.15
	var ember=material("ember","ff6a1c",.8,0,.2);ember.emission_enabled=true;ember.emission=Color("ff5a12");ember.emission_energy_multiplier=2.2
	var wallpaper=material("wallpaper","ffffff",.85,0,.3);wallpaper.albedo_texture=stripes(Color("7d6a4c"),Color("8f7b58"),Color("6a5940"));triplanar(wallpaper,.25);detail(wallpaper,3380,.05,.12,.25);wallpaper.albedo_texture=stripes(Color("7d6a4c"),Color("8f7b58"),Color("6a5940"))
	var paint=material("paint_dark","ffffff",.82,0,.35);mottle(paint,3381,.03,Color("26363a"),Color("3c4e50"),.15);detail(paint,3382,.04,.2,.15)
	var poster=material("poster","ffffff",.75,0,.3);mottle(poster,3383,.15,Color("8c3c2a"),Color("d9b45a"),1.0)
	# V36 home materials
	scan("rosewood",tex+"v29/wood_table_001/","f0a07a",.2,.78,0,.5,.3)
	var sisal=material("sisal","ffffff",.98,0,.2);mottle(sisal,3391,.35,Color("7a6440"),Color("c8b07a"),1.6);detail(sisal,3392,.6,.6,1.6)
	scan("linen",tex+"fabric_pattern_05/","e3dccb",.9,.92,0,.35,.25);mats.linen.albedo_texture=null
	var leather=material("leather","6e4128",.42,0,.5);detail(leather,3393,.15,.1,3);leather.clearcoat_enabled=true;leather.clearcoat=.25;leather.clearcoat_roughness=.45
	material("mustard","c98a3a",.85,0,.3);
	# V37 park / bath sets: painted ride steel and plastic, lawn, sauna pine, marble, jade, lacquer, towels.
	for data in [["paint_red","c8402c"],["paint_blue","2e6bb0"],["paint_pink","e58fa6"],["paint_white","ece6da"]]:
		var pm=material(data[0],data[1],.38,0,.55);pm.clearcoat_enabled=true;pm.clearcoat=.25;detail(pm,3401,.9,.08,2.0)
	var grass=material("grass","ffffff",.95,0,.2);mottle(grass,3402,.12,Color("3e6a24"),Color("6f9a3c"),.5)
	var sandm=material("sand","ffffff",.97,0,.15);mottle(sandm,3406,.18,Color("c7a86d"),Color("e2c992"),.45);
	scan("sandstone",tex+"v29/brick_wall_001/","ffffff",.05,.9,0,.7,.25);mats.sandstone.albedo_texture=noise_tex(3407,.9,false,0,4,grad(Color("c9a46e"),Color("ecd3a0")));scan("stone_grey",tex+"v29/brick_wall_001/","ffffff",.07,.88,0,.7,.25);mats.stone_grey.albedo_texture=noise_tex(3408,.9,false,0,4,grad(Color("a9a69c"),Color("d2cfc5")));
	var seam=material("sea","1fb4c4",.06,0,.8);seam.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;seam.albedo_color.a=.82;seam.vertex_color_use_as_albedo=false;material("gold","d4a13f",.35,.85,.5)
	scan("pine",tex+"v29/wood_table_001/","d9ad72",.2,.8,0,.5,.3);mats.pine.albedo_texture=null
	var marble=material("marble","ffffff",.22,0,.6);mottle(marble,3403,.9,Color("cfcac0"),Color("f4f1ea"),.6)
	material("jade","4f8f76",.25,0,.6);
	# V38 net cafe / arcade: neon tubes (emissive), cabinet carpet, plush.
	for data in [["neon_pink","ff3fb0"],["neon_cyan","2fe6ff"],["neon_yellow","ffd84a"],["neon_green","5bff8a"],["neon_purple","9a5bff"]]:
		var nm=material(data[0],data[1],.4,0,.5);nm.emission_enabled=true;nm.emission=Color(data[1]);nm.emission_energy_multiplier=1.8;nm.vertex_color_use_as_albedo=false
	var carpet=material("carpet","ffffff",.98,0,.15);mottle(carpet,3404,1.2,Color("1d1730"),Color("3a2a5a"),.8)
	# V47 玻璃桥: dark teal wall panels, plum ceiling, olive end wall, red-orange carpet, white LED tube, tempered glass.
	var bw=material("bridge_wall","ffffff",.82,0,.35);mottle(bw,3471,.03,Color("1a3232"),Color("29494a"),.15)
	var bc=material("bridge_ceiling","ffffff",.9,0,.3);mottle(bc,3472,.03,Color("260c2a"),Color("3a1640"),.15)
	var be=material("bridge_end","ffffff",.8,0,.35);mottle(be,3473,.05,Color("7f7f28"),Color("a2a03a"),.2)
	var bcp=material("bridge_carpet","ffffff",.97,0,.15);mottle(bcp,3474,1.6,Color("94463a"),Color("c97a60"),.9)
	var led=material("led_white","fff8ec",.4);led.emission_enabled=true;led.emission=Color("fff6e6");led.emission_energy_multiplier=3.4;led.vertex_color_use_as_albedo=false
	# V55: snow, the 小超市 vinyl floor, and the dark lake under the 除除冰 ice.
	var snow=material("snow","ffffff",.92,0,.35);mottle(snow,3551,.25,Color("dfe9f4"),Color("ffffff"),.4)
	var vinyl=material("store_floor","ffffff",.45,0,.55);mottle(vinyl,3552,2.2,Color("c9cdcf"),Color("e4e6e4"),.9)
	var lake=material("lake","1d4a5c",.08,0,.8)
	# V57 快递分拣中心: corrugated cladding, epoxy floor, yellow/black hazard stripes.
	var cor=material("corrugated","ffffff",.55,.35,.5);cor.albedo_texture=corrugated_tex();triplanar(cor,.3)
	var ep=material("depot_floor","ffffff",.32,0,.55);mottle(ep,3571,.9,Color("7f8c86"),Color("98a49d"),.35)
	var hz=material("hazard","ffffff",.6,0,.4);hz.albedo_texture=hazard_tex();triplanar(hz,.35)
	# V60 奶蛙洗浴中心: warm polished stone floor and cream walls.
	var sf=material("spa_floor","ffffff",.22,0,.6);mottle(sf,3601,.5,Color("c9b9a0"),Color("e6dac4"),.3);sf.clearcoat_enabled=true;sf.clearcoat=.4
	var sw=material("spa_wall","ffffff",.8,0,.35);mottle(sw,3602,.08,Color("d9cbb2"),Color("ebe0cc"),.15)
	# V58 彼岸参道: dark mossy earth and the black water of the shallows.
	var yg=material("yomi_ground","ffffff",.95,0,.25);mottle(yg,3581,.12,Color("1d1719"),Color("3b3129"),.3);detail(yg,3582,.3,.3,.3);yg.albedo_texture=noise_tex(3581,.12,false,0,4,grad(Color("1d1719"),Color("3b3129"),Color("26302a")))
	var bw2=material("black_water","ffffff",.07,.35,.9);bw2.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;bw2.albedo_color=Color(.07,.08,.13,.82);bw2.vertex_color_use_as_albedo=false;bw2.normal_enabled=true;bw2.normal_texture=noise_tex(3583,.05,true,.6);bw2.normal_scale=.6;triplanar(bw2,.12);bw2.rim_enabled=true;bw2.rim=.5;bw2.rim_tint=.2
	var mir=material("mirror","c9d3d6",.03,1.0,.9);mir.vertex_color_use_as_albedo=false
	var tg=material("bridge_glass","a8dcd8",.03,0,.9);tg.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;tg.albedo_color=Color(.6,.86,.84,.34);tg.vertex_color_use_as_albedo=false;tg.cull_mode=BaseMaterial3D.CULL_DISABLED
	scan("plush","res://assets/textures/fabric_pattern_05/","e8a0b4",.9,.97,0,.5,.2);mats.plush.albedo_texture=null
	material("lacquer","8e1f14",.3,0,.6);material("towel","f3f1ea",.95,0,.2);scan("velvet",tex+"fabric_pattern_05/","5e8378",.8,.96,0,.5,.2);mats.velvet.albedo_texture=null
	material("char","20170f",.96,0,.2);mottle(mats.char,3350,.2,Color("0d0906"),Color("3a2617"),3)
	material("broth","5a2f15",.06,0,.7);mats.broth.clearcoat_enabled=true;mats.broth.clearcoat=1
	material("soy","1d0d06",.08,0,.8);material("ice","cfe3ea",.1,0,.7)
	var water=material("water","5e9696",.08,.05,.7);water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;water.albedo_color.a=.62;water.vertex_color_use_as_albedo=false
	var glow=material("lamp","fff0d0",.5);glow.emission_enabled=true;glow.emission=Color("ffd08a");glow.emission_energy_multiplier=2.4;glow.vertex_color_use_as_albedo=false
	var lantern=material("lantern","c8452a",.7,0,.3);lantern.emission_enabled=true;lantern.emission=Color("ff6a2c");lantern.emission_energy_multiplier=1.6
	lantern.backlight_enabled=true;lantern.backlight=Color("ff8a4a")
	# V69 supermarket goods: painted shelf strips, cut out between products.
	for kind in ["bag","box","can","bottle","jar","cup","roll","rice","produce","deli","bulk","frozen"]:  # V75: + crates, trays, bins, frozen bags
		var f=material("facing_"+kind,"ffffff",.72,0,.35);f.albedo_texture=load("res://assets/textures/mart/%s.png"%kind);f.vertex_color_use_as_albedo=false
		f.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;f.alpha_scissor_threshold=.5;f.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for key in mats:
		var path="res://assets/materials/v33_"+key+".tres";ResourceSaver.save(mats[key],path);mats[key].take_over_path(path)

# ------------------------------------------------------------------ geometry helpers
func mesh(parent,label,shape,p,mat):
	var n=MeshInstance3D.new();n.name=label;n.mesh=shape;n.position=p;n.material_override=mats[mat];parent.add_child(n,true);return n
func box(parent,label,p,size,mat,solid=true):
	var shape=BoxMesh.new();shape.size=size;var n=mesh(parent,label,shape,p,mat)
	if solid:
		var b=StaticBody3D.new();n.add_child(b);b.set_meta("foot_surface","wood" if mat in ["wood","oak","floor_wood"] else ("fabric" if mat in ["cloth","foam"] else "tile"))
		var c=CollisionShape3D.new();var s=BoxShape3D.new();s.size=size;c.shape=s;b.add_child(c)
	return n
func sphere(parent,label,p,size,mat):
	var s=SphereMesh.new();s.radius=.5;s.height=1;s.radial_segments=24;s.rings=12;var n=mesh(parent,label,s,p,mat);n.scale=size;return n
func cylinder(parent,label,p,r,h,mat,solid=false):
	var s=CylinderMesh.new();s.top_radius=r;s.bottom_radius=r;s.height=h;s.radial_segments=24;var n=mesh(parent,label,s,p,mat)
	if solid:
		var b=StaticBody3D.new();n.add_child(b);var c=CollisionShape3D.new();var sh=CylinderShape3D.new();sh.radius=r;sh.height=h;c.shape=sh;b.add_child(c)
	return n
func marker(parent,label,p):
	var n=Marker3D.new();n.name=label;n.position=p;parent.add_child(n);return n

# ------------------------------------------------------------------ modules
func finish_module(key,n):
	flatten(n);own(n,n);var pack=PackedScene.new();assert(pack.pack(n)==OK)
	var path="res://scenes/modules/v33/"+key+".tscn";assert(ResourceSaver.save(pack,path)==OK);pack.take_over_path(path);packs[key]=pack;n.free()
func replace_materials(n,from_legacy=false):
	for c in n.get_children():
		if c is Label3D:c.free();continue
		replace_materials(c,from_legacy)
	if not n is MeshInstance3D:return
	for i in n.mesh.get_surface_count():
		var old=n.get_active_material(i)
		if old==null or old is ShaderMaterial:continue
		var key=str(old.resource_name).trim_prefix("V33_").trim_prefix("V29_")
		if mats.has(key):n.set_surface_override_material(i,mats[key])
		elif from_legacy and old is StandardMaterial3D:
			var copy=old.duplicate();copy.roughness=maxf(copy.roughness,.38)
			if copy.emission_enabled:copy.emission_energy_multiplier=minf(copy.emission_energy_multiplier,.8)
			n.set_surface_override_material(i,copy)
	if from_legacy and n.material_override is StandardMaterial3D:
		var copy=n.material_override.duplicate();copy.roughness=maxf(copy.roughness,.38)
		if copy.emission_enabled:copy.emission_energy_multiplier=minf(copy.emission_energy_multiplier,.8)
		n.material_override=copy
func collision_shape(data,origin:Vector3)->CollisionShape3D:
	## A catalog collision entry (box / cylinder / convex / V82 trimesh), placed relative to origin.
	var c=CollisionShape3D.new();c.position=v(data.get("pos",[0,0,0]))-origin
	if data.has("auto"):c.name="Auto_"+str(data.auto).validate_node_name()
	if data.shape=="box":
		var s=BoxShape3D.new();s.size=v(data.size);c.shape=s
		if data.has("rot"):c.rotation_degrees=v(data.rot)
	elif data.shape=="convex":
		var s=ConvexPolygonShape3D.new();var pts=PackedVector3Array()
		for q in data.points:pts.append(v(q))
		s.points=pts;c.shape=s
	elif data.shape=="trimesh":
		var s=ConcavePolygonShape3D.new();var pts=PackedVector3Array()
		for q in data.faces:pts.append(v(q))
		s.set_faces(pts);s.backface_collision=true;c.shape=s
	else:
		var s=CylinderShape3D.new();s.radius=data.radius;s.height=data.height;c.shape=s
	return c
# V82: the legacy ride scenes (wheel, carousel) only collided on their main bodies. Every visible mesh of at least
# LEGACY_MIN that their own collisions don't already cover gets its exact triangles as collision, on the body that
# moves it (the carousel Deck) or a new body under its parent (an AnimatableBody under the wheel's turning Rotor).
const LEGACY_MIN=.9
const LEGACY_SKIP=["Eye","Pupil","EyeReflection","Smile","Glow","Light","Bulb","Water"]
func rel_xf(node:Node,top:Node)->Transform3D:
	var t=Transform3D.IDENTITY;var cur=node
	while cur and cur!=top:
		if cur is Node3D:t=cur.transform*t
		cur=cur.get_parent()
	return t
func legacy_auto(n:Node3D):
	var shapes=[]
	for c in n.find_children("*","CollisionShape3D",true,false):shapes.append(c)
	var covered=func(p:Vector3)->bool:
		for c in shapes:
			var local=rel_xf(c,n).affine_inverse()*p;var s=c.shape;var m=.14
			if s is BoxShape3D and absf(local.x)<=s.size.x/2+m and absf(local.y)<=s.size.y/2+m and absf(local.z)<=s.size.z/2+m:return true
			if s is CylinderShape3D and absf(local.y)<=s.height/2+m and Vector2(local.x,local.z).length()<=s.radius+m:return true
			if s is SphereShape3D and local.length()<=s.radius+m:return true
			if s is CapsuleShape3D and absf(local.y)<=s.height/2+m and Vector2(local.x,local.z).length()<=s.radius+m:return true
			if s is ConvexPolygonShape3D:
				var aabb=AABB(s.points[0],Vector3.ZERO)
				for q in s.points:aabb=aabb.expand(q)
				if aabb.grow(m).has_point(local):return true
		return false
	var bodies={};var added=0
	for m in n.find_children("*","MeshInstance3D",true,false):
		if m.mesh==null or not m.visible:continue
		var skip=false
		for word in LEGACY_SKIP:
			if word in str(m.name):skip=true
		if skip:continue
		var pts=PackedVector3Array();var faces=PackedVector3Array()
		for s in m.mesh.get_surface_count():
			var a=m.mesh.surface_get_arrays(s);var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var idx=a[Mesh.ARRAY_INDEX]
			if idx==null or idx.is_empty():idx=PackedInt32Array(range(verts.size()))
			var xf=rel_xf(m,n)
			for q in verts:pts.append(xf*q)
			for i in idx:faces.append(xf*verts[i])
		if pts.size()<4:continue
		var box=AABB(pts[0],Vector3.ZERO)
		for q in pts:box=box.expand(q)
		if maxf(box.size.x,maxf(box.size.y,box.size.z))<LEGACY_MIN:continue
		var step=maxi(1,pts.size()/24);var hits=0;var count=0
		for i in range(0,pts.size(),step):
			count+=1
			if covered.call(pts[i]):hits+=1
		if hits>=count*.5:continue
		var body:CollisionObject3D=null;var cur=m.get_parent()
		while cur and cur!=n:
			if cur is CollisionObject3D:body=cur;break
			cur=cur.get_parent()
		if body==null:
			var host=m.get_parent()
			if not bodies.has(host):
				var b:CollisionObject3D=StaticBody3D.new() if host==n else AnimatableBody3D.new()
				if b is AnimatableBody3D:b.sync_to_physics=false
				b.name="AutoBody";b.set_meta("foot_surface","tile");host.add_child(b);bodies[host]=b
			body=bodies[host]
		var shape=ConcavePolygonShape3D.new();shape.backface_collision=true
		var inv=rel_xf(body,n).affine_inverse();var local_faces=PackedVector3Array()
		for q in faces:local_faces.append(inv*q)
		shape.set_faces(local_faces)
		var c=CollisionShape3D.new();c.name="Auto_"+str(m.name);c.shape=shape;body.add_child(c);added+=1
	if added:print("V82_LEGACY_AUTO ",n.get_meta("module_key",n.name)," ",added)
func make_modules():
	DirAccess.make_dir_recursive_absolute("res://scenes/modules/v33")
	for key in catalog:
		var n=node(key);var visual=load("res://assets/models/mapkit_v33/"+key+".glb").instantiate();n.add_child(visual);replace_materials(visual)
		for data in catalog[key].collisions:
			var b=StaticBody3D.new();b.set_meta("foot_surface","fabric" if key in ["sofa","padded_deck","cushion","sack_pile"] else data.get("surface","tile"));n.add_child(b)
			b.add_child(collision_shape(data,Vector3.ZERO))
		for spec in catalog[key].get("nodes",[]):
			# Gameplay nodes; with "mesh" they are visible parts with their own material instance
			# (arcade status lamps, dance tiles, drinkable bottles).
			var mk:Node3D=node(spec.name)
			if spec.has("mesh"):
				var ms=spec.mesh;var mi=MeshInstance3D.new();mi.name=spec.name;mk.free();mk=mi
				if ms.shape=="box":
					var bm=BoxMesh.new();bm.size=v(ms.size);mi.mesh=bm
				else:
					var cm=CylinderMesh.new();cm.top_radius=ms.r;cm.bottom_radius=ms.r;cm.height=ms.h;cm.radial_segments=16;mi.mesh=cm
				var mm:StandardMaterial3D=mats[ms.mat].duplicate();mm.vertex_color_use_as_albedo=false
				if ms.get("glow",false):mm.emission_enabled=true;mm.emission=mm.albedo_color;mm.emission_energy_multiplier=1.2
				mi.material_override=mm
			mk.position=v(spec.pos);mk.rotation_degrees=v(spec.get("rot",[0,0,0]));mk.scale=v(spec.get("scale",[1,1,1]));n.add_child(mk)
			for k in spec.get("meta",{}):mk.set_meta(k,spec.meta[k])
		for k in catalog[key].get("meta",{}):n.set_meta(k,catalog[key].meta[k])
		n.set_meta("module_key",key);n.set_meta("footprint",catalog[key].footprint);finish_module(key,n)
	make_rides()
	for key in legacy:
		var n=load(legacy[key]).instantiate();replace_materials(n,true);n.set_meta("module_key",key)
		if key=="wheel":
			for cabin in n.get_node("Cabins").get_children():
				for old in cabin.find_children("*","MeshInstance3D",true,false):old.visible=false
				cabin.add_child(packs.wheel_cabin.instantiate())
			var motor=packs.wheel_base.instantiate();motor.position=Vector3(0,0,-1.1);n.add_child(motor)
		if key in ["wheel","carousel"]:legacy_auto(n)
		finish_module(key,n)
# V37 rides: a static base module plus one moving body (visual + collisions from the kit).
# The moving part is modelled at rest in place; the body sits at the pivot so it can turn/swing.
const RIDES={
	"teacups":{"base":"teacup_base","moving":"teacup_spinner","body":"Deck","meta":{"carousel":true,"spin":.95}},
	"vr_ride":{"base":"vr_base","moving":"vr_spinner","body":"Deck","meta":{"carousel":true,"spin":.7}},
	"spin_disc":{"base":"spin_post","moving":"spin_deck","body":"Deck","meta":{"carousel":true,"spin":1.7}},  # V73: a bit faster (the landings are 2.6 away now)
	"swing_bridge":{"base":"swing_frame","moving":"swing_deck","body":"Boat","pivot":[0,6.0,0],"meta":{"swing_ride":true,"amplitude":.45,"period":3.0}},
	"pirate_ship":{"base":"pirate_frame","moving":"pirate_boat","body":"Boat","pivot":[0,11.6,0],"meta":{"swing_ride":true,"amplitude":.48,"period":6.3}}}
func make_rides():
	for key in RIDES:
		var spec=RIDES[key]
		if not (catalog.has(spec.base) and catalog.has(spec.moving)):continue
		var n=node(key);n.add_child(packs[spec.base].instantiate())
		var pivot=v(spec.get("pivot",[0,0,0]))
		var body=AnimatableBody3D.new();body.name=spec.body;body.sync_to_physics=false;body.position=pivot;n.add_child(body)
		body.set_meta("foot_surface","tile")
		var vis=load("res://assets/models/mapkit_v33/"+spec.moving+".glb").instantiate();vis.position=-pivot;body.add_child(vis);replace_materials(vis)
		for data in catalog[spec.moving].collisions:body.add_child(collision_shape(data,pivot))
		for k in spec.meta:n.set_meta(k,spec.meta[k])
		n.set_meta("pivot",pivot);n.set_meta("module_key",key);n.set_meta("footprint",catalog[spec.base].footprint);finish_module(key,n)
	if catalog.has("ferris_frame") and catalog.has("ferris_rotor") and catalog.has("ferris_cabin"):
		# V83 big Ferris wheel: static frame, the turning rotor (rims and spokes either side of the cabins' plane) and
		# free-hanging cabins, each a kinematic body moved by attractions.gd.
		var meta=catalog.ferris_rotor.meta;var n=node("big_wheel");n.add_child(packs.ferris_frame.instantiate())
		var rotor=node("Rotor");rotor.position=Vector3(0,meta.wheel_hub,0);n.add_child(rotor)
		var rb=AnimatableBody3D.new();rb.name="RotorBody";rb.sync_to_physics=false;rb.set_meta("foot_surface","tile");rotor.add_child(rb)
		var rv=load("res://assets/models/mapkit_v33/ferris_rotor.glb").instantiate();rb.add_child(rv);replace_materials(rv)
		for data in catalog.ferris_rotor.collisions:rb.add_child(collision_shape(data,Vector3.ZERO))
		var cabins=node("Cabins");n.add_child(cabins)
		var colours=["paint_red","paint_blue","yellow","paint_pink","teal"]
		for i in int(meta.wheel_count):
			var phase=i*TAU/float(meta.wheel_count)
			var body=AnimatableBody3D.new();body.name="Cabin%d"%i;body.sync_to_physics=false;body.set_meta("phase",phase);body.set_meta("foot_surface","tile")
			body.position=Vector3(cos(phase)*meta.wheel_radius,meta.wheel_hub+sin(phase)*meta.wheel_radius-meta.cabin_hang,0);cabins.add_child(body)
			var vis=load("res://assets/models/mapkit_v33/ferris_cabin.glb").instantiate();body.add_child(vis);replace_materials(vis)
			for m in vis.find_children("*","MeshInstance3D",true,false):
				if str(m.name)=="V33_paint_red":m.material_override=mats[colours[i%colours.size()]] # walls + roof
			for data in catalog.ferris_cabin.collisions:body.add_child(collision_shape(data,Vector3.ZERO))
		n.set_meta("ferris_wheel",true);n.set_meta("wheel_radius",meta.wheel_radius);n.set_meta("wheel_hub",meta.wheel_hub);n.set_meta("cabin_hang",meta.cabin_hang);n.set_meta("wheel_speed",.25)
		n.set_meta("module_key","big_wheel");n.set_meta("footprint",[2*meta.wheel_radius+4,8.8]);finish_module("big_wheel",n)
	if catalog.has("bumper_rink") and catalog.has("bumper_car"):
		# V45 bumper cars: the rink plus four free cars driven by scripts/bumper_cars.gd.
		var n=node("bumper_cars");n.add_child(packs.bumper_rink.instantiate())
		var colours=["paint_red","paint_blue","yellow","paint_pink"]
		for i in 4:
			var car=node("Car%d"%i);car.set_meta("bumper_car",true);n.add_child(car)
			car.position=Vector3(-6.0 if i%2==0 else 6.0,0,-3.5 if i<2 else 3.5);car.rotation.y=0.0 if i%2==0 else PI
			var body=AnimatableBody3D.new();body.name="Body";body.sync_to_physics=false;body.set_meta("foot_surface","tile");car.add_child(body)
			var vis=load("res://assets/models/mapkit_v33/bumper_car.glb").instantiate();body.add_child(vis);replace_materials(vis)
			for m in vis.find_children("*","MeshInstance3D",true,false):
				if str(m.name)=="V33_paint_red":m.material_override=mats[colours[i]] # meshes are merged per material; paint_red is the body
			for data in catalog.bumper_car.collisions.filter(func(d):return d.shape=="box"):
				var c=CollisionShape3D.new();c.position=v(data.pos);var s=BoxShape3D.new();s.size=v(data.size);c.shape=s;body.add_child(c)
		n.set_meta("bumper_rink",true);n.set_meta("rink_half",Vector2(8.8,6.3));n.set_meta("module_key","bumper_cars");n.set_meta("footprint",catalog.bumper_rink.footprint);finish_module("bumper_cars",n)

# ------------------------------------------------------------------ map pieces
func place(data):
	var n=packs[data.key].instantiate();n.name=data.name;room.get_node("Furniture").add_child(n,true);n.position=v(data.pos);n.rotation.y=deg_to_rad(data.angle);n.scale=Vector3.ONE*data.scale
	if data.has("support_top"):n.set_meta("support_top",data.support_top);n.set_meta("zone",data.zone)
	if data.has("variant"):n.set_meta("food_variant",data.variant)
	if data.has("moving"):
		n.set_meta("moving_platform",true);n.set_meta("travel",v(data.moving.travel));n.set_meta("period",data.moving.period);n.set_meta("phase",data.moving.phase)
	if data.has("sink"):
		n.set_meta("platform_kind","sink");n.set_meta("platform_size",Vector2(2.08,2.08));n.set_meta("platform_top",0.0);n.set_meta("capacity",int(data.sink))
	if data.has("blink"):n.set_meta("blink",data.blink)
	if data.has("float_platform"):
		n.set_meta("platform_kind","float");n.set_meta("platform_size",Vector2(2,2));n.set_meta("platform_top",.84);n.set_meta("capacity",2)
	return n
func island(data):
	# V39 攀登顶峰: an island in a shallow lagoon. Sea bed at floor_y, sea surface just below 0,
	# invisible boundary walls, distant green hills; no ceiling.
	var a=room.get_node("Architecture");var d=room.get_node("Dressing");var fy=float(data.get("floor_y",-2.2))
	box(a,"Sea bed",Vector3(0,fy-.2,0),Vector3(half.x*2,.4,half.y*2),"sand")
	box(d,"Far sea bed",Vector3(0,fy-.25,0),Vector3(600,.3,600),"sand",false)
	var sea=box(d,"Sea",Vector3(0,-.32,0),Vector3(600,.02,600),"sea",false);sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# V73: the lagoon is wading water over the whole map (splash going in, wet steps, foam ring); it keeps its sea look.
	sea.set_meta("splash_pool",true);sea.set_meta("pool_half_size",half);sea.set_meta("pool_depth",-.32-fy);sea.set_meta("keep_material",true)
	for s in [[Vector3(-half.x,30,0),Vector3(.4,80,half.y*2)],[Vector3(half.x,30,0),Vector3(.4,80,half.y*2)],[Vector3(0,30,-half.y),Vector3(half.x*2,80,.4)],[Vector3(0,30,half.y),Vector3(half.x*2,80,.4)]]:
		var b=StaticBody3D.new();b.name="Boundary";a.add_child(b);b.position=s[0];var c=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=s[1];c.shape=sh;b.add_child(c)
	var r=RandomNumberGenerator.new();r.seed=39
	for i in 14:
		var ang=i*TAU/14+r.randf_range(-.15,.15);var dist=r.randf_range(140,200)
		var hill=sphere(d,"Far hill",Vector3(cos(ang)*dist,-6,sin(ang)*dist),Vector3(r.randf_range(60,110),r.randf_range(26,48),r.randf_range(40,70)),"grass");hill.rotation.y=-ang
	for spec in data.boxes:
		var n=box(d,spec.name,v(spec.pos),v(spec.size),spec.mat,spec.solid)
		if spec.has("rot"):n.rotation_degrees=v(spec.rot)
		else:n.rotation.y=deg_to_rad(spec.angle)
func pits(list,floor_mat,W,D):
	## V60: sunken pools cut into the floor. Each pit: x0 x1 z0 z1, bed y, water y, optional swirl (u/s of
	## current round its centre). The floor is laid as strips around the holes; each pit gets a tiled bed and
	## walls, a marble coping and a water surface (splashes; wading is slow; swirl pushes you round).
	var a=room.get_node("Architecture");var d=room.get_node("Dressing")
	var xs=[-half.x,half.x];var zs=[-half.y,half.y]
	for p in list:
		for v in [float(p.x0),float(p.x1)]:
			if v not in xs:xs.append(v)
		for v in [float(p.z0),float(p.z1)]:
			if v not in zs:zs.append(v)
	xs.sort();zs.sort()
	for j in zs.size()-1:
		var run=-1
		for i in xs.size():
			var hole=true
			if i<xs.size()-1:
				hole=false;var cx=(xs[i]+xs[i+1])/2;var cz=(zs[j]+zs[j+1])/2
				for p in list:
					if cx>float(p.x0) and cx<float(p.x1) and cz>float(p.z0) and cz<float(p.z1):hole=true
			if not hole and run<0:run=i
			if hole and run>=0:
				box(a,"Floor",Vector3((xs[run]+xs[i])/2,-.2,(zs[j]+zs[j+1])/2),Vector3(xs[i]-xs[run],.4,zs[j+1]-zs[j]),floor_mat);run=-1
	for p in list:
		var x0=float(p.x0);var x1=float(p.x1);var z0=float(p.z0);var z1=float(p.z1);var by=float(p.bed);var wy=float(p.water);var c=Vector3((x0+x1)/2,0,(z0+z1)/2)
		var wm=str(p.get("wall","tile"));var em=str(p.get("edge","marble"))
		box(a,"Pool bed",Vector3(c.x,by-.2,c.z),Vector3(x1-x0,.4,z1-z0),wm)
		for s in [-1,1]:
			box(a,"Pool wall",Vector3(c.x,by/2,z0+.15 if s<0 else z1-.15),Vector3(x1-x0,-by,.3),wm)
			box(a,"Pool wall",Vector3(x0+.15 if s<0 else x1-.15,by/2,c.z),Vector3(.3,-by,z1-z0-.6),wm)
			box(d,"Coping",Vector3(c.x,.012,(z0-.25) if s<0 else (z1+.25)),Vector3(x1-x0+1.0,.02,.5),em,false)
			box(d,"Coping",Vector3((x0-.25) if s<0 else (x1+.25),.012,c.z),Vector3(.5,.02,z1-z0),em,false)
		var w=box(d,"Pool water",Vector3(c.x,wy,c.z),Vector3(x1-x0-.6,.02,z1-z0-.6),"water",false)
		w.set_meta("splash_pool",true);w.set_meta("pool_half_size",Vector2((x1-x0)/2-.3,(z1-z0)/2-.3));w.set_meta("pool_depth",wy-by);w.set_meta("shallows",true);w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if p.has("swirl"):w.set_meta("swirl",float(p.swirl))
		if p.has("steam"):w.set_meta("steam",true)
		if p.has("name"):w.name=str(p.name)
func river(spec,floor_mat,W,D):
	## V58: a band of shallows across the map (z0 = north edge, z1 = south edge): the floor is cut out, a bed at
	## bed_y, sloped banks of "bank" length on both sides, and a black water surface (splashes, wading).
	var a=room.get_node("Architecture");var d=room.get_node("Dressing")
	var z0=float(spec.z0);var z1=float(spec.z1);var by=float(spec.bed_y);var wy=float(spec.water_y);var bank=float(spec.bank)
	box(a,"Floor",Vector3(0,-.2,(-half.y+z0)/2),Vector3(W,.4,z0+half.y),floor_mat)
	box(a,"Floor",Vector3(0,-.2,(z1+half.y)/2),Vector3(W,.4,half.y-z1),floor_mat)
	box(a,"River bed",Vector3(0,by-.2,(z0+z1)/2),Vector3(W,.4,z1-z0),floor_mat)
	var L=Vector2(bank,-by).length();var ang=atan2(-by,bank)
	for s in [-1,1]:
		var edge=z0 if s<0 else z1
		var mid=Vector3(0,by/2,edge-s*bank/2)
		var slab=box(a,"River bank",mid+Vector3(0,-.3*cos(ang),s*.3*sin(ang)),Vector3(W,.6,L),floor_mat)
		slab.rotation.x=-s*ang if s>0 else ang
	var water=box(d,"Shallows",Vector3(0,wy,(z0+z1)/2),Vector3(W,.02,z1-z0),"black_water",false)
	water.set_meta("splash_pool",true);water.set_meta("pool_half_size",Vector2(W/2,(z1-z0)/2));water.set_meta("pool_depth",wy-by);water.set_meta("shallows",true);water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func architecture(data):
	if data.theme=="island":island(data);return
	var a=room.get_node("Architecture");var d=room.get_node("Dressing");var h=float(data.height);var outdoor=data.theme in ["park","market","winter","yomi"]
	var W=half.x*2;var D=half.y*2
	var floor_mat={"home":"floor_wood","cafe":"floor_wood","arcade":"cloth","summit":"foam","market":"concrete","park":"concrete","glass":"rubber","store":"store_floor","winter":"lake","depot":"depot_floor","yomi":"yomi_ground","spa":"spa_floor"}.get(data.theme,"tile")
	if data.has("pits"):pits(data.pits,floor_mat,W,D)
	elif data.has("river"):river(data.river,floor_mat,W,D)
	else:box(a,"Floor",Vector3(0,-.2,0),Vector3(W,.4,D),floor_mat)
	var wall_mat={"market":"brick","park":"brick","home":"wallpaper","cafe":"paint_dark","arcade":"paint_dark","glass":"bridge_wall","depot":"corrugated","spa":"spa_wall"}.get(data.theme,"plaster")
	if data.has("wall_mat"):wall_mat=data.wall_mat # V63: a theme can be re-dressed per map
	var wall_h=9.5 if outdoor else h
	if data.theme=="market":wall_h=12.0
	# V45 park: tall backdrop walls painted with meadow, hills and sky (park_mural.gdshader).
	var mural=null
	if data.theme=="park":
		wall_h=24.0;mural=ShaderMaterial.new();mural.shader=load("res://assets/materials/park_mural.gdshader")
	if data.theme=="yomi":
		# V58 彼岸参道: walls painted as the underworld night: purple sky, black hills, red lily glow.
		wall_h=64.0;mural=ShaderMaterial.new();mural.shader=load("res://assets/materials/yomi_mural.gdshader");mural.set_shader_parameter("arena_half",half);mural.set_shader_parameter("horizon",float(data.get("mural_horizon",12.0)))
	if data.theme=="winter":
		# V55 除除冰: tall walls painted as a snowy valley round the frozen lake (winter_mural.gdshader).
		wall_h=64.0;mural=ShaderMaterial.new();mural.shader=load("res://assets/materials/winter_mural.gdshader");mural.set_shader_parameter("arena_half",half);mural.set_shader_parameter("horizon",float(data.get("mural_horizon",22.0)))
	# V84: a layout may paint some sides only (m()['mural'] = 'street' -> street_mural.gdshader on m()['mural_sides'] of
	# W / E / N / S); the other sides keep the theme's wall.
	var mural_sides=["W","E","N","S"];var mural_h=wall_h
	if data.has("mural"):
		mural=ShaderMaterial.new();mural.shader=load("res://assets/materials/%s_mural.gdshader"%data.mural);mural.set_shader_parameter("arena_half",half)
		mural_sides=data.get("mural_sides",mural_sides);mural_h=float(data.get("mural_height",40.0));mural.set_shader_parameter("top",mural_h)
	for x in [-half.x,half.x]:
		var painted=mural!=null and ("W" if x<0 else "E") in mural_sides;var h_side=mural_h if painted and data.has("mural") else wall_h
		var w=box(a,"SideWall",Vector3(x,h_side/2,0),Vector3(.4,h_side,D),wall_mat)
		if painted:w.material_override=mural
	# V85: m()['mural_base'] = {'S': 5.2} keeps the theme wall (brick) on that side up to that height, painted above.
	var mural_base=data.get("mural_base",{})
	for z in [-half.y,half.y]:
		var side="N" if z<0 else "S"
		var painted=mural!=null and side in mural_sides;var h_side=mural_h if painted and data.has("mural") else wall_h
		var b=float(mural_base.get(side,0.0)) if painted else 0.0
		if b>0:
			box(a,"EndWall",Vector3(0,b/2,z),Vector3(W,b,.4),wall_mat)
			box(d,"Wall cap",Vector3(0,b+.09,z-signf(z)*.08),Vector3(W,.18,.56),"concrete",false)
		var w=box(a,"EndWall",Vector3(0,b+(h_side-b)/2,z),Vector3(W,h_side-b,.4),wall_mat)
		if painted:w.material_override=mural
	for x in ([] if mural and not data.has("mural") else [-half.x+.28,half.x-.28]):
		if mural and ("W" if x<0 else "E") in mural_sides:continue
		box(d,"Skirting",Vector3(x,.26,0),Vector3(.14,.5,D-.4),"wood" if data.theme=="home" else "iron",false)
		if not outdoor and data.theme!="glass":box(d,"Wall band",Vector3(x,4.5,0),Vector3(.10,.12,D-.4),"wood" if data.theme=="home" else ("paint_red" if data.theme=="store" else ("yellow" if data.theme=="depot" else ("gold" if data.theme=="spa" else "teal"))),false)
		# Damp stain along the base of every wall.
		if data.theme not in ["glass","store","depot","spa"]:box(d,"Damp line",Vector3(signf(x)*(half.x-.225),1.25,0),Vector3(.03,1.5,D-.6),"rust" if data.theme in ["market","bath"] else "cream",false).transparency=.6
	if data.theme=="home":
		# Wainscot: dark panelling to chair-rail height under the wallpaper.
		for x in [-(half.x-.26),half.x-.26]:
			box(d,"Wainscot",Vector3(x,1.6,0),Vector3(.06,3.2,D-.4),"wood",false);box(d,"Chair rail",Vector3(x,3.25,0),Vector3(.12,.16,D-.4),"oak",false)
		for z in [-(half.y-.26),half.y-.26]:
			box(d,"Wainscot",Vector3(0,1.6,z),Vector3(W-.4,3.2,.06),"wood",false);box(d,"Chair rail",Vector3(0,3.25,z),Vector3(W-.4,.16,.12),"oak",false)
	if data.theme in ["cafe","arcade"]:
		var r=RandomNumberGenerator.new();r.seed=33
		for i in 10:
			var side=-1 if i%2==0 else 1;var z=-21+i*4.6
			var p=box(d,"Torn poster",Vector3(side*(half.x-.24),r.randf_range(4.5,7.5),z),Vector3(.02,r.randf_range(1.8,2.8),r.randf_range(1.3,2.0)),"poster",false);p.rotation.x=r.randf_range(-.06,.06)
	if data.theme=="glass":box(a,"Ceiling",Vector3(0,h,0),Vector3(W,.25,D),"bridge_ceiling",false)
	elif data.theme=="depot":
		# Corrugated roof on steel trusses. V118: two long open skylights (x 12..16 each side, z -30..46) let the
		# low sun in as shafts. The roof is 4 units thick: a thin one leaks sunlight into the volumetric haze
		# through shadow bias. Glazing casts no shadow; the ribs under it stripe the shafts.
		var x0=-half.x;var x1=half.x;var z0=-half.y;var z1=half.y
		var slabs=[[x0,-16.0,z0,z1],[-12.0,12.0,z0,z1],[16.0,x1,z0,z1],[-16.0,-12.0,z0,-30.0],[-16.0,-12.0,46.0,z1],[12.0,16.0,z0,-30.0],[12.0,16.0,46.0,z1]]
		for i in slabs.size():
			var s=slabs[i]
			box(a,"Ceiling" if i==0 else "Roof slab",Vector3((s[0]+s[1])*.5,h+1.85,(s[2]+s[3])*.5),Vector3(s[1]-s[0],4.0,s[3]-s[2]),"corrugated",false)
		for sx in [-14.0,14.0]:
			var glaze=box(d,"Skylight glazing",Vector3(sx,h+3.7,8.0),Vector3(4.0,.05,76.0),"glass",false);glaze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			box(d,"Skylight rail",Vector3(sx,h-.1,8.0),Vector3(.22,.35,76.0),"iron",false)
			var z=-30.0
			while z<=46.0:
				box(d,"Skylight rib",Vector3(sx,h+.4,z),Vector3(4.0,1.2,.22),"iron",false);z+=2.6
		for i in int(D/8)+1:
			box(d,"Roof truss",Vector3(0,h-.6,-half.y+2+i*8.0),Vector3(W-.5,1.0,.3),"iron",false);box(d,"Truss chord",Vector3(0,h-2.4,-half.y+2+i*8.0),Vector3(W-.5,.25,.25),"iron",false)
		for x in [-24.0,-8.0,8.0,24.0]:box(d,"Purlin",Vector3(x,h-.3,0),Vector3(.3,.4,D-.5),"iron",false)
	elif CINE.has(data.theme) and not CINE[data.theme].outdoor:
		# V120: plaster ceiling with two long skylights between the light rows (the lookdev cut), glazed, cream ribs.
		# 4 units thick for the same reason as the depot roof (sun leaking into the haze through shadow bias).
		var hx=half.x;var w=maxf(4.0,hx*.14);var sa=-hx*.35-w*.5;var sb=hx*.35-w*.5
		var zs=-half.y+D*.15;var ze=half.y-D*.15
		var slabs=[[-hx,sa,-half.y,half.y],[sa+w,sb,-half.y,half.y],[sb+w,hx,-half.y,half.y],[sa,sa+w,-half.y,zs],[sa,sa+w,ze,half.y],[sb,sb+w,-half.y,zs],[sb,sb+w,ze,half.y]]
		for i in slabs.size():
			var s=slabs[i]
			box(a,"Ceiling" if i==0 else "Roof slab",Vector3((s[0]+s[1])*.5,h+1.85,(s[2]+s[3])*.5),Vector3(s[1]-s[0],4.0,s[3]-s[2]),"plaster",false)
		for i in int(D/12)+1:box(d,"Ceiling beam",Vector3(0,h-.2,-half.y+2+i*12.0),Vector3(W-.5,.35,.28),"cream",false)
		for xa in [sa,sb]:
			var glaze=box(d,"Skylight glazing",Vector3(xa+w*.5,h+3.7,(zs+ze)*.5),Vector3(w,.05,ze-zs),"glass",false);glaze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var z=zs
			while z<=ze:
				box(d,"Skylight rib",Vector3(xa+w*.5,h+.4,z),Vector3(w,1.0,.3),"cream",false);z+=2.6
	elif not outdoor:
		box(a,"Ceiling",Vector3(0,h,0),Vector3(W,.25,D),"plaster",false)
		for i in int(D/12)+1:box(d,"Ceiling beam",Vector3(0,h-.2,-half.y+2+i*12.0),Vector3(W-.5,.35,.28),"cream",false)
	if data.theme in ["cafe","bath"]:
		for z in ([-16,0,16] if half.y<27 else [-22,-8,8,22]):
			box(d,"Window recess",Vector3(-half.x+.26,7.7,z),Vector3(.08,3.1,7.3),"iron",false)
			box(d,"Frosted glazing",Vector3(-half.x+.32,7.7,z),Vector3(.05,2.8,7),"screen",false)
			for dz in [-2.3,0,2.3]:box(d,"Window mullion",Vector3(-half.x+.39,7.7,z+dz),Vector3(.10,2.8,.10),"cream",false)
	for spec in data.boxes:
		var n=box(d,spec.name,v(spec.pos),v(spec.size),spec.mat,spec.solid)
		if spec.has("rot"):n.rotation_degrees=v(spec.rot)
		else:n.rotation.y=deg_to_rad(spec.angle)
func lighting(data):
	var parent=room.get_node("Lighting");var env=WorldEnvironment.new();env.name="Environment";env.environment=Environment.new();var e=env.environment;parent.add_child(env)
	var outdoor=data.theme in ["park","market","island","winter","yomi"];var night=data.theme in ["market","arcade","yomi"]
	e.background_mode=Environment.BG_SKY;var sky=Sky.new();var sm=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color("1d2836") if night else Color("7d9fb2");sm.sky_horizon_color=Color("44505a") if night else Color("cfd6d2")
	if data.theme=="park":sm.sky_top_color=Color("5d9fd4");sm.sky_horizon_color=Color("c4e2f0")
	sm.ground_bottom_color=Color("232a2b");sm.ground_horizon_color=Color("525d5e");sm.sun_angle_max=18;sky.sky_material=sm;e.sky=sky
	# Readable but moody: cool low ambient, warm practical pools, a little air.
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("8ea2b4") if night else Color("c9d3cf");e.ambient_light_energy=.42 if night else (.40 if outdoor else .30)
	if data.theme=="home":e.ambient_light_color=Color("c8b9a0")
	if data.has("ambient"):e.ambient_light_color=Color(data.ambient[0]);e.ambient_light_energy=float(data.ambient[1])
	if data.theme=="glass":e.ambient_light_color=Color("a296bd");e.ambient_light_energy=.36
	if data.theme=="store":e.ambient_light_color=Color("e6ece8");e.ambient_light_energy=.46
	if data.theme=="depot":e.ambient_light_color=Color("e2e8ec");e.ambient_light_energy=.44
	if data.theme=="spa":e.ambient_light_color=Color("eadcc4");e.ambient_light_energy=.27;e.fog_density=.0018;e.fog_light_color=Color("cfc6b4");e.tonemap_exposure=.95
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.tonemap_exposure=1.05
	e.ssao_enabled=true;e.ssao_radius=2.0;e.ssao_intensity=1.4;e.ssao_detail=.6
	e.ssil_enabled=true;e.ssil_intensity=.9
	e.glow_enabled=true;e.glow_intensity=.35;e.glow_bloom=.06;e.glow_hdr_threshold=1.1
	e.fog_enabled=true;e.fog_light_color=Color("3a4652") if night else Color("aab4b0");e.fog_density=.006 if night else .004;e.fog_aerial_perspective=.2
	if data.theme=="park":e.fog_sky_affect=0.0 # the real sky has to meet the painted sky on the backdrop walls
	if data.theme=="glass":e.fog_light_color=Color("2a2036");e.fog_density=.0012;e.fog_aerial_perspective=0.0 # keep the far end wall readable
	e.adjustment_enabled=true;e.adjustment_saturation=1.05;e.adjustment_contrast=1.06
	var sun=DirectionalLight3D.new();sun.name="Sun";sun.rotation_degrees=Vector3(-52,-28,0)
	sun.light_color=Color("9db3d6") if night else Color("f2ead8");sun.light_energy=.38 if night else .8;sun.shadow_enabled=true;sun.directional_shadow_max_distance=90;parent.add_child(sun)
	if data.theme=="winter":
		# Crisp, bright winter day over the frozen lake.
		sm.sky_top_color=Color("6f9fd8");sm.sky_horizon_color=Color("d7e6f2");sm.ground_horizon_color=Color("c9d8e4");sm.ground_bottom_color=Color("8fa6b8")
		e.ambient_light_color=Color("d8e6f4");e.ambient_light_energy=.6;e.fog_sky_affect=0.0;e.fog_light_color=Color("dfe8f0");e.fog_density=.0025
		sun.rotation_degrees=Vector3(-48,-35,0);sun.light_color=Color("fff4e6");sun.light_energy=1.05;sun.directional_shadow_max_distance=120
	if data.theme=="yomi":
		# Underworld night: violet sky, thick dusk-red mist, faint cold moonlight.
		sm.sky_top_color=Color("0b0614");sm.sky_horizon_color=Color("3a1430");sm.ground_horizon_color=Color("2a1020");sm.ground_bottom_color=Color("0a0508")
		e.ambient_light_color=Color("9a86c0");e.ambient_light_energy=.42;e.fog_sky_affect=0.0;e.fog_light_color=Color("3a1a3a");e.fog_density=.011;e.glow_intensity=.7;e.glow_bloom=.12
		sun.rotation_degrees=Vector3(-40,150,0);sun.light_color=Color("aeb6ff");sun.light_energy=.32;sun.directional_shadow_max_distance=110
	if data.theme=="island":
		# Bright tropical noon over the lagoon.
		sm.sky_top_color=Color("2f78e0");sm.sky_horizon_color=Color("95e6ef");sm.ground_horizon_color=Color("5fc6c8");sm.ground_bottom_color=Color("2a7f8a");sm.sun_angle_max=30
		e.ambient_light_color=Color("cfe9f2");e.ambient_light_energy=.62;e.fog_enabled=false;e.adjustment_saturation=1.2
		sun.rotation_degrees=Vector3(-50,-32,0);sun.light_color=Color("fff1d6");sun.light_energy=1.1;sun.directional_shadow_max_distance=140
	var cine=CINE.has(data.theme)
	if cine:
		var c=CINE[data.theme]
		# V118 art direction 「电影感写实 · 可读版」: warm low sun through the skylights against a cool fill, haze for
		# depth and shafts, filmic highlight roll-off with the colour put back afterwards. scripts/map_look.gd switches
		# SDFGI / volumetric haze / SSR by the graphics setting and sets the fill; the values here are the 精细 look.
		room.set_meta("look","cine");room.set_meta("look_outdoor",c.outdoor);room.set_meta("look_fill",c.fill);room.set_meta("look_fill_color",Color(.55,.65,.82))
		sm.sky_top_color=Color(.28,.46,.76);sm.sky_horizon_color=Color(.84,.82,.76);sm.sky_energy_multiplier=1.15
		e.ambient_light_color=Color(.55,.65,.82);e.ambient_light_energy=c.fill;e.reflected_light_source=Environment.REFLECTION_SOURCE_BG
		e.tonemap_mode=Environment.TONE_MAPPER_AGX;e.tonemap_exposure=c.exposure;e.tonemap_agx_contrast=1.35
		e.adjustment_contrast=1.0;e.adjustment_saturation=1.2
		e.sdfgi_use_occlusion=true;e.sdfgi_cascades=4;e.sdfgi_min_cell_size=.4;e.sdfgi_bounce_feedback=.7;e.sdfgi_energy=1.3;e.sdfgi_read_sky_light=true
		e.ssil_enabled=false;e.ssao_radius=1.2;e.ssao_intensity=1.6;e.ssao_detail=.6;e.ssao_light_affect=.05
		e.ssr_max_steps=96;e.ssr_fade_in=.12;e.ssr_fade_out=2.5;e.ssr_depth_tolerance=.5
		e.fog_enabled=false
		e.volumetric_fog_density=c.haze;e.volumetric_fog_albedo=Color(.96,.92,.86);e.volumetric_fog_anisotropy=.6;e.volumetric_fog_length=140
		e.volumetric_fog_detail_spread=2.0;e.volumetric_fog_gi_inject=.2;e.volumetric_fog_ambient_inject=0.0;e.volumetric_fog_sky_affect=0.0
		e.glow_intensity=.35;e.glow_bloom=.03;e.glow_hdr_threshold=1.0;e.glow_strength=1.0
		sun.transform=Transform3D(Basis.looking_at(c.sun.normalized(),Vector3.UP),Vector3.ZERO)
		sun.light_color=c.sun_color;sun.light_energy=4.2;sun.light_angular_distance=.6
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS;sun.directional_shadow_max_distance=120;sun.shadow_blur=1.4;sun.light_volumetric_fog_energy=c.sun_haze
		var probe=ReflectionProbe.new();probe.name="Reflections";probe.size=Vector3(half.x*2+4,40,half.y*2+4);probe.position=Vector3(0,16,0)  # up to the roof: walls outside it mirror the blue sky
		probe.box_projection=true;probe.interior=not c.outdoor;probe.update_mode=ReflectionProbe.UPDATE_ONCE;probe.max_distance=140;parent.add_child(probe)
	for i in data.lights.size():
		var spec=data.lights[i]
		if cine:
			# Cool practicals as downlights: hall lights reach the floor, low lamps are a soft local glow with no haze cone.
			var o=v(spec.pos);var sp=SpotLight3D.new();sp.name="PracticalLight%d"%i;sp.position=o-Vector3(0,.4,0);sp.rotation=Vector3(-PI/2,0,0)
			sp.light_color=Color(.9,.94,1.0);sp.light_energy=spec.energy*1.5*22.0*clampf(pow(maxf(o.y,1.0)/29.0,2.0),.08,1.0)
			sp.spot_range=56;sp.spot_angle=55;sp.spot_angle_attenuation=.8;sp.light_size=.8;sp.light_volumetric_fog_energy=.45
			if o.y<10.0:sp.light_energy*=.35;sp.spot_angle=75;sp.spot_range=18;sp.light_volumetric_fog_energy=0.0
			# Shadow cost is the big one (17 shadowed spots ≈ 4.4 ms): map_look.gd turns a spot's shadow on from
			# graphics setting "shadow_tier" up — the centre row from 标准, the rest of the hall lights at 精细 only.
			sp.set_meta("shadow_tier",1 if absf(o.x)<1.0 else (2 if o.y>=10.0 else 9))
			sp.shadow_enabled=true;sp.set_meta("quality_shadow",true);parent.add_child(sp)
			if o.y>8 and not CINE[data.theme].outdoor:  # outdoor lamps are posts with their own heads
				box(parent,"Light fixture",o+Vector3.UP*.06,Vector3(2.6,.16,.7),"iron",false)
				box(parent,"Diffuser",o+Vector3.DOWN*.035,Vector3(2.4,.05,.55),"lamp",false)
			continue
		var l=OmniLight3D.new();l.name="PracticalLight%d"%i;l.position=v(spec.pos);l.light_color=Color(spec.color);l.light_energy=spec.energy*1.5;l.omni_range=spec.range;l.omni_attenuation=.9
		l.shadow_enabled=spec.get("shadow",false);l.set_meta("quality_shadow",l.shadow_enabled);parent.add_child(l)
		if not outdoor and spec.pos[1]>8 and data.theme!="glass":
			box(parent,"Light fixture",l.position+Vector3.UP*.06,Vector3(2.6,.16,.7),"iron",false)
			box(parent,"Diffuser",l.position+Vector3.DOWN*.035,Vector3(2.4,.05,.55),"lamp",false)
	for i in data.spots.size():
		var spec=data.spots[i];var s=SpotLight3D.new();s.name="WorkLight%d"%i;parent.add_child(s)
		s.position=v(spec.pos);s.look_at_from_position(v(spec.pos),v(spec.at),Vector3.FORWARD if absf(v(spec.at).x-v(spec.pos).x)+absf(v(spec.at).z-v(spec.pos).z)<.01 else Vector3.UP)
		s.light_color=Color(spec.color);s.light_energy=spec.energy;s.spot_range=spec.range;s.spot_angle=spec.angle;s.spot_attenuation=.8;s.spot_angle_attenuation=.6
		s.shadow_enabled=spec.shadow;s.set_meta("quality_shadow",spec.shadow)
		var shade=cylinder(parent,"Work lamp shade",s.position+Vector3.UP*.15,.32,.32,"iron");var bulb=sphere(parent,"Work lamp bulb",s.position,Vector3(.24,.18,.24),"lamp")
func special(spec):
	var d=room.get_node("Dressing");var g=room.get_node("Gameplay")
	match spec.kind:
		"marker":
			var n=marker(g,spec.name,v(spec.pos));n.rotation.y=deg_to_rad(spec.get("angle",0));n.scale=Vector3.ONE*spec.get("scale",1)
		"frog_badge":
			var n=node("CastFrogEmblem");d.add_child(n);n.position=v(spec.pos);n.scale=Vector3.ONE*spec.scale;n.rotation.y=deg_to_rad(spec.get("angle",0))
			sphere(n,"Head",Vector3.ZERO,Vector3(2,1.65,.60),"yellow")
			for x in [-.52,.52]:
				sphere(n,"Eye inset",Vector3(x,.31,.30),Vector3(.40,.43,.12),"leaf");sphere(n,"Pupil",Vector3(x,.31,.36),Vector3(.20,.23,.07),"black")
			box(n,"Smile",Vector3(0,-.29,.28),Vector3(.70,.035,.035),"black",false)
		"naifrog_statue":
			# V44: the real 奶蛙 model frozen in its laugh pose (scripts/naifrog_statue.gd).
			var n=node("NaifrogStatue");d.add_child(n);n.position=v(spec.pos);n.scale=Vector3.ONE*spec.scale;n.rotation.y=deg_to_rad(spec.get("angle",0))
			n.set_script(load("res://scripts/naifrog_statue.gd"));n.add_child(load("res://assets/models/naifrog.glb").instantiate())
			if spec.has("spout"):n.set_meta("spout",spec.spout)  # V68: a flowing stream from the mouth
			var b=StaticBody3D.new();b.set_meta("foot_surface","tile");n.add_child(b);var c=CollisionShape3D.new();var sh=CylinderShape3D.new();sh.radius=.62;sh.height=2.1;c.shape=sh;c.position.y=1.05;b.add_child(c)
		"ice_field":
			# V55 除除冰: layers of square ice tiles (ice_mode.gd cracks and breaks them).
			var n=node("IceField");g.add_child(n);n.set_meta("fall_y",spec.fall_y);n.set_meta("tile",spec.tile);n.set_meta("layers",spec.layers)
			var ice=ShaderMaterial.new();ice.shader=load("res://assets/materials/ice_tile.gdshader")
			var size=Vector3(float(spec.tile)-.08,float(spec.thick),float(spec.tile)-.08);var count=int(spec.count);var span=float(spec.tile)*count
			var cut=int(spec.get("cut",0))
			for l in spec.layers.size():
				var top=float(spec.layers[l])
				for i in count:
					for j in count:
						# Optional bevelled corners (除除冰's octagonal field).
						if mini(i,count-1-i)+mini(j,count-1-j)<cut:continue
						var body=StaticBody3D.new();body.name="Ice%d_%02d_%02d"%[l,i,j];body.position=Vector3(-span/2+float(spec.tile)*(i+.5),top-size.y/2,-span/2+float(spec.tile)*(j+.5))
						body.set_meta("ice_tile",true);body.set_meta("key","%d_%d_%d"%[l,i,j]);body.set_meta("foot_surface","tile");n.add_child(body)
						var cs=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=size+Vector3(.06,0,.06);cs.shape=sh;body.add_child(cs)
						var m=MeshInstance3D.new();m.name="Ice";var bm=BoxMesh.new();bm.size=size;m.mesh=bm;m.material_override=ice;body.add_child(m)
		"glass_bridge":
			# V47 玻璃桥: rows of paired panes. party_modes.gd breaks the fragile pane of a trap row under
			# a player; the steel frames and rails stay.
			var n=node("GlassBridge");g.add_child(n)
			var size=v(spec.pane);var top=float(spec.top);var z0=float(spec.z0);var pitch=float(spec.pitch)
			for k in ["rows","pitch","top","z0","finish_z","fall_y","columns"]:n.set_meta(k,spec[k])
			n.set_meta("pane",size)
			for r in int(spec.rows):
				var z=z0-r*pitch
				for c in spec.columns.size():
					var x=float(spec.columns[c])
					var body=StaticBody3D.new();body.name="Pane%02d_%s"%[r,"L" if c==0 else "R"];body.position=Vector3(x,top-size.y/2,z)
					body.set_meta("glass_pane",true);body.set_meta("row",r);body.set_meta("side",c);body.set_meta("foot_surface","tile");n.add_child(body)
					var cs=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=size;cs.shape=sh;body.add_child(cs)
					var pane=box(body,"Glass",Vector3.ZERO,size-Vector3(.06,0,.06),"bridge_glass",false);pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					for s in [-1,1]:
						box(n,"Pane frame",Vector3(x+s*size.x/2,top-.1,z),Vector3(.1,.2,size.z+.1),"steel",false)
						box(n,"Pane frame",Vector3(x,top-.1,z+s*size.z/2),Vector3(size.x+.1,.2,.1),"steel",false)
			var za=float(spec.rail_z[0]);var zb=float(spec.rail_z[1])
			for c in spec.columns:
				for s in [-1,1]:
					var x=float(c)+s*(size.x/2+.05)
					box(n,"Bridge rail",Vector3(x,top-.34,(za+zb)/2),Vector3(.16,.3,absf(za-zb)),"steel",false)
					box(n,"Rail LED",Vector3(x+s*.09,top-.34,(za+zb)/2),Vector3(.03,.07,absf(za-zb)),"led_white",false)
			for r in int(spec.rows):
				box(n,"Cross beam",Vector3(0,top-.34,z0-r*pitch),Vector3(absf(float(spec.columns[1])-float(spec.columns[0]))+size.x+.2,.18,.16),"steel",false)
		"tree":
			var n=node("GardenTree");d.add_child(n);n.position=v(spec.pos);n.scale=Vector3.ONE*spec.scale
			cylinder(n,"Trunk",Vector3(0,3.1,0),.26,6.2,"wood",true)
			for i in 11:
				var angle=i*2.399;var x=sin(angle)*(1.0+(i%3)*.4);var z=cos(angle)*(1.0+(i%3)*.4);var y=5.8+float(i%4)*.45
				var branch=cylinder(n,"Branch",Vector3(x*.5,y*.75,z*.5),.065,3.5,"wood");branch.rotation.z=cos(angle)*.6;branch.rotation.x=sin(angle)*.6
				sphere(n,"Leaf crown",Vector3(x,y,z),Vector3(2.9,1.4,2.8),"leaf")
		"pool":
			var n=node("Pool");d.add_child(n);n.position=v(spec.pos);var w=spec.size[0];var depth=spec.size[1]
			box(n,"Pool bed",Vector3(0,.09,0),Vector3(w,.18,depth),"tile")
			for x in [-w/2,w/2]:box(n,"Stone coping",Vector3(x,.65,0),Vector3(.65,1.3,depth+.65),"ceramic")
			for z in [-depth/2,depth/2]:box(n,"Stone coping",Vector3(0,.65,z),Vector3(w-.65,1.3,.65),"ceramic")
			for x in [-w/2-.85,w/2+.85]:box(n,"Entry step",Vector3(x,.32,0),Vector3(1.3,.64,2.3),"tile")
			var water=box(n,"Water",Vector3(0,.55,0),Vector3(w-.66,.015,depth-.66),"water",false);water.set_meta("splash_pool",true);water.set_meta("pool_half_size",Vector2(w/2-.33,depth/2-.33));water.set_meta("pool_depth",.37)
		"festoon":
			var aa=v(spec.a);var bb=v(spec.b)
			for i in 25:
				var t=float(i)/24;var p=aa.lerp(bb,t);p.y-=sin(t*PI)*1.2
				if i%2==0:sphere(d,"Warm bulb",p,Vector3(.16,.22,.16),"lamp")
				if i>0:
					var u=float(i-1)/24;var prev=aa.lerp(bb,u);prev.y-=sin(u*PI)*1.2
					var cable=box(d,"Festoon cable",(p+prev)/2,Vector3(.018,.018,p.distance_to(prev)),"iron",false);cable.look_at(p,Vector3.UP)
		"pendulum":
			# Swinging log ram: pivot at pos, swings across the path (local x) about local z.
			var n=node("SwingingRam");g.add_child(n);n.position=v(spec.pos);n.rotation.y=deg_to_rad(spec.get("angle",0))
			n.set_meta("pendulum",true);n.set_meta("amplitude",spec.get("amplitude",.95));n.set_meta("period",spec.get("period",2.6));n.set_meta("phase",spec.get("phase",0.0))
			var L=float(spec.get("length",5.0))
			for s in [-1,1]:
				var post=box(n,"Ram post",Vector3(s*(L*sin(.95)+1.6),-L/2-.5,0),Vector3(.3,L+1.4,.3),"wood",true)
			box(n,"Ram beam",Vector3(0,.25,0),Vector3(2*(L*sin(.95)+1.6)+.3,.3,.3),"wood",false)
			var arm=AnimatableBody3D.new();arm.name="Arm";arm.sync_to_physics=false;arm.collision_layer=1;arm.collision_mask=2;n.add_child(arm)
			var rope=box(arm,"Ram chain",Vector3(0,-L/2,0),Vector3(.08,L,.08),"iron",false)
			var shape=CapsuleShape3D.new();shape.radius=.55;shape.height=2.6
			var cs=CollisionShape3D.new();cs.name="Ram";cs.shape=shape;cs.position=Vector3(0,-L,0);cs.rotation.x=PI/2;arm.add_child(cs)
			var log=CapsuleMesh.new();log.radius=.55;log.height=2.6;log.radial_segments=16;var lm=mesh(arm,"Ram log",log,Vector3(0,-L,0),"wood");lm.rotation.x=PI/2
			for z in [-.9,.9]:var band=cylinder(arm,"Ram band",Vector3(0,-L,z),.58,.14,"paint_red");band.rotation.x=PI/2
			arm.rotation.z=float(spec.get("amplitude",.95))
		"fan":
			# Gusting fan: blows along its local +z through a box zone (arena_features.gd).
			var n=node("WindFan");g.add_child(n);n.position=v(spec.pos);n.rotation.y=deg_to_rad(spec.get("angle",0))
			n.set_meta("fan",true);n.set_meta("period",spec.get("period",4.0));n.set_meta("gust",spec.get("gust",1.6));n.set_meta("phase",spec.get("phase",0.0));n.set_meta("strength",spec.get("strength",8.5));n.set_meta("zone",Vector2(spec.zone[0],spec.zone[1]))
			box(n,"Fan stand",Vector3(0,-1.4,-.3),Vector3(.5,2.8,.5),"iron",true)
			var housing=cylinder(n,"Fan housing",Vector3(0,.6,-.3),1.5,.5,"paint_white");housing.rotation.x=PI/2
			var rotor=node("Rotor");n.add_child(rotor);rotor.position=Vector3(0,.6,0)
			for i in 4:
				var blade=box(rotor,"Fan blade",Vector3(0,0,0),Vector3(.4,2.6,.06),"paint_blue",false);blade.rotation.z=i*PI/4
			var hub=sphere(rotor,"Fan hub",Vector3(0,0,.05),Vector3(.5,.5,.3),"yellow")
		"conveyor":
			var n=node("Conveyor");g.add_child(n);n.position=(v(spec.a)+v(spec.b))/2
			n.set_meta("conveyor",true);n.set_meta("a",v(spec.a));n.set_meta("b",v(spec.b));n.set_meta("half_width",spec.get("half_width",1.4));n.set_meta("speed",spec.get("speed",2.4))
		"sweeper":
			var n=node("RotatingSweeper");g.add_child(n);n.position=v(spec.pos);n.rotation.y=deg_to_rad(spec.get("angle",0));n.set_meta("sweeper",true);n.set_meta("angular_speed",spec.speed);n.set_meta("phase",.65)
			cylinder(n,"Motor base",Vector3(0,.43,0),.52,.86,"steel",true)
			var arm=AnimatableBody3D.new();arm.name="Arm";arm.sync_to_physics=false;arm.collision_layer=1;arm.collision_mask=2;n.add_child(arm)
			var bar_length=float(spec.get("length",9.0))  # V73: shorter bars where two sweepers share a ramp
			var shape=CapsuleShape3D.new();shape.radius=.30;shape.height=bar_length
			var cs=CollisionShape3D.new();cs.name="SolidPaddedBar";cs.shape=shape;cs.position.y=.85;cs.rotation.z=PI/2;arm.add_child(cs)
			var visual=CapsuleMesh.new();visual.radius=.30;visual.height=bar_length;visual.radial_segments=24;var bar=mesh(arm,"Padded sweep arm",visual,Vector3(0,.85,0),"paint_red");bar.rotation.z=PI/2
func build_gameplay(data):
	var g=room.get_node("Gameplay");var sx=half.x/20.0;var sz=half.y/26.0
	# V47: a raised start (玻璃桥) puts every spawn on the start / finish platforms at start_y.
	var gy=float(data.get("start_y",0.0))
	marker(g,"RedlightStart",Vector3(0,.03+gy,half.y-3))
	# V37: the guardian and the finish line follow the map size (main.gd reads these markers).
	marker(g,"GuardianSpot",Vector3(0,float(data.get("guardian_y",0.0)),float(data.get("guardian_z",-half.y+3))));marker(g,"RedlightFinish",Vector3(0,.07,float(data.get("finish_z",-half.y+4.7))))
	if data.has("redlight_style"):room.set_meta("redlight_style",data.redlight_style)
	# V35: twelve 123 start slots, moved to the nearest clear floor by fix_spawns().
	for i in 12:marker(g,"RedlightSpawn%d"%i,Vector3((i-5.5)*1.25,.04+gy,half.y-3))
	for i in 12:
		var pos=Vector3((-15+(i%4)*10)*sx,.04,(-19+int(i/4)*18)*sz)
		if data.theme in ["summit","island"]:pos=Vector3(-12+int(i/4)*12+(-.9 if i%2==0 else .9),.04,22.4+(int(i/2)%2)*1.5)
		if data.theme=="glass":pos=Vector3(-4.5+(i%4)*3.0,gy+.04,half.y-3-int(i/4)*2.6)
		if data.theme=="winter":pos=Vector3(-10.8+(i%4)*7.2,gy+.04,-7.2+int(i/4)*7.2)
		if data.theme=="depot":pos=Vector3(-10.5+(i%4)*7.0,.04,35.0+int(i/4)*4.5)
		if data.theme=="yomi":pos=Vector3(-10.5+(i%4)*7.0,.04,36.5-int(i/4)*2.0)
		if data.has("bomb_spawns") and i<data.bomb_spawns.size():pos=v(data.bomb_spawns[i])+Vector3(0,.04,0)
		marker(g,"BombSpawn%d"%i,pos)
	for team in 2:
		for i in 6:marker(g,"Team%dSpawn%d"%[team,i],Vector3((-15+i*6)*sx,.04+gy,(half.y-5) if team==0 else -(half.y-5)) if data.theme not in ["depot","yomi"] else Vector3(-12.5+i*5,.04,(33.0+team*12.0) if data.theme=="depot" else (37.0-team*2.0)))
	for i in 8:marker(g,"PackageSpawn%d"%i,Vector3((-12+(i%4)*8)*sx,.04,(-17+int(i/4)*32)*sz) if data.theme not in ["depot","yomi"] else Vector3(-12+(i%4)*8,.04,(29.0+int(i/4)*14.0) if data.theme=="depot" else (36.0-int(i/4)*2.0)))
	for i in data.routes.size():
		var spec=data.routes[i];var path=node("Route%d"%i);g.add_child(path);path.set_meta(spec.kind+"_route",true)
		for j in spec.points.size():marker(path,"Step%02d"%j,v(spec.points[j]))
func clear_at(p):
	var query=PhysicsShapeQueryParameters3D.new();var shape=CapsuleShape3D.new();shape.radius=.49;shape.height=2.98;query.shape=shape;query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*1.53);query.collision_mask=1
	return room.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func fix_spawns():
	var occupied={}
	for n in room.get_node("Gameplay").get_children():
		if not n is Marker3D or not ("Spawn" in n.name) or n.name=="PaperSpawn":continue
		var wanted=n.position;var found=false;var kind=str(n.name).rstrip("0123456789")
		if not occupied.has(kind):occupied[kind]=[]
		for r in range(0,9):
			for a in 16:
				var p=wanted+Vector3(cos(a*TAU/16)*r,0,sin(a*TAU/16)*r)
				if absf(p.x)>half.x-2 or absf(p.z)>half.y-1.5:continue
				if kind=="RedlightSpawn" and p.z<half.y-6.5:continue
				var close=false
				for other in occupied[kind]:
					if other.distance_to(p)<1.0:close=true;break
				if not close and clear_at(p):n.position=p;occupied[kind].append(p);found=true;break
			if found:break
		assert(found,"No safe ground spawn "+str(n.name))
func run():
	catalog=JSON.parse_string(FileAccess.get_file_as_string("res://tools/mapkit_v33_catalog.json"));var lp="res://tools/map_layouts_v35.json" if FileAccess.file_exists("res://tools/map_layouts_v35.json") else "res://tools/map_layouts_v33.json";layouts=JSON.parse_string(FileAccess.get_file_as_string(lp))
	make_materials();make_modules()
	for key in layouts:
		var data=layouts[key];room=node(key);root.add_child(room);var hs=data.get("size",[20,26]);half=Vector2(hs[0],hs[1]);room.set_meta("half_size",half)
		for label in ["Architecture","Furniture","Dressing","Lighting","Gameplay"]:room.add_child(node(label))
		room.set_meta("art_version",33);room.set_meta("real_metre_units",4.0);architecture(data);lighting(data)
		for spec in data.modules:place(spec)
		for spec in data.special:special(spec)
		build_gameplay(data)
		await physics_frame;await physics_frame
		if data.theme!="island":fix_spawns()
		own(room,room);var pack=PackedScene.new();assert(pack.pack(room)==OK);assert(ResourceSaver.save(pack,"res://scenes/maps/"+key+".tscn")==OK)
		print("MAP_V33_BUILT ",key," modules=",data.modules.size());room.free()
		await process_frame
	print("MAPS_V33_COMPLETE");quit()
