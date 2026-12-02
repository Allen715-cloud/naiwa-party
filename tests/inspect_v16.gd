extends SceneTree
func _initialize():
    for n in ClassDB.class_get_integer_constant_list("Environment"):
        if "REFLECT" in n:print(n)
    quit()
