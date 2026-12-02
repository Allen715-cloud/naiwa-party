extends SceneTree
## V69: geometry and texture cost of a map scene (vertices, triangles, distinct meshes, texture bytes).
func _initialize():run.call_deferred()
func run():
	var map="mini_mart";var tag=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):map=a.substr(6)
		if a.begins_with("--tag="):tag=a.substr(6)
	var scene=load("res://scenes/maps/%s.tscn"%map).instantiate();root.add_child(scene);await process_frame
	var verts=0;var tris=0;var meshes={};var unique_verts=0;var mesh_bytes=0;var textures={};var instances=0
	for n in scene.find_children("*","MeshInstance3D",true,false):
		if n.mesh==null:continue
		instances+=1
		var m:Mesh=n.mesh
		for s in m.get_surface_count():
			var arr=m.surface_get_arrays(s);var v=arr[Mesh.ARRAY_VERTEX].size();var idx=arr[Mesh.ARRAY_INDEX];verts+=v;tris+=(idx.size() if idx else v)/3
			var mat=n.get_active_material(s)
			if mat is BaseMaterial3D and mat.albedo_texture:textures[mat.albedo_texture.resource_path]=mat.albedo_texture
		if not meshes.has(m.get_rid()):
			for s in m.get_surface_count():
				unique_verts+=m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size()
				var sd=RenderingServer.mesh_get_surface(m.get_rid(),s)
				mesh_bytes+=sd.get("vertex_data",PackedByteArray()).size()+sd.get("attribute_data",PackedByteArray()).size()+sd.get("index_data",PackedByteArray()).size()
		meshes[m.get_rid()]=true
	var tex_bytes=0
	for k in textures:
		var t:Texture2D=textures[k];var img=t.get_image()
		if img:tex_bytes+=img.get_data().size()
	print("COST %s %s verts=%d tris=%d instances=%d unique_meshes=%d unique_verts=%d textures=%d tex_bytes=%d mesh_bytes=%d total=%d"%[map,tag,verts,tris,instances,meshes.size(),unique_verts,textures.size(),tex_bytes,mesh_bytes,tex_bytes+mesh_bytes])
	quit()
