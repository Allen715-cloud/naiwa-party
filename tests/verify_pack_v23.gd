extends SceneTree
func _initialize():
    var model=load("res://assets/models/naifrog.glb").instantiate()
    assert(model.find_children("OpenCatchlight*","MeshInstance3D",true,false).is_empty())
    assert(not ResourceLoader.exists("res://assets/models/compare_v21/naifrog.glb"))
    assert(not ResourceLoader.exists("res://scenes/character_showroom.tscn"))
    model.free()
    print("FINAL_MODEL_PACK_OK")
    quit()
