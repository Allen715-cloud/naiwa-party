extends SceneTree
## V78: what you see pushing a cart (first and third person, through main.gd's own camera) and riding in one.
## Run windowed.
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func shot(name):
	await frames(4);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v78/%s.png"%name)
func run():
	root.size=Vector2i(1440,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v78"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28560;game.step_volume=0
	await frames(3);game.apply_graphics(2);game.start_training("小超市");await frames(10)
	var carts=game.attractions.carts;var c=carts.carts[2];var p=game.local_player()
	p.position=c.node.to_global(Vector3(-3.2,0,0));p.position.y=.06;p.target_pos=p.position;await frames(4)
	game.attractions.interact(p);await frames(6)
	var fwd=c.node.global_basis.x;game.camera_yaw=atan2(-fwd.x,-fwd.z);game.camera_pitch=-.12;game.third_person=false;await frames(8)
	await shot("push_first_person")
	game.third_person=true;await frames(8);await shot("push_third_person");game.third_person=false
	game.attractions.interact(p);await frames(4)
	p.position=c.node.to_global(Vector3(2.4,0,0));p.position.y=.06;p.target_pos=p.position;await frames(4)
	game.attractions.interact(p);await frames(8);game.camera_pitch=-.1;await shot("ride_first_person")
	print("CART_VIEW_SHOTS_DONE riding=",not carts.riding(p).is_empty())
	game.leave_game();game.free();await process_frame;quit()
