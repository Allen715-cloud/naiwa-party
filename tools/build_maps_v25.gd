extends "res://tools/build_arcade_v17.gd"
var cleaned_modules={}
func strip_labels(n):
    for c in n.get_children():
        if c is Label3D:c.free();continue
        strip_labels(c)
    if n.scene_file_path.begins_with("res://scenes/modules/") and not cleaned_modules.has(n.scene_file_path):
        var path=n.scene_file_path;n.scene_file_path="";own(n,n)
        var pack=PackedScene.new();assert(pack.pack(n)==OK);assert(ResourceSaver.save(pack,path)==OK);pack.take_over_path(path)
        n.scene_file_path=path;cleaned_modules[path]=true
func market():
    var d=room.get_node("Dressing")
    if d.has_node("maodie"):d.get_node("maodie").free()
    var plinth=room.find_child("CatSignPlinth",true,false)
    if plinth:plinth.free()
    for n in d.get_children():
        if n.scene_file_path.ends_with("grill_food_v24.glb"):n.free();continue
        # Remove the old floating bottles, trays and pots authored in world space.
        if n is MeshInstance3D and absf(n.position.x)>16.0 and absf(n.position.x)<17.0 and n.position.y>1.8 and n.position.y<2.4:n.free()
        elif n is MeshInstance3D and absf(absf(n.position.x)-18.86)<.03 and absf(n.position.y-5.7)<.03:n.free()
    var index=0
    for stall in room.get_node("Furniture").get_children():
        if not str(stall.get_meta("module_key","")).begins_with("street_kitchen_v14_"):continue
        var file="res://scenes/modules/venues/market_stall_%d_v25.tscn"%index
        var pose=stall.transform;var label=stall.name;stall.scene_file_path="";stall.transform=Transform3D.IDENTITY
        # Keep the actual counter/canopy/collision, replacing all worktop clutter.
        for n in stall.get_children():
            if n is MeshInstance3D and n.position.y>1.42 and n.position.y<1.9:n.free()
        var food=load("res://assets/models/market_food_%d_v25.glb"%index).instantiate()
        food.name="CounterDisplay";food.position.y=1.41;food.set_meta("food_variant",index);stall.add_child(food)
        stall.set_meta("module_key","market_stall_%d_v25"%index)
        strip_labels(stall);own(stall,stall);var pack=PackedScene.new();assert(pack.pack(stall)==OK);assert(ResourceSaver.save(pack,file)==OK);pack.take_over_path(file)
        var parent=stall.get_parent();stall.free();var replacement=pack.instantiate();replacement.name=label;replacement.transform=pose;parent.add_child(replacement)
        index+=1
    assert(index==8)
func summit():
    var count=0
    for n in room.find_children("*","Node3D",true,false):
        if n.has_meta("sweeper"):
            n.set_meta("angular_speed",float(n.get_meta("angular_speed"))*1.60);count+=1
        if n.has_meta("moving_platform"):n.set_meta("period",float(n.get_meta("period"))*.64)
    assert(count==5)
func run():
    for key in preload("res://scripts/map_catalog.gd").FILES:
        room=load("res://art_source/v24_game_backup/scenes/maps/"+key+".tscn").instantiate();root.add_child(room)
        if key=="cat_night_market":market()
        if key=="climbing_summit":summit()
        strip_labels(room);own_map(room,room)
        var pack=PackedScene.new();assert(pack.pack(room)==OK);assert(ResourceSaver.save(pack,"res://scenes/maps/"+key+".tscn")==OK)
        print("CLEAN_MAP ",key);room.free()
    print("MAPS_V25_BUILT");quit()
