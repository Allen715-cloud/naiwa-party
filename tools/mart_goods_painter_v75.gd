extends Node2D
## V75: paints supermarket goods textures for tools/mart_goods_v75.gd (the V69 shelf strips' sequel).
##   produce / deli / bulk: 1024 x 512 atlases of 8 square tiles (4 x 2), each the top view of one crate of fruit
##   or veg, one deli tray, one bulk bin - replacing the coloured blobs that read as nothing.
##   frozen: a 1024 x 256 strip of 9 frozen-food bags (bottom = shelf), transparent between them, like V69.
## Scale: a tile covers a crate / tray / bin (1 - 1.8 units), so an apple (8 cm = .32 u) is about 60 px across.
var kind="produce"
var font:Font
var rng=RandomNumberGenerator.new()
const T=256
func _draw():
	rng.seed=hash(kind)
	if kind=="frozen":
		var step=1024.0/9
		for i in 9:paint_frozen(step*(i+.5),step,i)
		return
	for i in 8:
		var o=Vector2((i%4)*T,int(i/4)*T)
		call("tile_"+kind,o,i)
# ------------------------------------------------------------------ helpers
func scatter(o:Vector2,count:int,margin:float)->Array:
	## Jittered grid positions inside a tile, sorted top to bottom so lower items overlap like a pile.
	var out=[];var n=int(ceil(sqrt(count)))
	for k in count:
		var gx=k%n;var gy=int(k/n)
		var p=o+Vector2(margin+(gx+.5+rng.randf_range(-.35,.35))*(T-2*margin)/n,margin+(gy+.5+rng.randf_range(-.35,.35))*(T-2*margin)/n)
		out.append(p)
	out.sort_custom(func(a,b):return a.y<b.y)
	return out
func ball(p:Vector2,r:float,c:Color):
	draw_circle(p+Vector2(r*.12,r*.16),r,Color(0,0,0,.35))
	draw_circle(p,r,c.darkened(.18));draw_circle(p-Vector2(r*.08,r*.08),r*.86,c)
	draw_circle(p-Vector2(r*.35,r*.38),r*.28,c.lightened(.45))
func oval(p:Vector2,rx:float,ry:float,angle:float,c:Color,steps:=18)->PackedVector2Array:
	var pts=PackedVector2Array()
	for k in steps:
		var a=TAU*k/steps;pts.append(p+Vector2(cos(a)*rx,sin(a)*ry).rotated(angle))
	draw_colored_polygon(pts,c);return pts
func shaded_oval(p:Vector2,rx:float,ry:float,angle:float,c:Color):
	oval(p+Vector2(2,3),rx,ry,angle,Color(0,0,0,.3));oval(p,rx,ry,angle,c.darkened(.15));oval(p-Vector2(1,1),rx*.85,ry*.8,angle,c)
	oval(p-Vector2(rx*.3,ry*.3).rotated(angle),rx*.3,ry*.22,angle,c.lightened(.4))
func crate(o:Vector2,c:=Color("6b4a2c")):
	draw_rect(Rect2(o,Vector2(T,T)),c)
	for k in 6:draw_line(o+Vector2(0,k*T/6.0),o+Vector2(T,k*T/6.0),c.darkened(.25),3)
func tray(o:Vector2):
	draw_rect(Rect2(o,Vector2(T,T)),Color("aeb4ba"));draw_rect(Rect2(o+Vector2(10,10),Vector2(T-20,T-20)),Color("d7dce0"))
	draw_rect(Rect2(o+Vector2(16,16),Vector2(T-32,T-32)),Color("c4cacf"))
# ------------------------------------------------------------------ fruit and veg (top view of a crate)
func tile_produce(o:Vector2,i:int):
	crate(o)
	match i:
		0:  # apples
			for p in scatter(o,25,18):
				ball(p,rng.randf_range(27,31),Color("c8232c").lerp(Color("e4572e"),rng.randf()*.4))
				draw_line(p-Vector2(0,4),p-Vector2(3,12),Color("4a2d12"),3)
		1:  # oranges
			for p in scatter(o,25,18):
				ball(p,rng.randf_range(27,30),Color("f08a1c"))
				for k in 6:draw_circle(p+Vector2(rng.randf_range(-15,15),rng.randf_range(-15,15)),1.5,Color("c96a10"))
				draw_circle(p+Vector2(3,-2),3,Color("6f8a2a"))
		2:  # bananas: bunches of curved fingers
			for b in 4:
				var base=o+Vector2(20+(b%2)*80+rng.randf_range(-10,10),40+b*55)
				for f in 4:
					var pts=PackedVector2Array()
					for k in 9:
						var t=k/8.0;pts.append(base+Vector2(t*140,-sin(t*PI)*34+f*13))
					draw_polyline(pts,Color("9a7212"),16,true);draw_polyline(pts,Color("f2cf3a"),11,true)
					draw_polyline(PackedVector2Array([pts[2],pts[4],pts[6]]),Color("fbe57a"),3,true)
					draw_circle(pts[0],5,Color("4d3a1a"));draw_circle(pts[8],4,Color("5a7a20"))
		3:  # cabbages
			for p in scatter(o,4,30):
				ball(p,62,Color("8fc25a"))
				for k in 7:
					var a=TAU*k/7+rng.randf()*.3;draw_line(p,p+Vector2(cos(a),sin(a))*52,Color("cfe8a8"),3)
				draw_circle(p,16,Color("d9efb8"))
		4:  # tomatoes
			for p in scatter(o,30,16):
				ball(p,rng.randf_range(23,26),Color("e0301e"))
				for k in 5:
					var a=TAU*k/5;draw_line(p,p+Vector2(cos(a),sin(a))*9,Color("2f7a2a"),4)
		5:  # aubergines
			for k in 9:
				var p=o+Vector2(40+(k%3)*85+rng.randf_range(-8,8),40+int(k/3)*80+rng.randf_range(-6,6))
				var a=rng.randf_range(-.5,.5)
				shaded_oval(p,40,17,a,Color("4d1f5c"))
				oval(p+Vector2(-40,0).rotated(a),11,13,a,Color("3d6b2a"))
		6:  # carrots
			for k in 14:
				var p=o+Vector2(rng.randf_range(30,T-60),20+k*16)
				var a=rng.randf_range(-.25,.25);var dir=Vector2(cos(a),sin(a))
				draw_colored_polygon(PackedVector2Array([p+dir.orthogonal()*10,p+dir*120,p-dir.orthogonal()*10]),Color("e8761a"))
				draw_line(p+dir.orthogonal()*5,p+dir*80,Color("f6a04a"),3)
				for f in 3:draw_line(p,p-dir*28+dir.orthogonal()*(f-1)*9,Color("3f8a2a"),4)
		7:  # broccoli
			for p in scatter(o,6,34):
				for k in 14:
					var q=p+Vector2(rng.randf_range(-30,30),rng.randf_range(-30,30))
					ball(q,rng.randf_range(12,17),Color("2f7d32"))
# ------------------------------------------------------------------ deli trays (熟食)
func tile_deli(o:Vector2,i:int):
	tray(o)
	match i:
		0:  # roast duck pieces
			for p in scatter(o,9,40):shaded_oval(p,rng.randf_range(30,38),rng.randf_range(20,26),rng.randf_range(0,PI),Color("8a3f12"))
		1:  # sliced braised beef, fanned out
			for r in 4:
				for k in 6:
					var p=o+Vector2(40+k*34,48+r*52);oval(p+Vector2(2,3),26,20,.3,Color(0,0,0,.25));oval(p,26,20,.3,Color("6b3a24"))
					draw_line(p-Vector2(16,4),p+Vector2(16,6),Color("a0674a"),2)
		2:  # sausages
			for r in 7:
				var y=o.y+38+r*30;var x0=o.x+30+(r%2)*12
				draw_line(Vector2(x0,y+3),Vector2(x0+180,y+3),Color(0,0,0,.3),22,true)
				draw_line(Vector2(x0,y),Vector2(x0+180,y),Color("a8261e"),20,true)
				draw_circle(Vector2(x0,y),10,Color("a8261e"));draw_circle(Vector2(x0+180,y),10,Color("a8261e"))
				draw_line(Vector2(x0+10,y-5),Vector2(x0+170,y-5),Color("d0564a"),4)
		3:  # braised eggs, some halved
			for p in scatter(o,16,30):
				if rng.randf()<.3:
					shaded_oval(p,22,17,.4,Color("efe6d2"));draw_circle(p,9,Color("e9a826"))
				else:shaded_oval(p,22,17,rng.randf_range(0,PI),Color("7a4a24"))
		4:  # chicken wings
			for p in scatter(o,10,34):
				var a=rng.randf_range(0,TAU);shaded_oval(p,30,14,a,Color("c4782c"));shaded_oval(p+Vector2(26,0).rotated(a+.9),22,12,a+.9,Color("b5692a"))
		5:  # braised tofu squares
			for r in 5:
				for k in 5:
					var q=o+Vector2(28+k*42,28+r*42);draw_rect(Rect2(q+Vector2(3,4),Vector2(36,36)),Color(0,0,0,.25))
					draw_rect(Rect2(q,Vector2(36,36)),Color("9a6a36"));draw_rect(Rect2(q+Vector2(4,4),Vector2(28,28)),Color("c09050"))
		6:  # spicy duck necks
			for k in 9:
				var p=o+Vector2(30,30+k*22);var a=rng.randf_range(-.15,.15)
				for s in 6:shaded_oval(p+Vector2(18+s*30,0).rotated(a),17,11,a,Color("7a1f14"))
		7:  # char siu slices
			for r in 4:
				for k in 5:
					var q=o+Vector2(30+k*40,36+r*50);draw_rect(Rect2(q,Vector2(34,40)),Color("e9b8a0"))
					draw_rect(Rect2(q,Vector2(34,8)),Color("b0222a"));draw_rect(Rect2(q+Vector2(0,32),Vector2(34,8)),Color("b0222a"))
# ------------------------------------------------------------------ bulk bins (散装)
func grains(o:Vector2,count:int,base:Color,draw_one:Callable):
	draw_rect(Rect2(o,Vector2(T,T)),base)
	for k in count:draw_one.call(o+Vector2(rng.randf_range(4,T-4),rng.randf_range(4,T-4)))
func tile_bulk(o:Vector2,i:int):
	match i:
		0:grains(o,1400,Color("e9e2cf"),func(p):oval(p,4,2.2,rng.randf()*PI,Color("fbf8ef").darkened(rng.randf()*.12),8))   # rice
		1:grains(o,520,Color("4a1416"),func(p):shaded_oval(p,8,5.5,rng.randf()*PI,Color("8e2026")))   # red beans
		2:grains(o,700,Color("2f5a22"),func(p):shaded_oval(p,6,5,rng.randf()*PI,Color("5f9a3a")))   # mung beans
		3:grains(o,260,Color("8a6232"),func(p):
				var a=rng.randf()*PI;shaded_oval(p,10,8,a,Color("d6b07a"));shaded_oval(p+Vector2(13,0).rotated(a),10,8,a,Color("d6b07a")))   # peanuts
		4:grains(o,700,Color("b58a16"),func(p):draw_rect(Rect2(p,Vector2(9,9)),Color("f2c22e").darkened(rng.randf()*.15));draw_rect(Rect2(p+Vector2(2,1),Vector2(4,3)),Color("fbe28a")))   # corn
		5:grains(o,560,Color("0d0d10"),func(p):shaded_oval(p,7,5,rng.randf()*PI,Color("24242a")))   # black beans
		6:grains(o,170,Color("3a0c0c"),func(p):
				var a=rng.randf()*PI;shaded_oval(p,15,10,a,Color("8a1a16"));draw_line(p-Vector2(8,0).rotated(a),p+Vector2(8,2).rotated(a),Color("5a0e0c"),2))   # red dates
		7:grains(o,330,Color("8a7a5a"),func(p):
				var a=rng.randf()*PI;oval(p+Vector2(1,2),12,7,a,Color(0,0,0,.3));oval(p,12,7,a,Color("1c1c1c"))
				for s in [-3,0,3]:draw_line(p+Vector2(-8,s).rotated(a),p+Vector2(8,s*.6).rotated(a),Color("d8d2c4"),1.5))   # sunflower seeds
# ------------------------------------------------------------------ frozen food strip (速冻)
const FROZEN=[["水饺","dumpling",Color("2f7fd8")],["汤圆","ball",Color("e85a9a")],["冰淇淋","cone",Color("f5b62b")],["馄饨","dumpling",Color("3fae5a")],
	["雪糕","bar",Color("1fb3a6")],["包子","bun",Color("e8473c")],["鱼丸","ball",Color("2f8fd8")],["烧卖","bun",Color("8a4fc4")],["冰淇淋","cone",Color("f07d2a")]]
func paint_frozen(cx:float,step:float,i:int):
	var spec=FROZEN[i];var c:Color=spec[2];var w=step*.86;var h=rng.randf_range(170,205);var top=256-h
	var pts=PackedVector2Array()
	for k in 9:pts.append(Vector2(cx-w/2+k*w/8,top+(5 if k%2 else 0)))
	pts.append(Vector2(cx+w/2+3,top+h*.5))
	for k in 9:pts.append(Vector2(cx+w/2-k*w/8,256-(5 if k%2 else 0)))
	pts.append(Vector2(cx-w/2-3,top+h*.5))
	draw_colored_polygon(pts,c)
	draw_rect(Rect2(cx-w/2,top+6,w,12),c.darkened(.3))
	draw_rect(Rect2(cx-w*.42,top+h*.42,w*.84,h*.46),Color("f6f8fb"))   # picture window
	var p=Vector2(cx,top+h*.66)
	match spec[1]:
		"dumpling":
			for k in 3:
				var q=p+Vector2((k-1)*w*.24,(k%2)*6)
				oval(q,w*.13,w*.08,0,Color("f2ead8"));for f in 4:draw_line(q+Vector2(-w*.08+f*w*.05,-w*.07),q+Vector2(-w*.07+f*w*.05,-w*.03),Color("cfc2a4"),2)
		"ball":
			for k in 4:ball(p+Vector2((k%2-.5)*w*.26,(int(k/2)-.5)*w*.18),w*.1,Color("fbf6f0") if spec[0]=="汤圆" else Color("e9e2d2"))
		"cone":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-w*.12,-w*.02),p+Vector2(w*.12,-w*.02),p+Vector2(0,w*.26)]),Color("d9a04a"))
			draw_circle(p+Vector2(0,-w*.08),w*.14,Color("fbe0ec"));draw_circle(p+Vector2(-w*.05,-w*.14),w*.07,Color("fff6fa"))
		"bar":
			draw_rect(Rect2(p+Vector2(-w*.1,-w*.2),Vector2(w*.2,w*.3)),Color("6b3a24"));draw_rect(Rect2(p+Vector2(-w*.025,w*.1),Vector2(w*.05,w*.12)),Color("d9b07a"))
		"bun":
			for k in 2:
				var q=p+Vector2((k-.5)*w*.3,0);ball(q,w*.13,Color("fbf6ec"));for f in 5:draw_line(q,q+Vector2(cos(f*1.25),sin(f*1.25))*w*.09,Color("e2d8c4"),2)
	draw_string(font,Vector2(cx-w/2,top+h*.32),spec[0],HORIZONTAL_ALIGNMENT_CENTER,w,28 if spec[0].length()<3 else 24,Color.WHITE)
	for k in 14:draw_circle(Vector2(cx+rng.randf_range(-w/2,w/2),top+rng.randf_range(10,h)),rng.randf_range(1.5,3.5),Color(1,1,1,.55))   # frost
	draw_rect(Rect2(cx-w/2,top,w*.12,h),Color(0,0,0,.16));draw_rect(Rect2(cx+w*.38,top,w*.12,h),Color(0,0,0,.22))
