// V55 除除冰 ice tiles: clear blue ice with faint frozen seams. ice_mode.gd drives the per-tile
// `crack` (0 → 1 over two seconds): white fracture lines grow across the tile and it frosts over.
shader_type spatial;

instance uniform float crack = 0.0;
varying vec3 wp;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash2(i).x, b = hash2(i + vec2(1, 0)).x, c = hash2(i + vec2(0, 1)).x, d = hash2(i + vec2(1, 1)).x;
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
// Distance to the nearest Voronoi cell edge: the fracture network.
float edges(vec2 p) {
	vec2 n = floor(p), f = fract(p);
	float m1 = 8.0, m2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			float d = dot(r, r);
			if (d < m1) { m2 = m1; m1 = d; } else if (d < m2) { m2 = d; }
		}
	}
	return sqrt(m2) - sqrt(m1);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wp.xz + vec2(wp.y * 3.1, wp.y * 1.7);
	float cloud = noise(uv * .35) * .6 + noise(uv * 1.3) * .4;
	vec3 col = mix(vec3(.50, .80, .93), vec3(.78, .94, 1.0), cloud);
	float seam = 1.0 - smoothstep(0.0, .025, edges(uv * .7));
	col = mix(col, vec3(.90, .97, 1.0), seam * .2);
	// Cracking: the tile darkens to a deep blue while bright white fractures spread across it.
	col = mix(col, vec3(.26, .48, .66), smoothstep(0.0, 1.0, crack) * .55);
	float fracture = 1.0 - smoothstep(0.0, .03 + .11 * crack, edges(uv * 1.4 + vec2(3.1, 7.7)));
	float spread = smoothstep(.02, .3, crack) * step(noise(uv * .8 + 4.0), .25 + crack * 1.2);
	col = mix(col, vec3(1.0), fracture * spread);
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = mix(.08, .4, crack);
	SPECULAR = .85;
	EMISSION = vec3(.75, .92, 1.0) * fracture * spread * (.3 + crack * 1.2);
}