extends SceneTree
func _initialize():run.call_deferred()
func run():
    var game=load("res://main.tscn").instantiate();root.add_child(game)
    for name in game.Maps.NAMES:
        game.load_map(name)
        await process_frame
        print("COUNT ",name," ",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)," orphan ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    game.free()
    for i in 5:await process_frame
    print("ROOT ",root.get_child_count()," orphan ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    Node.print_orphan_nodes()
    quit()
