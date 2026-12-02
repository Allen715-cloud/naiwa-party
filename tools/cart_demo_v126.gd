extends SceneTree
## V126 demo: 奶蛙 pushing a supermarket cart and sitting in its basket (scripts/frog_human.gd), on the mart map with
## the game's own loop off (players stepped here). Record windowed at 1080p (override.cfg), silent:
##   Godot --path . --write-movie x.avi --fixed-fps 30 -s res://tools/cart_demo_v126.gd
const DT=1.0/30
var game
var p
var q
var cam:Camera3D
var caption:Label
var cam_pos=Vector3.ZERO
var cam_look=Vector3.ZERO
var carts
var cart
var n:Node3D
func _initialize():run.call_deferred()
func overlay(text:String):
	var layer=CanvasLayer.new();layer.layer=50;root.add_child(layer)
	var font=preload("res://scripts/ui_fonts.gd").weight(800)
	var title=Label.new();title.text=text;title.add_theme_font_override("font",font);title.add_theme_font_size_override("font_size",46)
	title.add_theme_color_override("font_outline_color",Color(0,0,0,.75));title.add_theme_constant_override("outline_size",14);title.position=Vector2(56,36);layer.add_child(title)
	caption=Label.new();caption.add_theme_font_override("font",font);caption.add_theme_font_size_override("font_size",40)
	caption.add_theme_color_override("font_color",Color("ffe9a8"));caption.add_theme_color_override("font_outline_color",Color(0,0,0,.75));caption.add_theme_constant_override("outline_size",12);caption.position=Vector2(60,104);layer.add_child(caption)
	var s=root.size.y/1080.0;title.scale=Vector2(s,s);caption.scale=Vector2(s,s);title.position*=s;caption.position*=s
func follow(at:Vector3,look:Vector3,cut:=false,fov:=48.0,ease_pos:=.15):
	# (never inside a shelf: pulled in front of whatever stands between the subject and the camera)
	var hit=game._ray(look,at)
	if hit:at=hit.position+(look-hit.position).normalized()*.5
	if cut or cam_pos==Vector3.ZERO:cam_pos=at;cam_look=look
	cam_pos=cam_pos.lerp(at,ease_pos);cam_look=cam_look.lerp(look,.25)
	cam.global_position=cam_pos;cam.look_at(cam_look);cam.fov=fov;cam.current=true
func step(wp:=Vector2.ZERO,wq:=Vector2.ZERO):
	await physics_frame
	for x in [p,q]:
		if x==null:continue
		x.wish=wp if x==p else wq;x.simulate(DT,true);x.animate(DT,true,true,game.mode,false,0)
	game.elapsed+=DT;game.attractions.tick(DT);cart.hits=0   # (no crash count in the demo)
	await process_frame
func run():
	AudioServer.set_bus_mute(0,true)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28841;game.host_game(0);game.step_volume=0
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide()
	for x in game.redlight_props:x.hide()
	game.load_map("小超市")
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=9;game.light_state=0;game.apply_graphics(2);game.third_person=true
	var d=game.party.dark;d.lights_on=true;d.set_process(false);d.torch.visible=false;d.lightning.visible=false
	for i in 6:await physics_frame
	cam=game.camera;cam.far=160
	overlay("奶蛙 · 推购物车")
	p=game.local_player();p.alive=true;p.nickname=""
	if p.character_id!="naifrog":p.set_character("naifrog")
	carts=game.attractions.carts
	# the cart with the longest clear run ahead of its nose
	var best=-1.0
	for c in carts.carts:
		var f:Vector3=c.node.global_basis.x;var hit=game._ray(c.node.global_position+Vector3.UP*1.0,c.node.global_position+Vector3.UP*1.0+f*30.0)
		var run_len=(hit.position-c.node.global_position).length() if hit else 30.0
		if run_len>best:best=run_len;cart=c
	n=cart.node
	var fx:Vector3=n.global_basis.x;var rz:Vector3=n.global_basis.z;var home=n.global_position
	print("CART run ahead ",snappedf(best,.1))
	# 1. walk up behind the handle and take it
	caption.text="走到购物车后面，按 E 握住把手"
	p.position=home-fx*5.0+Vector3.UP*.05;p.yaw=atan2(fx.x,fx.z)+PI;p.look_ready=false;p.velocity=Vector3.ZERO
	for i in int(1.2/DT):
		await step(Vector2(0,-1) if (p.position-home).dot(fx)<-3.0 else Vector2.ZERO)
		follow(home-fx*3.2-rz*5.2+Vector3.UP*3.0,home-fx*2.6+Vector3.UP*1.8,i==0,46)
	carts.interact(p)
	print("PUSHING ",not carts.pushing(p).is_empty())
	caption.text="双手握住把手，身体前倾"
	for i in int(3.0/DT):await step();follow(home-fx*2.0-rz*4.6+Vector3.UP*3.0,home-fx*2.7+Vector3.UP*1.9,false,46)
	# 2. push it along (W toward where it looks): from the side, then from behind
	caption.text="推着走：脚下正常走路，手不离开把手"
	var yaw0=atan2(-fx.x,-fx.z)
	for i in int(4.0/DT):
		p.yaw=yaw0;await step(Vector2(0,-.42))
		var at=n.global_position;var f=n.global_basis.x;var side=n.global_basis.z
		follow(at-f*1.6-side*5.0+Vector3.UP*2.8,at-f*2.6+Vector3.UP*1.7,false,46,.2)
	caption.text="推着转弯（朝看的方向推）"
	for i in int(4.0/DT):
		p.yaw=yaw0+sin(i*DT*1.1)*.55;await step(Vector2(0,-.36))
		var at=n.global_position;var f=n.global_basis.x
		follow(at-f*6.5+Vector3.UP*6.5,at+Vector3.UP*1.5,false,52,.12)
	# 3. let go, climb into the basket
	caption.text="松手（E），从侧面爬进购物车（E）"
	carts.interact(p)
	for i in int(.6/DT):await step()
	# (cut: the cart back where it was parked, a clear run ahead of it for the last shot)
	cart.pos=Vector2(cart.home.x,cart.home.y);cart.yaw=cart.home.z;cart.vel=Vector2.ZERO;carts._place(cart)
	var at2=n.global_position;fx=n.global_basis.x;rz=n.global_basis.z
	p.position=at2+rz*2.6+Vector3.UP*.05;p.velocity=Vector3.ZERO
	carts.interact(p)
	print("RIDING ",not carts.riding(p).is_empty())
	caption.text="坐在购物车里：和副驾驶同样的坐姿"
	for i in int(3.2/DT):await step();follow(at2+rz*5.0+fx*1.2+Vector3.UP*4.0,at2+Vector3.UP*2.4,i==0,46)
	for i in int(3.0/DT):await step();follow(at2+fx*4.6-rz*1.6+Vector3.UP*6.0,at2+Vector3.UP*2.4,i==0,46)
	# 4. another frog pushes it, with this one inside
	caption.text="另一只奶蛙推着它走"
	q=game._add_player(-77,"",false,"naifrog");q.alive=true;q.nickname=""
	q.position=at2-fx*3.0+Vector3.UP*.05;q.velocity=Vector3.ZERO;q.look_ready=false;q.yaw=atan2(-fx.x,-fx.z)
	for i in 3:await step()
	carts.interact(q)
	print("SECOND PUSHING ",not carts.pushing(q).is_empty())
	# toward the most open way from here (the cart turns to where its pusher looks)
	var open=fx;var longest=-1.0
	for k in 16:
		var dir=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/16);var h=game._ray(at2+Vector3.UP*1.0,at2+Vector3.UP*1.0+dir*30.0)
		var l=(h.position-at2).length() if h else 30.0
		if l>longest:longest=l;open=dir
	var yaw1=atan2(-open.x,-open.z)
	for i in int(6.0/DT):
		q.yaw=yaw1+sin(i*DT*.9)*.6;await step(Vector2.ZERO,Vector2(0,-.4))
		var at=n.global_position;var f=n.global_basis.x;var side=n.global_basis.z
		follow(at-f*7.0+side*2.0+Vector3.UP*6.4,at-f*.8+Vector3.UP*2.0,i==0,50,.15)
	for i in 10:await process_frame
	print("DEMO_DONE");quit()
