extends SceneTree
## V108 车车爆 (mode 10): builds the exclusive mountain rally map scenes/maps/rally_track.tscn.
## Point to point, after the concept drawn for the user (2026-11-08): grassland start (fences, crowd later) ->
## river valley S-bends with fords and a bumpy mud shortcut -> three hairpins up the mountain (canyon drop outside) ->
## summit tunnel -> snowy ridge descent -> collapsed road (boost jump) -> lakeside yurt camp finish.
## Everything is generated here: terrain (flat-shaded, vertex coloured), road ribbon, river, lake, tunnel, gap,
## gantries, fences, yurts. Meshes and collision go to res://assets/rally/*.res; the course data the mode needs
## (centre line, widths, checkpoints, section flags, start grid) goes on Gameplay/RallyLine as metadata.
## V111 (the user's playtest): six lanes, no mud shortcut / fords / ice / crosswind; after the tunnel the road climbs the
## snow mountain in two cliff switchbacks, then runs down to the broken road and the finish; three proper yurts.
## Run: godot --headless --path . -s tools/rally_track_v108.gd
const OUT_DIR="res://assets/rally/"
const STEP=2.0          # centre-line sample spacing (units; 4 u = 1 m)
const HALF_W=19.5       # main road half width (V110: six lanes of ~6.2 between the edge lines)
const LANES=6
const ALT_HALF_W=6.5    # mud shortcut half width
const CELL=8.0          # terrain grid
const X0=-640.0;const X1=720.0;const Z0=-760.0;const Z1=580.0   # V111: further north for the snow switchbacks
const Y_SCALE=1.5     # the control-point heights below are scaled by this (a steeper, more dramatic mountain)
const LAKE=Vector3(-360,66,-120);const LAKE_R=Vector2(78,44)
# Section flags per centre-line sample (bit field), read by scripts/rally_mode.gd.
const GAP_LEN=32.0;const KICK_LEN=16.0;const KICK_SLOPE=.227;const LAND_DROP=1.0
const F_WATER=1;const F_TUNNEL=2;const F_ICE=4;const F_WIND=8;const F_GAP=16;const F_ROCKS=32;const F_CLIFF=64
# Control points (x, y, z) in game units, from the concept map (svg * 1.75, centred).
const MAIN=[
	[-520,0,376],[-440,0,376],[-330,0,376],[-210,0,376],[-130,1,346],[-88,2,306],[-112,3,252],[-150,3,214],[-182,4,168],
	[-160,5,128],[-112,6,92],[-40,8,64],[100,14,61],[250,22,61],[385,28,61],[438,32,42],[456,36,0],[438,40,-42],[385,44,-61],
	[260,52,-61],[140,60,-61],[88,63,-80],[68,67,-122],[88,71,-164],[140,74,-184],[260,82,-184],[385,90,-184],[438,94,-206],
	[456,98,-255],[438,102,-304],[385,106,-327],[350,110,-327],[227,112,-327],
	# V111 (the user's route): out of the tunnel up the snow mountain, two cliff switchbacks, down to the broken road
	# and on to the finish. Leg A west, hairpin A, leg B east, hairpin B, leg C west over the top and down.
	[180,113,-331],[132,114.5,-346],[95,116,-372],[50,118.5,-392],[-20,122,-394],[-75,125,-396],
	[-112,126.5,-404],[-130,127.5,-428],[-112,128.5,-452],
	[-75,130,-462],[-10,134,-462],[60,138.5,-462],[110,141,-462],
	[147,142.5,-470],[168,143.5,-495],[147,144.5,-520],
	[110,145.5,-528],[40,142,-530],[-40,136.5,-531],[-120,131,-531],[-200,125,-530],[-262,120.5,-529],[-330,115,-528],
	[-400,109,-524],[-460,103,-510],[-510,96,-480],[-534,89,-430],[-540,82,-375],[-532,75,-320],[-510,68,-280],
	[-482,61,-250],[-462,54,-222],[-456,49,-196],[-456,47.5,-160],[-456,47,-118]]
# V111: no mud shortcut (the user had it removed).
const ALT=[]
# River: V111 off the course - down the canyon floor east of the hairpins, background only (the user's call).
const RIVER=[[586,0,-560],[580,0,-420],[576,0,-250],[574,0,-60],[570,0,120],[556,0,280],[520,0,420],[470,0,560]]
var noise:=FastNoiseLite.new()
var line:=[]     # main centre line: Vector3 samples every STEP
var alt:=[]      # shortcut samples
var dist:=[]     # distance along the main line per sample
var flags:=PackedByteArray()
var river:=[]    # river samples (y = water level after levelling)
var bucket:={}   # terrain helper: road samples by 24-unit cell -> [pos, half width, is_main, index]
var coarse:=[]   # natural-height grid (IDW of the road heights) for N()
var gap_from:=0.0;var gap_to:=0.0;var tunnel_from:=0.0;var tunnel_to:=0.0;var start_d:=0.0;var finish_d:=0.0
var map_root:Node3D

func _initialize():
	noise.seed=108;noise.frequency=.012;noise.fractal_octaves=3
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	line=resample(spline(MAIN));alt=resample(spline(ALT)) if ALT.size()>1 else []
	dist=[0.0]
	for i in range(1,line.size()):dist.append(dist[-1]+flat(line[i]-line[i-1]))
	shape_course()
	river=resample(spline(RIVER),4.0)
	build_buckets();build_coarse();level_river()   # V111: no fords (the river no longer meets the road)
	map_root=Node3D.new();map_root.name="rally_track"
	for n in ["Architecture","Furniture","Dressing","Lighting","Gameplay"]:
		var c=Node3D.new();c.name=n;map_root.add_child(c)
	map_root.set_meta("half_size",Vector2(60,60));map_root.set_meta("theme","rally")
	terrain();road(line,HALF_W,"Road",true);water();tunnel();gap_walls();gantries();fences();camp();far_peaks();scree();crew_tents();checkpoint_flags();guardrails()
	lighting();gameplay()
	own(map_root,map_root)
	var pack=PackedScene.new();assert(pack.pack(map_root)==OK)
	assert(ResourceSaver.save(pack,"res://scenes/maps/rally_track.tscn")==OK)
	print("LAKE_CHECK natural=%.1f height=%.1f river0=%.1f"%[natural(LAKE.x,LAKE.z),height(LAKE.x,LAKE.z),river[0].y])
	print("RALLY_TRACK length=%.0f samples=%d alt=%d start=%.0f finish=%.0f gap=%.0f..%.0f tunnel=%.0f..%.0f"%[dist[-1],line.size(),alt.size(),start_d,finish_d,gap_from,gap_to,tunnel_from,tunnel_to])
	quit()

func flat(v:Vector3)->float:return Vector2(v.x,v.z).length()
func v3(a)->Vector3:return Vector3(float(a[0]),float(a[1])*Y_SCALE,float(a[2]))
func spline(points:Array)->Array:
	## Centripetal-ish Catmull-Rom through the control points, densely sampled.
	var p=points.map(v3);var out=[]
	for i in p.size()-1:
		var a=p[maxi(i-1,0)];var b=p[i];var c=p[i+1];var d=p[mini(i+2,p.size()-1)]
		var n=maxi(4,int(flat(c-b)/1.0))
		for k in n:
			var t=float(k)/n;var t2=t*t;var t3=t2*t
			out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t2+(-a+3*b-3*c+d)*t3))
	out.append(p[-1]);return out
func resample(dense:Array,step:float=STEP)->Array:
	var out=[dense[0]];var carry=0.0
	for i in range(1,dense.size()):
		var a:Vector3=dense[i-1];var b:Vector3=dense[i];var seg=flat(b-a)
		if seg<.0001:continue
		var at=step-carry
		while at<=seg:
			out.append(a.lerp(b,at/seg));at+=step
		carry=seg-(at-step)
	if flat(out[-1]-dense[-1])>step*.3:out.append(dense[-1])
	return out
func index_at(d:float)->int:
	var lo=0;var hi=dist.size()-1
	while hi-lo>1:
		var mid=(lo+hi)/2
		if dist[mid]<d:lo=mid
		else:hi=mid
	return lo
func nearest_d(x:float,z:float)->float:
	var best=INF;var bd=0.0
	for i in line.size():
		var dd=Vector2(line[i].x-x,line[i].z-z).length_squared()
		if dd<best:best=dd;bd=dist[i]
	return bd
func dir_at(pts:Array,i:int)->Vector3:
	var a:Vector3=pts[maxi(i-1,0)];var b:Vector3=pts[mini(i+1,pts.size()-1)];var d=Vector3(b.x-a.x,0,b.z-a.z)
	return d.normalized() if d.length()>.001 else Vector3.FORWARD
func right_of(d:Vector3)->Vector3:return Vector3(-d.z,0,d.x)

func shape_course():
	## Smooth the heights, then the set pieces: section flags, the collapsed-road gap (kicker, hole, lower landing).
	for pass_i in 6:
		var ys=line.map(func(q):return q.y)
		for i in range(1,line.size()-1):line[i].y=(ys[i-1]+ys[i]*2+ys[i+1])/4.0
	flags.resize(line.size());flags.fill(0)
	start_d=nearest_d(-440,376);finish_d=nearest_d(-456,-196)
	tunnel_from=nearest_d(352,-327);tunnel_to=nearest_d(225,-327)
	gap_from=nearest_d(-262,-529);gap_to=gap_from+GAP_LEN   # V111: on the way down from the snow switchbacks
	# The jump: a 16-unit kicker bending the road from its own grade up to a lip slope of KICK_SLOPE, a GAP_LEN hole,
	# the far side LAND_DROP under the lip. A car leaves when its rear clears the lip (centre ~5 past it) and its
	# nose reaches the far wall ~10 before its centre does, so it flies D = GAP_LEN-10 before it must be over the
	# far edge. Gravity 30: at 32 u/s it is ~2 under the edge (hits the wall, falls); boosted (46) ~2.4 over it.
	var base=line.map(func(q):return q.y);var k0=index_at(gap_from-KICK_LEN)
	var s0=(base[k0]-base[k0-2])/maxf(dist[k0]-dist[k0-2],.1);var y0=base[k0]
	var lip_y=y0+KICK_LEN*(s0+KICK_SLOPE)/2.0;var land_off=(lip_y-LAND_DROP)-base[index_at(gap_to)]
	# V111: no ice or crosswind any more (the user's call); the rockfall stays on the second hairpin.
	var rock_a=nearest_d(110,-61);var rock_b=nearest_d(140,-184)   # the second hairpin, under the scree slope
	for i in line.size():
		var d=dist[i];var f=0
		if d>=tunnel_from and d<=tunnel_to:f|=F_TUNNEL
		if d>=rock_a and d<=rock_b:f|=F_ROCKS
		if d>=gap_from and d<=gap_to:f|=F_GAP
		flags[i]=f
		if d>gap_from-KICK_LEN and d<=gap_from:
			var x=d-(gap_from-KICK_LEN);line[i].y=y0+s0*x+(KICK_SLOPE-s0)*x*x/(2.0*KICK_LEN)
		elif d>=gap_to and d<gap_to+60:line[i].y=base[i]+land_off*(1.0-smoothstep(gap_to,gap_to+60,d))

func build_buckets():
	bucket.clear()
	for i in line.size():_bucket_add(line[i],HALF_W,true,i)
	for i in alt.size():_bucket_add(alt[i],ALT_HALF_W,false,i)
func _bucket_add(q:Vector3,hw:float,main:bool,i:int):
	var key=Vector2i(floori(q.x/24.0),floori(q.z/24.0))
	if not bucket.has(key):bucket[key]=[]
	bucket[key].append([q,hw,main,i])
func nearest_road(x:float,z:float,reach:int=2)->Array:
	## [distance, road sample, half width, is_main, index] of the closest road sample within reach cells.
	var best=[INF,Vector3.ZERO,0.0,true,-1];var cx=floori(x/24.0);var cz=floori(z/24.0)
	for ix in range(cx-reach,cx+reach+1):
		for iz in range(cz-reach,cz+reach+1):
			for e in bucket.get(Vector2i(ix,iz),[]):
				var d=Vector2(e[0].x-x,e[0].z-z).length()
				if d<best[0]:best=[d,e[0],e[1],e[2],e[3]]
	return best
func build_coarse():
	var pts=[]
	for i in range(0,line.size(),6):pts.append(line[i])
	for i in range(0,alt.size(),6):pts.append(alt[i])
	coarse=[]
	for iz in int((Z1-Z0)/32.0)+2:
		var row=[]
		for ix in int((X1-X0)/32.0)+2:
			var x=X0+ix*32.0;var z=Z0+iz*32.0;var sw=0.0;var sh=0.0
			for q in pts:
				var w=1.0/pow(Vector2(q.x-x,q.z-z).length_squared()+400.0,1.5)
				sw+=w;sh+=w*q.y
			row.append(sh/sw)
		coarse.append(row)
func idw(x:float,z:float)->float:
	var fx=clampf((x-X0)/32.0,0,coarse[0].size()-1.001);var fz=clampf((z-Z0)/32.0,0,coarse.size()-1.001)
	var ix=int(fx);var iz=int(fz);var tx=fx-ix;var tz=fz-iz
	return lerpf(lerpf(coarse[iz][ix],coarse[iz][ix+1],tx),lerpf(coarse[iz+1][ix],coarse[iz+1][ix+1],tx),tz)
func natural(x:float,z:float)->float:
	var h=idw(x,z)+noise.get_noise_2d(x,z)*7.0
	if x>470:h-=minf((x-470)*1.3,110)                          # canyon east of the hairpins
	if x>600:h+=(x-600)*2.2                                     # its far wall
	# V111: snow peaks north of the top switchback leg (the wall on its uphill side)
	if z<-562:h+=minf(pow((-562-z)/10.0,1.5)*4.0,170.0)
	if x<-520:h+=(-520-x)*1.1
	if z>440:h+=(z-440)*.9
	var t=Vector2(x-288,z+327).length()
	if t<130:h+=95.0*pow(1.0-t/130.0,1.5)                         # the summit the tunnel goes through
	# V111: rock walls on the outside of the two switchback hairpins, and a drop south of the first leg
	var pb=Vector2(x-292,z+505).length()
	if pb<150:h+=130.0*pow(1.0-pb/150.0,1.2)
	var pa=Vector2(x+205,z+430).length()
	if pa<80:h+=70.0*pow(1.0-pa/80.0,1.2)
	if x<170 and x>-420 and z>-372 and z<-250:h-=48.0*clampf(1.0-absf(z+300.0)/72.0,0,1)*clampf((170.0-x)/60.0,0,1)*clampf((x+420.0)/80.0,0,1)
	var gcen:Vector3=line[index_at(gap_from+GAP_LEN*.5)]
	var g=Vector2(x-gcen.x,z-gcen.z).length()
	if g<60:h=lerpf(h,line[index_at(gap_from)].y-34.0,pow(1.0-g/60.0,.6))   # ravine under the broken road
	var l=Vector2((x-LAKE.x)/LAKE_R.x,(z-LAKE.z)/LAKE_R.y).length()
	if l<1.6:h=lerpf(LAKE.y-5.0+l*3.0,h,smoothstep(.9,1.6,l))
	return h
var river_bucket:={}
func river_info(x:float,z:float)->Array:
	## [distance to the river's centre, water level there] (bucketed; far from the river: INF).
	if river_bucket.is_empty():
		for q in river:
			var key=Vector2i(floori(q.x/32.0),floori(q.z/32.0))
			if not river_bucket.has(key):river_bucket[key]=[]
			river_bucket[key].append(q)
	var best=INF;var y=0.0;var cx=floori(x/32.0);var cz=floori(z/32.0)
	for ix in range(cx-1,cx+2):
		for iz in range(cz-1,cz+2):
			for q in river_bucket.get(Vector2i(ix,iz),[]):
				var d=Vector2(q.x-x,q.z-z).length_squared()
				if d<best:best=d;y=q.y
	return [sqrt(best),y]
func level_river():
	## Water level: the land there, a little down, and never rising downstream (it starts at the lake).
	river_bucket.clear()
	for i in river.size():river[i].y=natural(river[i].x,river[i].z)-1.2
	for i in range(1,river.size()):river[i].y=minf(river[i].y,river[i-1].y)
	for pass_i in 4:
		for i in range(1,river.size()-1):river[i].y=minf(river[i].y,(river[i-1].y+river[i+1].y)*.5)
	river_bucket.clear()
func ford_dips():
	## Where the road meets the river, dip it so the water runs 0.5 deep over the tarmac (a ford).
	for pts in [line,alt]:
		var main=pts==line
		for i in pts.size():
			var r=river_info(pts[i].x,pts[i].z)
			if r[0]<34:
				var w=1.0-smoothstep(9.0,34.0,r[0])
				pts[i].y=lerpf(pts[i].y,r[1]-.5,w)
				if main and r[0]<14:flags[i]|=F_WATER
	build_buckets()

func height(x:float,z:float)->float:
	var r=nearest_road(x,z)
	var n=natural(x,z)
	var rv=river_info(x,z)
	if rv[0]<16:n=minf(n,rv[1]-2.2*(1.0-rv[0]/16.0)-.3)       # the river bed
	if r[0]==INF:return n
	var d=r[0];var hw=r[2];var ry=r[1].y
	if r[3] and r[4]>=0 and flags[r[4]]&F_GAP:return minf(n,ry-30.0)   # no ground under the hole: sheer walls at both ends
	# V110: level to 6 past the road edge, so the 8-unit grid can't ramp up inside the road (a hairpin's inside)
	if d<hw+6.0:return ry-.35
	var bank=6.0 if absf(n-ry)>4.0 else 14.0
	return lerpf(ry-.35,n,smoothstep(hw+6.0,hw+6.0+bank,d))

# ---------------------------------------------------------------- meshes
var shared_material:StandardMaterial3D
func vc_material()->StandardMaterial3D:
	## Flat vertex colours, both sides drawn (the generated faces don't all wind the same way).
	if shared_material==null:
		shared_material=StandardMaterial3D.new();shared_material.vertex_color_use_as_albedo=true;shared_material.vertex_color_is_srgb=true;shared_material.roughness=.92
		shared_material.cull_mode=BaseMaterial3D.CULL_DISABLED
		assert(ResourceSaver.save(shared_material,OUT_DIR+"ground_material.tres")==OK);shared_material.take_over_path(OUT_DIR+"ground_material.tres")
	return shared_material
func save_mesh(st:SurfaceTool,key:String)->Mesh:
	var mesh=st.commit();var path=OUT_DIR+key+".res";assert(ResourceSaver.save(mesh,path)==OK);mesh.take_over_path(path);return mesh
func add_body(parent:Node,name:String,mesh:Mesh,solid:bool,mat:Material=null,shape_key:="")->Node3D:
	var mi=MeshInstance3D.new();mi.name=name;mi.mesh=mesh;mi.material_override=mat if mat else vc_material()
	if not solid:
		parent.add_child(mi);return mi
	var body=StaticBody3D.new();body.name=name+"Body";parent.add_child(body);body.add_child(mi)
	var cs=CollisionShape3D.new();cs.name="Shape";var shape:ConcavePolygonShape3D=mesh.create_trimesh_shape();shape.backface_collision=true   # generated faces wind either way
	if shape_key=="":shape_key=name.to_lower()+"_shape"
	var path=OUT_DIR+shape_key+".res";assert(ResourceSaver.save(shape,path)==OK);shape.take_over_path(path)
	cs.shape=shape;body.add_child(cs);return body
func tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color):
	## Ground-facing triangle: normal turned up.
	var n=(b-a).cross(c-a).normalized()
	if n.y<0:
		var t=b;b=c;c=t;n=-n
	st.set_color(col);st.set_normal(n);st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)
func tri_raw(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color):
	## Keeps the winding given (walls, tunnel insides); a mostly flat face still gets an upward normal.
	var n=(b-a).cross(c-a).normalized()
	if n.y<-.3:n=-n
	st.set_color(col);st.set_normal(n);st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)
func quad(st,a,b,c,d,col):tri_raw(st,a,b,c,col);tri_raw(st,a,c,d,col)
func quad_up(st,a,b,c,d,col):tri(st,a,b,c,col);tri(st,a,c,d,col)   # road surfaces: always lit from above
func ground_color(c:Vector3,n:Vector3)->Color:
	var j=noise.get_noise_2d(c.x*3.1,c.z*3.1)*.06
	var snow_line=150.0+noise.get_noise_2d(c.x*.7,c.z*.7)*16.0
	if n.y<.6 and c.y>100:return Color(.46+j,.46+j,.48+j)                  # V111: bare rock on the steep snow-mountain faces (cliffs)
	if c.y>snow_line or (c.z<-360 and c.y>120):return Color(.93+j,.95+j,.97+j)
	if n.y<.72:return Color(.50+j,.47+j,.43+j)                       # rock faces
	var r=nearest_road(c.x,c.z,1)
	if r[0]<r[2]+4.5:return Color(.62+j,.53+j,.38+j)                 # gravel shoulder
	var rv=river_info(c.x,c.z)
	if rv[0]<15:return Color(.66+j,.62+j,.52+j)                      # river gravel
	if c.y>105:return Color(.55+j,.62+j,.40+j)                         # alpine grass
	return Color(.47+j,.62+j,.30+j)                                   # meadow
func terrain():
	var nx=int((X1-X0)/CELL);var nz=int((Z1-Z0)/CELL);var h=[]
	for iz in nz+1:
		var row=PackedFloat32Array();row.resize(nx+1)
		for ix in nx+1:row[ix]=height(X0+ix*CELL,Z0+iz*CELL)
		h.append(row)
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz:
		for ix in nx:
			var a=Vector3(X0+ix*CELL,h[iz][ix],Z0+iz*CELL);var b=Vector3(a.x+CELL,h[iz][ix+1],a.z)
			var c=Vector3(a.x,h[iz+1][ix],a.z+CELL);var d=Vector3(a.x+CELL,h[iz+1][ix+1],a.z+CELL)
			var flip=(ix+iz)%2==0
			for t in ([[a,c,b],[b,c,d]] if flip else [[a,c,d],[a,d,b]]):
				var cen=(t[0]+t[1]+t[2])/3.0;var n=(t[1]-t[0]).cross(t[2]-t[0]).normalized()
				if n.y<0:n=-n
				tri(st,t[0],t[1],t[2],ground_color(cen,n))
	add_body(map_root.get_node("Architecture"),"Terrain",save_mesh(st,"terrain"),true,null,"terrain_shape")
func road(pts:Array,hw:float,key:String,main:bool):
	## Tarmac ribbon (or a rutted mud track) with edge lines and a dashed centre line; skips the gap.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines=SurfaceTool.new();lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tar=Color(.25,.25,.27) if main else Color(.42,.31,.20);var paint=Color(.93,.92,.86);var yellow=Color(.95,.78,.25)
	for i in pts.size()-1:
		if main and (flags[i]&F_GAP or flags[i+1]&F_GAP):continue
		var a:Vector3=pts[i];var b:Vector3=pts[i+1];var ra=right_of(dir_at(pts,i));var rb=right_of(dir_at(pts,i+1))
		var bump_a=0.0;var bump_b=0.0
		if not main:   # ruts and humps: hard on cars driven fast
			bump_a=sin(i*.9)*.35+sin(i*.37)*.25;bump_b=sin((i+1)*.9)*.35+sin((i+1)*.37)*.25
		var la=a+Vector3.UP*bump_a;var lb=b+Vector3.UP*bump_b
		var col=tar.lerp(Color(.30,.23,.16),.5) if (not main and i%3==0) else tar
		quad_up(st,la-ra*hw,lb-rb*hw,lb+rb*hw,la+ra*hw,col)
		# kerb / verge drop so the edge reads
		quad_up(st,la+ra*hw,lb+rb*hw,lb+rb*(hw+.8)+Vector3.DOWN*.4,la+ra*(hw+.8)+Vector3.DOWN*.4,tar*.8)
		quad_up(st,la-ra*(hw+.8)+Vector3.DOWN*.4,lb-rb*(hw+.8)+Vector3.DOWN*.4,lb-rb*hw,la-ra*hw,tar*.8)
		if main:
			var up=Vector3.UP*.04
			for s in [-1.0,1.0]:
				var o=hw-1.0
				quad_up(lines,la+ra*s*o+up,lb+rb*s*o+up,lb+rb*s*(o-.45)+up,la+ra*s*(o-.45)+up,paint)
			# V110: five dashed lane lines (six lanes)
			if i%6<3:
				for k in range(1,LANES):
					var x=lane_edge(k)
					quad_up(lines,la+ra*(x-.18)+up,lb+rb*(x-.18)+up,lb+rb*(x+.18)+up,la+ra*(x+.18)+up,paint)
	add_body(map_root.get_node("Architecture"),key,save_mesh(st,key.to_lower()),true,null,key.to_lower()+"_shape")
	if main:add_body(map_root.get_node("Dressing"),"RoadPaint",save_mesh(lines,"road_paint"),false)
func ribbon(pts:Array,hw:float,st:SurfaceTool,col:Color,lift:float):
	for i in pts.size()-1:
		var a:Vector3=pts[i]+Vector3.UP*lift;var b:Vector3=pts[i+1]+Vector3.UP*lift;var ra=right_of(dir_at(pts,i));var rb=right_of(dir_at(pts,i+1))
		quad(st,a-ra*hw,b-rb*hw,b+rb*hw,a+ra*hw,col)
func water():
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ribbon(river,10.0,st,Color(.36,.62,.80),0.0)
	var n=40
	for k in n:
		var a=TAU*k/n;var b=TAU*(k+1)/n
		tri(st,Vector3(LAKE.x,LAKE.y,LAKE.z),Vector3(LAKE.x+cos(a)*LAKE_R.x*1.08,LAKE.y,LAKE.z+sin(a)*LAKE_R.y*1.08),Vector3(LAKE.x+cos(b)*LAKE_R.x*1.08,LAKE.y,LAKE.z+sin(b)*LAKE_R.y*1.08),Color(.30,.58,.80))
	var m=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.albedo_color=Color(1,1,1,.78);m.roughness=.08;m.metallic=.1;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mi=add_body(map_root.get_node("Dressing"),"Water",save_mesh(st,"water"),false,m)
	mi.set_meta("rally_water",true)
func tunnel():
	## A concrete tube over the summit section: walls, flat roof with chamfers, portal frames; dark inside.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall=Color(.52,.52,.50);var roof=Color(.38,.38,.37);var w=HALF_W+1.5;var H=13.0
	var i0=index_at(tunnel_from);var i1=index_at(tunnel_to)
	var prof=[Vector2(-w,-.4),Vector2(-w,H-2.5),Vector2(-w+2.5,H),Vector2(w-2.5,H),Vector2(w,H-2.5),Vector2(w,-.4)]
	for i in range(i0,i1):
		var a:Vector3=line[i];var b:Vector3=line[i+1];var ra=right_of(dir_at(line,i));var rb=right_of(dir_at(line,i+1))
		for k in prof.size()-1:
			var p0=prof[k];var p1=prof[k+1]
			var c=wall if k in [0,4] else roof
			# inside faces (towards the road) and an outer skin
			quad(st,a+ra*p0.x+Vector3.UP*p0.y,a+ra*p1.x+Vector3.UP*p1.y,b+rb*p1.x+Vector3.UP*p1.y,b+rb*p0.x+Vector3.UP*p0.y,c)
			quad(st,b+rb*p0.x*1.12+Vector3.UP*(p0.y+1.2),b+rb*p1.x*1.12+Vector3.UP*(p1.y+1.2),a+ra*p1.x*1.12+Vector3.UP*(p1.y+1.2),a+ra*p0.x*1.12+Vector3.UP*(p0.y+1.2),Color(.45,.42,.38))
	for e in [i0,i1]:   # portals
		var q:Vector3=line[e];var r=right_of(dir_at(line,e));var fwd=dir_at(line,e)
		for s in [-1.0,1.0]:
			var base=q+r*s*(w+.9)
			quad(st,base-fwd*1.2+Vector3.DOWN*.5,base-fwd*1.2+Vector3.UP*(H+2),base+fwd*1.2+Vector3.UP*(H+2),base+fwd*1.2+Vector3.DOWN*.5,Color(.70,.68,.62))
			quad(st,base+fwd*1.2+Vector3.DOWN*.5,base+fwd*1.2+Vector3.UP*(H+2),base-fwd*1.2+Vector3.UP*(H+2),base-fwd*1.2+Vector3.DOWN*.5,Color(.70,.68,.62))
		var top=q+Vector3.UP*(H+.4)
		quad(st,top-r*(w+2)-fwd*1.3,top+r*(w+2)-fwd*1.3,top+r*(w+2)+fwd*1.3,top-r*(w+2)+fwd*1.3,Color(.72,.70,.64))
		quad(st,top-r*(w+2)-fwd*1.3+Vector3.UP*2.4,top-r*(w+2)+fwd*1.3+Vector3.UP*2.4,top+r*(w+2)+fwd*1.3+Vector3.UP*2.4,top+r*(w+2)-fwd*1.3+Vector3.UP*2.4,Color(.72,.70,.64))
		quad(st,top-r*(w+2)-fwd*1.3,top-r*(w+2)-fwd*1.3+Vector3.UP*2.4,top+r*(w+2)-fwd*1.3+Vector3.UP*2.4,top+r*(w+2)-fwd*1.3,Color(.66,.64,.58))
		quad(st,top+r*(w+2)+fwd*1.3,top+r*(w+2)+fwd*1.3+Vector3.UP*2.4,top-r*(w+2)+fwd*1.3+Vector3.UP*2.4,top-r*(w+2)+fwd*1.3,Color(.66,.64,.58))
	var m=vc_material();m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var body=add_body(map_root.get_node("Architecture"),"Tunnel",save_mesh(st,"tunnel"),true,m,"tunnel_shape")
	body.set_meta("rally_tunnel",true)
func gap_walls():
	## The broken road: jagged concrete ends and a few fallen slabs below.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [gap_from,gap_to]:
		var i=index_at(d);var q:Vector3=line[i];var r=right_of(dir_at(line,i));var f=dir_at(line,i)*(1.0 if d==gap_from else -1.0)
		var n=8
		for k in n:
			var s0=-HALF_W+2*HALF_W*k/n;var s1=-HALF_W+2*HALF_W*(k+1)/n
			var j0=sin(k*2.3)*.8;var j1=sin((k+1)*2.3)*.8
			var top0=q+r*s0+f*j0;var top1=q+r*s1+f*j1
			quad(st,top0,top0+Vector3.DOWN*14,top1+Vector3.DOWN*14,top1,Color(.58,.56,.52))
	for k in 5:
		var q:Vector3=line[index_at(gap_from+5+k*4)]+Vector3(sin(k*1.7)*7,-30+k*.6,cos(k*2.1)*3)
		var r=Vector3(cos(k),0,sin(k))*4;var u=Vector3(0,1.2,0);var f=Vector3(-sin(k),.3,cos(k))*6
		for face in [[q,q+r,q+r+f,q+f],[q+u,q+f+u,q+r+f+u,q+r+u]]:quad(st,face[0],face[1],face[2],face[3],Color(.55,.53,.50))
	var m=vc_material();m.cull_mode=BaseMaterial3D.CULL_DISABLED
	add_body(map_root.get_node("Architecture"),"BrokenRoad",save_mesh(st,"broken_road"),true,m,"broken_road_shape")
func box_at(st:SurfaceTool,c:Vector3,size:Vector3,yaw:float,col:Color):
	var b=Basis(Vector3.UP,yaw);var h=size*.5
	var p=[]
	for sx in [-1,1]:
		for sy in [-1,1]:
			for sz in [-1,1]:p.append(c+b*Vector3(sx*h.x,sy*h.y,sz*h.z))
	for f in [[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]:quad(st,p[f[0]],p[f[1]],p[f[2]],p[f[3]],col)
func gantries():
	## Start and finish gantries: two posts and a chequered banner across the road.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [start_d,finish_d]:
		var i=index_at(d);var q:Vector3=line[i];var r=right_of(dir_at(line,i));var yaw=atan2(-dir_at(line,i).x,-dir_at(line,i).z)
		for s in [-1.0,1.0]:box_at(st,q+r*s*(HALF_W+2.5)+Vector3.UP*6,Vector3(1.4,12,1.4),yaw,Color(.85,.30,.22))
		for k in 16:
			var x=-HALF_W-2.5+(2*HALF_W+5)*(k+.5)/16.0
			for row in 2:box_at(st,q+r*x+Vector3.UP*(11.2+row*1.4),Vector3(.5,1.4,(2*HALF_W+5)/16.0),yaw+PI/2,Color(.1,.1,.1) if (k+row)%2==0 else Color(.96,.96,.94))
		# chequered line on the road
		for k in 24:
			var x=-HALF_W+2*HALF_W*(k+.5)/24.0
			for row in 2:box_at(st,q+r*x+dir_at(line,i)*(row-.5)*1.0+Vector3.UP*.03,Vector3(1.0,.04,2*HALF_W/24.0),yaw+PI/2,Color(.08,.08,.08) if (k+row)%2==0 else Color(.97,.97,.95))
	add_body(map_root.get_node("Dressing"),"Gantries",save_mesh(st,"gantries"),true)
func fences():
	## Fences either side at the start and the finish (the crowd and crew stand behind them, V110).
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for span in [[start_d-70,start_d+90],[finish_d-110,finish_d+40]]:
		var d=span[0]
		while d<span[1]:
			var i=index_at(d);var q:Vector3=line[i];var r=right_of(dir_at(line,i));var f=dir_at(line,i);var yaw=atan2(-f.x,-f.z)
			for s in [-1.0,1.0]:
				var base=q+r*s*(HALF_W+5.0)
				base.y=height(base.x,base.z)
				box_at(st,base+Vector3.UP*1.4,Vector3(.35,2.8,.35),yaw,Color(.80,.78,.72))
				for hgt in [1.2,2.4]:box_at(st,base+Vector3.UP*hgt+f*2.0,Vector3(.18,.18,4.0),yaw,Color(.85,.32,.25) if hgt>2 else Color(.94,.93,.90))
			d+=4.0
	add_body(map_root.get_node("Dressing"),"Fences",save_mesh(st,"fences"),true)
func camp():
	## V113 (the user: no yurts in this map): three crew tents by the lake past the finish, peaked roofs facing the road.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols=[Color(.95,.55,.12),Color(.20,.45,.80),Color(.85,.22,.18)]
	var spots=[Vector2(-394,-232),Vector2(-372,-204),Vector2(-404,-196)]
	for k in spots.size():
		var s:Vector2=spots[k];var c=Vector3(s.x,height(s.x,s.y),s.y)
		var f=Vector3(-456-s.x,0,-205-s.y).normalized();var r=right_of(f)
		peaked_tent(st,c,f,r,cols[k])
		box_at(st,c+r*-2.5+f*-1.0+Vector3.UP*.8,Vector3(3,1.6,1.2),atan2(-f.x,-f.z),Color(.25,.25,.28))   # tool chest
		for h in 2:box_at(st,c+r*2.8+f*-1.5+Vector3.UP*(.35+h*.7),Vector3(1.9,.65,1.9),atan2(-f.x,-f.z)+h*.4,Color(.08,.08,.09))   # tyres
	add_body(map_root.get_node("Dressing"),"Camp",save_mesh(st,"camp"),true)
func peaked_tent(st:SurfaceTool,c:Vector3,f:Vector3,r:Vector3,col:Color):
	## A crew tent: four white poles, a peaked four-sided roof in two shades, a white valance.
	var yaw=atan2(-f.x,-f.z)
	for px in [-4.0,4.0]:
		for pz in [-3.0,3.0]:box_at(st,c+r*px+f*pz+Vector3.UP*1.9,Vector3(.2,3.8,.2),yaw,Color(.85,.85,.85))
	var top=c+Vector3.UP*6.2;var cs=[c+r*-4.6+f*-3.6,c+r*4.6+f*-3.6,c+r*4.6+f*3.6,c+r*-4.6+f*3.6]
	for k in 4:
		var a:Vector3=cs[k]+Vector3.UP*3.8;var b:Vector3=cs[(k+1)%4]+Vector3.UP*3.8
		tri_raw(st,a,top,b,col if k%2==0 else col.lightened(.25))
		quad(st,a,b,b+Vector3.DOWN*.8,a+Vector3.DOWN*.8,Color(.96,.96,.94))   # valance
func far_peaks():
	## A ring of big low-poly mountains beyond the terrain so the horizon is never flat.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng=RandomNumberGenerator.new();rng.seed=1108
	for k in 26:
		var a=TAU*k/26.0+rng.randf_range(-.08,.08);var R=rng.randf_range(1150,1350)
		var c=Vector3(40+cos(a)*R,-20,10+sin(a)*R*.9);var h=rng.randf_range(260,460);var w=rng.randf_range(230,330)
		var top=c+Vector3(rng.randf_range(-40,40),h,rng.randf_range(-40,40));var n=6
		for j in n:
			var b0=TAU*j/n;var b1=TAU*(j+1)/n
			var p0=c+Vector3(cos(b0),0,sin(b0))*w;var p1=c+Vector3(cos(b1),0,sin(b1))*w
			var mid0=p0.lerp(top,.62);var mid1=p1.lerp(top,.62)
			tri_raw(st,p0,mid0,p1,Color(.46,.50,.52));tri_raw(st,p1,mid0,mid1,Color(.46,.50,.52))
			tri_raw(st,mid0,top,mid1,Color(.94,.96,.98))
	# Ground skirt from the terrain's edge out under the far peaks, so no sky shows below the horizon.
	var n=32;var inner=[];var outer=[]
	for k in n:
		var a=TAU*k/n
		inner.append(Vector3(40+cos(a)*560,-25,10+sin(a)*500));outer.append(Vector3(40+cos(a)*1700,-25,10+sin(a)*1600))
	for k in n:
		var j=(k+1)%n
		quad(st,inner[k],outer[k],outer[j],inner[j],Color(.40,.50,.33))
	for k in range(1,n-1):tri(st,inner[0],inner[k],inner[k+1],Color(.40,.50,.33))
	var m=vc_material();m.cull_mode=BaseMaterial3D.CULL_DISABLED
	add_body(map_root.get_node("Dressing"),"FarPeaks",save_mesh(st,"far_peaks"),false,m)

func lighting():
	var parent=map_root.get_node("Lighting");var env=WorldEnvironment.new();env.name="Environment";env.environment=Environment.new();var e=env.environment;parent.add_child(env)
	e.background_mode=Environment.BG_SKY;var sky=Sky.new();var sm=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color("3d7fd6");sm.sky_horizon_color=Color("bcdcf0");sm.ground_horizon_color=Color("a8b8a0");sm.ground_bottom_color=Color("56614c");sm.sun_angle_max=24
	sky.sky_material=sm;e.sky=sky
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("d6e2ea");e.ambient_light_energy=.55
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY;e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.tonemap_exposure=1.05
	e.ssao_enabled=true;e.ssao_radius=3.0;e.ssao_intensity=1.2
	e.glow_enabled=true;e.glow_intensity=.3;e.glow_bloom=.04;e.glow_hdr_threshold=1.1
	e.fog_enabled=true;e.fog_light_color=Color("c9dbe6");e.fog_density=.00035;e.fog_aerial_perspective=.15;e.fog_sky_affect=.1
	e.adjustment_enabled=true;e.adjustment_saturation=1.08;e.adjustment_contrast=1.05
	var sun=DirectionalLight3D.new();sun.name="Sun";sun.rotation_degrees=Vector3(-50,-30,0);sun.light_color=Color("fff3dc");sun.light_energy=1.1
	sun.shadow_enabled=true;sun.directional_shadow_max_distance=160;parent.add_child(sun)
func gameplay():
	var g=map_root.get_node("Gameplay")
	var rl=Node3D.new();rl.name="RallyLine";g.add_child(rl)
	rl.set_meta("points",PackedVector3Array(line));rl.set_meta("dist",PackedFloat32Array(dist));rl.set_meta("flags",flags)
	rl.set_meta("half_width",HALF_W);rl.set_meta("start_d",start_d);rl.set_meta("finish_d",finish_d);rl.set_meta("gap",Vector2(gap_from,gap_to));rl.set_meta("lip_slope",KICK_SLOPE)
	rl.set_meta("checkpoints",PackedFloat32Array(checkpoint_ds()))
	# Start grid (V110): six abreast, one per lane, behind the start line.
	var centres=PackedFloat32Array()
	for k in LANES:centres.append(lane_centre(k))
	rl.set_meta("lanes",centres)
	for k in 6:
		var d=start_d-12.0;var i=index_at(d);var q:Vector3=line[i];var f=dir_at(line,i);var r=right_of(f)
		var m=Marker3D.new();m.name="RallyGrid%d"%k;g.add_child(m)
		m.position=q+r*lane_centre([2,3,1,4,0,5][k])+Vector3.UP*.2;m.rotation.y=atan2(-f.x,-f.z)
	var fin=Marker3D.new();fin.name="RallyFinish";g.add_child(fin);var fi=index_at(finish_d);fin.position=line[fi];fin.rotation.y=atan2(-dir_at(line,fi).x,-dir_at(line,fi).z)
func checkpoint_ds()->Array:
	## Checkpoints (respawn spots, V111 with flags at the roadside): the start, along the climb, either side of the
	## tunnel, up the switchbacks, the broken road's run-up and landing, the way down to the finish.
	var cps=[start_d+20]
	for q in [[-150,214],[-40,64],[385,61],[385,-61],[140,-184],[385,-184],[385,-327],[180,-331],[-20,-394],[-75,-462],[60,-462],[110,-528],gap_from-330.0,gap_to+40.0,[-534,-430],[-532,-320]]:
		cps.append(q if q is float else nearest_d(q[0],q[1]))
	cps.sort();return cps
func checkpoint_flags():
	## V111: a pair of blue-and-white flags either side of the road at every checkpoint (not the start), so you can
	## see where you will be put back.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cps=checkpoint_ds()
	for k in range(1,cps.size()):
		var i=index_at(cps[k]);var q:Vector3=line[i];var f=dir_at(line,i);var r=right_of(f);var yaw=atan2(-f.x,-f.z)
		for s in [-1.0,1.0]:
			var base=q+r*s*(HALF_W+2.2);base.y=minf(height(base.x,base.z),q.y)
			box_at(st,base+Vector3.UP*4.5,Vector3(.35,9.6,.35),yaw,Color(.92,.92,.95))
			for row in 3:
				for col in 4:
					var c=Color(.18,.42,.92) if (row+col)%2==0 else Color(.96,.97,.99)
					box_at(st,base+Vector3.UP*(8.6-row*.9)+r*s*(.75+col*.9)*-1.0,Vector3(.9,.9,.12),yaw,c)   # faces the oncoming cars
	add_body(map_root.get_node("Dressing"),"CheckpointFlags",save_mesh(st,"checkpoint_flags"),false)
func section(bit:int)->Array:
	## Sample indices of a flagged section, first to last.
	var out=[]
	for i in line.size():
		if flags[i]&bit:out.append(i)
	return out
func scree():
	## V110: a boulder-strewn slope above the rockfall bend (the falling rocks come from here, scripts/rally_traps.gd).
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng=RandomNumberGenerator.new();rng.seed=1100
	var idx=section(F_ROCKS)
	for k in range(0,idx.size(),2):
		var i:int=idx[k];var q:Vector3=line[i];var r=right_of(dir_at(line,i))
		for side in [-1.0,1.0]:
			var p=q+r*side*(HALF_W+rng.randf_range(6,26))
			var y=height(p.x,p.z)
			if y<q.y+3:continue   # only on the uphill side
			var c=Vector3(p.x,y+.5,p.z);var s=rng.randf_range(.8,2.4)
			var v=[]
			for j in 6:v.append(c+Vector3(rng.randf_range(-1,1),rng.randf_range(-.4,1),rng.randf_range(-1,1))*s)
			for tri_i in [[0,1,2],[0,2,3],[0,3,4],[0,4,5],[1,2,5],[2,3,5],[3,4,1]]:tri_raw(st,v[tri_i[0]],v[tri_i[1]],v[tri_i[2]],Color(.48,.45,.42))
	add_body(map_root.get_node("Dressing"),"Scree",save_mesh(st,"scree"),false)
func crew_tents():
	## V110: crew tents, tyre stacks and tool chests behind the fences at the start and the finish.
	## V111: one tent at each end (on the left), with a peaked roof and valance so it reads as a tent.
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [start_d+40.0,finish_d-60.0]:
		var i=index_at(d);var q:Vector3=line[i];var f=dir_at(line,i);var r=right_of(f);var yaw=atan2(-f.x,-f.z)
		for s in [-1.0]:
			var c=q+r*s*(HALF_W+16.0);c.y=height(c.x,c.z)
			peaked_tent(st,c,f,r,Color(.85,.22,.18) if d<finish_d-100 else Color(.20,.45,.80))
			box_at(st,c+r*-2.5+Vector3.UP*.8,Vector3(3,1.6,1.2),yaw,Color(.25,.25,.28))   # tool chest
			for t in 3:
				var tc=c+r*3.0+f*(t*2.4-2.4)
				for h in 3:box_at(st,tc+Vector3.UP*(.35+h*.7),Vector3(1.9,.65,1.9),yaw+h*.4,Color(.08,.08,.09))   # tyre stack
	add_body(map_root.get_node("Dressing"),"CrewTents",save_mesh(st,"crew_tents"),true)
func guardrails():
	## V113 (the user: no cutting across the switchbacks): a steel guardrail along every road edge that has another
	## stretch of the course close beside it (the inner sides of the snow switchback legs). Solid: a wall 3.2 high.
	var marks=[]
	for s in [-1.0,1.0]:
		var m=PackedByteArray();m.resize(line.size());m.fill(0)
		for i in range(0,line.size()):
			if flags[i]&F_GAP:continue
			var e=line[i]+right_of(dir_at(line,i))*s*(HALF_W+1.6)
			var cx=floori(e.x/24.0);var cz=floori(e.z/24.0);var hit=false
			for ix in range(cx-3,cx+4):
				for iz in range(cz-3,cz+4):
					for b in bucket.get(Vector2i(ix,iz),[]):
						if not b[2] or absf(dist[b[3]]-dist[i])<90.0:continue
						if Vector2(b[0].x-e.x,b[0].z-e.z).length()<HALF_W+45.0:hit=true;break
					if hit:break
				if hit:break
			if hit:m[i]=1
		# close small gaps, drop short bits
		for i in range(1,line.size()-8):
			if m[i]==0 and m[i-1]==1:
				for k in range(1,8):
					if m[i+k]==1:
						for j in range(i,i+k):m[j]=1
						break
		var i0=0
		while i0<line.size():
			if m[i0]==1:
				var i1=i0
				while i1<line.size() and m[i1]==1:i1+=1
				if i1-i0<10:
					for j in range(i0,i1):m[j]=0
				i0=i1
			else:i0+=1
		marks.append(m)
	var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall=SurfaceTool.new();wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel=Color(.72,.74,.76);var post=Color(.45,.46,.48);var runs=0
	for si in 2:
		var s=[-1.0,1.0][si];var m:PackedByteArray=marks[si]
		for i in range(0,line.size()-1):
			if m[i]==0:continue
			var r0=right_of(dir_at(line,i));var a=line[i]+r0*s*(HALF_W+1.6)
			if i%2==0:box_at(st,a+Vector3.UP*.55,Vector3(.22,1.3,.22),atan2(-dir_at(line,i).x,-dir_at(line,i).z),post)
			if m[i+1]==0:continue
			var r1=right_of(dir_at(line,i+1));var b=line[i+1]+r1*s*(HALF_W+1.6)
			for hgt in [.75,1.05]:   # a W-beam: two bands facing the road
				var off=-s*.12
				quad(st,a+r0*off+Vector3.UP*hgt,b+r1*off+Vector3.UP*hgt,b+r1*off+Vector3.UP*(hgt+.28),a+r0*off+Vector3.UP*(hgt+.28),steel)
			quad(st,a+Vector3.UP*1.33,b+Vector3.UP*1.33,b+r1*s*.25+Vector3.UP*1.33,a+r0*s*.25+Vector3.UP*1.33,steel.darkened(.15))
			if i%6==0:box_at(st,a+r0*-s*.2+Vector3.UP*1.0,Vector3(.25,.18,.08),atan2(-dir_at(line,i).x,-dir_at(line,i).z),Color(.95,.25,.15))   # reflector
			quad(wall,a+Vector3.DOWN*.6,b+Vector3.DOWN*.6,b+Vector3.UP*3.2,a+Vector3.UP*3.2,steel)
			runs+=1
	var mesh=save_mesh(st,"guardrails")
	var mi=MeshInstance3D.new();mi.name="Guardrails";mi.mesh=mesh;mi.material_override=vc_material()
	var body=StaticBody3D.new();body.name="GuardrailsBody";map_root.get_node("Dressing").add_child(body);body.add_child(mi)
	var shape:ConcavePolygonShape3D=wall.commit().create_trimesh_shape();shape.backface_collision=true
	assert(ResourceSaver.save(shape,OUT_DIR+"guardrails_shape.res")==OK);shape.take_over_path(OUT_DIR+"guardrails_shape.res")
	var cs=CollisionShape3D.new();cs.name="Shape";cs.shape=shape;body.add_child(cs)
	print("GUARDRAILS %d segments"%runs)
func lane_edge(k:int)->float:return -(HALF_W-1.0)+2.0*(HALF_W-1.0)*k/LANES   # the line between lanes k-1 and k
func lane_centre(k:int)->float:return (lane_edge(k)+lane_edge(k+1))*.5
func own(n:Node,o:Node):
	for c in n.get_children():
		c.owner=o;own(c,o)
