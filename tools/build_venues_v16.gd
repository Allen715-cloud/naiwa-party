extends "res://tools/build_venues_v15.gd"
func make_details():
    super.make_details()
    var n=node("ServiceCanopy")
    box(n,"StandingDeck",Vector3(0,-.12,0),Vector3(3.8,.24,9),mats.metal)
    for z in [-4.2,4.2]:
        for x in [-1.6,1.6]:cylinder(n,"SteelSupport",Vector3(x,-2.08,z),.08,4.16,mats.metal)
    for z in range(-4,5):box(n,"Seam",Vector3(0,.012,z),Vector3(3.7,.025,.04),mats.dark,false)
    save_module("service_canopy_v16",n)
    n=node("TimberCrate")
    box(n,"Crate",Vector3(0,.47,0),Vector3(1.8,.94,1.7),mats.wood)
    for x in [-.7,.7]:box(n,"Strap",Vector3(x,.49,0),Vector3(.09,1,1.74),mats.metal,false)
    save_module("crate_v16",n)
    n=node("PoolBridge")
    for z in [-1.2,1.2]:box(n,"Beam",Vector3(0,-.14,z),Vector3(6.8,.24,.16),mats.metal)
    for i in 27:box(n,"Slat",Vector3(-3.25+i*.25,0,0),Vector3(.21,.12,2.5),mats.wood)
    for x in [-3.1,3.1]:
        for z in [-1.05,1.05]:cylinder(n,"Foot",Vector3(x,-.56,z),.06,1,mats.metal)
    save_module("pool_bridge_v16",n)
func bath():
    super.bath()
    var d=room.get_node("Dressing")
    for pool in room.get_node("Furniture").get_children():
        if pool.get_meta("module_key","")=="frog_pool" and pool.position.distance_to(Vector3(10,0,-12))<.1:pool.position.x=7.5
    for column in room.get_node("Architecture").get_children():
        if column is MeshInstance3D and column.position.distance_to(Vector3(-15,4,-13))<.1:column.position.z=-8
    # Two maintenance galleries behind the wet area, with independent access at both ends.
    for side in [-1,1]:
        var x=side*15.0
        var deck=place("service_canopy_v16","SteamServiceGallery",Vector3(x,4.16,-8));deck.scale.z=1.05
        for z in [-13.8,-2.2]:
            furnishing("crate_v16","LaundrySupplyCrate",Vector3(side*11.6,0,z),.06*side)
            var chest=furnishing("freezer","LinenServiceChest",Vector3(side*13.3,0,z))
            if side==1 and z<-8:chest.rotation.y=PI/2
            var rack=furnishing("storage_shelf","SteamSupplyRack",Vector3(x,0,z));rack.scale.y=1.3
            var entry=Vector3(side*11.6,0,z-2.3) if z<-8 else Vector3(side*10.2,0,z)
            if side==1 and z<-8:entry=Vector3(11.5,0,-12)
            delivery_route("Gallery_%s_%s"%[side,z],[entry,Vector3(side*11.6,.94,z),Vector3(side*13.3,1.92,z),Vector3(x,3.133,z),Vector3(x,4.16,z+1.8 if z<-8 else z-1.8)])
        text_sign(d,"设备检修",Vector3(x,5.05,-11.9),34)
        for z in [-10,-6]:
            cylinder(d,"InsulatedDuct",Vector3(side*18.4,5.1,z),.24,2.6,mats.metal,false)
    place("pool_bridge_v16","PoolCrossingBridge",Vector3(-1.3,1.28,-4.2),-.16)
    # Pool meshes define exact rotated splash volumes, not a map-wide trigger.
    for n in room.find_children("PoolWater","MeshInstance3D",true,false):
        n.set_meta("splash_pool",true);n.set_meta("pool_half_size",Vector2(3.1,2.36));n.set_meta("pool_depth",.38)
    for p in [Vector3(-6,0,5)]:
        furnishing("privacy_screen_v15","ZigzagPrivacyScreen",p,.60)
        furnishing("bath_bench","ScreenBench",p+Vector3(-1,0,1.6),.60)
func market():
    super.market()
    var d=room.get_node("Dressing")
    for side in [-1,1]:
        for z in [-13,8]:
            var x=side*15.3
            place("service_canopy_v16","ShopServiceAwning",Vector3(x,4.16,z))
            for end in [-1,1]:
                var rz=z+end*5.4
                furnishing("crate_v16","BeverageDelivery",Vector3(side*11.5,0,rz),side*.12)
                furnishing("freezer","AwningColdStore",Vector3(side*13.2,0,rz))
                var stack=furnishing("storage_shelf","DryStockRack",Vector3(side*14.7,0,rz));stack.scale.y=1.3
                delivery_route("Awning_%s_%s_%s"%[side,z,end],[Vector3(side*11.5,0,rz+end*2.3),Vector3(side*11.5,.94,rz),Vector3(side*12.8,1.92,rz),Vector3(side*14.7,3.133,rz),Vector3(x,4.16,z+end*3.7)])
            for zz in [-3,0,3]:
                box(d,"CanopyFlutedTrim",Vector3(x,4.05,z+zz),Vector3(3.85,.35,.05),mats.red,false)
        # Real shopfront fittings and clutter: extractor flues, bottled drinks, tray stacks.
        for z in [-15,-1,13]:
            cylinder(d,"ExtractorFlue",Vector3(side*18.1,5.8,z),.21,3.6,mats.metal,false)
            for k in 5:
                var p=Vector3(side*16.4,2.05,z-1+k*.23)
                cylinder(d,"GlassBottle",p,.065,.30,mats.green,false)
                cylinder(d,"BottleNeck",p+Vector3.UP*.20,.028,.12,mats.green,false)
            box(d,"SteelTray",Vector3(side*16.6,1.94,z+1.6),Vector3(1.1,.08,.7),mats.metal,false)
    for n in room.find_children("*","Label3D",true,false):n.outline_size=2;n.no_depth_test=false
func summit():
    super.summit()
    var g=room.get_node("Gameplay");var d=room.get_node("Dressing")
    for ri in 3:
        for i in [1,3]:
            var deck=room.find_child("PrecisionLanding_%d_%d"%[ri,i],true,false)
            deck.position.x+=.45;g.get_node("TideRoute%d/Jump%d"%[ri,i]).position.x+=.45
        for i in [10,18,26]:
            var deck=room.find_child("PrecisionLanding_%d_%d"%[ri,i],true,false)
            deck.set_meta("moving_platform",true);deck.set_meta("travel",Vector3(0,0,.85));deck.set_meta("period",5.5+ri*.6);deck.set_meta("phase",ri*.8+i*.17)
            box(d,"TravelRail",deck.position+Vector3(0,-.42,0),Vector3(.10,.12,3.8),mats.metal,false)
        for i in [6,15,23]:
            var deck=room.find_child("PrecisionLanding_%d_%d"%[ri,i],true,false)
            var pivot=node("Sweeper_%d_%d"%[ri,i]);room.get_node("Furniture").add_child(pivot);pivot.position=deck.position+Vector3(0,.75,0)
            pivot.set_meta("sweeper",true);pivot.set_meta("radius",1.28);pivot.set_meta("phase",ri+i*.3)
            cylinder(pivot,"MotorHousing",Vector3(0,-.45,0),.14,.55,mats.metal,false)
            var arm=node("Arm");pivot.add_child(arm)
            tube(arm,"PaddedArm",Vector3(-1.28,0,0),Vector3(1.28,0,0),.12,mats.orange)
            for x in [-.9,-.5,.5,.9]:box(arm,"WarningStripe",Vector3(x,0,0),Vector3(.10,.25,.25),mats.dark,false)
