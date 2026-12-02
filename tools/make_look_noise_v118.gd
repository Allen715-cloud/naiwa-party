extends SceneTree
## V118: bake the two tiling noise maps the map-look shader uses (same seeds as the V117 lookdev),
## so the game loads them instead of generating 512x512 noise on every map load.
## Run: Godot --headless --path HaqiParty -s res://tools/make_look_noise_v118.gd ; then --headless --import
func _initialize():
	for spec in [["macro",117,.012,5],["detail",911,.035,6]]:
		var n=FastNoiseLite.new();n.seed=spec[1];n.frequency=spec[2];n.fractal_octaves=spec[3];n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		var img=n.get_seamless_image(512,512);img.convert(Image.FORMAT_L8)
		var path="res://assets/materials/look/noise_%s.png"%spec[0]
		assert(img.save_png(path)==OK);print("SAVED ",path)
	quit()
