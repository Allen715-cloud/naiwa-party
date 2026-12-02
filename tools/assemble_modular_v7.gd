extends SceneTree
## Build once in the editor pipeline. Runtime loads the saved, directly editable TSCN.
var materials={}
var room: Node3D
var sections={}
func _initialize():build.call_deferred()
func own(node,owner_node):
    node.scene_file_path=""
    for child in node.get_children():child.owner=owner_node; own(child,owner_node)
func material_for(source: StandardMaterial3D) -> Material:
    var key=source.resource_name.to_lower()
    var category=""
    if "walnut" in key:category="walnut"
    elif "dark wood" in key:category="dark_wood"
    elif "plaster" in key:category="plaster"
    elif "tile" in key:category="tile"
    elif "fabric" in key:category="fabric"
    elif "rug" in key:category="rug"
    elif "window blue" in key:category="window"
    if category.is_empty():return source
    if materials.has(category):return materials[category]
    var m=StandardMaterial3D.new(); m.resource_name=category; m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    var folder=""; var scale_uv=1.0
    match category:
        "walnut","dark_wood":
            m.albedo_texture=load("res://assets/textures/wood_color.jpg")
            m.normal_texture=load("res://assets/textures/wood_normal.jpg")
            m.roughness_texture=load("res://assets/textures/wood_rough.jpg")
            m.albedo_color=Color("ba956d") if category=="walnut" else Color("696359")
            m.roughness=.63; scale_uv=.18
        "plaster":folder="grey_plaster"; scale_uv=.18; m.albedo_color=Color("ded8c9"); m.roughness=.96
        "tile":folder="floor_tiles_06"; scale_uv=.18; m.albedo_color=Color("ddd9ca"); m.roughness=.53
        "fabric":folder="fabric_pattern_05"; scale_uv=.35; m.albedo_color=Color("a9b2a0"); m.roughness=.95
        "rug":folder="fabric_pattern_05"; scale_uv=.45; m.albedo_color=Color("864e41"); m.roughness=1.0
        "window":
            m.albedo_color=Color("bfd8d7"); m.roughness=.22; m.metallic=.25; m.emission_enabled=true; m.emission=Color("93b9bd"); m.emission_energy_multiplier=.5
    if not folder.is_empty():
        m.albedo_texture=load("res://assets/textures/%s/color.jpg"%folder)
        m.normal_texture=load("res://assets/textures/%s/normal.jpg"%folder)
        m.roughness_texture=load("res://assets/textures/%s/rough.jpg"%folder)
    if category!="window":
        m.normal_enabled=true; m.normal_scale=.07
        m.uv1_triplanar=true; m.uv1_scale=Vector3.ONE*scale_uv; m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
        # Avoid glossy black roughness maps and gritty plaster albedo at cat-eye distance.
        m.roughness_texture=null
        if category=="plaster":m.albedo_texture=null
        if category in ["walnut","dark_wood"]:m.normal_enabled=false
    if category=="tile":
        var shader=Shader.new();shader.code="shader_type spatial; varying vec3 world; void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 cell=abs(fract(world.xz/2.0)-.5);float seam=smoothstep(.492,.499,max(cell.x,cell.y));float vein=sin(world.x*.8+sin(world.z*1.4))*.018;ALBEDO=mix(vec3(.56,.535,.46)+vein,vec3(.32,.30,.25),seam);ROUGHNESS=mix(.48,.88,seam);SPECULAR=.3;}"
        var ceramic=ShaderMaterial.new();ceramic.shader=shader;ceramic.resource_name="ceramic_tile"
        var ceramic_path="res://assets/materials/tile.tres";ResourceSaver.save(ceramic,ceramic_path);ceramic.take_over_path(ceramic_path);materials[category]=ceramic;return ceramic
    var path="res://assets/materials/"+category+".tres"
    ResourceSaver.save(m,path); m.take_over_path(path); materials[category]=m; return m
func finish_model(model):
    for mesh in model.find_children("*","MeshInstance3D",true,false):
        for i in range(mesh.mesh.get_surface_count()):
            var m=mesh.get_active_material(i)
            if m is StandardMaterial3D:mesh.set_surface_override_material(i,material_for(m))
        if str(mesh.name).begins_with("Rug"):
            var body=StaticBody3D.new();var collision=CollisionShape3D.new();var shape=BoxShape3D.new();var bounds=mesh.mesh.get_aabb()
            shape.size=bounds.size;collision.shape=shape;collision.position=bounds.get_center();body.add_child(collision);mesh.add_child(body)
    # Explicit surface tags survive renaming/rearranging scene instances.
    for body in model.find_children("*","StaticBody3D",true,false):
        var n=str(body.get_parent().name).to_lower()
        body.set_meta("foot_surface","fabric" if "rug" in n or "cushion" in n or "quilt" in n or "blanket" in n else ("tile" if "tile" in n or "fridge" in n or "crt" in n else "wood"))
func marker(parent,n,pos,angle=0.0):
    var m=Marker3D.new();m.name=n;m.position=pos;m.rotation.y=angle;parent.add_child(m)
func build():
    DirAccess.make_dir_recursive_absolute("res://scenes/modules");DirAccess.make_dir_recursive_absolute("res://scenes/maps");DirAccess.make_dir_recursive_absolute("res://assets/materials")
    var layout=JSON.parse_string(FileAccess.get_file_as_string("res://tools/modular_layout.json"))
    var prototypes={}
    for entry in layout:
        var key=entry.module
        if prototypes.has(key):continue
        var model=load("res://assets/modules/"+key+".glb").instantiate()
        var prefab=Node3D.new();prefab.name=key;prefab.add_child(model);model.name="Geometry";finish_model(model)
        if key=="fridge_shell":marker(prefab,"FridgeAnchor",Vector3.ZERO,-PI/2)
        if key=="tv_console":marker(prefab,"TVSwitch",Vector3(-1.35,3.3,0))
        if key=="paper_shelf":marker(prefab,"PaperSpawn",Vector3(-.6,5.06,4.7))
        own(prefab,prefab);var scene=PackedScene.new();scene.pack(prefab)
        var path="res://scenes/modules/"+key+".tscn";ResourceSaver.save(scene,path);prototypes[key]=load(path);prefab.free()
    room=Node3D.new();room.name="XiaobaiLivingRoom";root.add_child(room)
    for category in ["Architecture","Furniture","Parkour","Dressing","Lighting"]:
        var section=Node3D.new();section.name=category;room.add_child(section);section.owner=room;sections[category]=section
    for entry in layout:
        var key=entry.module;var category="Furniture"
        if key in ["floor_tile","ceiling_tile","wall_panel"]:category="Architecture"
        elif key.begins_with("pendant") or key in ["wall_clock","entry_door","air_conditioner"]:category="Dressing"
        elif key.begins_with("west_") or key.begins_with("east_") or key.begins_with("rear_") or key in ["paper_shelf","wall_landing","tv_upper_cabinet"]:category="Parkour"
        var instance=prototypes[key].instantiate();instance.name=entry.name
        var p=entry.position;instance.position=Vector3(p[0],p[1],p[2]);instance.rotation.y=entry.rotation
        if entry.name=="stool_0":instance.position.x+=.8
        if entry.has("scale"):var s=entry.scale;instance.scale=Vector3(s[0],s[1],s[2])
        sections[category].add_child(instance);instance.owner=room
    lighting()
    var gameplay=Node3D.new();gameplay.name="Gameplay";room.add_child(gameplay);gameplay.owner=room
    marker(gameplay,"RedlightStart",Vector3(0,.18,23.5))
    var spawns=[Vector2(-13,20),Vector2(0,20),Vector2(13,20),Vector2(15,0),Vector2(13,-19),Vector2(0,-18),Vector2(-13,-19),Vector2(-15,0)]
    for i in range(8):marker(gameplay,"BombSpawn"+str(i),Vector3(spawns[i].x,.18,spawns[i].y))
    for i in range(4):
        for team in range(2):marker(gameplay,"Team%dSpawn%d"%[team,i],Vector3([-8,-3,3,8][i],.18,21 if team==0 else -18.6))
    for child in gameplay.get_children():child.owner=room
    var scene=PackedScene.new();scene.pack(room);ResourceSaver.save(scene,"res://scenes/maps/xiaobai_living_room.tscn")
    print("ASSEMBLY_V7_OK modules=",prototypes.size()," instances=",layout.size())
    room.queue_free();prototypes.clear();materials.clear();await process_frame;await process_frame;quit()
func lighting():
    var holder=sections.Lighting
    var e=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("8b9996")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("c4d2d0");e.ambient_light_energy=.43
    e.tonemap_mode=Environment.TONE_MAPPER_ACES;e.tonemap_exposure=1.05
    e.ssao_enabled=true;e.ssao_radius=.9;e.ssao_intensity=1.45;e.ssao_light_affect=.22
    e.ssil_enabled=false;e.ssil_intensity=.7;e.ssil_radius=3.0
    e.glow_enabled=true;e.glow_intensity=.38
    e.fog_enabled=true;e.fog_light_color=Color("cac9b8");e.fog_density=.0012
    e.volumetric_fog_enabled=false
    ResourceSaver.save(e,"res://assets/materials/living_room_environment.tres")
    var env=WorldEnvironment.new();env.name="Environment";env.environment=e;holder.add_child(env);env.owner=room
    for z in [-20,-7,7,19]:
        var light=OmniLight3D.new();light.name="CeilingLight"+str(z);light.position=Vector3(0,8.9,z);light.light_color=Color("ffead0");light.light_energy=3.5;light.omni_range=22;light.shadow_enabled=true;light.light_size=.85;holder.add_child(light);light.owner=room
    for z in [-10,13]:
        var light=SpotLight3D.new();light.name="WindowDaylight"+str(z);light.position=Vector3(-18.8,6.5,z);light.light_color=Color("d0e6ee");light.light_energy=5.5;light.spot_range=35;light.spot_angle=66;light.spot_attenuation=.65;light.shadow_enabled=true;light.light_size=1.0
        holder.add_child(light);light.look_at(Vector3(5,1,z-3));light.owner=room
    var desk=OmniLight3D.new();desk.name="DeskLamp";desk.position=Vector3(-15.25,3.17,12.2);desk.light_color=Color("ffdb9a");desk.light_energy=.8;desk.omni_range=4;holder.add_child(desk);desk.owner=room
