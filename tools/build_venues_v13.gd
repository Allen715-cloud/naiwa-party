extends SceneTree
var mats={}
var room:Node3D
var modules={}
func _initialize():run.call_deferred()
func mat(key,color,rough=.8):
    var m=StandardMaterial3D.new();m.albedo_color=Color(color);m.roughness=rough;m.resource_name=key
    ResourceSaver.save(m,"res://assets/materials/venue_"+key+".tres");m.take_over_path("res://assets/materials/venue_"+key+".tres");mats[key]=m;return m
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
    own(n,n);var p=PackedScene.new();p.pack(n);var path="res://scenes/modules/venues/"+key+".tscn";ResourceSaver.save(p,path);p.take_over_path(path);modules[key]=p;n.free()
func place(key,label,pos,rot=0.0,section="Furniture"):
    var n=modules[key].instantiate();n.name=label;n.position=pos;n.rotation.y=rot;room.get_node(section).add_child(n);n.owner=room;n.set_meta("module_key",key);return n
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

func metadata_platform(n,size:Vector2,height:float,kind:String,capacity=2):
    n.set_meta("platform_kind",kind);n.set_meta("platform_size",size);n.set_meta("platform_top",height);n.set_meta("capacity",capacity)
    if kind=="sink":
        for x in [-size.x*.40,size.x*.40]:box(n,"LoadStripe",Vector3(x,height+.012,0),Vector3(.16,.025,size.y*.85),mats.yellow,false)
        text_sign(n,"限载 %d"%capacity,Vector3(0,height-.18,size.y*.5+.015),24)
func shelf_module(key,color):
    var n=node(key)
    for x in [-1.42,1.42]:box(n,"Side",Vector3(x,1.2,0),Vector3(.12,2.4,2.7),color)
    for y in [.08,.78,1.58,2.35]:box(n,"Shelf",Vector3(0,y,0),Vector3(2.95,.12,2.8),color)
    box(n,"Back",Vector3(0,1.2,-1.35),Vector3(2.9,2.4,.12),color)
    save_module(key,n)
func run():
    DirAccess.make_dir_recursive_absolute("res://scenes/modules/venues")
    mat("yellow","edbe46",.48);mat("cream","f2e4bf",.7);mat("green","80ae62",.62);mat("dark","192729",.62);mat("metal","5a6c6c",.32);mat("orange","d66c37",.68);mat("leaf","506448",.85)
    mat("black","1c2022",.38);mat("red","9f4030",.62);mat("aqua","5daba5",.31);mat("white","c9d3ca",.72)
    mats.wood=load("res://assets/materials/walnut.tres");mats.stone=load("res://assets/materials/park_stone.tres");mats.plaster=load("res://assets/materials/plaster.tres");mats.floor=load("res://assets/materials/wood_floor.tres");mats.tile=load("res://assets/materials/tile.tres")
    var screen=StandardMaterial3D.new();screen.albedo_color=Color("478e99");screen.emission_enabled=true;screen.emission=Color("48a4b8");screen.emission_energy_multiplier=.7;screen.roughness=.28;mats.screen=screen
    var lantern=StandardMaterial3D.new();lantern.albedo_color=Color("ff983e");lantern.emission_enabled=true;lantern.emission=Color("ff9433");lantern.emission_energy_multiplier=1.2;mats.lantern=lantern
    var n=node("ComputerDesk")
    box(n,"WalnutDesktop",Vector3(0,1.5,0),Vector3(3.3,.16,1.85),mats.wood)
    for x in [-1.45,1.45]:box(n,"DeskLeg",Vector3(x,.74,0),Vector3(.12,1.48,1.6),mats.metal)
    box(n,"CableRail",Vector3(0,.45,-.65),Vector3(3,.08,.1),mats.metal)
    box(n,"MonitorFoot",Vector3(0,1.61,-.30),Vector3(.55,.08,.4),mats.black)
    box(n,"MonitorStand",Vector3(0,1.88,-.45),Vector3(.12,.55,.13),mats.black)
    box(n,"MonitorCase",Vector3(0,2.18,-.48),Vector3(1.35,.82,.20),mats.black)
    box(n,"ScreenGlass",Vector3(0,2.2,-.367),Vector3(1.20,.67,.018),screen,false)
    for i in 5:box(n,"WindowLine",Vector3(-.29,2.35-i*.075,-.351),Vector3(.43,.018,.005),mats.cream,false)
    box(n,"Keyboard",Vector3(-.12,1.60,.44),Vector3(.9,.045,.32),mats.black,false)
    for i in 10:box(n,"Key",Vector3(-.48+i*.076,1.627,.43),Vector3(.043,.01,.22),mats.white,false)
    sphere(n,"Mouse",Vector3(.59,1.63,.42),Vector3(.095,.04,.14),mats.black)
    box(n,"Tower",Vector3(1.08,.55,-.1),Vector3(.47,1.1,.92),mats.black)
    for i in 5:box(n,"CaseVent",Vector3(1.08,.6+i*.06,.37),Vector3(.33,.019,.01),mats.metal,false)
    cylinder(n,"NoodleCup",Vector3(-1.16,1.76,.25),.14,.33,mats.red,false)
    save_module("computer_desk",n)
    n=node("OfficeChair");cylinder(n,"SeatPost",Vector3(0,.4,0),.06,.72,mats.metal)
    for a in 5:
        var end=Vector3(cos(a*TAU/5)*.48,.12,sin(a*TAU/5)*.48);tube(n,"ChairFoot",Vector3(0,.18,0),end,.04,mats.metal);sphere(n,"Caster",end,Vector3.ONE*.09,mats.black)
    box(n,"Cushion",Vector3(0,.85,0),Vector3(1.02,.2,.96),mats.dark)
    box(n,"Backrest",Vector3(0,1.3,-.40),Vector3(1.02,.82,.16),mats.dark)
    metadata_platform(n,Vector2(1.02,.96),.95,"float")
    save_module("office_chair",n)
    n=node("ServerCabinet");box(n,"Cabinet",Vector3(0,1.85,0),Vector3(2.8,3.7,1.8),mats.black)
    for y in 7:
        box(n,"ServerTray",Vector3(0,.35+y*.45,.92),Vector3(2.55,.32,.07),mats.metal,false)
        for x in [-.9,-.6,.6,.9]:sphere(n,"StatusLED",Vector3(x,.35+y*.45,.97),Vector3.ONE*.025,screen)
    box(n,"Top",Vector3(0,3.8,0),Vector3(3,.2,2),mats.metal);save_module("server_cabinet",n)
    n=node("BathLocker")
    box(n,"Carcass",Vector3(0,1.6,0),Vector3(3.2,3.2,1.2),mats.cream)
    for x in [-1.05,0,1.05]:
        for y in [.8,2.35]:
            box(n,"LockerDoor",Vector3(x,y,.62),Vector3(.98,1.44,.07),mats.yellow)
            box(n,"DoorHandle",Vector3(x+.33,y,.70),Vector3(.045,.25,.06),mats.metal,false)
            for v in [-.42,-.33,-.24]:box(n,"Vent",Vector3(x,y+v,.663),Vector3(.46,.025,.008),mats.dark,false)
    head(n,Vector3(0,3.7,0),.48);save_module("bath_locker",n)
    n=node("BathBench");box(n,"Seat",Vector3(0,.66,0),Vector3(3.1,.22,1.22),mats.wood)
    for x in [-1.22,1.22]:box(n,"Leg",Vector3(x,.28,0),Vector3(.25,.56,1.0),mats.cream)
    metadata_platform(n,Vector2(3.1,1.22),.77,"float");save_module("bath_bench",n)
    n=node("FrogPool")
    box(n,"PoolBase",Vector3(0,.2,0),Vector3(6.7,.4,5.4),mats.aqua)
    for x in [-3.25,3.25]:box(n,"PoolRim",Vector3(x,.7,0),Vector3(.35,1.0,5.7),mats.cream)
    for z in [-2.6,2.6]:box(n,"PoolRim",Vector3(0,.7,z),Vector3(6.7,1.0,.35),mats.yellow)
    var water=StandardMaterial3D.new();water.albedo_color=Color(.13,.49,.51,.75);water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;water.roughness=.15
    box(n,"PoolWater",Vector3(0,.66,0),Vector3(6.25,.035,4.8),water,false)
    head(n,Vector3(0,1.55,-2.6),.9);save_module("frog_pool",n)
    n=node("ShowerWall");box(n,"TileWall",Vector3(0,2,0),Vector3(3.5,4,.35),mats.tile)
    for x in [-1.0,1.0]:
        tube(n,"ShowerPipe",Vector3(x,.9,.27),Vector3(x,3.2,.27),.035,mats.metal)
        tube(n,"ShowerNeck",Vector3(x,3.2,.27),Vector3(x,3.2,.78),.035,mats.metal)
        cylinder(n,"ShowerHead",Vector3(x,3.17,.78),.18,.055,mats.metal,false)
        sphere(n,"Tap",Vector3(x,1.1,.35),Vector3.ONE*.09,mats.metal)
    save_module("shower_wall",n)
    n=node("Boiler");cylinder(n,"Tank",Vector3(0,1.6,0),.9,3.2,mats.metal)
    for y in [.3,2.8]:ring(n,"Band",Vector3(0,y,0),.9,.035,mats.dark)
    tube(n,"HotPipe",Vector3(0,3.2,0),Vector3(0,4.3,0),.12,mats.metal);tube(n,"HotPipe",Vector3(0,4.3,0),Vector3(2,4.3,0),.12,mats.metal)
    box(n,"Warning",Vector3(0,1.8,.91),Vector3(.43,.4,.02),mats.yellow,false);save_module("boiler",n)
    n=node("NightStall")
    box(n,"Counter",Vector3(0,1.3,0),Vector3(4.4,.22,2.2),mats.metal)
    box(n,"LowerCabinet",Vector3(0,.62,-.25),Vector3(4,1.24,1.5),mats.red)
    for x in [-2.0,2.0]:cylinder(n,"CanopyPole",Vector3(x,2,-.82),.055,4,mats.metal)
    box(n,"FabricAwning",Vector3(0,4.1,0),Vector3(4.8,.18,3.1),mats.red)
    box(n,"ShopSign",Vector3(0,3.65,1.45),Vector3(3.7,.62,.10),mats.red,false)
    text_sign(n,"炭 火 烧 烤",Vector3(0,3.65,1.51),44)
    for x in [-1.8,-.6,.6,1.8]:box(n,"AwningStripe",Vector3(x,4.202,0),Vector3(.3,.025,3.1),mats.cream,false)
    box(n,"Grill",Vector3(-.7,1.54,0),Vector3(1.65,.27,.95),mats.dark)
    for x in 12:tube(n,"GrillBar",Vector3(-1.42+x*.13,1.70,-.4),Vector3(-1.42+x*.13,1.70,.4),.013,mats.metal)
    for x in [1.0,1.4]:cylinder(n,"Condiment",Vector3(x,1.62,.15),.10,.4,mats.orange,false)
    save_module("night_stall",n)
    n=node("PlasticTable");box(n,"TableTop",Vector3(0,1.22,0),Vector3(2.4,.15,2.0),mats.cream)
    for x in [-.95,.95]:
        for z in [-.75,.75]:box(n,"TableLeg",Vector3(x,.58,z),Vector3(.16,1.16,.16),mats.cream)
    cylinder(n,"Dish",Vector3(.5,1.32,.25),.24,.04,mats.white,false);cylinder(n,"Cup",Vector3(-.55,1.42,-.2),.09,.22,mats.red,false)
    metadata_platform(n,Vector2(2.4,2.0),1.295,"float");save_module("plastic_table",n)
    n=node("DrinkCrate");box(n,"Crate",Vector3(0,.4,0),Vector3(1.25,.8,1.0),mats.green)
    for x in [-.4,0,.4]:
        for z in [-.25,.25]:cylinder(n,"Bottle",Vector3(x,.88,z),.105,.65,mats.leaf,false)
    box(n,"CrateTop",Vector3(0,.88,0),Vector3(1.25,.12,1.0),mats.green);save_module("drink_crate",n)
    n=node("ChestFreezer");box(n,"Freezer",Vector3(0,.9,0),Vector3(3.0,1.8,1.7),mats.white)
    box(n,"Lid",Vector3(0,1.86,0),Vector3(3.12,.12,1.81),mats.cream);box(n,"Handle",Vector3(0,1.83,.98),Vector3(.65,.07,.07),mats.dark,false);save_module("freezer",n)
    n=node("LowStool");cylinder(n,"Seat",Vector3(0,.72,0),.48,.13,mats.red)
    for x in [-.27,.27]:
        for z in [-.27,.27]:box(n,"Leg",Vector3(x,.34,z),Vector3(.09,.68,.09),mats.red)
    save_module("stool",n)
    shelf_module("storage_shelf",mats.wood)
    # Readable, reusable flood route pieces; each is independently editable.
    for style in ["cafe","bath","market"]:
        var color=mats.metal if style=="cafe" else (mats.yellow if style=="bath" else mats.wood)
        for level in 6:
            n=node("ClimbModule");var h=.8*(level+1)
            box(n,"WalkableTop",Vector3(0,h-.10,0),Vector3(3,.2,2.75),color)
            for x in [-1.35,1.35]:
                for z in [-1.22,1.22]:box(n,"Support",Vector3(x,(h-.2)*.5,z),Vector3(.14,h-.2,.14),mats.metal)
            if style=="cafe":
                if level>=2:
                    box(n,"ServerHousing",Vector3(0,(h-.3)*.5,0),Vector3(2.65,h-.3,2.45),mats.black)
                    for y in range(level+2):
                        box(n,"EquipmentBay",Vector3(0,.30+y*.55,1.25),Vector3(2.30,.34,.04),mats.metal,false)
                        sphere(n,"BayLED",Vector3(.95,.30+y*.55,1.28),Vector3.ONE*.028,mats.screen)
                else:box(n,"DeskStorage",Vector3(0,(h-.25)*.5,-.25),Vector3(2.6,h-.25,1.9),mats.wood)
                for z in [-1.2,1.2]:box(n,"CableTray",Vector3(0,h-.36,z),Vector3(2.8,.10,.16),mats.black,false)
            elif style=="bath":
                box(n,"LockerBank",Vector3(0,(h-.2)*.5,0),Vector3(2.65,h-.2,2.45),mats.cream)
                for x in [-.86,0,.86]:
                    box(n,"LockerFront",Vector3(x,(h-.2)*.5,1.24),Vector3(.78,h-.3,.06),mats.yellow)
                    box(n,"Handle",Vector3(x+.22,maxf(.30,h*.5),1.30),Vector3(.04,.20,.04),mats.metal,false)
                for y in range(level+1):box(n,"FoldedTowels",Vector3(0,.25+y*.6,-.9),Vector3(1.5,.26,.7),mats.cream,false)
            else:
                for y in range(level+1):box(n,"StoredBox",Vector3(0,.28+y*.65,-.6),Vector3(2.1,.5,.9),mats.orange)
            if level==5:metadata_platform(n,Vector2(3,2.75),h,"sink",2)
            save_module(style+"_climb_"+str(level),n)
        n=node("HighWalkway");box(n,"Deck",Vector3(0,4.65,0),Vector3(3.1,.3,2.75),color)
        # Crossbeam is borne by the side banks instead of a forest of posts.
        for z in [-1.28,1.28]:box(n,"Crossbeam",Vector3(0,4.40,z),Vector3(3.15,.22,.15),mats.metal)
        if style=="market":
            for x in [-1.3,-.65,0,.65,1.3]:box(n,"CanopyStripe",Vector3(x,4.81,0),Vector3(.25,.02,2.75),mats.red,false)
        save_module(style+"_bridge",n)
    for index in 3:build_map(index)
    print("VENUES_V13_OK modules=",modules.size());quit()

func build_map(index):
    var style=["cafe","bath","market"][index];var title=["通宵网吧","奶蛙洗浴中心","耄耋夜宵摊"][index]
    room=node(["NightCafe","FrogBathhouse","CatNightMarket"][index]);root.add_child(room)
    for section in ["Architecture","Furniture","Dressing","Lighting","Gameplay"]:
        var branch=node(section);room.add_child(branch);branch.owner=room
    var architecture=room.get_node("Architecture");var dressing=room.get_node("Dressing")
    box(architecture,"Ground",Vector3(0,-.2,0),Vector3(40,.4,52),mats.floor if index==0 else (mats.tile if index==1 else mats.stone))
    for x in [-20,20]:box(architecture,"SideWall",Vector3(x,4,0),Vector3(.4,8,52),mats.plaster if index!=1 else mats.cream)
    for z in [-26,26]:box(architecture,"EndWall",Vector3(0,4,z),Vector3(40,8,.4),mats.plaster)
    if index<2:box(architecture,"Ceiling",Vector3(0,8,0),Vector3(40,.2,52),mats.dark if index==0 else mats.cream,false)
    for x in [-19.7,19.7]:
        for z in [-19,-6,7,20]:
            box(dressing,"WallInset",Vector3(x,4.5,z),Vector3(.035,2.2,5.0),mats.screen if index==0 else (mats.yellow if index==1 else mats.dark),false)
    for x in [-19.72,19.72]:
        box(dressing,"WallBase",Vector3(x,1.3,0),Vector3(.12,2.6,51.8),mats.wood if index==0 else (mats.aqua if index==1 else mats.red))
        box(dressing,"ChairRail",Vector3(x,2.62,0),Vector3(.16,.09,51.8),mats.metal)
    if index==2:
        for x in [-19.5,19.5]:
            for z in [-20,-9,2,13,23]:
                box(dressing,"ShopFrontFrame",Vector3(x,4.4,z),Vector3(.20,2.6,4.2),mats.dark)
                box(dressing,"ShopFrontGlass",Vector3(x+(.12 if x<0 else -.12),4.4,z),Vector3(.025,2.2,3.8),mats.metal,false)
    text_sign(dressing,title,Vector3(0,5.8,-25.6),115)
    if index==0:
        for x in [-9,9]:
            for z in [-14,-7,0,7,14]:
                place("computer_desk","PCStation",Vector3(x,0,z),PI/2 if x<0 else -PI/2)
                place("office_chair","DeskChair",Vector3(x+(-1.9 if x<0 else 1.9),0,z),PI/2 if x<0 else -PI/2)
        for z in [-18,-7,5,17]:place("server_cabinet","WallServer",Vector3(-18.6,0,z),PI/2)
        place("storage_shelf","NoodleShelf",Vector3(18.4,0,16),-PI/2);place("computer_desk","Reception",Vector3(12,0,22),PI)
        var portrait=load("res://assets/models/naifrog.glb").instantiate();portrait.scale=Vector3.ONE*.6;portrait.position=Vector3(12,1.58,22);dressing.add_child(portrait)
        text_sign(dressing,"收 银 台",Vector3(12,3.7,21),46)
    elif index==1:
        for x in [-8.5,8.5]:
            for z in [-13,8]:place("frog_pool","BathPool",Vector3(x,0,z))
            for z in [-20,-4,17]:place("bath_bench","FloatingBench",Vector3(x,0,z))
        for z in [-18,-10,-2,6,14]:place("bath_locker","WallLocker",Vector3(-19.1,0,z),PI/2)
        for z in [-16,-7,3,13]:place("shower_wall","WallShower",Vector3(19.5,0,z),-PI/2)
        for x in [-17,17]:place("boiler","HotWaterTank",Vector3(x,0,-23))
        head(dressing,Vector3(0,5.5,-25.2),2.0)
    else:
        for x in [-17,17]:
            for z in [-16,-5,7,18]:place("night_stall","FoodStall",Vector3(x,0,z),PI/2 if x<0 else -PI/2)
        for x in [-8,8]:
            for z in [-17,-7,5,16]:
                place("plastic_table","DiningTable",Vector3(x,0,z))
                for dx in [-1.7,1.7]:place("stool","DiningStool",Vector3(x+dx,0,z))
        for z in [-12,12]:
            place("freezer","WallFreezer",Vector3(-17,0,z),PI/2)
            place("drink_crate","DrinkCrates",Vector3(17,0,z))
        var cat=load("res://assets/models/maodie.glb").instantiate();cat.position=Vector3(0,5,-25.2);cat.scale=Vector3.ONE*1.3;dressing.add_child(cat)
        for x in [-17,17]:
            var emblem=Node3D.new();dressing.add_child(emblem);emblem.position=Vector3(x,4.9,18);emblem.rotation.y=PI/2 if x<0 else -PI/2
            sphere(emblem,"CatFace",Vector3.ZERO,Vector3(.75,.62,.30),mats.orange)
            for side in [-1,1]:
                var ear=sphere(emblem,"FoldedEar",Vector3(side*.57,.43,0),Vector3(.23,.15,.24),mats.orange);ear.rotation.z=side*.3
                sphere(emblem,"Eye",Vector3(side*.28,.12,.27),Vector3(.12,.15,.07),mats.dark)
                for k in 3:tube(emblem,"Whisker",Vector3(side*.17,-.15,.3),Vector3(side*.88,-.13+k*.08,.32),.009,mats.cream)
            sphere(emblem,"Nose",Vector3(0,-.10,.31),Vector3(.10,.07,.06),mats.red)
        for x in [-18,-12,-6,0,6,12,18]:
            for z in [-20,0,20]:
                sphere(dressing,"WarmLantern",Vector3(x,6.7,z),Vector3(.28,.42,.28),mats.lantern)
        for z in [-20,0,20]:tube(dressing,"LightCable",Vector3(-20,7,z),Vector3(20,7,z),.015,mats.dark)
    # Four independent ascents meet three parallel roof routes; central road stays open below.
    var route=Node3D.new();route.name="ClimbRoutes";room.get_node("Furniture").add_child(route)
    for x in [-13,13]:
        for direction in [-1,1]:
            for level in 6:
                var p=place(style+"_climb_"+str(level),"Route_%s_%s_%s"%[x,direction,level],Vector3(x,0,direction*(18-level*3.1)))
                var waypoint=Marker3D.new();waypoint.name="ClimbWaypoint_%s_%s_%s"%[x,direction,level];waypoint.position=Vector3(x,.8*(level+1)+.08,direction*(18-level*3.1));room.get_node("Gameplay").add_child(waypoint)
    for z in [0]:
        for x in [-9.9,-6.6,-3.3,0,3.3,6.6,9.9]:place(style+"_bridge","RoofWalkway",Vector3(x,0,z))
    for x in [-13,13]:place(style+"_bridge","SideTransfer",Vector3(x,0,0))
    # A visual cargo lane and perimeter bypass, with deterministic short-route hazards.
    for z in range(-18,20,4):box(dressing,"DeliveryRoadMark",Vector3(0,.012,z),Vector3(.13,.02,1.1),mats.yellow,false)
    for z in [-9,9]:
        var hazard=Marker3D.new();hazard.name="Hazard"+str(z);hazard.position=Vector3(0,0,z);hazard.set_meta("hazard",true);room.get_node("Gameplay").add_child(hazard)
        var strip=box(dressing,"HazardFloor",Vector3(0,.02,z),Vector3(6,.025,2),mats.aqua if index==1 else mats.orange,false);strip.set_meta("hazard_strip",true)
    var g=room.get_node("Gameplay")
    var gate=AnimatableBody3D.new();gate.name="VenueGate";gate.position=Vector3(0,0,6);gate.sync_to_physics=false;room.get_node("Furniture").add_child(gate)
    var gate_color=mats.metal if index==0 else (mats.yellow if index==1 else mats.red)
    for x in [-3.17,3.17]:box(dressing,"GatePost",Vector3(x,2.9,6),Vector3(.22,5.8,.35),mats.dark)
    box(dressing,"GateHousing",Vector3(0,5.8,6),Vector3(6.7,.5,.55),mats.dark)
    for y in 9:box(gate,"ShutterSlat",Vector3(0,.16+y*.30,0),Vector3(6,.27,.12),gate_color,false)
    var collision=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(6,2.75,.20);collision.shape=shape;collision.position.y=1.375;gate.add_child(collision)
    var control=marker(g,"VenueSwitch",Vector3(-3.7,.8,6))
    box(dressing,"ControlBox",control.position+Vector3(0,.35,0),Vector3(.5,.65,.45),mats.dark)
    sphere(dressing,"SwitchIndicator",control.position+Vector3(0,.45,.26),Vector3.ONE*.12,mats.green)
    text_sign(dressing,["应急电闸","通道阀门","出摊卷帘"][index],control.position+Vector3(0,1.0,.3),26)
    marker(g,"RedlightStart",Vector3(0,.08,21))
    for i in 12:marker(g,"BombSpawn"+str(i),Vector3(-2.2 if i%2==0 else 2.2,.08,18-int(i/2)*6.8))
    for t in 2:
        for i in 6:marker(g,"Team%dSpawn%d"%[t,i],Vector3((i-2.5)*1.2,.08,21 if t==0 else -21))
    marker(g,"DeliveryA",Vector3(0,.04,-19));marker(g,"DeliveryB",Vector3(0,.04,19))
    for i in 8:marker(g,"PackageSpawn"+str(i),Vector3(-4.6 if i%2==0 else 4.6,.08,-15+int(i/2)*10))
    var env=WorldEnvironment.new();env.name="Environment";var e=Environment.new();env.environment=e;e.background_mode=Environment.BG_COLOR;e.background_color=Color("17232d") if index!=1 else Color("75919a");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("bdcace");e.ambient_light_energy=[.24,.38,.20][index];e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.glow_enabled=true;e.ssao_enabled=true;e.ssao_radius=1.0;room.get_node("Lighting").add_child(env)
    for x in [-10,0,10]:
        for z in [-18,-6,6,18]:
            var lamp=OmniLight3D.new();lamp.name=("CeilingLight" if x==0 else "AmbientLamp")+"_%s_%s"%[x,z];lamp.position=Vector3(x,6.8,z);lamp.omni_range=14;lamp.light_energy=2.3 if index!=0 else 1.65;lamp.light_color=Color("ffe3ad") if index==2 else (Color("c6e4ee") if index==0 else Color("fff0d3"));room.get_node("Lighting").add_child(lamp)
            if index<2:cylinder(dressing,"CeilingFixture",Vector3(x,7.25,z),.5,.15,mats.cream,false)
    own_map(room,room)
    var packed=PackedScene.new();packed.pack(room);var path="res://scenes/maps/%s.tscn"%["night_cafe","frog_bathhouse","cat_night_market"][index];ResourceSaver.save(packed,path);print("MAP_SAVED ",title);room.free()
func marker(parent,label,pos):
    var n=Marker3D.new();n.name=label;n.position=pos;parent.add_child(n);return n
func own_map(n,o):
    for c in n.get_children():
        c.owner=o
        if c.has_meta("module_key"):continue
        c.scene_file_path="";own_map(c,o)
