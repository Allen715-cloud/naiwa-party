extends "res://tools/build_venues_v13.gd"
# Furniture instances stay independent. Venue layouts follow their actual uses;
# only Summit contains a purpose-built continuous obstacle course.
func run():
    for key in ["yellow","cream","green","dark","metal","orange","leaf","black","red","aqua","white"]:mats[key]=load("res://assets/materials/venue_"+key+".tres")
    for pair in [["wood","walnut"],["stone","park_stone"],["plaster","plaster"],["floor","wood_floor"],["tile","tile"]]:mats[pair[0]]=load("res://assets/materials/"+pair[1]+".tres")
    mats.screen=StandardMaterial3D.new();mats.screen.albedo_color=Color("628f9d");mats.screen.emission_enabled=true;mats.screen.emission=Color("477d8d");mats.screen.emission_energy_multiplier=.4
    mats.lantern=StandardMaterial3D.new();mats.lantern.albedo_color=Color("fbbb69");mats.lantern.emission_enabled=true;mats.lantern.emission=Color("fbb366")
    for key in ["computer_desk","office_chair","server_cabinet","bath_locker","bath_bench","frog_pool","shower_wall","boiler","night_stall","plastic_table","drink_crate","freezer","stool","storage_shelf"]:modules[key]=load("res://scenes/modules/venues/"+key+".tscn")
    make_details()
    for index in 4:
        shell(index)
        if index==0:cafe()
        elif index==1:bath()
        elif index==2:market()
        else:summit()
        finish(index)
    print("VENUES_V14_OK");quit()

func make_details():
    for i in 3:
        var stall=modules.night_stall.instantiate()
        for label in stall.find_children("*","Label3D",true,false):label.text=["炭 火 烧 烤","砂 锅 热 汤","冰 饮 凉 菜"][i]
        for mesh in stall.find_children("*","MeshInstance3D",true,false):
            if str(mesh.name) in ["FabricAwning","ShopSign","LowerCabinet"]:mesh.material_override=[mats.red,mats.wood,mats.green][i]
        save_module("street_kitchen_v14_"+str(i),stall)
    var n=node("ReceptionCounter")
    box(n,"Counter",Vector3(0,.85,0),Vector3(5.4,1.7,1.6),mats.wood)
    box(n,"StoneTop",Vector3(0,1.77,0),Vector3(5.6,.14,1.8),mats.cream)
    box(n,"Till",Vector3(1.5,2.08,0),Vector3(.65,.55,.35),mats.black)
    for x in [-2.2,-1.7,-1.2]:box(n,"FrontSlat",Vector3(x,.9,.81),Vector3(.06,1.5,.035),mats.metal,false)
    save_module("reception_v14",n)
    n=node("DrinksFridge");box(n,"Body",Vector3(0,1.55,0),Vector3(1.8,3.1,1.5),mats.white)
    box(n,"Door",Vector3(0,1.5,.76),Vector3(1.56,2.65,.05),mats.dark)
    for y in [.45,1.08,1.71,2.34]:
        box(n,"Shelf",Vector3(0,y,.8),Vector3(1.4,.06,.04),mats.metal,false)
        for x in [-.5,-.17,.17,.5]:cylinder(n,"Bottle",Vector3(x,y+.23,.85),.09,.37,mats.green if x<0 else mats.orange,false)
    box(n,"Handle",Vector3(.75,1.5,.9),Vector3(.055,.7,.07),mats.metal,false)
    save_module("drinks_fridge_v14",n)
    n=node("LaundryCart");box(n,"Bin",Vector3(0,.65,0),Vector3(1.6,1.1,1.3),mats.white)
    for x in [-.6,.6]:
        for z in [-.45,.45]:sphere(n,"Wheel",Vector3(x,.12,z),Vector3.ONE*.12,mats.dark)
    for y in [.4,.62,.84]:box(n,"Vent",Vector3(0,y,.66),Vector3(1.3,.035,.01),mats.metal,false)
    save_module("laundry_v14",n)
    n=node("TowelCabinet");box(n,"Back",Vector3(0,1.65,-.6),Vector3(3.3,3.3,.12),mats.wood)
    for x in [-1.6,1.6]:box(n,"Side",Vector3(x,1.65,0),Vector3(.12,3.3,1.3),mats.wood)
    for y in [.12,1.14,2.16,3.24]:
        box(n,"Shelf",Vector3(0,y,0),Vector3(3.3,.12,1.3),mats.wood)
        if y<3:
            for x in [-1.1,0,1.1]:
                for k in 3:box(n,"FoldedTowel",Vector3(x,y+.11+k*.13,-.1),Vector3(.84,.12,.84),mats.cream,false)
    save_module("towel_cabinet_v14",n)
    n=node("PaddedLanding")
    box(n,"FoamDeck",Vector3(0,-.16,0),Vector3(2.6,.32,2.6),mats.aqua)
    for x in [-1.15,1.15]:box(n,"Seam",Vector3(x,.012,0),Vector3(.03,.024,2.3),mats.cream,false)
    save_module("summit_deck_v14",n)
    n=node("FoamDrum");cylinder(n,"Drum",Vector3(0,.34,0),.95,.68,mats.yellow);ring(n,"Seam",Vector3(0,.63,0),.95,.018,mats.cream)
    metadata_platform(n,Vector2(1.9,1.9),.68,"float");save_module("summit_float_v14",n)

func shell(index):
    room=node(["NightCafe","FrogBathhouse","CatNightMarket","ClimbingSummit"][index]);root.add_child(room)
    for section in ["Architecture","Furniture","Dressing","Lighting","Gameplay"]:room.add_child(node(section))
    var a=room.get_node("Architecture");var d=room.get_node("Dressing");var height=20 if index==3 else 8
    box(a,"Floor",Vector3(0,-.2,0),Vector3(40,.4,52),[mats.floor,mats.tile,mats.stone,mats.aqua][index])
    for x in [-20,20]:box(a,"SideWall",Vector3(x,height*.5,0),Vector3(.35,height,52),mats.plaster)
    for z in [-26,26]:box(a,"EndWall",Vector3(0,height*.5,z),Vector3(40,height,.35),mats.plaster)
    if index!=2:box(a,"Ceiling",Vector3(0,height,0),Vector3(40,.2,52),mats.dark if index==0 else mats.cream,false)
    for x in [-19.77,19.77]:box(d,"WallSkirting",Vector3(x,.27,0),Vector3(.12,.54,51.7),mats.wood if index==0 else mats.metal)
    # Entrance and real wall openings are visual recesses at the arena boundary.
    box(d,"EntranceFrame",Vector3(0,2.7,25.78),Vector3(7,5.4,.13),mats.metal)
    box(d,"EntranceGlass",Vector3(0,2.7,25.69),Vector3(6.5,5,.04),mats.dark,false)
    text_sign(d,["通宵网吧","奶蛙洗浴中心","耄耋夜宵摊","攀登顶峰"][index],Vector3(0,6.3,-25.72),105)
    var g=room.get_node("Gameplay")
    marker(g,"RedlightStart",Vector3(0,.08,21))
    for i in 12:marker(g,"BombSpawn"+str(i),Vector3(-2.2 if i%2==0 else 2.2,.08,18-int(i/2)*6.8))
    for t in 2:
        for i in 6:marker(g,"Team%dSpawn%d"%[t,i],Vector3((i-2.5)*1.2,.08,21 if t==0 else -21))
    for i in 8:marker(g,"PackageSpawn"+str(i),Vector3(-3.7 if i%2==0 else 3.7,.08,-15+int(i/2)*10))
    var env=WorldEnvironment.new();env.name="Environment";var e=Environment.new();env.environment=e;e.background_mode=Environment.BG_COLOR;e.background_color=Color("172635");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("bec9d0");e.ambient_light_energy=[.34,.5,.32,.5][index];e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.glow_enabled=true;e.ssao_enabled=true;room.get_node("Lighting").add_child(env)
    if index==2:e.ambient_light_energy=.14
    for x in [-11,0,11]:
        for z in [-18,-6,6,18]:
            var light=OmniLight3D.new();light.name=("CeilingLight" if (x==0 or abs(z)==6) else "Fill")+"_%s_%s"%[x,z];light.position=Vector3(x,7 if index!=3 else 17,z);light.omni_range=18 if index!=3 else 28;light.light_energy=2.2 if index!=0 else 1.6;light.light_color=Color("ffdcb0") if index==2 else Color("e2edf2");room.get_node("Lighting").add_child(light)
            if index==2:light.light_energy=1.1;light.light_color=Color("ffbe76")
            if index!=2:box(d,"LightPanel",Vector3(x,height-.16,z),Vector3(2.8,.1,.85),mats.cream,false)

func furnishing(key,label,pos,yaw=0.0):
    var n=place(key,label,pos,yaw)
    # No floating office chairs or load-limited lockers in ordinary venues.
    if n.has_meta("platform_kind"):n.set_meta("platform_kind","static")
    return n
func delivery_route(label,points):
    var route=node("DeliveryRoute"+label);room.get_node("Gameplay").add_child(route)
    for i in points.size():marker(route,"Step"+str(i),points[i])
    route.set_meta("delivery_route",true)
func cafe():
    var a=room.get_node("Architecture");var d=room.get_node("Dressing")
    # Back-to-back gaming islands with chair clearance and a broad main aisle.
    for x in [-12.5,-8,8,12.5]:
        for z in [-11,-2,7]:
            for side in [-1,1]:
                furnishing("computer_desk","GamingDesk",Vector3(x,0,z+side*.97),0 if side==1 else PI)
                furnishing("office_chair","GamingChair",Vector3(x,0,z+side*2.55),0 if side==1 else PI)
    furnishing("reception_v14","Cashier",Vector3(10,0,20),PI)
    text_sign(d,"收银 / 上机",Vector3(10,3.4,23.5),48)
    furnishing("drinks_fridge_v14","Drinks",Vector3(18.8,0,22),-PI/2)
    furnishing("server_cabinet","NetworkRack",Vector3(-18.7,0,-23),PI/2)
    furnishing("server_cabinet","NetworkRackBackup",Vector3(-18.7,0,-19.3),PI/2)
    for x in [-12,12]:
        box(a,"RearStorageScreen",Vector3(x,1.6,-16),Vector3(7,3.2,.15),mats.wood)
        box(d,"AcousticPanel",Vector3(x,4.7,-25.75),Vector3(8,2.6,.08),mats.dark,false)
    # A restocking nook: seat -> closed cooler -> shelf, all usable furniture.
    for side in [-1,1]:
        var x=side*16.0
        furnishing("stool","SupplyStool",Vector3(x,0,-16.8))
        furnishing("freezer","RefreshmentCooler",Vector3(x,0,-19))
        furnishing("storage_shelf","SupplyRack",Vector3(x,0,-22.3))
        delivery_route(str(side),[Vector3(x,0,-14.8),Vector3(x,.785,-16.8),Vector3(x,1.92,-19),Vector3(x,2.41,-22.3)])
        text_sign(d,"设备 / 补给",Vector3(x,4.8,-25.6),40)
    for z in [-12,0,12]:
        box(d,"LeftWindowFrame",Vector3(-19.75,4.2,z),Vector3(.08,3.2,6),mats.black)
        box(d,"LeftNightWindow",Vector3(-19.69,4.2,z),Vector3(.025,2.9,5.7),mats.screen,false)
        for offset in [-1.9,0,1.9]:box(d,"WindowMullion",Vector3(-19.65,4.2,z+offset),Vector3(.07,2.9,.07),mats.metal,false)
    for side in [-1,1]:
        box(d,"CeilingCableTray",Vector3(side*10,7.35,-2),Vector3(.35,.14,36),mats.metal,false)
        for z in [-15,-5,5,14]:
            box(a,"StructuralColumn",Vector3(side*4.9,4,z),Vector3(.6,8,.6),mats.plaster)
            box(d,"ColumnTimberBase",Vector3(side*4.9,.8,z),Vector3(.63,1.6,.63),mats.wood)
    box(d,"ReceptionPriceBoard",Vector3(10,4.2,25.5),Vector3(6,2.8,.12),mats.dark)
    text_sign(d,"通宵上机  /  饮料补给\n普通区         双人连座",Vector3(10,4.2,25.4),33)
    furnishing("plastic_table","WaitingTable",Vector3(-11,0,19))
    for dx in [-2,2]:furnishing("stool","WaitingSeat",Vector3(-11+dx,0,19))

func bath():
    var a=room.get_node("Architecture");var d=room.get_node("Dressing")
    # Dry changing rooms at the entrance; showers and soaking pools behind a wall.
    for x in [-12.5,12.5]:box(a,"DryWetPartition",Vector3(x,2.6,7),Vector3(14.9,5.2,.25),mats.cream)
    for side in [-1,1]:
        for z in [11,15,19,23]:furnishing("bath_locker","ChangingLocker",Vector3(side*19.1,0,z),-side*PI/2)
        for z in [12,19]:furnishing("bath_bench","ChangingBench",Vector3(side*14,0,z),PI/2)
        furnishing("frog_pool","WarmPool",Vector3(side*10,0,-12))
        for z in [-2,-7,-18]:furnishing("shower_wall","WallShower",Vector3(side*19.6,0,z),-side*PI/2)
        furnishing("bath_bench","PoolsideBench",Vector3(side*10,0,-5))
        furnishing("boiler","Boiler",Vector3(side*18,0,-23))
        # Towel counter, laundry cart and linen storage form a compact side route.
        var x=side*9.0
        furnishing("laundry_v14","LaundryCart",Vector3(x,0,11))
        furnishing("reception_v14","TowelCounter",Vector3(x,0,13.3))
        furnishing("storage_shelf","LinenLowShelf",Vector3(x,0,16.3))
        furnishing("towel_cabinet_v14","LinenCabinet",Vector3(x,0,18.7))
        delivery_route(str(side),[Vector3(x,0,9),Vector3(x,1.2,11),Vector3(x,1.84,13.3),Vector3(x,2.41,16.3),Vector3(x,3.30,18.7)])
        for z in [-19,-5,2]:box(d,"FloorDrain",Vector3(side*15,.012,z),Vector3(.28,.02,3),mats.metal,false)
    head(d,Vector3(0,5.0,-25.5),1.65)
    text_sign(d,"更衣区",Vector3(-12,4,7.18),50);text_sign(d,"淋浴 / 汤池",Vector3(12,4,7.18),50)
    for side in [-1,1]:
        tube(d,"HotWaterPipe",Vector3(side*19.5,4.8,-24),Vector3(side*19.5,4.8,4),.08,mats.metal)
        for z in [-2,-7,-18]:tube(d,"ShowerFeed",Vector3(side*19.5,4.8,z),Vector3(side*19.5,3.3,z),.05,mats.metal)
        for z in [-4.5,-12.5]:box(a,"ShowerDivider",Vector3(side*18,1.75,z),Vector3(3.5,3.5,.13),mats.aqua)
        for z in [12,19]:
            for k in [-.4,.4]:box(d,"FoldedChangingTowel",Vector3(side*14,.83,z+k),Vector3(.7,.12,.58),mats.cream,false)
        box(d,"WetWallTiles",Vector3(side*19.74,1.3,-9),Vector3(.05,2.6,32),mats.aqua,false)
        for z in [-17,-5,15]:
            box(a,"BathColumn",Vector3(side*5,4,z),Vector3(.55,8,.55),mats.cream)
            box(d,"TiledColumnBase",Vector3(side*5,1.25,z),Vector3(.58,2.5,.58),mats.aqua)

func market():
    var a=room.get_node("Architecture");var d=room.get_node("Dressing")
    # A street courtyard: kitchens face inward, tables occupy the side plazas.
    for side in [-1,1]:
        for row in 3:
            var z=-15+row*14
            box(a,"ShopFacade",Vector3(side*19.3,3.4,z),Vector3(.7,6.8,11),mats.wood)
            box(d,"ShopWindow",Vector3(side*18.9,3.1,z),Vector3(.05,2.5,5.2),mats.dark,false)
            var sign=node("MenuSign");d.add_child(sign);sign.position=Vector3(side*18.8,5.7,z);sign.rotation.y=-side*PI/2
            text_sign(sign,["炭火烧烤","砂锅热汤","冰饮凉菜"][row],Vector3.ZERO,55)
            furnishing("street_kitchen_v14_"+str(row),"StreetKitchen",Vector3(side*16.8,0,z),-side*PI/2)
            if row==1:
                for dz in [-.6,.6]:
                    cylinder(d,"SoupPot",Vector3(side*16.5,1.95,z+dz),.38,.6,mats.metal,false)
                    cylinder(d,"PotLid",Vector3(side*16.5,2.27,z+dz),.41,.06,mats.dark,false)
            box(d,"ShopSignBacking",Vector3(side*18.86,5.7,z),Vector3(.07,1.1,7.4),mats.red,false)
            box(d,"ServiceDoor",Vector3(side*18.85,1.5,z+4),Vector3(.08,3,1.6),mats.dark)
            for y in [.6,1.2,1.8,2.4]:box(d,"DoorSlat",Vector3(side*18.78,y,z+4),Vector3(.04,.025,1.5),mats.metal,false)
        for z in [-11,-3,6,14]:
            furnishing("plastic_table","DiningTable",Vector3(side*9,0,z))
            for dz in [-1.6,1.6]:furnishing("stool","DiningSeat",Vector3(side*9,0,z+dz))
        # Delivery supplies at the rear shop wall, not arbitrary towers in the road.
        var x=side*15.0
        furnishing("drink_crate","BottleCrate",Vector3(x,0,17))
        furnishing("freezer","ColdStorage",Vector3(x,0,19.1))
        furnishing("storage_shelf","DryGoodsShelf",Vector3(x,0,22.2))
        delivery_route(str(side),[Vector3(x,0,15),Vector3(x,.94,17),Vector3(x,1.92,19.1),Vector3(x,2.41,22.2)])
        box(d,"PavementCurb",Vector3(side*5.8,.1,0),Vector3(.25,.2,40),mats.stone)
        for z in [-20,0,20]:
            cylinder(d,"StreetLampPost",Vector3(side*6.2,3,z),.09,6,mats.metal)
            sphere(d,"Lantern",Vector3(side*6.2,5.9,z),Vector3(.45,.65,.45),mats.lantern)
        for z in [-8,10]:
            cylinder(d,"LitterBin",Vector3(side*6.8,.6,z),.4,1.2,mats.green)
            ring(d,"BinRim",Vector3(side*6.8,1.22,z),.38,.05,mats.metal)
        for z in [-22,-10,2,14]:
            box(d,"UpperWindowFrame",Vector3(side*19.6,7,z),Vector3(.2,1.5,3),mats.metal,false)
            box(d,"UpperWindowGlass",Vector3(side*19.45,7,z),Vector3(.04,1.3,2.8),mats.screen,false)
    var cat=load("res://assets/models/maodie.glb").instantiate();cat.position=Vector3(0,.6,-24);cat.scale=Vector3.ONE*1.65;d.add_child(cat)
    cylinder(a,"CatSignPlinth",Vector3(0,.3,-24),1.8,.6,mats.stone)
    for z in [-19,1,20]:
        tube(d,"LanternCable",Vector3(-20,7,z),Vector3(20,7,z),.018,mats.dark)
        for x in [-15,-10,-5,0,5,10,15]:sphere(d,"HangingLantern",Vector3(x,6.65,z),Vector3(.24,.36,.24),mats.lantern)

func summit():
    var a=room.get_node("Architecture");var d=room.get_node("Dressing");var g=room.get_node("Gameplay")
    # Three interleaved switchback courses, a familiar padded steel playground frame.
    # Rise .85 m, gaps require actual jumps; all three reach the same 13.6 m ridge.
    for route_id in 3:
        var route=node("TideRoute"+str(route_id));g.add_child(route);route.set_meta("tide_route",true)
        var center=-10.0+route_id*10
        marker(route,"StepStart",Vector3(center,0,21.6))
        for i in 16:
            var x=center+(-1.45 if i%2==0 else 1.45)
            var z=18.7-i*2.48;var y=(i+1)*.85
            var deck=place("summit_deck_v14","PaddedLanding_%d_%d"%[route_id,i],Vector3(x,y,z))
            if i in [7,14]:metadata_platform(deck,Vector2(2.6,2.6),0,"sink",2)
            marker(route,"Step"+str(i),Vector3(x,y,z))
            # Structural poles and diagonal braces visibly support every landing.
            for dx in [-1.18,1.18]:
                cylinder(a,"PaddedSteelPost",Vector3(x+dx,y*.5,z-.95),.09,y,mats.metal)
                cylinder(d,"FoamPostSleeve",Vector3(x+dx,y*.5,z-.95),.125,y,mats.orange if route_id==1 else mats.yellow,false)
            tube(d,"Brace",Vector3(x-1.18,.1,z-.95),Vector3(x+1.18,y-.35,z-.95),.045,mats.metal)
            # Outer protective net faces are decorative; jumping lane stays unobstructed.
            if i%4==0:
                for k in 7:tube(d,"NetVertical",Vector3(center-3.1,y-1+k*.32,z-1),Vector3(center-3.1,y-1+k*.32,z+1),.009,mats.cream)
        # Broad end deck shared with neighbouring routes, with real posts down to floor.
        box(a,"SummitDeck",Vector3(center,13.44,-23),Vector3(8.6,.32,3.4),mats.aqua)
        for dx in [-3.8,3.8]:cylinder(a,"TowerPost",Vector3(center+dx,6.65,-24.3),.15,13.3,mats.metal)
        marker(route,"Summit",Vector3(center,13.6,-23))
        for side in [-1,1]:
            place("summit_float_v14","LooseFoamDrum",Vector3(center+side*3.6,0,17.8))
    # Transfer choices every four levels. They join equivalent heights, not one winning perch.
    for level in [3,7,11,15]:
        var z=18.7-level*2.48;var y=(level+1)*.85
        for x in [-5,5]:
            var deck=place("summit_deck_v14","TransferLanding",Vector3(x,y,z));deck.scale.x=1.3
            for dx in [-1.4,1.4]:cylinder(a,"TransferSupport",Vector3(x+dx,y*.5,z),.08,y,mats.metal)
    for side in [-1,1]:
        box(a,"ClimbingWall",Vector3(side*18.7,8,-3),Vector3(.4,16,30),mats.yellow if side>0 else mats.aqua)
        for z in range(-16,11,2):
            for y in range(1,16,2):sphere(d,"ClimbingHold",Vector3(side*18.4,y,z+(y%3)*.3),Vector3(.16,.17,.24),mats.orange if y%3 else mats.green)
        text_sign(d,"攀 登 区",Vector3(side*12,17,-25.4),90)
    for x in [-15,-5,5,15]:
        for z in [-20,-10,0,10,20]:box(d,"SafetyMatSeam",Vector3(x,.006,z),Vector3(9.8,.012,9.8),mats.aqua if int(z)%20 else mats.cream,false)

func finish(index):
    own_map(room,room)
    var packed=PackedScene.new();packed.pack(room)
    var path="res://scenes/maps/%s.tscn"%["night_cafe","frog_bathhouse","cat_night_market","climbing_summit"][index]
    ResourceSaver.save(packed,path);print("SAVED ",path);room.free()
