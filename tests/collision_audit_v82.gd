extends SceneTree
## V82: which visible parts of each map have no collision a player would bump into?
## Splits every mesh into its connected pieces (welded by position), keeps pieces at least MIN_SIZE across that a
## player could reach (something to stand on within REACH below them), and tests sample points of each piece
## against the map's collision shapes. Writes captures/v82/collision_audit.json and prints a summary grouped by
## owner (module key, or the layout box name) and material.
## Args: -- [map_key ...]   (default: every map in tools/map_layouts_v35.json)
const MIN_SIZE=.5
const REACH=4.2
const NEAR=.14
var results=[]
func _initialize():run.call_deferred()
func owner_of(n:Node,room:Node)->String:
	var cur=n
	while cur and cur!=room:
		if cur.has_meta("module_key"):return "module:"+str(cur.get_meta("module_key"))
		if cur.get_parent() and cur.get_parent().get_parent()==room:return str(cur.get_parent().name)+":"+str(cur.name).rstrip("0123456789")
		cur=cur.get_parent()
	return "?"
func mat_name(m:MeshInstance3D,s:int)->String:
	var mt=m.get_active_material(s)
	var label=str(m.name)
	if mt:label+="|"+str(mt.resource_name)
	return label
func islands(m:MeshInstance3D)->Array:
	var out=[];var xf=m.global_transform
	for s in m.mesh.get_surface_count():
		if m.mesh is ArrayMesh and m.mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES:continue
		var a=m.mesh.surface_get_arrays(s);var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var idx=a[Mesh.ARRAY_INDEX]
		if verts.is_empty():continue
		if idx==null or idx.is_empty():idx=PackedInt32Array(range(verts.size()))
		var weld={};var id=PackedInt32Array();id.resize(verts.size())
		for i in verts.size():
			var k=Vector3i(roundi(verts[i].x*500),roundi(verts[i].y*500),roundi(verts[i].z*500))
			if not weld.has(k):weld[k]=weld.size()
			id[i]=weld[k]
		var parent=PackedInt32Array();parent.resize(weld.size())
		for i in parent.size():parent[i]=i
		var find=func(x):
			while parent[x]!=x:parent[x]=parent[parent[x]];x=parent[x]
			return x
		for t in range(0,idx.size(),3):
			var r0=find.call(id[idx[t]])
			for j in [1,2]:
				var r=find.call(id[idx[t+j]])
				if r!=r0:parent[r]=r0
		var groups={};var tris={}
		for i in verts.size():
			var r=find.call(id[i])
			if not groups.has(r):groups[r]=[];tris[r]=[]
			groups[r].append(i)
		for t in range(0,idx.size(),3):
			var r=find.call(id[idx[t]]);var p0=xf*verts[idx[t]];var p1=xf*verts[idx[t+1]];var p2=xf*verts[idx[t+2]]
			tris[r].append([(p0+p1+p2)/3.0,(p1-p0).cross(p2-p0).length()/2.0])
		for r in groups:
			var pts=PackedVector3Array()
			var g=groups[r];var step=maxi(1,g.size()/4000)
			for k in range(0,g.size(),step):pts.append(xf*verts[g[k]])
			# V83: coverage samples spread over the surface by area (a rod's vertices are only at its ends)
			var total=0.0
			for t in tris[r]:total+=t[1]
			var samples=PackedVector3Array();var acc=0.0;var ti=0
			for k in 14:
				var target=(k+.5)/14.0*total
				while ti<tris[r].size()-1 and acc+tris[r][ti][1]<target:acc+=tris[r][ti][1];ti+=1
				if not tris[r].is_empty():samples.append(tris[r][ti][0])
			out.append({"points":pts,"samples":samples,"mat":mat_name(m,s)})
	return out
func run():
	var keys=OS.get_cmdline_user_args()
	if keys.is_empty():keys=JSON.parse_string(FileAccess.get_file_as_string("res://tools/map_layouts_v35.json")).keys()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v82"))
	for key in keys:
		var room=load("res://scenes/maps/%s.tscn"%key).instantiate();root.add_child(room)
		await physics_frame;await physics_frame
		var space=room.get_world_3d().direct_space_state
		var probe=SphereShape3D.new();probe.radius=NEAR
		var q=PhysicsShapeQueryParameters3D.new();q.shape=probe;q.collision_mask=0xFFFFFFFF;q.collide_with_areas=false
		var found={};var total=0
		for m in room.find_children("*","MeshInstance3D",true,false):
			if not m.is_visible_in_tree() or m.mesh==null:continue
			var own=owner_of(m,room)
			for isl in islands(m):
				var pts:PackedVector3Array=isl.points
				var box=AABB(pts[0],Vector3.ZERO)
				for p in pts:box=box.expand(p)
				var ext=box.size
				if maxf(ext.x,maxf(ext.y,ext.z))<MIN_SIZE:continue
				if ext.x>40 or ext.z>40:continue  # floors, ceilings, outer walls
				# reachable: something to stand on within REACH under its bottom, or it starts near the ground
				var c=box.get_center();var bottom=Vector3(c.x,box.position.y+.05,c.z)
				var ray=PhysicsRayQueryParameters3D.create(bottom,bottom-Vector3.UP*REACH)
				var hit=space.intersect_ray(ray)
				if hit.is_empty() and box.position.y>.6:continue
				# coverage: sample points (spread over the piece) inside or near any collision shape
				var inside=0
				var samples=[c]
				for sp in isl.samples:samples.append(sp)
				for p in samples:
					q.transform=Transform3D(Basis.IDENTITY,p)
					if not space.intersect_shape(q,1).is_empty():inside+=1
				total+=1
				if inside>=samples.size()*.5:continue
				var gk=own+" / "+str(isl.mat)
				if not found.has(gk):found[gk]={"owner":own,"mat":isl.mat,"count":0,"examples":[],"max":0.0}
				found[gk].count+=1;found[gk].max=maxf(found[gk].max,maxf(ext.x,maxf(ext.y,ext.z)))
				if found[gk].examples.size()<3:found[gk].examples.append({"center":[snappedf(c.x,.1),snappedf(c.y,.1),snappedf(c.z,.1)],"size":[snappedf(ext.x,.01),snappedf(ext.y,.01),snappedf(ext.z,.01)],"covered":"%d/%d"%[inside,samples.size()]})
		var list=found.values();list.sort_custom(func(a,b):return a.count*a.max>b.count*b.max)
		# The other way round: every automatic collision shape (V82, named Auto_*) must hold visible geometry -
		# a hull built from a part in the wrong pose would be an invisible wall.
		var grid={}
		for m in room.find_children("*","MeshInstance3D",true,false):
			if not m.is_visible_in_tree() or m.mesh==null:continue
			for s in m.mesh.get_surface_count():
				var verts:PackedVector3Array=m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for i in verts.size():
					var w=m.global_transform*verts[i];grid[Vector3i(floori(w.x*4),floori(w.y*4),floori(w.z*4))]=true
		var phantoms=[]
		for c in room.find_children("Auto_*","CollisionShape3D",true,false):
			var pts:PackedVector3Array=c.shape.points if c.shape is ConvexPolygonShape3D else c.shape.get_faces()
			var step=maxi(1,pts.size()/40);var near=0;var n=0
			for i in range(0,pts.size(),step):
				var w=c.global_transform*pts[i];var k=Vector3i(floori(w.x*4),floori(w.y*4),floori(w.z*4));n+=1
				var ok=false
				for dx in [-1,0,1]:
					for dy in [-1,0,1]:
						for dz in [-1,0,1]:
							if grid.has(k+Vector3i(dx,dy,dz)):ok=true
				if ok:near+=1
			if near<n*.6:phantoms.append(owner_of(c,room)+" "+str(c.name)+" %d/%d"%[near,n])
		results.append({"map":key,"checked":total,"uncovered":list,"phantoms":phantoms})
		print("AUDIT ",key," pieces ",total," uncovered groups ",list.size()," phantom shapes ",phantoms.size()," ",phantoms.slice(0,5))
		for g in list:print("  ",g.count,"x max ",snappedf(g.max,.1)," ",g.owner," / ",g.mat," e.g. ",g.examples[0].center," ",g.examples[0].size)
		room.free();await process_frame
	FileAccess.open("res://captures/v82/collision_audit.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("AUDIT_DONE");quit()
