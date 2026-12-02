extends SceneTree
func _initialize():
    var path="res://scenes/maps/frog_bathhouse.tscn";var scene=load(path).instantiate()
    for pool in scene.get_node("Furniture").get_children():
        if pool.get_meta("module_key","")=="frog_pool" and pool.position.distance_to(Vector3(10,0,-12))<.1:pool.position.x=7.5
        if pool.get_meta("module_key","")=="freezer" and pool.position.distance_to(Vector3(13.3,0,-13.8))<.1:pool.rotation.y=PI/2
    for n in scene.get_node("Gameplay").get_children():
        if n.get_child_count()>0 and n.get_child(0) is Node3D and (n.get_child(0).position.distance_to(Vector3(11.6,0,-16.1))<.1 or n.get_child(0).position.distance_to(Vector3(12,0,-11.25))<.1 or n.get_child(0).position.distance_to(Vector3(12,0,-12))<.1):n.get_child(0).position=Vector3(11.5,0,-12)
    var packed=PackedScene.new();packed.pack(scene);ResourceSaver.save(packed,path);scene.free();quit()
