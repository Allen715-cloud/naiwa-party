extends SceneTree
func _initialize():run.call_deferred()
func run():
    for actor in ["maodie","naifrog"]:
        var model=load("res://assets/models/"+actor+".glb").instantiate()
        assert(model.find_child("CatSculpt",true,false)!=null if actor=="maodie" else model.find_children("OpenCatchlight*","MeshInstance3D",true,false).is_empty());model.free()
        var arms=load("res://assets/models/"+actor+"_viewarms_v25"+(".glb" if actor=="maodie" else ".scn")).instantiate()
        assert(not arms.find_children("*","Skeleton3D",true,false).is_empty())
        for m in arms.find_children("*","MeshInstance3D",true,false):assert(m.skin!=null and m.mesh is ArrayMesh)
        arms.free()
    for map in load("res://scripts/map_catalog.gd").FILES:
        var room=load("res://scenes/maps/"+map+".tscn").instantiate()
        assert(room.find_children("*","Label3D",true,false).is_empty())
        if map=="cat_night_market":assert(not room.has_node("Dressing/maodie"))
        room.free()
    for i in 8:
        var stall=load("res://scenes/modules/venues/market_stall_%d_v25.tscn"%i).instantiate()
        assert(stall.get_node("CounterDisplay").get_meta("food_variant")==i);stall.free()
    assert(not ResourceLoader.exists("res://scenes/character_showroom.tscn"))
    assert(not FileAccess.file_exists("res://art_source/v24_game_backup/scripts/main.gd"))
    print("V25_PACK_CONTENTS_OK");quit()
