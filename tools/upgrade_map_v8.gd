extends SceneTree
var room
func _initialize():run.call_deferred()
func own(node,owner_node):
    node.scene_file_path=""
    for child in node.get_children():child.owner=owner_node;own(child,owner_node)
func make_module(source,path,paper=false):
    var module=Node3D.new();module.name="PaperShelf" if paper else "WallPerches"
    var model=load(source).instantiate();module.add_child(model);model.name="Geometry"
    for mesh in model.find_children("*","MeshInstance3D",true,false):
        for i in mesh.mesh.get_surface_count():
            var m=mesh.get_active_material(i)
            if m and "Walnut" in m.resource_name:mesh.set_surface_override_material(i,load("res://assets/materials/walnut.tres"))
    for body in model.find_children("*","StaticBody3D",true,false):body.set_meta("foot_surface","wood")
    if paper:
        var marker=Marker3D.new();marker.name="PaperSpawn";marker.position=Vector3(-.12,5.11,4.5);module.add_child(marker)
    own(module,module);var scene=PackedScene.new();scene.pack(module);ResourceSaver.save(scene,path);module.free();return load(path)
func remove_named(n):
    var item=room.find_child(n,true,false)
    if item:item.get_parent().remove_child(item);item.free()
func run():
    var shelf=make_module("res://assets/modules/paper_shelf_v8.glb","res://scenes/modules/paper_shelf.tscn",true)
    var perches=make_module("res://assets/modules/cat_wall_perches_v8.glb","res://scenes/modules/cat_wall_perches.tscn")
    room=load("res://scenes/maps/xiaobai_living_room.tscn").instantiate();room.scene_file_path="";root.add_child(room)
    for n in ["west_display_1","west_display_2","west_display_3","west_return_cabinet","east_return_cabinet","wall_landing","roof_chest_2","roof_chest_3","window_1","paper_shelf","cat_wall_perches"]:remove_named(n)
    for item in room.get_node("Parkour").get_children():
        if str(item.name).begins_with("rear_display"):item.get_parent().remove_child(item);item.free()
    room.find_child("west_display_0",true,false).position.x=-18.55
    room.find_child("west_wardrobe",true,false).position.x=-18.1
    room.find_child("tv_upper_cabinet",true,false).position.x=18.4
    room.find_child("east_wardrobe",true,false).position.x=18.2
    room.find_child("roof_chest_0",true,false).position.x=-18.8
    room.find_child("roof_chest_1",true,false).position.x=19.0
    var s=shelf.instantiate();s.name="paper_shelf";s.position=Vector3(18.35,0,4.2);room.get_node("Parkour").add_child(s);s.owner=room
    s=perches.instantiate();s.name="cat_wall_perches";s.position=Vector3(-18.85,0,-9.5);room.get_node("Parkour").add_child(s);s.owner=room
    # Neutral, matte wooden planks; world coordinates keep seams continuous between floor modules.
    var shader=Shader.new();shader.code="shader_type spatial; uniform sampler2D wood:source_color,filter_linear_mipmap_anisotropic,repeat_enable; varying vec3 world; void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec3 grain=texture(wood,world.xz*vec2(.10,.085)).rgb;ALBEDO=grain*vec3(.88,.80,.69);ROUGHNESS=.76;SPECULAR=.22;}"
    var floor_mat=ShaderMaterial.new();floor_mat.shader=shader;floor_mat.set_shader_parameter("wood",load("res://assets/textures/wood_color.jpg"))
    ResourceSaver.save(floor_mat,"res://assets/materials/wood_floor.tres");floor_mat.take_over_path("res://assets/materials/wood_floor.tres")
    # Patch the reusable floor prefab, then replace instances so the saved map uses that resource.
    var floor_model=load("res://scenes/modules/floor_tile.tscn").instantiate();floor_model.scene_file_path=""
    for mesh in floor_model.find_children("*","MeshInstance3D",true,false):mesh.set_surface_override_material(0,floor_mat)
    for body in floor_model.find_children("*","StaticBody3D",true,false):body.set_meta("foot_surface","wood")
    var packed=PackedScene.new();packed.pack(floor_model);ResourceSaver.save(packed,"res://scenes/modules/floor_tile.tscn");packed.take_over_path("res://scenes/modules/floor_tile.tscn");floor_model.free()
    for old in room.get_node("Architecture").get_children():
        if not str(old.name).begins_with("floor_tile"):continue
        var replacement=packed.instantiate();replacement.name=old.name;replacement.transform=old.transform
        old.get_parent().remove_child(old);old.free();room.get_node("Architecture").add_child(replacement);replacement.owner=room
    # Replace now-obstructed window fill with a modest bounce light, not a daylight source behind a cabinet.
    var fill=room.find_child("WindowDaylight-10",true,false)
    if fill:fill.get_parent().remove_child(fill);fill.free()
    packed=PackedScene.new();packed.pack(room);ResourceSaver.save(packed,"res://scenes/maps/xiaobai_living_room.tscn")
    print("MAP_V8_OK high cabinets=4");room.queue_free();await process_frame;await process_frame;quit()
