extends SceneTree
func _initialize():run.call_deferred()
func run():
    var cat=load("res://assets/models/maodie.glb").instantiate();assert(cat.find_child("CatSculpt",true,false)!=null);cat.free()
    var frog=load("res://assets/models/naifrog.glb").instantiate();assert(frog.find_children("OpenCatchlight*","MeshInstance3D",true,false).is_empty());frog.free()
    assert(not ResourceLoader.exists("res://assets/models/compare_v21/naifrog.glb"))
    assert(not ResourceLoader.exists("res://scenes/character_showroom.tscn"))
    assert(not FileAccess.file_exists("res://art_source/v23_game_backup/scripts/main.gd"))
    assert(load("res://scripts/map_catalog.gd").NAMES[4]=="曼巴烧烤摊")
    for kind in ["frog_wheel","frog_slide","frog_carousel","dance_machine","spring_board","tea_cooler"]:
        var module=load("res://scenes/modules/venues/"+kind+"_v24.tscn").instantiate();assert(module!=null);module.free()
    for cue in ["guardian_away","guardian_turn","guardian_watch","spring_launch","drink_sip","dance_note"]:assert(load("res://assets/audio/"+cue+".wav")!=null)
    print("V24_PACK_CONTENTS_OK");quit()
