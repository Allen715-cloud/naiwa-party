extends "res://tools/build_arcade_v17.gd"
func save_map(path):
    own_map(room,room);var pack=PackedScene.new();pack.pack(room);assert(ResourceSaver.save(pack,path)==OK);room.free()
func dynamic_box(parent,label,pos,size,material):
    box(parent,label,pos,size,material,false)
    var cs=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=size;cs.shape=shape;cs.position=pos;parent.add_child(cs)
func body(label):
    var n=AnimatableBody3D.new();n.name=label;n.sync_to_physics=false;n.collision_layer=1;n.collision_mask=2;return n
func build_rides():
    var n=node("FrogFerrisWheel");n.set_meta("ferris_wheel",true)
    for x in [-2.8,2.8]:
        for z in [-1.7,1.7]:tube(n,"AFrame",Vector3(x,.1,z),Vector3(0,6,z*.15),.17,mats.metal)
    var rotor=node("Rotor");n.add_child(rotor);rotor.position.y=6
    for z in [-.33,.33]:ring(rotor,"WheelRim",Vector3(0,0,z),4.1,.095,mats.yellow,true)
    head(rotor,Vector3(0,0,.50),1.15)
    var cabins=node("Cabins");n.add_child(cabins)
    for i in 10:
        var a=i*TAU/10;var rim=Vector3(cos(a)*4.1,sin(a)*4.1,0)
        tube(rotor,"Spoke",Vector3.ZERO,rim,.055,mats.cream)
        var c=body("Cabin"+str(i));cabins.add_child(c);c.position=rim+Vector3.UP*5.45;c.set_meta("phase",a)
        dynamic_box(c,"Floor",Vector3(0,-.08,0),Vector3(1.70,.16,1.8),mats.yellow)
        for x in [-.79,.79]:dynamic_box(c,"Side",Vector3(x,.40,0),Vector3(.12,.80,1.8),mats.yellow)
        dynamic_box(c,"Back",Vector3(0,.4,-.84),Vector3(1.7,.8,.12),mats.cream)
        box(c,"Canopy",Vector3(0,1.9,0),Vector3(1.9,.14,1.95),mats.yellow,false)
        for x in [-.78,.78]:tube(c,"RoofPost",Vector3(x,0,-.8),Vector3(x,1.9,-.8),.045,mats.metal)
    save_module("frog_wheel_v24",n)
    n=node("FrogCarousel");n.set_meta("carousel",true)
    cylinder(n,"Base",Vector3(0,.22,0),3.35,.44,mats.dark)
    var deck=body("Deck");n.add_child(deck)
    var mesh=CylinderMesh.new();mesh.top_radius=3.3;mesh.bottom_radius=3.3;mesh.height=.20
    var visual=MeshInstance3D.new();visual.mesh=mesh;visual.position.y=.54;visual.material_override=mats.yellow;deck.add_child(visual)
    var cs=CollisionShape3D.new();var shape=CylinderShape3D.new();shape.radius=3.3;shape.height=.20;cs.position.y=.54;cs.shape=shape;deck.add_child(cs)
    cylinder(deck,"Spindle",Vector3(0,2.2,0),.17,3.2,mats.metal,false)
    for i in 6:
        var a=i*TAU/6;var pos=Vector3(cos(a)*2.0,.85,sin(a)*2.0)
        dynamic_box(deck,"Seat",pos,Vector3(1.05,.4,.8),mats.cream);head(deck,pos+Vector3.UP*.58,.58)
        tube(deck,"Pole",pos,Vector3(pos.x,3.5,pos.z),.035,mats.metal)
    cylinder(deck,"Canopy",Vector3(0,3.65,0),3.45,.17,mats.yellow,false)
    save_module("frog_carousel_v24",n)
    n=load("res://scenes/modules/park/frog_slide.tscn").instantiate()
    n.scene_file_path="";n.find_child("Slide",true,false).set_meta("sliding_surface",true)
    # Save the editable slide module independently of the map.
    super.own(n,n);var slide_pack=PackedScene.new();slide_pack.pack(n);ResourceSaver.save(slide_pack,"res://scenes/modules/venues/frog_slide_v24.tscn");slide_pack.take_over_path("res://scenes/modules/venues/frog_slide_v24.tscn");modules.frog_slide_v24=slide_pack;n.free()
    n=node("SpringBoard");n.set_meta("launch_pad",true);n.set_meta("launch_lift",17.0);n.set_meta("launch_speed",14.0)
    box(n,"PaddedTop",Vector3(0,-.10,0),Vector3(1.8,.20,1.8),mats.orange)
    box(n,"Frame",Vector3(0,-.27,0),Vector3(2,.12,2),mats.metal)
    for x in [-.68,.68]:
        for z in [-.68,.68]:
            for j in 4:ring(n,"Spring",Vector3(x,-.20-j*.045,z),.09,.014,mats.cream)
    for x in [-.7,.7]:box(n,"Mark",Vector3(x,.004,0),Vector3(.08,.009,1.6),mats.cream,false)
    save_module("spring_board_v24",n)
    n=load("res://scenes/modules/venues/dance_machine_v17.tscn").instantiate();n.scene_file_path=""
    for tile in n.get_children():
        if tile.has_meta("dance_tile"):tile.free()
    for x in [-2.,2.]:
        for z in [.55,3.05]:
            var tile=box(n,"RhythmPad",Vector3(x,.905,z),Vector3(3.4,.03,2.20),mats.aqua,false);tile.set_meta("dance_tile",true)
    super.own(n,n);var dance_pack=PackedScene.new();dance_pack.pack(n);ResourceSaver.save(dance_pack,"res://scenes/modules/venues/dance_machine_v24.tscn");dance_pack.take_over_path("res://scenes/modules/venues/dance_machine_v24.tscn");modules.dance_machine_v24=dance_pack;n.free()
    n=node("IcedTeaCooler")
    for x in [-.92,.92]:box(n,"Side",Vector3(x,1.5,0),Vector3(.12,3,1.4),mats.white)
    box(n,"Back",Vector3(0,1.5,-.68),Vector3(1.8,3,.12),mats.dark)
    for y in [0.08,1.0,1.78,2.40,3.0]:box(n,"Shelf",Vector3(0,y,0),Vector3(1.85,.10,1.4),mats.metal)
    for y in [1.06,1.84,2.46]:
        for x in [-.61,-.20,.20,.61]:
            var bottle=load("res://assets/models/iced_tea_v24.glb").instantiate();bottle.name="TeaBottle";bottle.position=Vector3(x,y,.43);bottle.set_meta("tea_bottle",true);n.add_child(bottle)
    box(n,"Header",Vector3(0,3.20,0),Vector3(1.95,.32,1.4),mats.dark)
    text_sign(n,"冰 红 茶",Vector3(0,3.19,.77),26)
    var cooler_light=OmniLight3D.new();cooler_light.name="CabinetLight";cooler_light.position=Vector3(0,2.28,.77);cooler_light.light_color=Color("f7dfad");cooler_light.light_energy=.6;cooler_light.omni_range=3;n.add_child(cooler_light)
    save_module("tea_cooler_v24",n)
func replace_instance(old,key):
    var parent=old.get_parent();var pose=old.transform;var label=old.name;old.free()
    var n=modules[key].instantiate();n.name=label;n.transform=pose;parent.add_child(n);return n
func park():
    room=load("res://art_source/v23_game_backup/scenes/maps/naifrog_park.tscn").instantiate();root.add_child(room)
    replace_instance(room.find_child("FrogFerrisWheel",true,false),"frog_wheel_v24")
    replace_instance(room.find_child("FrogSlideTower",true,false),"frog_slide_v24")
    for c in room.get_node("Furniture").get_children():
        if "carousel" in c.scene_file_path.to_lower() or "Carousel" in str(c.name):replace_instance(c,"frog_carousel_v24")
    var e=room.find_child("Environment",true,false).environment.duplicate(true)
    var sky=Sky.new();var sky_mat=ShaderMaterial.new();sky_mat.shader=load("res://assets/materials/park_sky_v24.gdshader");sky.sky_material=sky_mat;e.sky=sky
    e.tonemap_exposure=.86;e.ambient_light_energy=.30;e.glow_intensity=.13;e.fog_density=.0007;e.fog_sky_affect=.06;e.fog_light_color=Color("728b9f");e.ssao_light_affect=.15
    room.find_child("Environment",true,false).environment=e
    var extra=room.find_child("ArchitecturalKey",true,false)
    if extra:extra.free()
    var sun=room.find_child("CeilingLightSun",true,false);sun.light_energy=.78;sun.light_color=Color("f4efdf");sun.light_angular_distance=1.4
    # A low waiting platform lets players board a passing cabin from the front.
    box(room.get_node("Parkour"),"WheelBoarding",Vector3(12,.50,-14.9),Vector3(3.8,1.0,2.0),mats.wood)
    box(room.get_node("Parkour"),"WheelEntry",Vector3(12,.23,-13.7),Vector3(3.8,.46,.7),mats.metal)
    save_map("res://scenes/maps/naifrog_park.tscn")
func arcade_update():
    room=load("res://art_source/v23_game_backup/scenes/maps/arcade.tscn").instantiate();root.add_child(room)
    # Both springboards are on the same reachable hockey table; launch direction follows view.
    var hockey=room.find_child("HockeyNorth",true,false)
    replace_instance(room.find_child("DanceArena",true,false),"dance_machine_v24")
    for i in 2:
        var p=modules.spring_board_v24.instantiate();p.name="LaunchBoard"+str(i);room.get_node("Furniture").add_child(p)
        p.position=hockey.position+Vector3(-2.7 if i==0 else 2.7,3.98,.5)
        p.set_meta("launch_lift",16.8 if i==0 else 17.4);p.set_meta("launch_speed",9.0 if i==0 else 15.0)
    save_map("res://scenes/maps/arcade.tscn")
func market_update():
    room=load("res://art_source/v23_game_backup/scenes/maps/cat_night_market.tscn").instantiate();root.add_child(room)
    for n in room.find_children("*","Label3D",true,false):
        if "耄耋" in n.text:n.text=n.text.replace("耄耋夜宵摊","曼巴烧烤摊").replace("耄耋烧烤摊","曼巴烧烤摊")
    var count=0
    for stall in room.get_node("Furniture").get_children():
        if str(stall.get_meta("module_key","")).begins_with("street_kitchen_v14_") and count<6:
            var food=load("res://assets/models/grill_food_v24.glb").instantiate();room.get_node("Dressing").add_child(food)
            food.transform=stall.transform*Transform3D(Basis.IDENTITY,Vector3(-.70,1.72,0));count+=1
    var fridge=modules.tea_cooler_v24.instantiate();fridge.name="IcedTeaCooler";fridge.position=Vector3(11.5,0,24);fridge.rotation.y=PI;room.get_node("Furniture").add_child(fridge)
    save_map("res://scenes/maps/cat_night_market.tscn")
func summit_update():
    room=load("res://art_source/v23_game_backup/scenes/maps/climbing_summit.tscn").instantiate();root.add_child(room)
    var f=room.get_node("Furniture");var originals=[]
    for n in f.get_children():
        if n.has_meta("sweeper"):
            originals.append(n);n.set_meta("angular_speed",1.04 if originals.size()%2 else -1.12)
    for data in [[0,17,1],[2,12,2]]:
        var route=int(data[0]);var index=int(data[1]);var deck=room.find_child("PrecisionLanding_%d_%d"%[route,index],true,false)
        var pivot=originals[int(data[2])].duplicate();pivot.name="AdditionalSweeper"+str(route);pivot.position=deck.position+Vector3.UP*.65
        pivot.set_meta("angular_speed",1.18 if route==0 else -1.08);pivot.set_meta("phase",.8+route);f.add_child(pivot)
        pivot.get_node("CentralSupport").free()
        cylinder(pivot,"CentralSupport",Vector3(0,-pivot.position.y*.5,0),.18,pivot.position.y,mats.metal)
        # Four connected landing sectors remain under each full-size physical beam.
        for offset in [Vector3(2.25,0,0),Vector3(0,0,2.25),Vector3(2.25,0,2.25)]:
            var sector=load("res://scenes/modules/venues/summit_deck_v14.tscn").instantiate();sector.name="ExtraSweeperLanding";sector.position=deck.position+offset;sector.scale=Vector3(.72,1,.72);f.add_child(sector)
    save_map("res://scenes/maps/climbing_summit.tscn")
func run():
    for key in ["yellow","cream","green","dark","metal","orange","black","red","aqua","white"]:mats[key]=load("res://assets/materials/venue_"+key+".tres")
    mats.wood=load("res://assets/materials/walnut.tres")
    build_rides();park();arcade_update();market_update();summit_update()
    print("PLAYGROUNDS_V24_BUILT");quit()
