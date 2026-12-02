extends SceneTree
## V108 车车爆 screenshots (windowed): the grid while boarding, the countdown, third person behind the car,
## the passenger's seat (first person: dashboard, wheel, driver), standing out of the sunroof (first and third
## person), the cars' line-up from the side, the tunnel, the broken road, the repair bar.
## Run: godot --path . -s tests/rally_shots_v108.gd [-- maodie]   -> captures/v108/race_*.png
var game
var r
var cam:Camera3D
func _initialize():run.call_deferred()
func shot(name:String,frames:=6):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://captures/v108/race_%s.png"%name);print("SHOT ",name)
func own_cam(at:Vector3,look:Vector3,fov:=62.0):
	cam.global_position=at;cam.look_at(look);cam.fov=fov;cam.current=true
func game_cam():game.camera.current=true
func skip(seconds:float,scale:=5.0):
	Engine.time_scale=scale
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
	Engine.time_scale=1.0
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v108"))
	var character="maodie" if "maodie" in OS.get_cmdline_user_args() else "naifrog"
	game=load("res://main.tscn").instantiate();game.selected_character=character;root.add_child(game);game.port=28728;game.host_game(5);game.step_volume=0;game.hiss_volume=0
	r=game.party.rally
	cam=Camera3D.new();cam.far=1700;game.add_child(cam)
	for p in game.players.values():p.locked=true
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0;game.round_history.clear()
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	game.third_person=true
	var me=game.local_player();var mine=r.cars[r.team_for(me.pid)]
	# the grid while boarding
	await skip(1.5,1.0)
	var g0:Transform3D=r.grid[0];var f=-g0.basis.z
	own_cam(g0.origin-f*58+Vector3(18,16,0),g0.origin+f*6+Vector3.UP*2,58)
	await shot("grid")
	# you ride as passenger: your partner drives
	var mate=game.players[mine.members[0] if mine.members[0]!=me.pid else mine.members[1]]
	mate.position=r.spawn_for(mate.pid);r.board(mate,mine);me.position=r.spawn_for(me.pid);r.board(me,mine)
	game_cam();game.camera_yaw=mine.yaw;game.camera_pitch=-.18
	while r.stage!="count":await physics_frame
	await skip(2.0,1.0)
	await shot("countdown")
	# standing out of the sunroof, from the side (on the grid, so the car is in the frame)
	mine.standing=true;await skip(.6,1.0)
	var fw0=r.forward(mine.yaw);var rt0=Vector3(-fw0.z,0,fw0.x);var sp=r.seat_point(mine,"standing")
	own_cam(sp+rt0*10+fw0*6+Vector3.UP*2.5,sp+Vector3.UP*1.3,48)
	await shot("sunroof_side")
	game_cam();mine.standing=false;await skip(.3,1.0)
	while r.stage!="race":await physics_frame
	await skip(7.0,3.0)
	game.camera_yaw=mine.yaw;game.camera_pitch=-.15
	await shot("third_person")
	# side view of the pack
	await skip(.1,1.0)
	var c=mine.pos;var right=Vector3(-r.forward(mine.yaw).z,0,r.forward(mine.yaw).x)
	own_cam(c+right*16+Vector3.UP*4+r.forward(mine.yaw)*6,c+Vector3.UP*2,55)
	await shot("side")
	game_cam()
	# first person in the passenger seat
	game.third_person=false;game.camera_yaw=mine.yaw-.55;game.camera_pitch=-.12
	await shot("passenger_fp")
	game.camera_yaw=mine.yaw;game.camera_pitch=-.05
	await shot("passenger_fp_road")
	# stand up through the sunroof
	Input.action_press("forward");await skip(.3,1.0);Input.action_release("forward");await skip(.8,1.0)
	game.camera_yaw=mine.yaw;game.camera_pitch=-.1
	await shot("sunroof_fp")
	var sr=r.seat_point(mine,"standing");var fw=r.forward(mine.yaw);var rt=Vector3(-fw.z,0,fw.x)
	own_cam(sr+rt*9+fw*7+Vector3.UP*3,sr+Vector3.UP*1.2,50)
	await shot("sunroof_tp")
	game_cam();game.third_person=true
	# a driver's view: a camera at the driver's eye
	var eye=r.seat_point(mine,"driver")+Vector3.UP*1.68
	own_cam(eye,eye+r.forward(mine.yaw)*30+Vector3.DOWN*3,70)
	mate.visible=false
	await shot("driver_eye")
	mate.visible=true
	game_cam();game.camera_yaw=mine.yaw;game.camera_pitch=-.15
	Input.action_press("back");await skip(.3,1.0);Input.action_release("back")
	# on to the hairpins, the tunnel, the broken road
	while mine.d<r.dist[r.index_at(1500)] and game.phase=="playing":await skip(1.0,3.0)
	game.camera_yaw=mine.yaw+.6;game.camera_pitch=-.3
	await shot("hairpins")
	var tunnel_mid=(r.dist[r.index_at(2402)]+r.dist[r.index_at(2528)])/2
	while mine.d<tunnel_mid-20 and game.phase=="playing":await skip(.2,3.0)
	game.camera_yaw=mine.yaw;game.camera_pitch=-.12
	await shot("tunnel")
	var gap:Vector2=game.room.get_node("Gameplay/RallyLine").get_meta("gap")
	while mine.d<gap.x-70 and game.phase=="playing":await skip(.25,4.0)
	var gi=r.index_at(gap.x+13);var gp=r.line[gi];var h=r.heading(gi);var side=Vector3(-h.z,0,h.x)
	own_cam(gp+side*42+Vector3.UP*6,gp+Vector3.DOWN*2,60)
	while mine.d<gap.x-12 and game.phase=="playing":await physics_frame
	await skip(.25,1.0)
	await shot("gap_jump",1)
	game_cam()
	# repair bar
	mine.dur=0;mine.repair=2.4
	game.camera_yaw=mine.yaw;game.camera_pitch=-.15
	await shot("repair_hud")
	mine.dur=20;mine.repair=0
	await skip(25.0,6.0)
	game.camera_yaw=mine.yaw+PI;game.camera_pitch=-.2
	await shot("finish")
	print("RALLY_SHOTS_DONE");game.leave_game();quit()
