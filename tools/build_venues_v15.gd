extends "res://tools/build_venues_v14.gd"
# Dense, asymmetrical occupied space, with clear pockets rather than a runway.
func make_details():
    super.make_details()
    var n=node("NightMarketUmbrella")
    cylinder(n,"Mast",Vector3(0,1.8,0),.045,3.6,mats.metal)
    var canopy=cylinder(n,"Canopy",Vector3(0,3.5,0),2.2,.15,mats.red,false)
    canopy.mesh.top_radius=.12;canopy.mesh.height=.65
    for i in 8:
        var angle=i*TAU/8;tube(n,"Rib",Vector3(0,3.75,0),Vector3(cos(angle)*2.1,3.2,sin(angle)*2.1),.017,mats.metal)
    cylinder(n,"WeightedBase",Vector3(0,.12,0),.38,.24,mats.dark)
    save_module("market_umbrella_v15",n)
    n=node("PrivacyScreen")
    for x in [-1.6,1.6]:
        box(n,"Upright",Vector3(x,1.45,0),Vector3(.10,2.9,.12),mats.wood)
        box(n,"Foot",Vector3(x,.08,0),Vector3(.15,.16,.9),mats.wood)
    for i in 13:box(n,"Slat",Vector3(-1.5+i*.25,1.65,0),Vector3(.10,2.5,.08),mats.wood)
    save_module("privacy_screen_v15",n)
    n=node("FootBath")
    box(n,"Base",Vector3(0,.15,0),Vector3(2.6,.3,1.9),mats.aqua)
    for x in [-1.2,1.2]:box(n,"Rim",Vector3(x,.4,0),Vector3(.2,.5,1.9),mats.cream)
    for z in [-.85,.85]:box(n,"Rim",Vector3(0,.4,z),Vector3(2.6,.5,.2),mats.cream)
    box(n,"Water",Vector3(0,.36,0),Vector3(2.2,.02,1.5),mats.aqua,false)
    save_module("footbath_v15",n)
    n=node("RestockBox")
    box(n,"Box",Vector3(0,.38,0),Vector3(1.1,.76,.85),mats.wood)
    for x in [-.3,.3]:box(n,"Tape",Vector3(x,.39,0),Vector3(.07,.79,.88),mats.cream,false)
    save_module("restock_box_v15",n)

func shell(index):
    super.shell(index)
    if index==3:
        for n in room.get_node("Architecture").get_children():
            if n is MeshInstance3D and n.mesh is BoxMesh:
                if is_equal_approx(n.mesh.size.y,20):n.scale.y=1.8;n.position.y=18
                elif n.name=="Ceiling":n.position.y=36
        for n in room.get_node("Dressing").get_children():
            if n.position.y>19:n.position.y=35.8
        for n in room.get_node("Lighting").get_children():
            if n is OmniLight3D:n.position.y=30;n.omni_range=42

func cafe():
    var d=room.get_node("Dressing");var a=room.get_node("Architecture")
    # Gaming islands face different directions; chairs sit at the working side.
    var islands=[Vector3(-11.8,0,-12),Vector3(-3,0,-12.5),Vector3(7.7,0,-14),Vector3(14,0,-6.5),Vector3(-10,0,-3),Vector3(.5,0,-2.5),Vector3(8,0,3),Vector3(-13,0,8),Vector3(-4,0,8.5),Vector3(4,0,12)]
    for i in islands.size():
        var angle=[.08,-.12,PI/2,.04,PI/2,-.06,PI/2,.08,-.15,.06][i]
        for side in [-1,1]:
            furnishing("computer_desk","PCIsland",islands[i]+Vector3(0,0,side*.97).rotated(Vector3.UP,angle),angle+(0 if side==1 else PI))
            furnishing("office_chair","OccupiedChair",islands[i]+Vector3(.18*side,0,side*2.60).rotated(Vector3.UP,angle),angle+(0 if side==1 else PI)+side*.13)
        if i%3==1:furnishing("restock_box_v15","DeskSupplies",islands[i]+Vector3(-2.2,0,.5),.15)
    for side in [-1,1]:
        for z in ([-13,-6,8,15] if side<0 else [-12,-2,6,13]):
            furnishing("computer_desk","WallPC",Vector3(side*18.7,0,z),-side*PI/2)
            furnishing("office_chair","WallPCChair",Vector3(side*16.6,0,z+.1),-side*PI/2+.07)
    furnishing("computer_desk","FrontServiceStation",Vector3(-.8,0,16.9),-.2)
    furnishing("office_chair","FrontServiceChair",Vector3(-1.1,0,18.7),-.35)
    furnishing("reception_v14","Cashier",Vector3(12,0,19.5),-.14)
    furnishing("drinks_fridge_v14","Fridge",Vector3(18.9,0,21),-PI/2)
    furnishing("privacy_screen_v15","QuietZoneScreen",Vector3(-5.5,0,1),.45)
    furnishing("privacy_screen_v15","WaitingDivider",Vector3(7.6,0,16.5),-.5)
    for pos in [Vector3(-11,0,18),Vector3(-7.5,0,15.5)]:
        furnishing("plastic_table","WaitingTable",pos,.22)
        for dx in [-1.7,1.7]:furnishing("stool","WaitingSeat",pos+Vector3(dx,0,.5),.2)
    for side in [-1,1]:
        var x=side*16.0
        furnishing("stool","SupplyStool",Vector3(x,0,-16.8))
        furnishing("freezer","SupplyCooler",Vector3(x,0,-19))
        furnishing("storage_shelf","SupplyRack",Vector3(x,0,-22.0))
        delivery_route(str(side),[Vector3(x,0,-14.8),Vector3(x,.785,-16.8),Vector3(x,1.92,-19),Vector3(x,2.41,-22.0)])
    furnishing("server_cabinet","NetworkCabinet",Vector3(-18.7,0,1),PI/2)
    for z in [-16,-2,12]:
        box(d,"NightWindow",Vector3(-19.76,4,z),Vector3(.08,3,5.5),mats.screen,false)
        for dz in [-2.7,0,2.7]:box(d,"Mullion",Vector3(-19.65,4,z+dz),Vector3(.06,3.1,.08),mats.dark,false)
    for p in [Vector3(-6,4,-7),Vector3(5.5,4,6),Vector3(15,4,14)]:
        box(a,"Column",p,Vector3(.55,8,.55),mats.plaster)
    for x in [-10,8]:box(d,"CableTray",Vector3(x,7.4,-2),Vector3(.25,.14,38),mats.metal,false)
    text_sign(d,"收银 / 饮料",Vector3(13,4.2,25.5),42)

func bath():
    super.bath()
    var a=room.get_node("Architecture");var d=room.get_node("Dressing")
    # Island pools and staggered dividers make a winding wet-area circulation.
    for branch in [a,d]:
        for n in branch.get_children():
            if n is MeshInstance3D and n.mesh is BoxMesh:
                if n.mesh.size.is_equal_approx(Vector3(.55,8,.55)) or n.mesh.size.is_equal_approx(Vector3(.58,2.5,.58)):n.free()
    furnishing("frog_pool","CentralSoakingPool",Vector3(-1.3,0,-4.2),-.16)
    furnishing("frog_pool","QuietSoakingPool",Vector3(3.0,0,-18.1),.15)
    furnishing("privacy_screen_v15","WetDivider",Vector3(3.7,0,-8),-.35)
    furnishing("privacy_screen_v15","ChangingPrivacy",Vector3(-.8,0,16.2),.35)
    furnishing("privacy_screen_v15","ChangingPrivacy",Vector3(2.1,0,10.7),-PI/2+.12)
    for p in [Vector3(-4.0,0,10.3),Vector3(2.3,0,2.0),Vector3(-3.2,0,-12.2)]:
        furnishing("footbath_v15","FootBath",p,.2)
        furnishing("bath_bench","BathSeat",p+Vector3(1,0,2.2),-.1)
    furnishing("laundry_v14","LinenTrolley",Vector3(-3.3,0,18.8),.28)
    for p in [Vector3(12.7,0,3),Vector3(-13,0,1),Vector3(-5,0,-18.5)]:
        furnishing("bath_bench","RelaxBench",p,.55)
        furnishing("stool","WashStool",p+Vector3(1.8,0,.7))
    for p in [Vector3(7,4,-3),Vector3(-15,4,-13)]:box(a,"WetAreaColumn",p,Vector3(.6,8,.6),mats.aqua)

func market():
    super.market()
    var d=room.get_node("Dressing")
    # Irregular occupied tables and carts interrupt every central long sightline.
    var tables=[Vector3(2.8,0,-16.6),Vector3(-3.5,0,-9),Vector3(1.7,0,-2),Vector3(-2,0,5.1),Vector3(3.5,0,12.9),Vector3(-2.7,0,16.6),Vector3(-5.0,0,-1.8),Vector3(5.4,0,6.8)]
    for i in tables.size():
        var angle=[.25,-.4,.1,-.2,.48,-.3,.15,-.25][i]
        furnishing("plastic_table","SharedNightTable",tables[i],angle)
        for offset in [Vector3(-1.6,0,.3),Vector3(.35,0,1.6),Vector3(1.5,0,-.5)]:
            furnishing("stool","ScatteredSeat",tables[i]+offset.rotated(Vector3.UP,angle),angle+.3)
        if i%2==0:furnishing("drink_crate","TableDrinks",tables[i]+Vector3(.5,0,-1.35),-.2)
        if i in [1,4,6]:furnishing("market_umbrella_v15","DiningUmbrella",tables[i]+Vector3(-.6,0,0),angle)
    furnishing("street_kitchen_v14_0","IslandGrill",Vector3(1.0,0,8.0),-.7)
    furnishing("street_kitchen_v14_2","MobileColdCart",Vector3(-.5,0,-12.7),.8)
    for pos in [Vector3(7.8,0,-6),Vector3(-6,0,12),Vector3(4.0,0,-7.5)]:furnishing("restock_box_v15","RestockSupplies",pos,.25)
    for z in [-11,6]:
        tube(d,"DiagonalLightCable",Vector3(-19,6.7,z-4),Vector3(19,6.3,z+5),.014,mats.dark)
        for i in 9:sphere(d,"SmallLantern",Vector3(-16+i*4,6.25-i*.04,z-3+i*.9),Vector3(.16,.23,.16),mats.lantern)

func summit():
    var a=room.get_node("Architecture");var d=room.get_node("Dressing");var g=room.get_node("Gameplay")
    var all_routes=[]
    var rises=[.90,1.05,.85,1.10,.90,1.00,.85,1.05]
    for ri in 3:
        var center=-11.0+ri*11;var route=node("TideRoute"+str(ri));route.set_meta("tide_route",true);g.add_child(route)
        marker(route,"Start",Vector3(center,0,22));var points=[];var height=0.0
        for i in 30:
            var p:Vector3
            if i<6:
                height+=.9;p=Vector3(center+(-1.0 if i%2==0 else 1.0),height,19.2-i*3.2)
            else:
                height+=rises[(i-6)%8]
                var angle=PI/2+(i-6)*PI/4*(1 if ri==1 else -1)
                p=Vector3(center+cos(angle)*4.6,height,-4+sin(angle)*4.6)
            var deck=place("summit_deck_v14","PrecisionLanding_%d_%d"%[ri,i],p)
            var width=2.2 if i<6 else ([1.65,1.85,2.2,1.45][i%4])
            deck.scale=Vector3(width/2.6,1,(1.65 if i%4==3 else width)/2.6)
            if i in [13,22]:metadata_platform(deck,Vector2(2.6,2.6),0,"sink",2)
            marker(route,"Jump"+str(i),p);points.append(p)
            if i<6:
                for dx in [-.85,.85]:cylinder(a,"ApproachSupport",Vector3(p.x+dx,height*.5,p.z-.65),.085,height,mats.metal)
            else:
                var anchor=Vector3(center+signf(p.x-center)*5.5,p.y-.28,-4+signf(p.z+4)*5.5)
                tube(d,"LandingBracket",anchor,p-Vector3.UP*.2,.09,mats.metal)
                tube(d,"DiagonalBracket",anchor-Vector3.UP*.8,p-Vector3.UP*.2,.055,mats.metal)
        var last:Vector3=points.back()
        var top=place("summit_deck_v14","SummitRest",last+Vector3(0,0,3.0));top.scale=Vector3(1.2,1,1.2)
        for dx in [-1.2,1.2]:
            cylinder(a,"SummitSupport",Vector3(last.x+dx,height*.5,last.z+4.2),.10,height,mats.metal)
            tube(d,"SummitBracket",Vector3(last.x+dx,height-.25,last.z+4.2),Vector3(last.x+dx,height-.25,last.z+2),.08,mats.metal)
        marker(route,"Summit",last+Vector3(0,0,3));points.append(last+Vector3(0,0,3));all_routes.append(points)
        for dx in [-5.5,5.5]:
            for dz in [-5.5,5.5]:
                cylinder(a,"TowerFrame",Vector3(center+dx,14.4,-4+dz),.11,28.8,mats.metal)
                cylinder(d,"SafetyPadding",Vector3(center+dx,14.4,-4+dz),.15,28.8,mats.orange if ri==1 else mats.yellow,false)
        for y in [6,13,21,28.8]:
            for dz in [-5.5,5.5]:tube(d,"TowerCrossRail",Vector3(center-5.5,y,-4+dz),Vector3(center+5.5,y,-4+dz),.08,mats.metal)
        for side in [-1,1]:place("summit_float_v14","LooseFoam",Vector3(center+side*3.5,0,18))
    # Equal-height transfer jumps occur at the facing sides of neighbouring towers.
    for loop in 3:
        for pair in [[0,1,8+loop*8],[1,2,12+loop*8]]:
            var r=node("TideTransfer"+str(loop)+str(pair[0]));g.add_child(r);r.set_meta("tide_transfer",true)
            marker(r,"From",all_routes[pair[0]][pair[2]]);marker(r,"To",all_routes[pair[1]][pair[2]])
    for side in [-1,1]:
        box(a,"ClimbingWall",Vector3(side*18.8,15,-4),Vector3(.35,30,31),mats.aqua if side<0 else mats.yellow)
        for z in range(-18,11,2):
            for y in range(1,30,2):sphere(d,"ClimbingHold",Vector3(side*18.55,y,z+(y%3)*.3),Vector3(.16,.17,.24),mats.orange if y%3 else mats.green)
    for x in [-15,-5,5,15]:
        for z in [-20,-10,0,10,20]:box(d,"SafetyMat",Vector3(x,.006,z),Vector3(9.8,.012,9.8),mats.aqua if int(z)%20 else mats.cream,false)
    text_sign(d,"攀 登 顶 峰",Vector3(0,31.5,-25.5),150)

func free_floor(p:Vector3,bounds:Array)->bool:
    var body=AABB(p+Vector3(-.43,.03,-.43),Vector3(.86,1.58,.86))
    for b in bounds:
        if body.intersects(b):return false
    return absf(p.x)<18.8 and absf(p.z)<24.3
func finish(index):
    if index<3:
        var bounds=[AABB(Vector3(-2.5,0,-24.2),Vector3(5,1.7,2.4))]
        for c in room.find_children("*","CollisionShape3D",true,false):
            if c.shape:bounds.append(c.global_transform*c.shape.get_debug_mesh().get_aabb())
        var occupied=[]
        for prefix in ["BombSpawn","PackageSpawn","Team"]:
            for marker_node in room.get_node("Gameplay").get_children():
                if not str(marker_node.name).begins_with(prefix):continue
                var origin=marker_node.position;var found=false
                for radius in range(0,11):
                    for dx in range(-radius,radius+1):
                        for dz in range(-radius,radius+1):
                            var p=origin+Vector3(dx,0,dz)
                            if not free_floor(p,bounds):continue
                            var clear=true
                            for other in occupied:
                                if other.distance_to(p)<1.3:clear=false;break
                            if not clear:continue
                            marker_node.position=p;occupied.append(p);found=true;break
                        if found:break
                    if found:break
                assert(found,"No free spawn for "+str(marker_node.name))
    super.finish(index)
