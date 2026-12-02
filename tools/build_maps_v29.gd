extends SceneTree
var mats={}
var catalog={}
var layouts={}
var packs={}
var room:Node3D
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
func material(key,color,rough=.6,metal=0.0):
    var m=StandardMaterial3D.new();m.resource_name="V29_"+key;m.albedo_color=Color(color);m.roughness=rough;m.metallic=metal;m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    mats[key]=m;return m
func scan(key,folder,color,scale_value,rough=.7,metal=0.0):
    var m=material(key,color,rough,metal);m.albedo_texture=load(folder+"color.jpg");m.normal_enabled=true;m.normal_texture=load(folder+"normal.jpg");m.normal_scale=.45;m.roughness_texture=load(folder+"rough.jpg");m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
    m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*scale_value;return m
func make_materials():
    scan("wood","res://assets/textures/v29/wood_table_001/","c7b29a",.1667,.8)
    scan("oak","res://assets/textures/v29/wood_table_001/","e1cbb1",.1667,.8)
    scan("brick","res://assets/textures/v29/brick_wall_001/","b9b4a5",.0833,.95)
    scan("weathered_metal","res://assets/textures/v29/metal_plate_02/","898f91",.125,.75,.82)
    scan("plaster","res://assets/textures/grey_plaster/","c5c6b9",.125,.95)
    mats.plaster.albedo_texture=null;mats.plaster.normal_scale=.16;mats.plaster.roughness_texture=null
    scan("tile","res://assets/textures/floor_tiles_06/","c1d0cb",.18,.75)
    scan("cloth","res://assets/textures/fabric_pattern_05/","62736a",.7,.98)
    for key in ["wood","oak"]:mats[key].roughness_texture=null;mats[key].normal_scale=.14;mats[key].roughness=.76
    var wood=material("floor_wood","bdb0a0",.8);wood.albedo_texture=load("res://assets/textures/wood_color.jpg");wood.normal_enabled=true;wood.normal_texture=load("res://assets/textures/wood_normal.jpg");wood.normal_scale=.35;wood.roughness_texture=load("res://assets/textures/wood_rough.jpg");wood.uv1_triplanar=true;wood.uv1_world_triplanar=true;wood.uv1_scale=Vector3.ONE*.18
    for data in [["steel","8c9492",.33,.88],["iron","303b3d",.57,.7],["plastic","953f30",.48,0],["cream","cac2aa",.56,0],["yellow","d4af43",.48,0],["teal","396d69",.58,0],["black","192025",.60,.1],["screen","314d56",.30,0],["glass","617e7c",.18,.1],["foam","528e8b",.82,0],["orange","b76839",.66,0],["ceramic","d9d7c8",.26,0],["meat","985726",.47,0],["char","31251a",.90,0],["corn","d7a245",.56,0],["leaf","577237",.71,0],["fish","8c9682",.43,0],["broth","673d20",.25,0],["mushroom","b5a076",.74,0],["purple","4c2531",.47,0],["rubber","282d30",.95,0]]:material(data[0],data[1],data[2],data[3])
    # Subtle microstructure instead of mirror-like featureless plastic/food/steel.
    for key in ["steel","plastic","foam","cream","yellow","teal","meat","corn","fish","mushroom","purple"]:
        var noise=FastNoiseLite.new();noise.seed=2912;noise.frequency=.12
        var tex=NoiseTexture2D.new();tex.width=256;tex.height=256;tex.seamless=true;tex.noise=noise;tex.as_normal_map=true;tex.bump_strength=.15
        mats[key].normal_enabled=true;mats[key].normal_texture=tex;mats[key].normal_scale=.16 if key=="steel" else .22
        mats[key].uv1_triplanar=true;mats[key].uv1_world_triplanar=true;mats[key].uv1_scale=Vector3(8,45,8) if key=="steel" else Vector3.ONE*7
    for key in ["meat","corn","fish","mushroom","purple"]:
        var noise=FastNoiseLite.new();noise.seed=298;noise.frequency=.045;noise.fractal_octaves=4
        var tex=NoiseTexture2D.new();tex.width=256;tex.height=256;tex.seamless=true;tex.noise=noise
        var ramp=Gradient.new();var base=mats[key].albedo_color;ramp.set_color(0,base.darkened(.48));ramp.set_color(1,base.lightened(.18));tex.color_ramp=ramp
        mats[key].albedo_texture=tex;mats[key].albedo_color=Color.WHITE;mats[key].uv1_scale=Vector3.ONE*2.1
    var water=material("water","61999a",.14,.05);water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;water.albedo_color.a=.68
    var glow=material("lamp","fff0d0",.5);glow.emission_enabled=true;glow.emission=Color("ffdc9e");glow.emission_energy_multiplier=1.1
    for key in mats:
        var path="res://assets/materials/v29_"+key+".tres";ResourceSaver.save(mats[key],path);mats[key].take_over_path(path)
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
func finish_module(key,n):
    flatten(n);own(n,n);var pack=PackedScene.new();assert(pack.pack(n)==OK)
    var path="res://scenes/modules/v29/"+key+".tscn";assert(ResourceSaver.save(pack,path)==OK);pack.take_over_path(path);packs[key]=pack;n.free()
func replace_materials(n,from_legacy=false):
    for c in n.get_children():
        if c is Label3D:c.free();continue
        replace_materials(c,from_legacy)
    if not n is MeshInstance3D:return
    for i in n.mesh.get_surface_count():
        var old=n.get_active_material(i)
        if old==null or old is ShaderMaterial:continue
        var key=str(old.resource_name).trim_prefix("V29_")
        if mats.has(key):n.set_surface_override_material(i,mats[key])
        elif from_legacy and old is StandardMaterial3D:
            var copy=old.duplicate();copy.roughness=maxf(copy.roughness,.38)
            if copy.emission_enabled:copy.emission_energy_multiplier=minf(copy.emission_energy_multiplier,.7)
            # Retain authored decals, display shaders, functional status lamps and artwork.
            n.set_surface_override_material(i,copy)
    if from_legacy and n.material_override is StandardMaterial3D:
        var copy=n.material_override.duplicate();copy.roughness=maxf(copy.roughness,.38)
        if copy.emission_enabled:copy.emission_energy_multiplier=minf(copy.emission_energy_multiplier,.8)
        n.material_override=copy
func make_modules():
    for key in catalog:
        var n=node(key);var visual=load("res://assets/models/mapkit_v29/"+key+".glb").instantiate();n.add_child(visual);replace_materials(visual)
        for data in catalog[key].collisions:
            var b=StaticBody3D.new();b.set_meta("foot_surface","fabric" if key in ["sofa","padded_deck","cushion"] else data.get("surface","tile"));n.add_child(b)
            var c=CollisionShape3D.new();c.position=v(data.pos)
            if data.shape=="box":var s=BoxShape3D.new();s.size=v(data.size);c.shape=s
            else:var s=CylinderShape3D.new();s.radius=data.radius;s.height=data.height;c.shape=s
            b.add_child(c)
        n.set_meta("module_key",key);finish_module(key,n)
    for key in legacy:
        var n=load(legacy[key]).instantiate();replace_materials(n,true);n.set_meta("module_key",key)
        if key=="wheel":
            for cabin in n.get_node("Cabins").get_children():
                for old in cabin.find_children("*","MeshInstance3D",true,false):old.visible=false
                cabin.add_child(packs.wheel_cabin.instantiate())
            var motor=packs.wheel_base.instantiate();motor.position=Vector3(0,0,-1.1);n.add_child(motor)
        finish_module(key,n)
func place(data):
    var n=packs[data.key].instantiate();n.name=data.name;room.get_node("Furniture").add_child(n,true);n.position=v(data.pos);n.rotation.y=deg_to_rad(data.angle);n.scale=Vector3.ONE*data.scale
    if data.has("support_top"):n.set_meta("support_top",data.support_top);n.set_meta("zone",data.zone)
    if data.has("variant"):n.set_meta("food_variant",data.variant)
    if data.has("moving"):
        n.set_meta("moving_platform",true);n.set_meta("travel",v(data.moving.travel));n.set_meta("period",data.moving.period);n.set_meta("phase",data.moving.phase)
    if data.has("sink"):
        n.set_meta("platform_kind","sink");n.set_meta("platform_size",Vector2(2.08,2.08));n.set_meta("platform_top",0.0);n.set_meta("capacity",int(data.sink))
    if data.has("float_platform"):
        n.set_meta("platform_kind","float");n.set_meta("platform_size",Vector2(2,2));n.set_meta("platform_top",.84);n.set_meta("capacity",2)
    return n
func architecture(data):
    var a=room.get_node("Architecture");var d=room.get_node("Dressing");var h=float(data.height);var outdoor=data.theme in ["park","market"]
    var floor_mat="floor_wood" if data.theme in ["home","cafe"] else "tile"
    if data.theme=="arcade":floor_mat="cloth"
    if data.theme=="summit":floor_mat="foam"
    box(a,"Floor",Vector3(0,-.2,0),Vector3(40,.4,52),floor_mat)
    var wall_mat="brick" if data.theme=="market" else "plaster"
    var wall_h=9.5 if outdoor else h
    for x in [-20,20]:box(a,"SideWall",Vector3(x,wall_h/2,0),Vector3(.4,wall_h,52),wall_mat)
    for z in [-26,26]:box(a,"EndWall",Vector3(0,wall_h/2,z),Vector3(40,wall_h,.4),wall_mat)
    for x in [-19.72,19.72]:
        box(d,"Skirting",Vector3(x,.26,0),Vector3(.14,.5,51.6),"wood" if data.theme=="home" else "iron",false)
        if not outdoor:
            box(d,"Wall band",Vector3(x,4.5,0),Vector3(.10,.12,51.6),"wood" if data.theme=="home" else "teal",false)
    if not outdoor:
        box(a,"Ceiling",Vector3(0,h,0),Vector3(40,.25,52),"plaster",false)
        for z in [-24,-12,0,12,24]:box(d,"Ceiling beam",Vector3(0,h-.2,z),Vector3(39.5,.35,.28),"cream",false)
    if data.theme in ["home","cafe","bath"]:
        for z in [-16,0,16]:
            box(d,"Window recess",Vector3(-19.74,7.7,z),Vector3(.08,3.1,7.3),"iron",false)
            box(d,"Frosted glazing",Vector3(-19.68,7.7,z),Vector3(.05,2.8,7),"screen",false)
            for dz in [-2.3,0,2.3]:box(d,"Window mullion",Vector3(-19.61,7.7,z+dz),Vector3(.10,2.8,.10),"cream",false)
    for spec in data.boxes:
        var n=box(d,spec.name,v(spec.pos),v(spec.size),spec.mat,spec.solid);n.rotation.y=deg_to_rad(spec.angle)
func lighting(data):
    var parent=room.get_node("Lighting");var env=WorldEnvironment.new();env.name="Environment";env.environment=Environment.new();var e=env.environment;parent.add_child(env)
    var outdoor=data.theme in ["park","market"];var night=data.theme in ["market","arcade"]
    e.background_mode=Environment.BG_SKY;var sky=Sky.new();var sm=ProceduralSkyMaterial.new()
    sm.sky_top_color=Color("354451") if night else Color("86aabc");sm.sky_horizon_color=Color("727c81") if night else Color("d8dedb");sm.ground_bottom_color=Color("394544");sm.ground_horizon_color=Color("7c8889");sm.sun_angle_max=18;sky.sky_material=sm;e.sky=sky
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("b2c5cd") if night else Color("d5e0dc");e.ambient_light_energy=.30 if night else .38
    e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    e.ssao_enabled=true;e.ssao_radius=2.4;e.ssao_intensity=1.05;e.ssil_enabled=true;e.ssil_intensity=.7;e.glow_enabled=true;e.glow_intensity=.22
    var sun=DirectionalLight3D.new();sun.name="Sun";sun.rotation_degrees=Vector3(-48,-28,0);sun.light_color=Color("e9f0f3");sun.light_energy=.42 if night else .85;sun.shadow_enabled=true;sun.directional_shadow_max_distance=90;parent.add_child(sun)
    for i in data.lights.size():
        var spec=data.lights[i];var l=OmniLight3D.new();l.name="PracticalLight%d"%i;l.position=v(spec.pos);l.light_color=Color(spec.color);l.light_energy=spec.energy*1.4;l.omni_range=spec.range;l.omni_attenuation=.75;l.shadow_enabled=i%3==0;l.set_meta("quality_shadow",i%3==0);parent.add_child(l)
        if not outdoor:
            box(parent,"Light fixture",l.position+Vector3.UP*.06,Vector3(2.6,.16,.7),"iron",false)
            box(parent,"Diffuser",l.position+Vector3.DOWN*.035,Vector3(2.4,.05,.55),"lamp",false)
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
            # A shallow entry step on both sides; no invisible full-volume pool collider.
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
        "sweeper":
            var n=node("RotatingSweeper");g.add_child(n);n.position=v(spec.pos);n.set_meta("sweeper",true);n.set_meta("angular_speed",spec.speed);n.set_meta("phase",.65)
            cylinder(n,"Motor base",Vector3(0,.43,0),.52,.86,"steel",true)
            var arm=AnimatableBody3D.new();arm.name="Arm";arm.sync_to_physics=false;arm.collision_layer=1;arm.collision_mask=2;n.add_child(arm)
            var shape=CapsuleShape3D.new();shape.radius=.30;shape.height=9.0
            var cs=CollisionShape3D.new();cs.name="SolidPaddedBar";cs.shape=shape;cs.position.y=.85;cs.rotation.z=PI/2;arm.add_child(cs)
            var visual=CapsuleMesh.new();visual.radius=.30;visual.height=9.0;visual.radial_segments=24;var bar=mesh(arm,"Padded sweep arm",visual,Vector3(0,.85,0),"orange");bar.rotation.z=PI/2
func build_gameplay(data):
    var g=room.get_node("Gameplay");marker(g,"RedlightStart",Vector3(0,.03,23))
    # Seed locations are validated and replaced with collision-safe points after physics sync.
    for i in 12:
        var pos=Vector3(-15+(i%4)*10,.04,-19+int(i/4)*18)
        if data.theme=="summit":pos=Vector3(-12+int(i/4)*12+(-.9 if i%2==0 else .9),.04,22.4+(int(i/2)%2)*1.5)
        marker(g,"BombSpawn%d"%i,pos)
    for team in 2:
        for i in 6:marker(g,"Team%dSpawn%d"%[team,i],Vector3(-15+i*6,.04,21 if team==0 else -21))
    for i in 8:marker(g,"PackageSpawn%d"%i,Vector3(-12+(i%4)*8,.04,-17+int(i/4)*32))
    for i in data.routes.size():
        var spec=data.routes[i];var path=node("Route%d"%i);g.add_child(path);path.set_meta(spec.kind+"_route",true)
        for j in spec.points.size():marker(path,"Step%02d"%j,v(spec.points[j]))
func clear_at(p):
    var query=PhysicsShapeQueryParameters3D.new();var shape=CapsuleShape3D.new();shape.radius=.49;shape.height=1.65;query.shape=shape;query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.86);query.collision_mask=1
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
                if absf(p.x)>18 or absf(p.z)>24.5:continue
                var close=false
                for other in occupied[kind]:
                    if other.distance_to(p)<1.0:close=true;break
                if not close and clear_at(p):n.position=p;occupied[kind].append(p);found=true;break
            if found:break
        assert(found,"No safe ground spawn "+str(n.name))
func run():
    catalog=JSON.parse_string(FileAccess.get_file_as_string("res://tools/mapkit_v29_catalog.json"));layouts=JSON.parse_string(FileAccess.get_file_as_string("res://tools/map_layouts_v29.json"))
    make_materials();make_modules()
    for key in layouts:
        var data=layouts[key];room=node(key);root.add_child(room)
        for label in ["Architecture","Furniture","Dressing","Lighting","Gameplay"]:room.add_child(node(label))
        room.set_meta("art_version",29);room.set_meta("real_metre_units",4.0);architecture(data);lighting(data)
        for spec in data.modules:place(spec)
        for spec in data.special:special(spec)
        build_gameplay(data)
        await physics_frame;await physics_frame;fix_spawns()
        own(room,room);var pack=PackedScene.new();assert(pack.pack(room)==OK);assert(ResourceSaver.save(pack,"res://scenes/maps/"+key+".tscn")==OK)
        print("MAP_V29_BUILT ",key," modules=",data.modules.size());room.free()
        await process_frame
    print("MAPS_V29_COMPLETE");quit()
