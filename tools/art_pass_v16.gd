extends SceneTree
var rounded={}
var changed=0
var surface_water:ShaderMaterial
func _initialize():run.call_deferred()
func noise_normal(scale_value:float):
    var noise=FastNoiseLite.new();noise.frequency=.10;noise.fractal_octaves=3
    var t=NoiseTexture2D.new();t.width=256;t.height=256;t.noise=noise;t.seamless=true;t.as_normal_map=true;t.bump_strength=scale_value;return t
func scan_material(path,folder,tint,scale_value,rough=.85):
    var m=StandardMaterial3D.new();m.resource_name=path.get_file().get_basename();m.albedo_color=tint
    m.albedo_texture=load("res://assets/textures/"+folder+"/color.jpg");m.normal_texture=load("res://assets/textures/"+folder+"/normal.jpg");m.normal_enabled=true;m.normal_scale=.35
    m.roughness_texture=load("res://assets/textures/"+folder+"/rough.jpg");m.roughness=rough;m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
    if folder=="grey_plaster":m.albedo_texture=null;m.normal_scale=.17
    m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*scale_value;m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    ResourceSaver.save(m,path)
func materials():
    scan_material("res://assets/materials/park_stone.tres","floor_tiles_06",Color("817968"),.17,.92)
    scan_material("res://assets/materials/tile.tres","floor_tiles_06",Color("d3d5ce"),.25,.42)
    scan_material("res://assets/materials/plaster.tres","grey_plaster",Color("e1d8c5"),.19,.94)
    for path in ["walnut","dark_wood"]:
        var m=load("res://assets/materials/"+path+".tres").duplicate();m.normal_enabled=true;m.normal_scale=.26;m.roughness_texture=load("res://assets/textures/wood_rough.jpg");m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;m.roughness=.72;m.uv1_world_triplanar=true
        ResourceSaver.save(m,"res://assets/materials/"+path+".tres")
    for prefix in ["venue_","park_"]:
        for key in ["yellow","cream","green","dark","metal","orange","black","red","aqua","white"]:
            var path="res://assets/materials/"+prefix+key+".tres"
            if not FileAccess.file_exists(path):continue
            var m=load(path)
            if not m is StandardMaterial3D:continue
            m=m.duplicate();m.normal_enabled=true;m.normal_texture=noise_normal(.7 if key=="metal" else 1.3);m.normal_scale=.12;m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*4
            m.albedo_color=m.albedo_color.lerp(Color("9b9387"),.14);m.roughness=.58;m.metallic=.0
            if key=="metal":m.metallic=.78;m.roughness=.31;m.albedo_color=Color("788087")
            elif key in ["black","dark"]:m.roughness=.47
            elif key in ["white","cream"]:m.roughness=.68
            ResourceSaver.save(m,path)
    var fur=StandardMaterial3D.new();fur.resource_name="ClothCanopy";fur.albedo_color=Color("713c2b");fur.normal_enabled=true;fur.normal_texture=load("res://assets/textures/fabric_pattern_05/normal.jpg");fur.normal_scale=.32;fur.roughness=.93;fur.uv1_triplanar=true;fur.uv1_scale=Vector3.ONE*.75
    ResourceSaver.save(fur,"res://assets/materials/canopy_cloth_v16.tres")
    var pores=noise_normal(.5);ResourceSaver.save(pores,"res://assets/materials/skin_pores_v16.tres")
    var shader=Shader.new();shader.code="""shader_type spatial;
render_mode blend_mix,depth_prepass_alpha,cull_disabled;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 p=world.xz;float a=sin(p.x*8.+TIME*1.1)*.022+sin(p.y*10.-TIME*.8)*.018;float b=cos(p.x*5.+p.y*7.+TIME)*.019;NORMAL_MAP=normalize(vec3(a,b,1.))*.5+.5;NORMAL_MAP_DEPTH=1.;ALBEDO=vec3(.10,.29,.29);ROUGHNESS=.14;METALLIC=.16;SPECULAR=.75;ALPHA=.72;}
""";surface_water=ShaderMaterial.new();surface_water.shader=shader;ResourceSaver.save(surface_water,"res://assets/materials/pool_water_v16.tres")
func rounded_box(size:Vector3):
    var key=str(size)
    if rounded.has(key):return rounded[key]
    var half=size*.5;var r=minf(.055,minf(half.x,minf(half.y,half.z))*.3);var inner=half-Vector3.ONE*r
    var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for axis in 3:
        for side in [-1,1]:
            var u=(axis+1)%3;var v=(axis+2)%3
            var us=[-half[u],-half[u]+r*.3,-half[u]+r,half[u]-r,half[u]-r*.3,half[u]]
            var vs=[-half[v],-half[v]+r*.3,-half[v]+r,half[v]-r,half[v]-r*.3,half[v]]
            for i in 5:
                for j in 5:
                    var points=[]
                    for ij in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
                        var p=Vector3.ZERO;p[axis]=half[axis]*side;p[u]=us[ij.x];p[v]=vs[ij.y];points.append(p)
                    for k in ([0,2,1,0,3,2] if side>0 else [0,1,2,0,2,3]):
                        var p:Vector3=points[k];var base=p.clamp(-inner,inner);var normal=(p-base).normalized()
                        st.set_normal(normal);st.set_uv(Vector2(p[u]/size[u]+.5,p[v]/size[v]+.5));st.add_vertex(base+normal*r)
    st.generate_tangents();var mesh=st.commit();rounded[key]=mesh;return mesh
func own(n,o):
    for c in n.get_children():
        c.owner=o
        if not c.scene_file_path.is_empty():continue
        own(c,o)
func refine(n,root_node):
    if n!=root_node and not n.scene_file_path.is_empty():return
    if n is MeshInstance3D:
        if n.mesh is BoxMesh and n.mesh.size.min_axis_index()>=0:
            n.mesh=rounded_box(n.mesh.size);changed+=1
        if n.name=="Canopy":n.material_override=load("res://assets/materials/canopy_cloth_v16.tres")
        if n.name=="PoolWater" or (root_node.name=="FootBath" and n.name=="Water"):
            n.material_override=surface_water;n.set_meta("splash_pool",true);n.set_meta("pool_half_size",Vector2(3.10,2.36) if n.name=="PoolWater" else Vector2(1.0,.65));n.set_meta("pool_depth",.40)
    for c in n.get_children():refine(c,root_node)
func lighting(room,index):
    var env=room.find_child("Environment",true,false).environment.duplicate()
    room.find_child("Environment",true,false).environment=env
    var outside=index in [1,4]
    var sky=Sky.new();var sky_mat=ProceduralSkyMaterial.new();sky_mat.sky_top_color=Color("0c1729") if index==4 else Color("657f98");sky_mat.sky_horizon_color=Color("344758") if index==4 else Color("c2c5bc");sky_mat.ground_bottom_color=Color("121417");sky_mat.ground_horizon_color=Color("514b40");sky_mat.energy_multiplier=.4 if index==4 else .7;sky.sky_material=sky_mat
    env.sky=sky;env.background_mode=Environment.BG_SKY;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("a8bbd3");env.ambient_light_energy=.12 if index==4 else .22
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY;env.tonemap_mode=Environment.TONE_MAPPER_ACES;env.tonemap_exposure=1.05;env.ssao_enabled=true;env.ssao_radius=.85;env.ssao_intensity=1.7;env.ssao_light_affect=.45;env.ssil_enabled=true;env.ssil_intensity=.55;env.glow_enabled=true;env.glow_intensity=.28
    env.fog_enabled=true;env.fog_density=.002 if outside else .001;env.fog_light_color=Color("404754") if index==4 else Color("c4c4b1")
    for light in room.find_children("*","Light3D",true,false):
        if light is OmniLight3D:
            light.light_energy*=.55;light.light_size=.16;light.omni_range=minf(light.omni_range,14 if index!=5 else 25)
            light.light_color=Color("ffd6a0") if index==4 else Color("f4e8d1")
    var parent=room.find_child("Lighting",true,false)
    if not parent:parent=room
    if outside:
        var sun=DirectionalLight3D.new();sun.name="ArchitecturalKey";sun.rotation_degrees=Vector3(-48,-32,0);sun.light_color=Color("94b5dd") if index==4 else Color("fff0d2");sun.light_energy=.26 if index==4 else 1.1;sun.shadow_enabled=true;sun.directional_shadow_max_distance=90;sun.light_angular_distance=1.5;parent.add_child(sun)
    if index==4:
        for x in [-15,0,15]:
            for z in [-15,0,15]:
                var light=OmniLight3D.new();light.name="Practical_%d_%d"%[x,z];light.position=Vector3(x,5.4,z);light.light_energy=2.9;light.omni_range=11;light.light_color=Color("ffba70");light.light_size=.22;light.set_meta("quality_shadow",x==0);parent.add_child(light)
    if not outside:
        for z in [-17,0,17]:
            var key=SpotLight3D.new();key.name="ArchitecturalSpot";key.position=Vector3(-10,7 if index!=5 else 32,z);key.rotation_degrees=Vector3(-68,-25,0);key.spot_range=22 if index!=5 else 48;key.spot_angle=68;key.light_energy=3.3;key.light_color=Color("ffdfb8");key.light_size=.2;parent.add_child(key)
func save_scene(path,is_map=false,index=0):
    var scene=load(path).instantiate();root.add_child(scene);refine(scene,scene)
    var model_path="res://assets/models/"+path.get_file().get_basename()+"_v16.glb"
    if not is_map and ResourceLoader.exists(model_path):
        for n in scene.find_children("*","MeshInstance3D",true,false):n.visible=false
        var visual=load(model_path).instantiate();visual.name="DetailedVisual";scene.add_child(visual)
    if is_map:lighting(scene,index)
    own(scene,scene);var packed=PackedScene.new();packed.pack(scene);ResourceSaver.save(packed,path);scene.free()
func run():
    materials()
    for folder in ["res://scenes/modules/venues","res://scenes/modules/park"]:
        for file in DirAccess.get_files_at(folder):
            if file.ends_with(".tscn"):save_scene(folder+"/"+file)
    var names=preload("res://scripts/map_catalog.gd").FILES
    for i in names.size():save_scene("res://scenes/maps/"+names[i]+".tscn",true,i)
    print("ART_V16_OK bevel meshes=",changed," unique=",rounded.size());quit()

