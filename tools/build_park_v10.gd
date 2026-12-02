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
func tube(parent,label,a,b,r,material):
    var n=cylinder(parent,label,(a+b)*.5,r,a.distance_to(b),material,false);n.quaternion=Quaternion(Vector3.UP,(b-a).normalized());return n
func ring(parent,label,pos,r,width,material,vertical=false):
    var n=MeshInstance3D.new();n.name=label;n.position=pos;var mesh=TorusMesh.new();mesh.inner_radius=r-width;mesh.outer_radius=r+width;mesh.rings=64;mesh.ring_segments=12;n.mesh=mesh;n.material_override=material;parent.add_child(n)
    if vertical:n.rotation.x=PI/2
    return n
func text_sign(parent,words,pos,size=70):
    var n=Label3D.new();n.text=words;n.position=pos;n.font_size=size;n.pixel_size=.009;n.modulate=Color("fff2c8");n.outline_modulate=Color("66522a");n.outline_size=8;parent.add_child(n)
func head(parent,pos,size=1.0):
    var n=node("MilkFrogFace");parent.add_child(n);n.position=pos;n.scale=Vector3.ONE*size
    sphere(n,"YellowHead",Vector3.ZERO,Vector3(1,.83,.55),mats.yellow)
    for s in [-1,1]:
        sphere(n,"GreenEye",Vector3(s*.63,.26,.40),Vector3(.23,.245,.14),mats.green)
        sphere(n,"Pupil",Vector3(s*.64,.26,.525),Vector3(.14,.16,.045),mats.dark)
        sphere(n,"EyeReflection",Vector3(s*.64-.04,.32,.562),Vector3(.038,.044,.012),mats.cream)
    for i in 12:
        var x=-.46+i*.077;var nx=x+.077
        tube(n,"Smile",Vector3(x,-.24+.16*x*x,.55),Vector3(nx,-.24+.16*nx*nx,.55),.018,mats.dark)
    return n
func run():
    DirAccess.make_dir_recursive_absolute("res://scenes/modules/park")
    mat("yellow","edba32",.53);mat("cream","f6e3af",.8);mat("green","79a94a",.63);mat("dark","28342a",.45);mat("orange","c37628",.64);mat("metal","526a60",.36);mat("leaf","516847",.9)
    mats.wood=load("res://assets/materials/walnut.tres");mats.stone=load("res://assets/materials/park_stone.tres")
    var paving=ShaderMaterial.new();var shader=Shader.new();shader.code="shader_type spatial; varying vec3 w;void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}void fragment(){vec2 p=w.xz*vec2(1.,1.5);p.x+=step(.5,fract(p.y*.5))*.5;vec2 f=abs(fract(p)-.5);float seam=smoothstep(.472,.498,max(f.x,f.y));float n=fract(sin(dot(floor(p),vec2(12.9,78.2)))*43758.5);ALBEDO=mix(vec3(.55,.405,.175)+n*.06,vec3(.26,.22,.14),seam);ROUGHNESS=.86;}";paving.shader=shader;ResourceSaver.save(paving,"res://assets/materials/park_golden_paving.tres")
    var n=node("GoldenPlazaTile");box(n,"Paving",Vector3(0,-.2,0),Vector3(10,.4,13),paving);save_module("golden_ground",n)
    n=node("CreamWalkway");box(n,"Inlay",Vector3(0,.008,0),Vector3(5.8,.016,6.5),mats.cream)
    for x in [-2.85,2.85]:box(n,"GoldenEdge",Vector3(x,.022,0),Vector3(.1,.02,6.5),mats.yellow,false)
    save_module("cream_path",n)
    n=node("ParkFence");box(n,"Plinth",Vector3(0,.2,0),Vector3(5,.4,.45),mats.stone)
    for x in [-2.3,-1.15,0,1.15,2.3]:cylinder(n,"Upright",Vector3(x,1,0),.075,1.7,mats.yellow);sphere(n,"Finial",Vector3(x,1.88,0),Vector3.ONE*.12,mats.cream)
    for y in [.65,1.5]:box(n,"Rail",Vector3(0,y,0),Vector3(5,.08,.10),mats.metal)
    # Invisible backing prevents leaving the playable boundary between bars.
    var body=StaticBody3D.new();var c=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(5,3,.35);c.shape=shape;c.position.y=1.5;body.add_child(c);n.add_child(body);save_module("fence",n)
    n=node("FrogEntrance")
    for s in [-1,1]:
        box(n,"TicketPillar",Vector3(s*5,2.1,0),Vector3(1.3,4.2,1.4),mats.yellow)
        box(n,"CreamInset",Vector3(s*5,2.1,.72),Vector3(.92,2.8,.06),mats.cream,false)
        head(n,Vector3(s*5,4.35,0),1.1)
    box(n,"Header",Vector3(0,4.75,0),Vector3(8.9,1.1,.75),mats.yellow)
    text_sign(n,"奶 蛙 游 乐 园",Vector3(0,4.75,.42),86)
    for i in 13:sphere(n,"Bulb",Vector3(-3.9+i*.65,4.15,.43),Vector3.ONE*.075,mats.cream)
    save_module("frog_gate",n)
    n=node("FrogTicketKiosk");box(n,"Booth",Vector3(0,1.2,0),Vector3(2.6,2.4,2.2),mats.yellow)
    box(n,"Window",Vector3(0,1.5,1.11),Vector3(1.8,1.15,.035),mats.dark,false);box(n,"Counter",Vector3(0,.95,1.24),Vector3(2.2,.15,.42),mats.cream)
    box(n,"FlatRoof",Vector3(0,2.5,0),Vector3(3,.2,2.6),mats.cream);head(n,Vector3(0,3.3,0),.85)
    text_sign(n,"入 园",Vector3(0,2.19,1.14),34);save_module("frog_kiosk",n)
    # Frog carousel: open deck, climbable ride seats, canopy and central frog crown.
    n=node("MilkFrogCarousel");cylinder(n,"Turntable",Vector3(0,.22,0),3.6,.44,mats.yellow);ring(n,"Rim",Vector3(0,.48,0),3.48,.07,mats.cream)
    cylinder(n,"CentralColumn",Vector3(0,2.15,0),.22,3.5,mats.metal)
    var canopy=cylinder(n,"Canopy",Vector3(0,3.7,0),3.85,.26,mats.yellow);ring(n,"CanopyTrim",Vector3(0,3.88,0),3.78,.085,mats.cream)
    head(n,Vector3(0,4.65,0),1.0)
    for i in 6:
        var a=i*TAU/6;var pos=Vector3(cos(a)*2.5,0,sin(a)*2.5)
        cylinder(n,"RidePole",pos+Vector3(0,2.0,0),.05,3.2,mats.metal)
        cylinder(n,"FrogSeat",pos+Vector3(0,.85,0),.6,.6,mats.cream)
        var face=head(n,pos+Vector3(0,1.28,0),.65);face.rotation.y=-a+PI/2
    save_module("frog_carousel",n)
    # Accessible tower and slide. Platforms are separate replaceable instances.
    n=node("FrogSlideTower")
    for x in [-1.3,1.3]:
        for z in [-1.3,1.3]:cylinder(n,"Support",Vector3(x,2,0+z),.12,4,mats.metal)
    box(n,"TowerLanding",Vector3(0,3.82,0),Vector3(3.2,.25,3.2),mats.yellow)
    for x in [-1.54,1.54]:box(n,"SideFence",Vector3(x,4.35,0),Vector3(.12,.85,3.2),mats.cream)
    head(n,Vector3(0,5.5,-.4),1.65)
    var ramp=box(n,"Slide",Vector3(0,2.05,4.38),Vector3(2.6,.2,7.1),mats.yellow);ramp.rotation.x=.5
    for x in [-1.23,1.23]:
        var rail=box(n,"SlideSide",Vector3(x,2.35,4.38),Vector3(.14,.55,7.1),mats.cream);rail.rotation.x=.5
    save_module("frog_slide",n)
    n=node("FrogHeadTunnel")
    for x in [-1.65,1.65]:box(n,"Cheek",Vector3(x,1.45,0),Vector3(.65,2.9,3.3),mats.yellow)
    box(n,"BrowRoof",Vector3(0,2.9,0),Vector3(3.95,.35,3.3),mats.yellow)
    head(n,Vector3(0,3.6,0),1.7);text_sign(n,"呱",Vector3(0,2.73,1.69),40);save_module("frog_tunnel",n)
    for h in [.85,1.8,2.8,3.8,4.8]:
        n=node("JumpDrum");cylinder(n,"GoldenDrum",Vector3(0,h*.5,0),1.0,h,mats.yellow);cylinder(n,"CreamTop",Vector3(0,h-.06,0),1.05,.12,mats.cream)
        head(n,Vector3(0,h*.5,1.0),minf(.55,h*.38));save_module("jump_drum_"+str(int(h*100)),n)
    n=node("SkyWalk");box(n,"Deck",Vector3(0,0,0),Vector3(2.4,.2,5.4),mats.yellow)
    for x in [-1.1,1.1]:
        for z in [-2.5,0,2.5]:cylinder(n,"Baluster",Vector3(x,.45,z),.045,.9,mats.metal)
        box(n,"Rail",Vector3(x,.9,0),Vector3(.08,.08,5.4),mats.cream)
    save_module("sky_walk",n)
    # Ferris wheel landmark, fixed for deterministic collision and multiplayer movement.
    n=node("FrogFerrisWheel")
    for x in [-2.8,2.8]:
        for z in [-1.6,1.6]:tube(n,"AFrame",Vector3(x,.1,z),Vector3(0,5.9,z*.15),.17,mats.metal)
    for z in [-.32,.32]:ring(n,"WheelRim",Vector3(0,6,z),4.1,.095,mats.yellow,true)
    head(n,Vector3(0,6,.48),1.2)
    for i in 10:
        var a=i*TAU/10;var pos=Vector3(cos(a)*4.1,6+sin(a)*4.1,0)
        tube(n,"Spoke",Vector3(0,6,0),pos,.055,mats.cream)
        box(n,"CabinFloor",pos-Vector3(0,.6,0),Vector3(1.25,.16,1.15),mats.yellow)
        for x in [-.57,.57]:box(n,"CabinSide",pos+Vector3(x,-.18,0),Vector3(.12,.8,1.15),mats.yellow)
        box(n,"CabinBack",pos+Vector3(0,-.18,-.51),Vector3(1.25,.8,.12),mats.cream)
        var roof=cylinder(n,"CabinCanopy",pos+Vector3(0,.48,0),.86,.15,mats.yellow);roof.scale.z=.8
        head(n,pos+Vector3(0,.65,0),.38)
    save_module("frog_wheel",n)
    n=node("FrogBench");box(n,"Seat",Vector3(0,.7,0),Vector3(2.4,.18,.85),mats.wood)
    for x in [-1,1]:box(n,"Foot",Vector3(x,.32,0),Vector3(.15,.64,.6),mats.metal)
    box(n,"Back",Vector3(0,1.15,-.38),Vector3(2.4,.8,.12),mats.yellow);head(n,Vector3(0,1.32,-.35),.52);save_module("frog_bench",n)
    n=node("LilyPadStep");cylinder(n,"Pad",Vector3(0,.3,0),.9,.6,mats.green);ring(n,"Edge",Vector3(0,.62,0),.85,.045,mats.cream);save_module("lily_step",n)
    n=node("FrogLamp");cylinder(n,"Post",Vector3(0,1.65,0),.065,3.3,mats.metal);head(n,Vector3(0,3.35,0),.45);save_module("frog_lamp",n)
    # Keep the existing high quality tree module as perimeter dressing.
    modules.tree=load("res://scenes/modules/park/tree.tscn")
    var statue=node("FrogStatue");statue.add_child(load("res://assets/models/naifrog.glb").instantiate())
    for mesh in statue.find_children("*","MeshInstance3D",true,false):
        if str(mesh.name).begins_with("Laugh") or str(mesh.name).begins_with("Closed"):mesh.hide()
    save_module("frog_statue",statue)
    room=node("NaifrogAmusementPark")
    for section in ["Architecture","Furniture","Parkour","Dressing","Lighting","Gameplay"]:var group=node(section);room.add_child(group);group.owner=room
    root.add_child(room)
    for x in [-15,-5,5,15]:
        for z in [-19.5,-6.5,6.5,19.5]:place("golden_ground","PlazaTile",Vector3(x,0,z),0,"Architecture")
    for i in 8:place("cream_path","Promenade",Vector3(0,0,-22.75+i*6.5),0,"Architecture")
    for x in [-19.6,19.6]:
        for z in [-22.5,-17.5,-12.5,-7.5,-2.5,2.5,7.5,12.5,17.5,22.5]:place("fence","SideFence",Vector3(x,0,z),PI/2,"Architecture")
    for z in [-25.6,25.6]:
        for x in [-17.5,-12.5,-7.5,-2.5,2.5,7.5,12.5,17.5]:place("fence","EndFence",Vector3(x,0,z),0,"Architecture")
    place("frog_gate","Entrance",Vector3(0,0,23),0,"Architecture")
    for x in [-9,9]:place("frog_kiosk","TicketKiosk",Vector3(x,0,20))
    place("frog_carousel","MilkFrogCarousel",Vector3(-11,0,9))
    place("frog_slide","FrogSlideTower",Vector3(11,0,0),0,"Parkour")
    place("frog_wheel","FrogFerrisWheel",Vector3(12,0,-17),0,"Architecture")
    place("frog_tunnel","FrogHeadTunnel",Vector3(-11,0,-9),0,"Parkour")
    # Two connected roof routes, all rises <= 1.0 m (jump apex approximately 1.39 m).
    for i in 3:place("jump_drum_"+str([85,180,280][i]),"TunnelHop"+str(i),Vector3(-15+i*1.4,0,-2-i*1.75),0,"Parkour")
    place("jump_drum_380","HighHop",Vector3(-11,0,-13),0,"Parkour")
    place("jump_drum_480","SkyHop",Vector3(-9.5,0,-15.2),0,"Parkour")
    place("sky_walk","SkyBridge",Vector3(-9.5,4.75,-18.8),0,"Parkour")
    for i in 4:place("jump_drum_"+str([85,180,280,380][i]),"SlideHop"+str(i),Vector3(16-i*1.25,0,-7+i*1.45),0,"Parkour")
    for i in 5:place("lily_step","LilyHop",Vector3(6.5+sin(i*1.5)*1.3,0,10+i*1.5),0,"Parkour")
    for x in [-6.0,6.0]:
        for z in [-16,-4,13]:place("frog_bench","FrogBench",Vector3(x,0,z),PI/2 if x>0 else -PI/2)
        for z in [-21,5,19]:place("frog_lamp","FrogLamp",Vector3(x,0,z),0,"Dressing")
    for x in [-17.7,17.7]:
        for z in [-22,-10,11,22]:place("tree","Tree",Vector3(x,0,z),0,"Dressing")
    statue=place("frog_statue","GiantMilkFrog",Vector3(-11,0,-19),PI,"Dressing");statue.scale=Vector3.ONE*2.8
    # Keep original arena spawns and broad central lane compatible with all three modes.
    var positions={"RedlightStart":Vector3(0,.08,20)}
    for i in 8:positions["BombSpawn"+str(i)]=Vector3(-2 if i%2==0 else 2,.08,17-i*4)
    for team in 2:
        for i in 4:positions["Team%dSpawn%d"%[team,i]]=Vector3(-2+i*1.35,.08,18 if team==0 else -18)
    for key in positions:var marker=Marker3D.new();marker.name=key;marker.position=positions[key];room.get_node("Gameplay").add_child(marker);marker.owner=room
    var env=WorldEnvironment.new();env.name="Environment";var e=Environment.new();env.environment=e;e.background_mode=Environment.BG_SKY;var sky=Sky.new();var sm=ProceduralSkyMaterial.new();sm.sky_top_color=Color("72a7bd");sm.sky_horizon_color=Color("e5d7b7");sm.ground_bottom_color=Color("4b4934");sky.sky_material=sm;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;e.ambient_light_energy=.72;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.ssao_enabled=true;e.ssao_radius=1.1;e.glow_enabled=true;e.fog_enabled=true;e.fog_density=.001;e.fog_light_color=Color("dcd3ae");room.get_node("Lighting").add_child(env);env.owner=room
    var sun=DirectionalLight3D.new();sun.name="CeilingLightSun";sun.rotation_degrees=Vector3(-47,-31,0);sun.light_color=Color("fff0ce");sun.light_energy=1.25;sun.shadow_enabled=true;room.get_node("Lighting").add_child(sun);sun.owner=room
    var packed=PackedScene.new();packed.pack(room);ResourceSaver.save(packed,"res://scenes/maps/naifrog_park.tscn");print("PARK_V10_OK modules=",modules.size());room.queue_free();await process_frame;quit()
