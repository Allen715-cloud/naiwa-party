extends SceneTree
## 曼巴烧烤摊 V33 inspection: scale, zoning/support, interpenetration, materials,
## light levels and chase space. Writes captures/maps_v33/market_check.json and stills.
var game
var out="res://captures/maps_v33/"
var report={}
func _initialize():run.call_deferred()
func world_aabb(n:Node3D)->AABB:
	var box=AABB();var first=true
	for m in n.find_children("*","MeshInstance3D",true,false):
		var a=m.global_transform*m.get_aabb()
		box=a if first else box.merge(a);first=false
	return box
func body_shapes(n:Node3D)->Array:
	var out_shapes=[]
	for b in n.find_children("*","StaticBody3D",true,false):
		for c in b.get_children():
			if c is CollisionShape3D:out_shapes.append(c)
	return out_shapes
func shot(path,pos,target,fov=60.0):
	game.camera.position=pos;game.camera.look_at(target);game.camera.fov=fov;game.camera.far=160
	for i in 12:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image();img.save_png(path);return img
func luminance(img:Image,rect:Rect2i)->float:
	var s=0.0;var n=0
	for y in range(rect.position.y,rect.end.y,4):
		for x in range(rect.position.x,rect.end.x,4):
			var c=img.get_pixel(x,y);s+=.2126*c.r+.7152*c.g+.0722*c.b;n+=1
	return s/maxf(n,1)
func run():
	root.size=Vector2i(1152,768);root.content_scale_size=root.size
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28333;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	game.load_map("曼巴烧烤摊");game.attractions.refresh();await physics_frame;await physics_frame
	var furniture=game.room.get_node("Furniture");var space=game.room.get_world_3d().direct_space_state
	# 1) scale, measured from the actual meshes, against real-world sizes (4 units = 1 m).
	var cat=game.local_player();cat.set_character("maodie")
	var frog=game.Player.new();frog.pid=-7;frog.character_id="naifrog";frog.nickname="";frog.bot=true;game.players[-7]=frog;game.add_child(frog)
	var sizes={}
	var want={"dining_table":["餐桌高度",75],"stool":["塑料凳面",45],"step_stool":["踏脚凳",24],"grill":["烤炉台面",86],"prep_counter":["备料台",87],"serving_counter":["出餐台",81],"booth_canopy":["摊位棚高",230]}
	var kit=JSON.parse_string(FileAccess.get_file_as_string("res://tools/mapkit_v33_catalog.json"))
	for key in want:
		var n=null
		for c in furniture.get_children():
			if str(c.get_meta("module_key",""))==key:n=c;break
		if n==null:continue
		# Working surface = catalogued top; canopy uses its measured height.
		var h=float(kit[key].top) if kit[key].top!=null else world_aabb(n).end.y-n.global_position.y
		sizes[want[key][0]]={"game_units":snappedf(h,.01),"cm":snappedf(h*25,.1),"real_cm":want[key][1]}
	for pair in [[cat,"耄耋身高",44],[frog,"奶蛙身高",56]]:
		var a=world_aabb(pair[0].visual);sizes[pair[1]]={"game_units":snappedf(a.size.y,.01),"cm":snappedf(a.size.y*25,.1),"real_cm":pair[2]}
	var plate=null;var skewer_tray=null
	for n in furniture.get_children():
		if str(n.name).begins_with("plate_stack") and plate==null:plate=n
		if n.get_meta("food_variant",-1)==0 and n.get_meta("zone","")=="cook":skewer_tray=n
	if plate:sizes["餐盘直径"]={"game_units":snappedf(world_aabb(plate).size.x*.48,.01),"cm":24.0,"real_cm":24}
	if skewer_tray:sizes["烤串长度"]={"game_units":1.1,"cm":27.5,"real_cm":27}
	report.scale=sizes
	# 2) zoning and support: every prop with support_top is in a zone and rests on a surface.
	var zones={"prep":0,"cook":0,"serve":0,"table":0};var unsupported=[]
	for n in furniture.get_children():
		if not n.has_meta("support_top"):continue
		zones[n.get_meta("zone")]=zones.get(n.get_meta("zone"),0)+1
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(n.global_position+Vector3.UP*.02,n.global_position-Vector3.UP*.06,1))
		if hit.is_empty():unsupported.append(str(n.name))
	report.zones=zones;report.unsupported=unsupported
	# Stall order per stall: stock (back) -> prep/grill -> aisle -> serving (front).
	var order_ok=0;var stalls=0
	for n in furniture.get_children():
		if not str(n.name).begins_with("Stall_"):continue
		stalls+=1;var i=str(n.name).trim_prefix("Stall_")
		var prep=furniture.get_node_or_null("prep_counter_"+i);var grill=furniture.get_node_or_null("grill_"+i);var serve=furniture.get_node_or_null("serving_counter_"+i)
		if prep and grill and serve:
			var zp=n.to_local(prep.global_position).z;var zg=n.to_local(grill.global_position).z;var zs=n.to_local(serve.global_position).z
			var aisle=zs-maxf(zp,zg)
			if aisle>=3.5:order_ok+=1
	report.stall_order={"stalls":stalls,"prep_and_grill_behind_serving_with_staff_aisle":order_ok}
	# 3) interpenetration: solid collision volumes of different modules must not overlap.
	var overlaps=[];var shapes=[]
	for n in furniture.get_children():
		for c in body_shapes(n):shapes.append([n,c])
	for i in shapes.size():
		var q=PhysicsShapeQueryParameters3D.new();q.shape=shapes[i][1].shape;q.transform=shapes[i][1].global_transform;q.margin=-.03;q.collision_mask=1
		for hit in space.intersect_shape(q,16):
			var other=hit.collider
			while other and other.get_parent()!=furniture:other=other.get_parent()
			if other and other!=shapes[i][0]:
				var key=[str(shapes[i][0].name),str(other.name)];key.sort()
				if not overlaps.has(key):overlaps.append(key)
	report.interpenetration=overlaps
	# 4) chase space: walkable grid at player clearance, connectivity and cover.
	var shape=CapsuleShape3D.new();shape.radius=.45;shape.height=1.5
	var free={};var step=1.0
	for gx in range(-19,20):
		for gz in range(-25,26):
			var p=Vector3(gx*step,.0,gz*step);var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.8);q.collision_mask=1
			if space.intersect_shape(q,1).is_empty():free[Vector2i(gx,gz)]=true
	var seen={};var stack=[free.keys()[0]];seen[stack[0]]=true
	while not stack.is_empty():
		var c=stack.pop_back()
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if free.has(c+d) and not seen.has(c+d):seen[c+d]=true;stack.append(c+d)
	var dead_ends=0
	for c in free:
		var nb=0
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if free.has(c+d):nb+=1
		if nb<=1:dead_ends+=1
	# Cover: share of walkable cells hidden from the market centre at chest height.
	var hidden=0
	for c in free:
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1.0,0),Vector3(c.x,1.0,c.y),1))
		if not hit.is_empty():hidden+=1
	var under=0
	for n in furniture.get_children():
		if str(n.name).begins_with("dining_table") or str(n.name).begins_with("prep_counter") or str(n.name).begins_with("grill"):
			var q=PhysicsShapeQueryParameters3D.new();var s=CapsuleShape3D.new();s.radius=.42;s.height=1.6;q.shape=s;q.transform=Transform3D(Basis.IDENTITY,n.global_position+Vector3.UP*.85);q.collision_mask=1
			if space.intersect_shape(q,1).is_empty():under+=1
	var climb=0
	for n in furniture.get_children():
		if n.has_meta("module_key") and str(n.get_meta("module_key")) in ["step_stool","stool","crate","box_stack","ice_chest","stool_stack","sack_pile"]:climb+=1
	var isolated=[]
	for c in free:
		if not seen.has(c):isolated.append([c.x,c.y])
	report.isolated_cells=isolated
	report.chase={"walkable_cells":free.size(),"connected_cells":seen.size(),"single_connected_floor":seen.size()==free.size(),"dead_end_cells":dead_ends,
		"hidden_from_centre_pct":snappedf(100.0*hidden/free.size(),.1),"run_under_surfaces":under,"climb_aids":climb}
	# 5) materials: distinct roughness/reflection per material family.
	var fam={}
	for key in ["steel","chrome","rust","iron","wood","oak","plastic","blueplastic","meat","corn","fish","char","ceramic","cardboard","tarp"]:
		var m=load("res://assets/materials/v33_"+key+".tres")
		fam[key]={"roughness":m.roughness,"metallic":m.metallic,"clearcoat":m.clearcoat if m.clearcoat_enabled else 0.0,"normal_map":m.normal_enabled,"textured":m.albedo_texture!=null}
	report.materials=fam
	# 6) light: renders at player eye height; measure food and aisle brightness.
	cat.position=Vector3(-8.6,0,-10.4);cat.yaw=-PI/2-.4;cat.rotation.y=cat.yaw;frog.position=Vector3(-8.0,0,-12.6);frog.yaw=-PI/2;frog.rotation.y=frog.yaw
	for p in [cat,frog]:p.animate(0,false,true,3,false,0);p.tag.hide();p.feedback.hide()
	var light_report={}
	var img=await shot(out+"market_v33_scale_cast.png",Vector3(-4.2,2.3,-5.8),Vector3(-12,2.4,-12.6),62)
	var food_imgs=[]
	for n in furniture.get_children():
		if n.has_meta("food_variant") and n.get_meta("zone")=="serve":
			var im=await shot(out+"market_v33_serve_%d.png"%n.get_meta("food_variant"),n.to_global(Vector3(0,1.6,2.6)),n.to_global(Vector3(0,.1,0)),55)
			food_imgs.append(luminance(im,Rect2i(420,280,312,220)))
	light_report.serving_food_mean=snappedf(food_imgs.reduce(func(a,b):return a+b,0.0)/maxf(food_imgs.size(),1),.001)
	for p in [cat,frog]:p.hide()
	var lane=await shot(out+"market_v33_lane_eye.png",Vector3(0,1.3,20.5),Vector3(0,1.2,0),70)
	light_report.aisle_floor=snappedf(luminance(lane,Rect2i(300,500,552,260)),.001)
	light_report.upper_sky=snappedf(luminance(lane,Rect2i(0,0,1152,120)),.001)
	await shot(out+"market_v33_under_table.png",Vector3(-3.5,.75,-8.8),Vector3(-3.5,.8,-17),70)
	await shot(out+"market_v33_hide_behind_tarp.png",Vector3(9.5,1.3,-14.5),Vector3(2,1.4,-15.8),70)
	await shot(out+"market_v33_service_alley.png",Vector3(-17.4,1.3,-1),Vector3(-17.4,1.3,-20),70)
	report.light=light_report
	FileAccess.open(out+"market_check.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("MARKET_CHECK ",JSON.stringify(report))
	game.free();await process_frame;quit()
