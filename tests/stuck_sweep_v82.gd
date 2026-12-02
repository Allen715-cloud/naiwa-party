extends SceneTree
## V82: can a player get stuck anywhere? On every walkable surface of a map (a 1-unit grid, every floor level found
## by casting down through the map), the real player capsule is put down and must be able to move .8 in at least
## one of 8 directions - straight, over a .35 lip, or after a jump. Spots it can't leave are "trapped".
## Writes captures/v82/stuck_<key>.json. Args: -- [map name ...] (default every map); --character=naifrog|maodie
var game
var p
func _initialize():run.call_deferred()
func floors(space,x:float,z:float,top:float)->Array:
	var out=[];var y=top
	for i in 8:
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,y,z),Vector3(x,-6,z),1))
		if hit.is_empty():break
		if hit.normal.y>.7:out.append(hit.position)
		y=hit.position.y-.3
	return out
var body_shape:Shape3D
var body_offset:=Vector3.ZERO
func overlaps(at:Vector3)->bool:
	var q=PhysicsShapeQueryParameters3D.new();q.shape=body_shape;q.collision_mask=1;q.margin=.02
	q.transform=Transform3D(Basis.IDENTITY,at+body_offset);q.exclude=[p.get_rid()]
	return not p.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func trapped_at(at:Vector3)->bool:
	# trapped only if the spot and every clear spot .3 around it can't move (a capsule touching a part by a hair
	# is not a trap)
	for off in [Vector3.ZERO,Vector3(.3,0,0),Vector3(-.3,0,0),Vector3(0,0,.3),Vector3(0,0,-.3)]:
		if not overlaps(at+off) and free_move(at+off):return false
	return true
func free_move(at:Vector3)->bool:
	var xf=Transform3D(Basis.IDENTITY,at)
	if p.test_move(xf,Vector3.UP*.05):return false   # no room to stand here at all - not a spot
	for lift in [0.0,.35,1.3]:
		var from=Transform3D(Basis.IDENTITY,at+Vector3.UP*lift)
		if lift>0 and p.test_move(xf,Vector3.UP*lift):continue
		for k in 8:
			var d=Vector3(cos(k*TAU/8),0,sin(k*TAU/8))*.8
			if not p.test_move(from,d):return true
	return false
func run():
	var args=OS.get_cmdline_user_args();var who="maodie";var names=[]
	for a in args:
		if a.begins_with("--character="):who=a.substr(12)
		else:names.append(a)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v82"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28592;game.host_game(0);game.set_process(false);game.set_physics_process(false)
	game.ui.hide();game.phase="playing";game.mode=3;game.step_volume=0
	for prop in game.redlight_props:prop.visible=false
	for body in game.guardian_bodies:body.collision_layer=0
	p=game.local_player();p.set_character(who)
	if names.is_empty():names=game.Maps.NAMES.duplicate()
	for name in names:
		game.load_map(name);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
		await physics_frame;await physics_frame
		var key=game.Maps.FILES[game.Maps.NAMES.find(name)]
		var space=game.room.get_world_3d().direct_space_state;var hs:Vector2=game.room.get_meta("half_size",Vector2(20,26))
		p.collision_layer=2;p.collision_mask=1
		for c in p.get_children():
			if c is CollisionShape3D and not c.disabled:body_shape=c.shape;body_offset=c.position
		var spots=0;var trapped=[];var danger=[]
		for gx in range(-int(hs.x)+1,int(hs.x)):
			for gz in range(-int(hs.y)+1,int(hs.y)):
				for f in floors(space,gx+.5,gz+.5,70.0):
					var at=f+Vector3.UP*.06
					if overlaps(at) or p.test_move(Transform3D(Basis.IDENTITY,at),Vector3.UP*.05):continue
					spots+=1
					if trapped_at(at):
						trapped.append([snappedf(at.x,.01),snappedf(at.y,.01),snappedf(at.z,.01)])
						# A spot you can't walk out of can't be walked into either; the danger is one you can drop
						# into from above (open sky over it) and then can't jump out of.
						var up=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.1,at+Vector3.UP*8.0,1))
						if up.is_empty():danger.append(trapped.back())
		FileAccess.open("res://captures/v82/stuck_%s_%s.json"%[key,who],FileAccess.WRITE).store_string(JSON.stringify({"spots":spots,"trapped":trapped,"danger":danger}))
		print("STUCK ",key," ",who," spots ",spots," trapped ",trapped.size()," open-above ",danger.size()," ",JSON.stringify(danger.slice(0,10)))
	game.leave_game();game.free();await process_frame;print("STUCK_DONE");quit()
