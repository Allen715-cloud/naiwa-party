extends Node2D
## V69: paints one shelf strip of supermarket goods (1024 x 256, transparent between products, bottom = shelf
## top) for tools/mart_facings_v69.gd. 9 facings across; 180 px = 1 game unit. Generic product words only.
var kind="bag"
var font:Font
var rng=RandomNumberGenerator.new()
const W=1024
const H=256
const N=9
const COLORS=[Color("e8473c"),Color("f5b62b"),Color("2f8fd8"),Color("3fae5a"),Color("f07d2a"),Color("8a4fc4"),Color("e85a9a"),Color("1fb3a6"),Color("d93b2b"),Color("f2d235")]
const WORDS={"bag":["薯片","虾条","锅巴","雪饼","薯条","米饼"],"box":["饼干","燕麦片","威化","苏打饼","夹心饼","蛋卷"],
	"can":["可乐","橙汁","凉茶","椰汁","汽水","咖啡"],"bottle":["矿泉水","绿茶","红茶","果汁","豆奶","柠檬水"],
	"jar":["辣酱","果酱","腐乳","蜂蜜","香菇酱","咸菜"],"cup":["牛肉面","酸辣粉","海鲜面","鸡汤面","拉面","米线"],
	"roll":["抽纸","纸巾","柔纸巾","面巾纸"],"rice":["大米","东北米","面粉","小米","糯米"]}
func _draw():
	rng.seed=hash(kind)
	var step=float(W)/N
	for i in N:
		var cx=step*(i+.5);var c:Color=COLORS[(i*3+hash(kind))%COLORS.size()];var word:String=WORDS[kind][i%WORDS[kind].size()]
		call("paint_"+kind,cx,step,c,word,i)
func shade(r:Rect2):
	# Rounded edges read as volume: darker sides, a soft highlight down the left third.
	draw_rect(Rect2(r.position,Vector2(r.size.x*.12,r.size.y)),Color(0,0,0,.18))
	draw_rect(Rect2(r.position+Vector2(r.size.x*.88,0),Vector2(r.size.x*.12,r.size.y)),Color(0,0,0,.24))
	draw_rect(Rect2(r.position+Vector2(r.size.x*.2,0),Vector2(r.size.x*.1,r.size.y)),Color(1,1,1,.12))
func text(at:Vector2,word:String,size:int,color:Color,width:=200.0):
	draw_string(font,at+Vector2(-width/2,0),word,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)
func paint_bag(cx,step,c,word,i):
	var w=step*.86;var h=rng.randf_range(150,180);var top=H-h
	var pts=PackedVector2Array()
	for k in 9:pts.append(Vector2(cx-w/2+k*w/8,top+(6 if k%2 else 0)))
	pts.append(Vector2(cx+w/2+4,top+h*.5))
	for k in 9:pts.append(Vector2(cx+w/2-k*w/8,H-(6 if k%2 else 0)))
	pts.append(Vector2(cx-w/2-4,top+h*.5))
	draw_colored_polygon(pts,c)
	draw_rect(Rect2(cx-w/2,top+8,w,14),c.darkened(.25))
	draw_circle(Vector2(cx,top+h*.58),w*.3,c.lightened(.55))
	for k in 5:draw_circle(Vector2(cx-w*.14+k*w*.07,top+h*.6+sin(k*1.7)*8),w*.07,Color("e7b14c"))
	text(Vector2(cx,top+h*.36),word,30,Color.WHITE,w);shade(Rect2(cx-w/2,top,w,h))
func paint_box(cx,step,c,word,i):
	var w=step*.84;var h=rng.randf_range(165,225);var r=Rect2(cx-w/2,H-h,w,h)
	draw_rect(r,c);draw_rect(Rect2(r.position,Vector2(w,h*.18)),c.darkened(.3));draw_rect(Rect2(r.position+Vector2(0,h*.78),Vector2(w,h*.22)),c.lightened(.35))
	draw_circle(Vector2(cx,r.position.y+h*.55),w*.24,Color(1,1,1,.85));draw_circle(Vector2(cx,r.position.y+h*.55),w*.17,c.lightened(.2))
	text(Vector2(cx,r.position.y+h*.33),word,28 if word.length()<3 else 22,Color.WHITE,w);shade(r)
func paint_can(cx,step,c,word,i):
	for row in 2:
		var w=step*.78;var h=92.0;var y=H-h*(row+1)-row*2
		var r=Rect2(cx-w/2,y,w,h);draw_rect(r,c);draw_rect(Rect2(r.position,Vector2(w,8)),Color("c9ccd1"));draw_rect(Rect2(r.position+Vector2(0,h-7),Vector2(w,7)),Color("9a9ea4"))
		draw_rect(Rect2(cx-w/2,y+h*.55,w,10),Color(1,1,1,.85))
		text(Vector2(cx,y+h*.48),word,24,Color.WHITE,w);shade(r)
func paint_bottle(cx,step,c,word,i):
	var w=step*.62;var h=162.0;var base=H
	var body=Rect2(cx-w/2,base-h*.78,w,h*.78)
	var clear=Color(c.r,c.g,c.b,.85).lightened(.3)
	draw_rect(body,clear)
	draw_colored_polygon(PackedVector2Array([Vector2(cx-w/2,body.position.y),Vector2(cx+w/2,body.position.y),Vector2(cx+w*.2,base-h),Vector2(cx-w*.2,base-h)]),clear)
	draw_rect(Rect2(cx-w*.2,base-h-14,w*.4,16),Color("f4f4f4").darkened(.05))
	draw_rect(Rect2(cx-w/2,base-h*.6,w,h*.3),c)
	text(Vector2(cx,base-h*.4),word,20 if word.length()>2 else 24,Color.WHITE,w+20);shade(body)
func paint_jar(cx,step,c,word,i):
	for row in 2:
		var w=step*.74;var h=100.0;var y=H-h*(row+1)-row*3
		var r=Rect2(cx-w/2,y+12,w,h-12);draw_rect(r,Color("e9dccb").darkened(.1*row))
		draw_rect(Rect2(cx-w/2-3,y,w+6,14),c.darkened(.15))
		draw_rect(Rect2(cx-w/2,y+h*.38,w,h*.4),Color("fff6e4"));draw_rect(Rect2(cx-w/2,y+h*.38,w,6),c)
		text(Vector2(cx,y+h*.68),word,20 if word.length()>2 else 24,c.darkened(.35),w+10);shade(r)
func paint_cup(cx,step,c,word,i):
	for row in 2:
		var top_w=step*.86;var bot_w=step*.64;var h=104.0;var y=H-h*(row+1)-row*2
		var pts=PackedVector2Array([Vector2(cx-top_w/2,y+8),Vector2(cx+top_w/2,y+8),Vector2(cx+bot_w/2,y+h),Vector2(cx-bot_w/2,y+h)])
		draw_colored_polygon(pts,Color("fbf7ee"))
		draw_rect(Rect2(cx-top_w/2-2,y,top_w+4,10),c)
		draw_colored_polygon(PackedVector2Array([Vector2(cx-top_w*.46,y+22),Vector2(cx+top_w*.46,y+22),Vector2(cx+bot_w*.47,y+60),Vector2(cx-bot_w*.47,y+60)]),c)
		text(Vector2(cx,y+50),word,20 if word.length()>2 else 24,Color.WHITE,top_w)
		draw_circle(Vector2(cx,y+80),12,Color("d9832e"));shade(Rect2(cx-top_w/2,y,top_w,h))
func paint_roll(cx,step,c,word,i):
	var w=step*.9;var h=178.0;var r=Rect2(cx-w/2,H-h,w,h)
	draw_rect(r,Color("fbfbf8"));draw_rect(Rect2(cx-w/2,H-h*.62,w,h*.3),c.lightened(.2))
	for k in 3:draw_circle(Vector2(cx-w*.25+k*w*.25,H-h*.85),9,c.lightened(.4))
	text(Vector2(cx,H-h*.42),word,26 if word.length()<3 else 22,c.darkened(.35),w);shade(r)
func paint_rice(cx,step,c,word,i):
	var w=step*.86;var h=150.0;var top=H-h
	var pts=PackedVector2Array([Vector2(cx-w*.3,top),Vector2(cx+w*.3,top),Vector2(cx+w/2,top+h*.25),Vector2(cx+w/2+3,H),Vector2(cx-w/2-3,H),Vector2(cx-w/2,top+h*.25)])
	draw_colored_polygon(pts,Color("efe6cf"))
	draw_rect(Rect2(cx-w*.3,top-4,w*.6,10),c.darkened(.2))
	draw_rect(Rect2(cx-w*.42,top+h*.38,w*.84,h*.34),c)
	for k in 4:draw_line(Vector2(cx+w*.25,top+h*.85-k*10),Vector2(cx+w*.36,top+h*.8-k*10),Color("d8b24a"),4)
	text(Vector2(cx,top+h*.62),word,24 if word.length()<3 else 20,Color.WHITE,w);shade(Rect2(cx-w/2,top,w,h))
