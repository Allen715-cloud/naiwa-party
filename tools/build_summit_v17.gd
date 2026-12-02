extends "res://tools/build_venues_v13.gd"
func own_map(n,o):
    for c in n.get_children():
        c.owner=o
        if not c.scene_file_path.is_empty():continue
        own_map(c,o)
func run():
    for key in ["metal","orange","dark","cream"]:mats[key]=load("res://assets/materials/venue_"+key+".tres")
    mats.wood=load("res://assets/materials/walnut.tres")
    room=load("res://art_source/v16_game_backup/scenes/maps/climbing_summit.tscn").instantiate();root.add_child(room)
    var furniture=room.get_node("Furniture")
    for old in furniture.get_children():
        if old.has_meta("sweeper"):old.free()
    for ri in 3:
        var at=[7,15,23][ri];var original=room.find_child("PrecisionLanding_%d_%d"%[ri,at],true,false);var height=original.position.y
        var center=Vector3(-11+ri*11,height,-4);var mirror=-1 if ri==1 else 1
        original.free()
        var route=room.get_node("Gameplay/TideRoute"+str(ri));var points=[]
        var four=[]
        for pos in [Vector2(1.65,1.65),Vector2(-1.65,1.65),Vector2(-1.65,-1.65),Vector2(1.65,-1.65)]:four.append(center+Vector3(pos.x*mirror,0,pos.y))
        for i in route.get_child_count():
            if i==at+1:points.append_array(four)
            else:points.append(route.get_child(i).position)
        for child in route.get_children():child.free()
        for i in points.size():marker(route,"Step"+str(i),points[i])
        for i in 4:
            var deck=load("res://scenes/modules/venues/summit_deck_v14.tscn").instantiate();deck.name="SweeperLanding_%d_%d"%[ri,i];deck.position=four[i];deck.scale=Vector3(.72,1,.72);deck.set_meta("sweeper_landing",ri);furniture.add_child(deck)
            tube(room.get_node("Dressing"),"CantileverBrace",center-Vector3.UP*1.1,four[i]-Vector3.UP*.35,.09,mats.metal)
        var n=node("SweeperZone"+str(ri));n.position=center+Vector3.UP*.65;n.set_meta("sweeper",true);n.set_meta("radius",3.6);n.set_meta("angular_speed",.62 if ri%2==0 else -.62);n.set_meta("phase",ri*1.3);furniture.add_child(n)
        cylinder(n,"CentralSupport",Vector3(0,-(height+.65)*.5,0),.18,height+.65,mats.metal)
        cylinder(n,"MotorHousing",Vector3(0,-.18,0),.40,.45,mats.dark,false)
        var arm=AnimatableBody3D.new();arm.name="Arm";arm.collision_layer=1;arm.collision_mask=2;arm.sync_to_physics=false;n.add_child(arm)
        var shape=CapsuleShape3D.new();shape.radius=.20;shape.height=7.2
        var cs=CollisionShape3D.new();cs.name="SolidPaddedBar";cs.shape=shape;cs.rotation.z=PI/2;arm.add_child(cs)
        tube(arm,"PaddedBeam",Vector3(-3.4,0,0),Vector3(3.4,0,0),.20,mats.orange)
        for side in [-1,1]:sphere(arm,"RoundedEnd",Vector3(side*3.4,0,0),Vector3.ONE*.2,mats.orange)
        for x in [-2.8,-2.,-1.2,1.2,2.,2.8]:
            var band=ring(arm,"WarningBand",Vector3(x,0,0),.202,.009,mats.dark);band.rotation.z=PI/2
    own_map(room,room);var packed=PackedScene.new();packed.pack(room);ResourceSaver.save(packed,"res://scenes/maps/climbing_summit.tscn");room.free();print("SUMMIT_V17_OK: three solid sweepers, four decks each");quit()
