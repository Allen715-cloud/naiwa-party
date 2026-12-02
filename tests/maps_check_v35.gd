extends SceneTree
## V35 per-map inspection, same standard for every chase map (the 曼巴烧烤摊 check, generalised):
##  scale vs real sizes, support of props, solid interpenetration, chase space (walkable grid,
##  connectivity, crouch-only passages, run-around islands, dead ends, cover from the centre and
##  from the 123 guardian), climb aids, materials used, and light levels at player eye height.
## 攀登顶峰 gets the tide checks instead: routes, heights vs water, headroom, traps, transfers.
## Run: Godot --path HaqiParty -s res://tests/maps_check_v35.gd [-- --only=曼巴烧烤摊] [-- --no-shots]
var game
var out="res://captures/maps_v35/"
var kit={}
var report={}
const REAL={"dining_table":["餐桌",75],"chair":["椅面",45],"stool":["塑料凳",45],"step_stool":["踏脚凳",24],"coffee_table":["茶几",39],"sofa":["沙发座",50],
	"kitchen_counter":["厨房台面",87],"low_cabinet":["矮柜",87],"computer_desk":["电脑桌",75],"office_chair":["办公椅座",46],"bench":["长凳",35],"serving_counter":["吧台/出餐台",81],
	"grill":["烤炉",86],"prep_counter":["备料台",87],"wash_basin":["洗手台",85],"locker":["储物柜",185],"crate":["木箱",24],"tv":["电视柜+电视",184],"bookcase":["书架",281],
	"armchair":["扶手椅座",54],"ticket_booth":["售票亭",220],"vending_machine":["售货机",180],
	"home_sofa":["布艺沙发座",45],"home_coffee_table":["茶几(家)",42],"home_armchair":["单人沙发座",45],"home_pouf":["脚凳",38],"tea_stool":["茶凳",30],"home_side_table":["边几",58],"home_dining_table":["家用餐桌",75],"home_dining_chair":["餐椅座",46],"sideboard":["餐边柜",88],"shoe_cabinet":["鞋柜",100],"cat_tree":["猫爬架",120],"divider_shelf":["隔断书架",200],"moon_shelf":["博古架顶格",260],"cat_bed":["猫窝",15],"home_parcel":["快递箱",50]}
func _initialize():run.call_deferred()
func world_aabb(n:Node3D)->AABB:
	var box=AABB();var first=true
	for m in n.find_children("*","MeshInstance3D",true,false):
		var a=m.global_transform*m.get_aabb();box=a if first else box.merge(a);first=false
	return box
func top_owner(node,parents:Array):
	var n=node
	while n and not (n.get_parent() in parents):n=n.get_parent()
	return n
func shot(path,pos,target,fov=60.0)->Image:
	game.camera.position=pos;game.camera.look_at(target);game.camera.fov=fov;game.camera.far=160
	for i in 10:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image();img.save_png(path);return img
func luminance(img:Image,rect:Rect2i)->float:
	var s=0.0;var n=0
	for y in range(rect.position.y,rect.end.y,4):
		for x in range(rect.position.x,rect.end.x,4):
			var c=img.get_pixel(x,y);s+=.2126*c.r+.7152*c.g+.0722*c.b;n+=1
	return s/maxf(n,1)
func capsule_clear(space,p:Vector3,h:float,r:float=.47)->bool:
	var q=PhysicsShapeQueryParameters3D.new();var s=CapsuleShape3D.new();s.radius=r;s.height=h;q.shape=s
	q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(h/2+.04));q.collision_mask=1
	return space.intersect_shape(q,1).is_empty()
func interpenetration(space,parents:Array)->Array:
	var overlaps=[]
	for parent in parents:
		for n in parent.get_children():
			for b in n.find_children("*","StaticBody3D",true,false)+([n] if n is StaticBody3D else []):
				for c in b.get_children():
					if not c is CollisionShape3D:continue
					var q=PhysicsShapeQueryParameters3D.new();q.shape=c.shape;q.transform=c.global_transform;q.margin=-.03;q.collision_mask=1
					for hit in space.intersect_shape(q,16):
						var other=top_owner(hit.collider,parents)
						# Ramp slabs deliberately tuck under station decks / ladder towers and carry their domes.
						var pair=str(n.name)+"|"+str(other.name) if other else ""
						var tucked=pair.contains("Ramp") and (pair.contains("Station") or pair.contains("RampDome") or pair.contains("Ladder tower") or pair.contains("island_peak"))
						if other and other!=n and other!=top_owner(b,parents) and not tucked and not (str(other.name).begins_with("launch") or str(n.name).begins_with("launch")):
							var key=[str(n.name),str(other.name)];key.sort()
							if not overlaps.has(key):overlaps.append(key)
	return overlaps
func check_chase(key,space,furniture)->Dictionary:
	var stand={};var crouch={};var hs:Vector2=game.room.get_meta("half_size",Vector2(20,26));var ex=int(hs.x)-1;var ez=int(hs.y)-1
	for gx in range(-ex,ex+1):
		for gz in range(-ez,ez+1):
			var p=Vector3(gx,0,gz)
			if capsule_clear(space,p,2.98):stand[Vector2i(gx,gz)]=true
			elif capsule_clear(space,p,1.95):crouch[Vector2i(gx,gz)]=true
	var free=stand.duplicate();free.merge(crouch)
	var dirs=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
	var seen={};var start=Vector2i(0,ez-3)
	if not free.has(start):start=free.keys()[0]
	var stack=[start];seen[start]=true
	while not stack.is_empty():
		var c=stack.pop_back()
		for d in dirs:
			if free.has(c+d) and not seen.has(c+d):seen[c+d]=true;stack.append(c+d)
	var dead=0
	for c in free:
		var nb=0
		for d in dirs:
			if free.has(c+d):nb+=1
		if nb<=1:dead+=1
	# Run-around islands: blocked clusters not touching the map edge (you can circle them).
	var blocked={}
	for gx in range(-ex,ex+1):
		for gz in range(-ez,ez+1):
			if not free.has(Vector2i(gx,gz)):blocked[Vector2i(gx,gz)]=true
	var done={};var islands=0;var island_sizes=[]
	for b in blocked:
		if done.has(b):continue
		var comp=[b];var edge=false;done[b]=true;var i=0
		while i<comp.size():
			var c=comp[i];i+=1
			if absi(c.x)>=ex or absi(c.y)>=ez:edge=true
			for d in dirs+[Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
				if blocked.has(c+d) and not done.has(c+d):done[c+d]=true;comp.append(c+d)
		if not edge and comp.size()>=2:islands+=1;island_sizes.append(comp.size())
	var hidden=0;var guardian_cover=0;var eye=game.guardian_eye()
	for c in free:
		var target=Vector3(c.x,1.2,c.y)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1.2,0),target,1)).is_empty():hidden+=1
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target,1)).is_empty():guardian_cover+=1
	var under=0;var steps=0
	for n in furniture.get_children():
		var mk=str(n.get_meta("module_key",""))
		if kit.has(mk) and kit[mk].top!=null and float(kit[mk].top)<=1.2 and float(kit[mk].top)>.5:steps+=1
		if mk in ["dining_table","computer_desk","coffee_table","prep_counter","grill","popcorn_cart","home_dining_table"]:
			var below=n.global_position
			if capsule_clear(space,below,1.95) and not capsule_clear(space,below,2.98):under+=1
	var isolated=[]
	for c in free:
		if not seen.has(c):isolated.append([c.x,c.y])
	return {"isolated":isolated,"walkable_cells":free.size(),"crouch_only_cells":crouch.size(),"connected_cells":seen.size(),"single_connected_floor":seen.size()==free.size(),
		"dead_end_cells":dead,"run_around_islands":islands,"hidden_from_centre_pct":snappedf(100.0*hidden/maxf(free.size(),1),.1),
		"hidden_from_guardian_pct":snappedf(100.0*guardian_cover/maxf(free.size(),1),.1),"crouch_under_surfaces":under,"climb_step_ups":steps}
func check_summit(space,gameplay)->Dictionary:
	var routes=[];var headroom_fail=[];var support_fail=[]
	for r in gameplay.get_children():
		if not r.has_meta("tide_route"):continue
		var pts=[]
		for s in r.get_children():pts.append(s.global_position)
		routes.append({"steps":pts.size(),"top":snappedf(pts.back().y,.01),"start":snappedf(pts[0].y,.01)})
		for p in pts:
			# Ramp points sit on a slope (+.08 clears it); sweeper arms are moving parts, not ceilings.
			var q=PhysicsShapeQueryParameters3D.new();var cap=CapsuleShape3D.new();cap.radius=.45;cap.height=2.98;q.shape=cap;q.collision_mask=1
			q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(2.98/2+.08))
			for hit in space.intersect_shape(q,8):
				if str(hit.collider.name)!="Arm":headroom_fail.append(str(r.name)+" "+str(p));break
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.06,p-Vector3.UP*.15,1)).is_empty():support_fail.append(str(r.name)+" "+str(p))
	var traps={"sweepers":game.arena_features.sweepers.size(),"moving_platforms":game.arena_features.movers.size(),"sinking":0,"floating":0}
	for k in game.party.platforms:
		var n=game.party.platforms[k];traps[("sinking" if n.get_meta("platform_kind")=="sink" else "floating")]+=1
	var transfers=0
	for n in game.room.get_node("Furniture").get_children():
		if str(n.name).begins_with("Transfer"):transfers+=1
	return {"tide_routes":routes,"finish_y":game.party.race_finish_y,"headroom_failures":headroom_fail,"unsupported_steps":support_fail,"traps":traps,"transfer_pieces":transfers}
func run():
	var only="";var shots=true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):only=a.substr(7)
		if a=="--no-shots":shots=false
	DirAccess.make_dir_recursive_absolute(out)
	kit=JSON.parse_string(FileAccess.get_file_as_string("res://tools/mapkit_v33_catalog.json"))
	root.size=Vector2i(1152,768);root.content_scale_size=root.size
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28355;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	var actor=game.local_player();actor.hide()
	for name in game.Maps.NAMES:
		if only!="" and name!=only:continue
		game.load_map(name);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed();await physics_frame;await physics_frame
		var key=game.Maps.FILES[game.Maps.NAMES.find(name)]
		var space=game.room.get_world_3d().direct_space_state;var furniture=game.room.get_node("Furniture");var dressing=game.room.get_node("Dressing")
		var r={"modules":furniture.get_child_count()}
		var used={};var scale={}
		for n in furniture.get_children():
			var mk=str(n.get_meta("module_key",""));used[mk]=used.get(mk,0)+1
			if REAL.has(mk) and not scale.has(REAL[mk][0]) and kit.has(mk):
				var h=float(kit[mk].top) if kit[mk].top!=null else world_aabb(n).end.y-n.global_position.y
				h*=n.scale.y;scale[REAL[mk][0]]={"cm":snappedf(h*25,.1),"real_cm":REAL[mk][1]}
		r.scale=scale;r.module_types=used.size()
		var unsupported=[]
		for n in furniture.get_children():
			if n.has_meta("support_top"):
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(n.global_position+Vector3.UP*.02,n.global_position-Vector3.UP*.06,1)).is_empty():unsupported.append(str(n.name))
		r.unsupported=unsupported
		r.interpenetration=interpenetration(space,[furniture,dressing])
		# 123 start line: twelve players stand in a row at RedlightStart; every slot must be clear.
		var start_blocked=[]
		for i in 12:
			var slot=game.room.get_node_or_null("Gameplay/RedlightSpawn%d"%i)
			var sp=slot.global_position if slot else game.room.get_node("Gameplay/RedlightStart").to_global(Vector3((i-5.5)*1.25,0,0))
			if not capsule_clear(space,sp,2.98) or sp.z<game.room.get_meta("half_size",Vector2(20,26)).y-6.5:start_blocked.append(i)
		if key!="climbing_summit":r.start_line_blocked=start_blocked
		if key=="climbing_summit":r.summit=check_summit(space,game.room.get_node("Gameplay"))
		else:r.chase=check_chase(key,space,furniture)
		if shots:
			var start=game.room.get_node("Gameplay/RedlightStart").global_position
			var eye_h=2.3 if key!="climbing_summit" else 2.3
			var img=await shot(out+key+"_lane_eye.png",start+Vector3(0,eye_h,-1),start+Vector3(0,2.0,-14),70)
			r.light={"lane_floor":snappedf(luminance(img,Rect2i(300,520,552,240)),.001),"lane_mid":snappedf(luminance(img,Rect2i(200,250,752,250)),.001)}
		report[key]=r
		print("MAP_CHECK ",key," ",JSON.stringify(r).substr(0,1500))
	var path=out+("check_"+only if only!="" else "check")+".json"
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	game.free();await process_frame;print("MAPS_CHECK_V35_COMPLETE");quit()
