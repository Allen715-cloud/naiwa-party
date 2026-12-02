// V58 彼岸参道 (木头人 map): tall backdrop walls painted with the underworld night in world space -
// a violet starry sky with a pale blood moon, ragged black hills, far rows of torii silhouettes, a
// field of red spider lilies glowing along the horizon, and vast tentacle shapes in the mist.
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform float horizon = 12.0;
uniform float top = 60.0;
uniform vec2 arena_half = vec2(24.0, 44.0);

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = .5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= .5; }
	return v;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float u = abs(wn.x) > .5 ? wp.z * sign(wn.x) + (wn.x > 0.0 ? 0.0 : 230.0) : -wp.x * sign(wn.z) + (wn.z > 0.0 ? 470.0 : 690.0);
	float y = wp.y;
	// Violet night, darker overhead; drifting stars.
	vec3 col = mix(vec3(.24, .09, .22), vec3(.03, .015, .06), smoothstep(horizon, top, y));
	float star = step(.9965, hash(floor(vec2(u, y) * 2.2))) * smoothstep(horizon + 10.0, horizon + 22.0, y);
	col += vec3(.75, .7, .9) * star;
	// A pale red moon on the north wall, ringed by haze.
	if (wn.z > .5 && wp.z < 0.0) {
		float d = length(vec2(wp.x - 10.0, y - 46.0));
		col = mix(col, vec3(.55, .16, .14), smoothstep(14.0, 4.0, d) * .35);
		col = mix(col, vec3(.86, .52, .44), smoothstep(4.6, 4.2, d));
	}
	// Mist bands with tentacle shapes rising out of them, far away.
	float cell = floor(u / 26.0);
	float cx = (cell + .5 + .3 * (hash(vec2(cell, 2.0)) - .5)) * 26.0;
	float k = clamp((y - horizon) / 26.0, 0.0, 1.0);
	float sway = sin(k * 5.0 + cell) * 3.0 * k;
	float width = mix(2.4, .25, k);
	if (hash(vec2(cell, 7.0)) > .35 && y > horizon && k < 1.0 && abs(u - cx - sway) < width) col = mix(col, vec3(.07, .03, .08), .85);
	float mist = smoothstep(.45, .75, fbm(vec2(u * .03, y * .09))) * smoothstep(horizon + 18.0, horizon, y);
	col = mix(col, vec3(.40, .20, .34), mist * .5);
	// Ragged black hills.
	float ridge = horizon + 3.0 + 4.0 * fbm(vec2(u * .05, 1.0)) + 1.5 * sin(u * .07);
	if (y < ridge) col = vec3(.05, .025, .05) + .03 * fbm(vec2(u * .4, y));
	// Far rows of torii silhouettes on the nearer slopes.
	float tc = floor(u / 7.0);
	float tx = (tc + .5) * 7.0;
	float tb = horizon + 1.0 + .8 * sin(tc * 1.7);
	if (hash(vec2(tc, 4.0)) > .55) {
		bool post = abs(abs(u - tx) - 1.1) < .14 && y > tb && y < tb + 3.2;
		bool beam = abs(u - tx) < 1.8 && y > tb + 3.0 && y < tb + 3.4;
		bool cap = abs(u - tx) < 2.2 && y > tb + 3.5 && y < tb + 3.9;
		if (post || beam || cap) col = vec3(.30, .05, .04);
	}
	// Red spider lilies glowing along the foot of the walls.
	float field = horizon - 1.0 + .7 * sin(u * .19);
	if (y < field) {
		float lil = fbm(vec2(u * 1.6, y * 2.4));
		col = mix(vec3(.06, .03, .04), vec3(.62, .07, .05), smoothstep(.45, .8, lil) * smoothstep(0.0, field, y));
		col += vec3(.18, .02, .01) * smoothstep(field - 4.0, field, y);
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
}
