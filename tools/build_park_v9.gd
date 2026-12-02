extends SceneTree
var mats={}
var room:Node3D
var modules={}
func _initialize():run.call_deferred()
func mat(key,color,rough=.8):
    var m=StandardMaterial3D.new();m.albedo_color=Color(color);m.roughness=rough;m.resource_name=key
    ResourceSaver.save(m,"res://assets/materials/park_"+key+".tres");m.take_over_path("res://assets/materials/park_"+key+".tres");mats[key]=m;return m
func box(parent,label,pos,size,material,solid=true):
    var n=MeshInstance3D.new();n.name=label;n.position=pos;var mesh=BoxMesh.new();mesh.size=size;n.mesh=mesh;n.material_override=material;parent.add_child(n)
    if solid:
        var b=StaticBody3D.new();n.add_child(b);var c=CollisionShape3D.new();var s=BoxShape3D.new();s.size=size;c.shape=s;b.add_child(c);b.set_meta("foot_surface","wood" if material==mats.wood else "tile")
    return n
func sphere(parent,label,pos,size,material):
    var n=MeshInstance3D.new();n.name=label;n.position=pos;var mesh=SphereMesh.new();mesh.radius=1;mesh.height=2;mesh.radial_segments=24;mesh.rings=12;n.mesh=mesh;n.scale=size;n.material_override=material;parent.add_child(n);return n
func cylinder(parent,label,pos,r,h,material,solid=true):
    var n=MeshInstance3D.new();n.name=label;n.position=pos;var mesh=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=h;mesh.radial_segments=32;n.mesh=mesh;n.material_override=material;parent.add_child(n)
    if solid:
        var b=StaticBody3D.new();n.add_child(b);var c=CollisionShape3D.new();var s=CylinderShape3D.new();s.radius=r;s.height=h;c.shape=s;b.add_child(c);b.set_meta("foot_surface","tile")
    return n
func own(n,o):
    n.scene_file_path=""
    for c in n.get_children():c.owner=o;own(c,o)
func save_module(key,n):
    own(n,n);var p=PackedScene.new();p.pack(n);var path="res://scenes/modules/park/"+key+".tscn";ResourceSaver.save(p,path);p.take_over_path(path);modules[key]=p;n.free()
func place(key,label,pos,rot=0.0,section="Furniture"):
    var n=modules[key].instantiate();n.name=label;n.position=pos;n.rotation.y=rot;room.get_node(section).add_child(n);n.owner=room;return n
func node(label):var n=Node3D.new();n.name=label;return n
func run():
    DirAccess.make_dir_recursive_absolute("res://scenes/modules/park")
    mat("stone","a5a38e");mat("edge","d4cbb2");mat("grass","526840");mat("leaf","344f35");mat("leaf_light","647847");mat("bark","655041");mat("metal","34453e",.5);mat("yellow","daa830",.55);mat("cream","f0deb3");mat("dark","223326");mat("soil","4d4838")
    mats.wood=load("res://assets/materials/walnut.tres")
    for key in ["grass","stone","soil"]:
        var material=ShaderMaterial.new();var shader=Shader.new();var base=mats[key].albedo_color
        shader.code="shader_type spatial;uniform vec3 base:source_color;varying vec3 w;float hash(vec3 p){return fract(sin(dot(p,vec3(12.98,78.23,39.425)))*43758.54);}void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}void fragment(){float detail=hash(floor(w*170.));vec2 i=floor(w.xz*3.);vec2 f=fract(w.xz*3.);f=f*f*(3.-2.*f);float patch=mix(mix(hash(vec3(i,0.)),hash(vec3(i+vec2(1.,0.),0.)),f.x),mix(hash(vec3(i+vec2(0.,1.),0.)),hash(vec3(i+vec2(1.,1.),0.)),f.x),f.y);ALBEDO=base*(.78+patch*.22+detail*.16);ROUGHNESS=.94;}";material.shader=shader;material.set_shader_parameter("base",base);var path="res://assets/materials/park_"+key+".tres";ResourceSaver.save(material,path);material.take_over_path(path);mats[key]=material
    # Stone paving uses restrained joint colour and fine surface variation at world scale.
    var pavement=ShaderMaterial.new();var sh=Shader.new();sh.code="shader_type spatial; varying vec3 w;void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}void fragment(){vec2 p=w.xz*vec2(1.4,2.0);p.x+=step(.5,fract(p.y*.5))*.5;vec2 f=abs(fract(p)-.5);float s=smoothstep(.46,.495,max(f.x,f.y));float n=fract(sin(dot(floor(p),vec2(12.989,78.233)))*43758.5453);ALBEDO=mix(vec3(.40,.39,.32)+n*.05,vec3(.22,.235,.19),s);ROUGHNESS=.93;}";pavement.shader=sh
    ResourceSaver.save(pavement,"res://assets/materials/park_paving.tres");pavement.take_over_path("res://assets/materials/park_paving.tres")
    var n=node("GroundTile");box(n,"Turf",Vector3(0,-.2,0),Vector3(10,.4,13),mats.grass);save_module("ground",n)
    n=node("PathTile");box(n,"Paving",Vector3(0,.012,0),Vector3(6,.024,6.5),pavement);save_module("path",n)
    n=node("Boundary");box(n,"StoneFoot",Vector3(0,.45,0),Vector3(5,.9,.55),mats.stone);box(n,"Hedge",Vector3(0,1.35,0),Vector3(5,1.3,.65),mats.leaf);save_module("boundary",n)
    n=node("ParkBench")
    for z in [-.28,0,.28]:box(n,"SeatSlat",Vector3(0,.72,z),Vector3(2.7,.12,.23),mats.wood)
    for y in [1.10,1.34,1.58]:box(n,"BackSlat",Vector3(0,y,.42),Vector3(2.7,.16,.1),mats.wood)
    for x in [-1.08,1.08]:
        for z in [-.25,.3]:cylinder(n,"Leg",Vector3(x,.34,z),.055,.68,mats.metal)
        box(n,"ArmRest",Vector3(x,1.05,0),Vector3(.1,.12,.95),mats.metal)
    save_module("bench",n)
    n=node("PlaneTree");n.add_child(load("res://assets/modules/park_tree_v9.glb").instantiate())
    var trunk_body=StaticBody3D.new();var trunk_shape=CollisionShape3D.new();var capsule=CapsuleShape3D.new();capsule.radius=.25;capsule.height=4.8;trunk_shape.shape=capsule;trunk_shape.position.y=2.4;trunk_body.add_child(trunk_shape);n.add_child(trunk_body)
    cylinder(n,"TreeGrate",Vector3(0,.08,0),1.1,.16,mats.metal);save_module("tree",n)
    for h in [.9,1.9,2.9]:
        n=node("Planter");box(n,"StoneBed",Vector3(0,h/2,0),Vector3(2.6,h,2.6),mats.stone);box(n,"Cap",Vector3(0,h-.08,0),Vector3(2.8,.16,2.8),mats.edge);box(n,"Soil",Vector3(0,h+.006,0),Vector3(2.2,.025,2.2),mats.soil,false)
        for x in [-.82,.82]:
            for z in [-.82,.82]:sphere(n,"LowPlant",Vector3(x,h+.12,z),Vector3(.22,.18,.22),mats.leaf)
        save_module("planter"+str(int(h*10)),n)
    n=node("Gazebo")
    box(n,"Deck",Vector3(0,.24,0),Vector3(6,.48,5),mats.stone)
    for x in [-2.6,2.6]:
        for z in [-2.1,2.1]:cylinder(n,"Pillar",Vector3(x,2.05,z),.12,3.4,mats.wood)
    box(n,"RoofBeam",Vector3(0,3.65,0),Vector3(6.4,.24,5.5),mats.wood)
    box(n,"Roof",Vector3(0,3.85,0),Vector3(6.7,.16,5.8),mats.metal)
    for x in [-3.2,3.2]:box(n,"RoofTrim",Vector3(x,3.98,0),Vector3(.10,.2,5.8),mats.yellow)
    save_module("gazebo",n)
    n=node("Pond")
    box(n,"Basin",Vector3(0,.06,0),Vector3(9,.12,12),mats.stone)
    var water=ShaderMaterial.new();var wave=Shader.new();wave.code="shader_type spatial;varying vec3 w;void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}void fragment(){float r=sin(w.x*10.+TIME*.8)*sin(w.z*12.-TIME*.5);ALBEDO=vec3(.11,.26,.22)+r*.018;ROUGHNESS=.27;METALLIC=.25;NORMAL=normalize(NORMAL+vec3(sin(w.x*10.+TIME)*.07,0.,cos(w.z*12.-TIME)*.07));}";water.shader=wave
    box(n,"Water",Vector3(0,.16,0),Vector3(8.4,.025,11.4),water,false)
    for x in [-4.4,4.4]:box(n,"Coping",Vector3(x,.25,0),Vector3(.32,.5,12),mats.edge)
    for z in [-5.9,5.9]:box(n,"Coping",Vector3(0,.25,z),Vector3(9,.5,.32),mats.edge)
    save_module("pond",n)
    n=node("LilyPlatform");cylinder(n,"Lily",Vector3(0,.12,0),.85,.24,mats.leaf_light)
    for i in 7:
        var a=i*TAU/7;var petal=sphere(n,"Petal",Vector3(cos(a)*.22,.33,sin(a)*.22),Vector3(.13,.14,.27),mats.cream);petal.rotation.y=-a
    save_module("lily",n)
    n=node("ArchedBridge")
    for i in 17:
        var z=(i-8)*.45;var h=.25+sin((i/16.0)*PI)*1.0
        box(n,"BridgePlank",Vector3(0,h,z),Vector3(2.1,.16,.43),mats.wood)
        if i%2==0:
            for x in [-1.07,1.07]:cylinder(n,"Baluster",Vector3(x,h+.52,z),.05,1.1,mats.metal)
    save_module("bridge",n)
    n=node("ParkLamp");cylinder(n,"Post",Vector3(0,2,0),.065,4,mats.metal)
    var lampglass=StandardMaterial3D.new();lampglass.albedo_color=Color("ffe3ae");lampglass.emission_enabled=true;lampglass.emission=Color("ffcf86");lampglass.emission_energy_multiplier=.8
    sphere(n,"Globe",Vector3(0,4.1,0),Vector3(.26,.31,.26),lampglass);save_module("lamp",n)
    n=node("FrogSign");box(n,"Board",Vector3(0,2,0),Vector3(3,.95,.16),mats.metal)
    for x in [-1.12,1.12]:cylinder(n,"Post",Vector3(x,1,0),.06,2,mats.wood)
    var label=Label3D.new();label.text="奶 蛙 公 园";label.position=Vector3(0,2,.1);label.font_size=70;label.pixel_size=.008;label.modulate=Color("f4dc89");n.add_child(label);save_module("sign",n)
    n=node("ClimbingStone");cylinder(n,"Stone",Vector3(0,.40,0),.75,.8,mats.stone);save_module("stone",n)
    room=node("NaifrogPark")
    for section in ["Architecture","Furniture","Parkour","Dressing","Lighting","Gameplay"]:var group=node(section);room.add_child(group);group.owner=room
    root.add_child(room)
    for x in [-15,-5,5,15]:
        for z in [-19.5,-6.5,6.5,19.5]:place("ground","Turf_%s_%s"%[x,z],Vector3(x,0,z),0,"Architecture")
    for i in 8:place("path","Promenade"+str(i),Vector3(0,0,-22.75+i*6.5),0,"Architecture")
    for x in [-19.6,19.6]:
        for z in [-22.5,-17.5,-12.5,-7.5,-2.5,2.5,7.5,12.5,17.5,22.5]:place("boundary","HedgeSide",Vector3(x,0,z),PI/2,"Architecture")
    for z in [-25.6,25.6]:
        for x in [-17.5,-12.5,-7.5,-2.5,2.5,7.5,12.5,17.5]:place("boundary","HedgeEnd",Vector3(x,0,z),0,"Architecture")
    for x in [-10.8,10.8]:
        place("pond","LilyPond",Vector3(x,0,1.5))
        place("bridge","Footbridge",Vector3(x,0,1.5),PI/2,"Parkour")
        for z in [-2,1.5,5]:place("lily","Lily",Vector3(x+2.5,.1,z),0,"Parkour")
        place("gazebo","Pavilion",Vector3(x,0,-14.8))
        for j in 3:place("planter"+str(9+j*10),"ClimbingPlanter",Vector3(x-3.4+j*1.35,0,-7.0-j*2.2),0,"Parkour")
        for z in [11,18]:place("bench","Bench",Vector3(x,0,z),0 if x<0 else PI)
        for z in [-20,-6,9,21]:place("tree","PlaneTree",Vector3(signf(x)*16.8,0,z),0,"Dressing")
        for z in [-18,-6,9,22]:place("lamp","GardenLamp",Vector3(signf(x)*4,0,z),0,"Dressing")
    place("sign","EntranceSign",Vector3(-7,0,22))
    for i in 5:place("stone","GardenRock",Vector3(6+i*1.7,0,14+sin(i)*1.3),0,"Parkour")
    # Statue is a reference to the independently authored frog mesh and can be moved as one prop.
    var statue=node("FrogStatue");statue.add_child(load("res://assets/models/naifrog.glb").instantiate())
    for mesh in statue.find_children("*","MeshInstance3D",true,false):
        if str(mesh.name).begins_with("Laugh") or str(mesh.name).begins_with("Closed"):mesh.hide()
    save_module("frog_statue",statue)
    statue=place("frog_statue","FrogStatue",Vector3(-10.8,.5,-14.8),0,"Dressing");statue.scale=Vector3.ONE*1.5
    var env=WorldEnvironment.new();env.name="Environment";var e=Environment.new();env.environment=e;e.background_mode=Environment.BG_SKY;var sky=Sky.new();var skymat=ProceduralSkyMaterial.new();skymat.sky_top_color=Color("82a8b7");skymat.sky_horizon_color=Color("dbcba6");skymat.ground_bottom_color=Color("343d31");sky.sky_material=skymat;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;e.ambient_light_energy=.65;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.ssao_enabled=true;e.ssao_radius=1.2;e.glow_enabled=true;e.fog_enabled=true;e.fog_density=.002;e.fog_light_color=Color("a4b29d");room.get_node("Lighting").add_child(env);env.owner=room
    var sun=DirectionalLight3D.new();sun.name="CeilingLightSun";sun.rotation_degrees=Vector3(-38,-28,0);sun.light_color=Color("ffe0ad");sun.light_energy=1.15;sun.shadow_enabled=true;room.get_node("Lighting").add_child(sun);sun.owner=room
    var positions={"RedlightStart":Vector3(0,.08,20)}
    for i in 8:positions["BombSpawn"+str(i)]=Vector3(-2 if i%2==0 else 2,.08,17-i*4)
    for team in 2:
        for i in 4:positions["Team%dSpawn%d"%[team,i]]=Vector3(-2+i*1.35,.08,18 if team==0 else -18)
    for key in positions:var marker=Marker3D.new();marker.name=key;marker.position=positions[key];room.get_node("Gameplay").add_child(marker);marker.owner=room
    var packed=PackedScene.new();packed.pack(room);ResourceSaver.save(packed,"res://scenes/maps/naifrog_park.tscn");room.queue_free();await process_frame;print("PARK_V9_OK modules=15");quit()
