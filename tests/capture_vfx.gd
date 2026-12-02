extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(path: String):
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://captures/"+path+".png")
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game)
    game.port=27906; game.host_game(1); game.set_physics_process(false); game.set_process(false)
    game.phase="playing"; game.round_number=1; game.mode=0; game.guardian.visible=true; game.guardian.rotation.y=0
    game.light_state=2; game.lamp.light_color=Color("a0ff54"); game.lamp.light_energy=1.2
    game.ui.show_phase("playing"); game.ui.refresh()
    var victim=game.players[game.players.keys()[1]]
    victim.position=Vector3(0,.1,-17); victim.visual.visible=true
    victim.animate(0,false,true,0,false,0)
    game.local_player().position=Vector3(-15,0,20)
    game.camera.position=Vector3(6,3.5,-15); game.camera.look_at(Vector3(0,2.7,-21))
    await create_timer(.7).timeout
    await shot("guardian")
    game.effect("laser",game.guardian_eye(),victim.position+Vector3.UP,victim.pid)
    game.eliminate(victim.pid,"激光命中","laser"); victim.visual.hide(); victim.tag.hide(); victim.gun.hide()
    await create_timer(.10).timeout
    await shot("laser")
    await create_timer(2.5).timeout
    game.vfx.clear_all(); victim.alive=true; victim.collision_layer=2; victim.visual.show()
    game.mode=1; game.guardian.hide(); game.lamp.hide(); game.feed.clear(); game.ui.refresh()
    game.camera.position=Vector3(4,3,-13); game.camera.look_at(victim.position+Vector3.UP)
    game.effect("boom",victim.position,victim.position,victim.pid)
    game.eliminate(victim.pid,"炸弹爆炸","bomb"); victim.visual.hide()
    await create_timer(.20).timeout
    await shot("bomb_death")
    print("VFX_CAPTURES_OK")
    game.leave_game(); quit()
