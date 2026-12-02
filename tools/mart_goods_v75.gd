extends SceneTree
## V75: renders the supermarket goods textures (assets/textures/mart/{produce,deli,bulk,frozen}.png) with
## mart_goods_painter_v75.gd. Run windowed: Godot --path HaqiParty -s res://tools/mart_goods_v75.gd
const KINDS={"produce":Vector2i(1024,512),"deli":Vector2i(1024,512),"bulk":Vector2i(1024,512),"frozen":Vector2i(1024,256)}
func _initialize():run.call_deferred()
func run():
	DirAccess.make_dir_recursive_absolute("res://assets/textures/mart")
	var font=preload("res://scripts/ui_fonts.gd").weight(800)
	for k in KINDS:
		var vp=SubViewport.new();vp.size=KINDS[k];vp.transparent_bg=true;vp.render_target_update_mode=SubViewport.UPDATE_ONCE;vp.disable_3d=true;root.add_child(vp)
		var p=Node2D.new();p.set_script(load("res://tools/mart_goods_painter_v75.gd"));p.kind=k;p.font=font;vp.add_child(p)
		for i in 3:await process_frame
		await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image();img.save_png("res://assets/textures/mart/%s.png"%k);print("GOODS ",k," ",img.get_size())
		vp.queue_free()
	print("MART_GOODS_DONE");quit()
