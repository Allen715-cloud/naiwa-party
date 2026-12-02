// V45 奶蛙游乐园 boundary walls: a painted backdrop (meadow with flowers, a tree line, far hills,
// sky with clouds) laid out in world space so the four walls read as one landscape.
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform float horizon = 4.6;
uniform float top = 24.0;
uniform vec2 park_half = vec2(27.5, 33.5);
uniform vec3 sky_low = vec3(.80, .91, .96);
uniform vec3 sky_high = vec3(.42, .66, .86);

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
	// Horizontal coordinate runs round the park; each wall gets its own stretch of landscape.
	float u = abs(wn.x) > .5 ? wp.z * sign(wn.x) + (wn.x > 0.0 ? 0.0 : 230.0) : -wp.x * sign(wn.z) + (wn.z > 0.0 ? 470.0 : 690.0);
	float y = wp.y;
	float brush = fbm(vec2(u * .9, y * 2.2)) * .06 - .03;

	// Sky with soft painted clouds.
	vec3 col = mix(sky_low, sky_high, smoothstep(horizon, top, y));
	float cloud = fbm(vec2(u * .045, y * .16 + u * .01));
	cloud = smoothstep(.55, .72, cloud) * smoothstep(horizon + 2.5, horizon + 7.0, y);
	// Fade clouds near the corners, where two walls meet at an angle.
	float edge = abs(wn.x) > .5 ? park_half.y - abs(wp.z) : park_half.x - abs(wp.x);
	cloud *= smoothstep(1.0, 9.0, edge);
	col = mix(col, vec3(.98, .98, .96), cloud * .85);

	// Far blue-green hills, then nearer green hills.
	float far_h = horizon + 2.6 + 1.5 * sin(u * .045 + 1.0) + .9 * sin(u * .13) + .6 * fbm(vec2(u * .08, 3.0));
	if (y < far_h) col = mix(vec3(.55, .72, .66), vec3(.62, .78, .72), smoothstep(far_h - 3.0, far_h, y));
	float near_h = horizon + 1.0 + .9 * sin(u * .09 + 2.3) + .5 * sin(u * .23) + .4 * fbm(vec2(u * .15, 7.0));
	if (y < near_h) col = mix(vec3(.38, .62, .32), vec3(.48, .70, .38), smoothstep(near_h - 2.0, near_h, y));

	// A tree line along the near hills: round crowns on short trunks.
	float cell = floor(u / 3.1);
	float cx = (cell + .25 + .5 * hash(vec2(cell, 3.0))) * 3.1;
	float size = .7 + .6 * hash(vec2(cell, 9.0));
	float base = horizon + 1.0 + .9 * sin(cx * .09 + 2.3) + .5 * sin(cx * .23) + .4 * fbm(vec2(cx * .15, 7.0)) - .3;
	if (hash(vec2(cell, 5.0)) > .35) {
		if (abs(u - cx) < .12 && y > base - .2 && y < base + size) col = vec3(.36, .26, .18);
		float d = length(vec2((u - cx) * 1.0, (y - base - size - .35 * size) * 1.15));
		if (d < size) col = mix(vec3(.20, .45, .22), vec3(.30, .56, .28), smoothstep(-size, size, y - base - size));
	}

	// Meadow down to the ground, with scattered flowers.
	float meadow = horizon - .2 + .25 * sin(u * .3);
	if (y < meadow) {
		col = mix(vec3(.36, .62, .26), vec3(.52, .76, .36), smoothstep(0.0, meadow, y));
		vec2 g = vec2(u * 2.2, y * 2.6);
		vec2 c = floor(g);
		float h = hash(c);
		if (h > .82) {
			float r = length(fract(g) - .5);
			vec3 petal = h > .94 ? vec3(.98, .86, .30) : (h > .88 ? vec3(.97, .62, .72) : vec3(.98, .97, .95));
			col = mix(col, petal, 1.0 - smoothstep(.10, .17, r));
		}
		col *= .92 + .08 * fbm(vec2(u * .5, y * 1.5));
	}
	// Colours above are picked in sRGB; the unshaded output is linear.
	ALBEDO = pow(clamp(col + brush, 0.0, 1.0), vec3(2.2));
}
