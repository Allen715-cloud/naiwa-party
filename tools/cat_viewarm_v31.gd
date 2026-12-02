extends SceneTree
## V31 cat first-person right foreleg. build_maodie_v30.py (runtime stage) exports the
## dedicated leg to compare_v30/maodie_viewarm_v31.glb; this packs it, with its own
## copies of meshes and skin, into the scene cat_feedback.gd loads.
func _initialize():run.call_deferred()
func own(n,r):
	for c in n.get_children():c.owner=r;own(c,r)
func run():
	var source=load("res://assets/models/compare_v30/maodie_viewarm_v31.glb").instantiate();root.add_child(source)
	var output=Node3D.new();output.name="OfficialViewArms";root.add_child(output)
	var original=source.find_children("*","Skeleton3D",true,false)[0]
	var skeleton=Skeleton3D.new();skeleton.name="Skeleton3D";output.add_child(skeleton)
	for i in original.get_bone_count():
		skeleton.add_bone(original.get_bone_name(i));skeleton.set_bone_parent(i,original.get_bone_parent(i));skeleton.set_bone_rest(i,original.get_bone_rest(i))
	var triangles=0
	for m in source.find_children("*","MeshInstance3D",true,false):
		var n=MeshInstance3D.new();n.name="BuffFur" if "Fur" in str(m.name) else "ViewArmR"
		n.mesh=m.mesh.duplicate(true);n.skin=m.skin.duplicate(true);n.skeleton=NodePath("..")
		for s in n.mesh.get_surface_count():
			n.mesh.surface_set_material(s,m.get_active_material(s).duplicate(true))
			triangles+=n.mesh.surface_get_array_index_len(s)/3
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.extra_cull_margin=3.0
		skeleton.add_child(n)
	output.set_meta("view_arm","right_only_v31_dedicated_leg")
	own(output,output);var pack=PackedScene.new();assert(pack.pack(output)==OK)
	assert(ResourceSaver.save(pack,"res://assets/models/maodie_right_viewarm_v26.scn")==OK)
	print("CAT_RIGHT_ARM ",triangles," triangles");output.free();source.free();quit()
