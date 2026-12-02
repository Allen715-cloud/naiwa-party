extends SceneTree
# V53: the TV clip still loads and plays in Godot after its soundtrack was replaced.

func _init() -> void:
	var player := VideoStreamPlayer.new()
	player.stream = load("res://assets/video/naifrog_tv.ogv")
	player.loop = true
	root.add_child.call_deferred(player)
	await process_frame
	player.play()
	for i in 90:
		await process_frame
	var ok := player.stream != null and player.is_playing() and player.get_stream_length() > 28.9 and player.stream_position > 0.0
	print("TV_V53 playing=%s length=%.3f position=%.3f -> %s" % [player.is_playing(), player.get_stream_length(), player.stream_position, "PASS" if ok else "FAIL"])
	quit(0 if ok else 1)
