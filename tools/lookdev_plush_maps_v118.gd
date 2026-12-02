extends "res://tools/lookdev_plush_v118.gd"
## V118 style test (not shipped): the plush-toy pass on other maps + character group shots.
## Run windowed: Godot --path HaqiParty -s res://tools/lookdev_plush_maps_v118.gd [-- --probe] [--only=<file>]
## Writes res://captures/lookdev_v117/pmap_<file>_<cover|group>.png
## Indoor maps get two long skylights cut into the ceiling (a style-test liberty, said so in the report).
const MAPS={
	# file: [cover camera, look, fov, group spot]
	# file: [cover camera, look, fov, exposure, ambient]
	"xiaobai_living_room":[Vector3(-15,12.5,24),Vector3(6,4,-12),64.0,1.0,.36],
	"naifrog_park":[Vector3(22,13,31),Vector3(-4,2.5,-8),62.0,.6,.16],
	"mini_mart":[Vector3(-21,13.5,33),Vector3(3,4,-4),64.0,.86,.3],
	"frog_bathhouse":[Vector3(10,15.5,4.6),Vector3(-4,5,-20),66.0,.92,.32],
}
var strands_tex:ImageTexture
var plain:=false
var orig_attr:CameraAttributes

func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size=Vector2i(1920,1200);root.content_scale_size=Vector2i(1920,1200)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28360;game.host_game(0)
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
	# --before: the same cameras and group with the game's own look (no lookdev, plain characters), for comparisons.
	plain="--before" in OS.get_cmdline_user_args();orig_attr=game.camera.attributes
	var pre="bmap_" if plain else "pmap_"
	for key in MAPS:
		if only!="" and key!=only:continue
		game.load_map(game.Maps.NAMES[game.Maps.FILES.find(key)]);game.apply_graphics(2)
		game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
		game.mode=3;game.light_state=0;game.guardian.hide()
		var m=MAPS[key]
		if not plain:
			apply_lookdev(game.room)
			var env:Environment=game.room.find_child("Environment",true,false).environment
			env.tonemap_exposure=m[3];env.ambient_light_energy=m[4]
			if game.room.get_node_or_null("Architecture/Ceiling")==null:env.glow_hdr_threshold=1.4;env.glow_intensity=.3
		await view(pre+key+"_cover",m[0],m[1],m[2],true,90)
		var spot=group_spot(game.room)
		if spot.is_empty():print("NO_GROUP_SPOT ",key);continue
		var p:Vector3=spot[0];var a:float=spot[1]
		place_group(p,a)
		await view(pre+key+"_group",p+Vector3(.8,3.4,10.5).rotated(Vector3.UP,a),p+Vector3(0,1.6,-.6).rotated(Vector3.UP,a),44.0,true,45)
	game.free();await process_frame;print("PLUSH_MAPS_COMPLETE");quit()

func view(tag:String,pos:Vector3,look:Vector3,fov:float,near_blur:bool,frames:int):
	game.camera.position=pos;game.camera.look_at(look);game.camera.fov=fov;game.camera.far=220
	var cam=CameraAttributesPractical.new();var focus=pos.distance_to(look)
	cam.dof_blur_far_enabled=true;cam.dof_blur_far_distance=focus*1.25;cam.dof_blur_far_transition=focus*1.2
	cam.dof_blur_near_enabled=near_blur;cam.dof_blur_near_distance=focus*.45;cam.dof_blur_near_transition=focus*.3
	cam.dof_blur_amount=.045;game.camera.attributes=orig_attr if plain else cam
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+tag+".png");print("SHOT ",tag)

func open_skylights(room:Node3D):
	var ceiling:MeshInstance3D=room.get_node_or_null("Architecture/Ceiling")
	if ceiling==null:return
	var ab=ceiling.global_transform*ceiling.get_aabb()
	var mat=ceiling.get_active_material(0);ceiling.hide()
	var x0=ab.position.x;var x1=ab.end.x;var z0=ab.position.z;var z1=ab.end.z;var y=ab.get_center().y
	var hx=(x1-x0)*.5;var w=maxf(4.0,hx*.14);var sa=-hx*.35-w*.5;var sb=hx*.35-w*.5
	var zs=z0+(z1-z0)*.15;var ze=z1-(z1-z0)*.15
	var slabs=[[x0,sa,z0,z1],[sa+w,sb,z0,z1],[sb+w,x1,z0,z1],[sa,sa+w,z0,zs],[sa,sa+w,ze,z1],[sb,sb+w,z0,zs],[sb,sb+w,ze,z1]]
	for s in slabs:
		var b=MeshInstance3D.new();var bm=BoxMesh.new();bm.size=Vector3(s[1]-s[0],4.0,s[3]-s[2]);b.mesh=bm
		b.position=Vector3((s[0]+s[1])*.5,y+1.85,(s[2]+s[3])*.5);b.material_override=mat;room.add_child(b)
	var rib_mat=StandardMaterial3D.new();rib_mat.albedo_color=Color(.97,.94,.88);rib_mat.roughness=.5
	for xa in [sa,sb]:
		var z=zs
		while z<=ze:
			var r=MeshInstance3D.new();var rm=BoxMesh.new();rm.size=Vector3(w,1.0,.3);r.mesh=rm
			r.position=Vector3(xa+w*.5,y+.4,z);r.material_override=rib_mat;room.add_child(r);z+=2.6

func convert_mat(mat:Material,cache:Dictionary) -> Material:
	if mat==null or not (mat is StandardMaterial3D):return null
	if cache.has(mat):return cache[mat]
	var sm:StandardMaterial3D=mat
	var key=sm.resource_name
	if sm.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled or not sm.uv1_triplanar or not key.begins_with("V33_"):
		cache[mat]=null;return null
	if key in ["V33_water","V33_ice","V33_glass","V33_mirror","V33_screen","V33_lamp","V33_lantern"]:
		cache[mat]=null;return null
	var sh:ShaderMaterial
	if PLUSH.has(key):sh=make_mat(key,sm)
	else:sh=generic_plush(sm)
	cache[mat]=sh;by_name[key]=sh
	return sh

func generic_plush(sm:StandardMaterial3D) -> ShaderMaterial:
	## Any other kit material: same hue, lifted toward a clean pastel toy colour, light lacquer, no grime.
	var c:Color=sm.albedo_color
	var tex=sm.albedo_texture
	var col=Color.from_hsv(c.h,minf(c.s*1.12,.85),clampf(c.v*1.08+.06,.18,.97)) if tex==null else c.lightened(.08)
	var soft=sm.resource_name in ["V33_linen","V33_velvet","V33_sisal","V33_towel","V33_leather","V33_grass","V33_leaf"]
	var sh=ShaderMaterial.new();sh.shader=load(SHADER)
	if sm.resource_name.contains("floor") and tex:col=c.lightened(.32)  # toy-box floors: light maple, not dark rosewood
	sh.set_shader_parameter("albedo",col)
	if tex:sh.set_shader_parameter("albedo_tex",tex)
	sh.set_shader_parameter("tex_scale",sm.uv1_scale.x)
	var woody=sm.resource_name.contains("floor") or sm.resource_name in ["V33_oak","V33_rosewood","V33_wood","V33_pine","V33_tile","V33_marble"];sh.set_shader_parameter("metallic",0.0 if sm.metallic<.9 else .8)
	sh.set_shader_parameter("macro_strength",.05);sh.set_shader_parameter("rough_var",.05)
	sh.set_shader_parameter("bump",.003);sh.set_shader_parameter("detail_scale",.16)
	sh.set_shader_parameter("grime_strength",0.0);sh.set_shader_parameter("dust",0.0)
	sh.set_shader_parameter("macro_noise",macro_tex);sh.set_shader_parameter("detail_noise",detail_tex)
	sh.set_shader_parameter("vertex_color_amount",1.0 if sm.resource_name=="V33_pf" else .45)
	sh.set_shader_parameter("soft_rim",.35 if soft else 0.0);sh.set_shader_parameter("coat",0.0 if soft or woody else .25)
	return sh

func group_spot(room:Node3D) -> Array:
	## Find a clear floor spot (bomb spawns are open floor) and a camera angle with nothing between lens and the group.
	var space=game.camera.get_world_3d().direct_space_state
	var hs:Vector2=room.get_meta("half_size",Vector2(20,26))
	var hit=func(a:Vector3,b:Vector3):return not space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b)).is_empty()
	for mk in room.find_children("BombSpawn*","Node3D",true,false):
		var p:Vector3=mk.global_position;p.y=0.0
		var best=-1.0;var best_a=0.0
		for i in 12:
			var a=i*PI/6
			var cam=p+Vector3(.8,3.4,10.5).rotated(Vector3.UP,a)
			if absf(cam.x)>hs.x-1.5 or absf(cam.z)>hs.y-1.5:continue
			var ok=true
			for side in [-3.4,-1.2,1.2,3.4]:
				for hgt in [.8,2.4]:
					if hit.call(cam,p+Vector3(side,hgt,-1.0).rotated(Vector3.UP,a)):ok=false
			if not ok:continue
			var score=Vector2(cam.x,cam.z).length()
			if score>best:best=score;best_a=a
		if best>0:print("GROUP_SPOT ",mk.name," ",p," angle ",rad_to_deg(best_a));return [p,best_a]
	return []

func place_group(p:Vector3,a:=0.0):
	## A little party: two velvet frogs and two fluffy cats, facing the camera.
	var cast=[["naifrog",Vector3(-2.5,0,.2),12.0],["maodie",Vector3(.9,0,.7),-15.0],["naifrog",Vector3(3.2,0,-2.0),-30.0],["maodie",Vector3(-.6,0,-2.6),25.0]]
	for c in cast:
		var m:Node3D=load("res://assets/models/"+c[0]+".glb").instantiate()
		m.scale=Vector3.ONE*(1.370 if c[0]=="naifrog" else 1.462);m.position=p+c[1].rotated(Vector3.UP,a);m.rotation.y=deg_to_rad(c[2])+a
		game.room.add_child(m)
		if plain:continue
		if c[0]=="naifrog":velvet(m)
		else:fluff(m)

func shells(mi:MeshInstance3D,base:StandardMaterial3D,count:int,length:float,density:float,droop:float):
	var last:Material=base
	for i in range(1,count+1):
		var sh=ShaderMaterial.new();sh.shader=load("res://assets/materials/lookdev/shell_fur.gdshader")
		sh.set_shader_parameter("base_tex",base.albedo_texture);sh.set_shader_parameter("strands",strands_tex)
		sh.set_shader_parameter("shell",float(i)/count);sh.set_shader_parameter("fur_len",length)
		sh.set_shader_parameter("density",density);sh.set_shader_parameter("droop",droop)
		last.next_pass=sh;last=sh
	mi.material_override=base

func velvet(frog:Node3D):
	for n in frog.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=n
		var m:StandardMaterial3D=mi.get_active_material(0).duplicate()
		if str(mi.name).begins_with("OpenEye"):
			m.roughness=.18;m.clearcoat_enabled=true;m.clearcoat=.45;m.clearcoat_roughness=.08;mi.material_override=m
		elif str(mi.name) in ["Body","OpenFacePatch"]:
			m.subsurf_scatter_strength=.12;m.rim_enabled=true;m.rim=.5;m.rim_tint=.7;m.roughness=.9
			shells(mi,m,10,.022,2.6,0.0)

func fluff(cat:Node3D):
	for n in cat.find_children("*","MeshInstance3D",true,false):
		var mi:MeshInstance3D=n
		if str(mi.name)=="BuffFur":mi.hide();continue
		if str(mi.name)!="CatSculpt":continue
		var base:StandardMaterial3D=mi.get_active_material(0).duplicate();base.albedo_color=Color(.62,.6,.58)
		shells(mi,base,18,.075,1.6,.35)

func relight(room:Node3D):
	super.relight(room)
	# Practical lights hang at very different heights per map: scale by height so low lamps don't burn holes in the floor.
	for sp in room.find_children("*_spot","SpotLight3D",true,false):
		var h=maxf(sp.global_position.y,1.0)
		sp.light_energy*=clampf(pow(h/29.0,2.0),.06,1.0)
		if h<10.0:sp.light_energy*=.3;sp.spot_angle=75;sp.spot_range=18;sp.light_volumetric_fog_energy=0.0  # floor / table lamps: a glow, not a stage spot (their fog cones read as white domes)
	# Low lamps (floor/table lamps and furniture lights) light the volumetric fog as white half-domes on the floor.
	for l in room.find_children("*","Light3D",true,false):
		if not (l is DirectionalLight3D) and l.global_position.y<10.0:l.light_volumetric_fog_energy=0.0
	# UV-mapped floors keep their own material: make them satin, not wet.
	for fl in room.find_children("Floor*","MeshInstance3D",true,false):
		for s in fl.mesh.get_surface_count():
			var mt=fl.get_active_material(s)
			if mt is StandardMaterial3D:
				var m2:StandardMaterial3D=mt.duplicate();m2.roughness=maxf(m2.roughness,.72);m2.roughness_texture=null
				m2.clearcoat_enabled=false;m2.metallic_specular=.35;fl.set_surface_override_material(s,m2)
				print("FLOOR_SATIN ",fl.name," ",mt.resource_name)
func retexture(room:Node3D):
	super.retexture(room)
	# Report what covers the floor (big flat meshes near y 0) so the gloss can be traced.
	for m in room.find_children("*","MeshInstance3D",true,false):
		if m.mesh==null or not m.visible:continue
		var ab=m.global_transform*m.get_aabb()
		if ab.size.x*ab.size.z>200 and ab.position.y<.6 and ab.size.y<1.0:
			var mt=m.get_active_material(0)
			print("FLOORMESH ",m.name," ",mt.resource_name if mt else "-"," ",mt.get_class() if mt else "")
