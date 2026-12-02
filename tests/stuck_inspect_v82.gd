extends SceneTree
## V82 debugging aid: what collision surrounds given spots? Args: -- <map name> x,y,z [x,y,z ...]
var game
func _initialize():run.call_deferred()
func owner_name(n:Node)->String:
	var cur=n
	while cur and cur!=game.room:
		if cur.has_meta("module_key"):return str(cur.get_meta("module_key"))+"("+str(cur.name)+")"
		if cur.get_parent() and cur.get_parent().get_parent()==game.room:return str(cur.name)
		cur=cur.get_parent()
	return "?"
func run():
	var a=OS.get_cmdline_user_args()
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28594;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide()
	game.mode=3;game.phase="playing"
	for body in game.guardian_bodies:body.collision_layer=0
	game.load_map(a[0]);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	await physics_frame;await physics_frame
	var space=game.room.get_world_3d().direct_space_state
	for i in range(1,a.size()):
		var c=a[i].split(",");var at=Vector3(float(c[0]),float(c[1]),float(c[2]))
		var q=PhysicsShapeQueryParameters3D.new();var s=SphereShape3D.new();s.radius=1.3;q.shape=s;q.collision_mask=1
		q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*1.2)
		var seen={}
		for hit in space.intersect_shape(q,32):
			var body=hit.collider;var shape=body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) if body is CollisionObject3D else null
			var label=owner_name(body)+" / "+(str(shape.name) if shape else "?")
			seen[label]=true
		print("SPOT ",at," : ",", ".join(seen.keys()))
	game.leave_game();game.free();await process_frame;quit()
