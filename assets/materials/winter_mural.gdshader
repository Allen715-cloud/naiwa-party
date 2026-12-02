// V55 除除冰 map: tall backdrop walls painted with a winter landscape (snowfields, snowy pine
// forest, blue-grey mountains with white caps, pale sky and clouds) in world space, so the four
// walls read as one valley around the frozen lake.
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform float horizon = 22.0;
uniform float top = 60.0;
uniform vec2 arena_half = vec2(26.0, 26.0);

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
	float brush = fbm(vec2(u * .8, y * 1.9)) * .05 - .025;

	// Pale winter sky, soft clouds (faded near the corners).
	vec3 col = mix(vec3(.80, .88, .95), vec3(.45, .63, .84), smoothstep(horizon, top, y));
	float cloud = smoothstep(.56, .74, fbm(vec2(u * .035, y * .11 + u * .008))) * smoothstep(horizon + 6.0, horizon + 14.0, y);
	float edge = abs(wn.x) > .5 ? arena_half.y - abs(wp.z) : arena_half.x - abs(wp.x);
	cloud *= smoothstep(1.0, 10.0, edge);
	col = mix(col, vec3(.97, .98, 1.0), cloud * .85);

	// Far mountains: blue-grey with snow caps.
	float ridge = horizon + 7.0 + 5.5 * fbm(vec2(u * .045, 1.0)) + 2.5 * sin(u * .06 + 1.3);
	if (y < ridge) {
		float cap = smoothstep(ridge - 4.5, ridge - 1.5, y + fbm(vec2(u * .3, y * .2)) * 2.0);
		col = mix(vec3(.50, .58, .70), vec3(.95, .97, 1.0), cap);
	}
	// Nearer snowy hills.
	float hill = horizon + 1.5 + 2.0 * sin(u * .08 + 2.0) + 1.2 * fbm(vec2(u * .12, 5.0));
	if (y < hill) col = mix(vec3(.80, .86, .93), vec3(.93, .96, 1.0), smoothstep(hill - 6.0, hill, y));

	// Pine forest along the hills: dark green cones with snow on the tiers.
	float cell = floor(u / 2.4);
	float cx = (cell + .2 + .6 * hash(vec2(cell, 3.0))) * 2.4;
	float h = 3.0 + 3.0 * hash(vec2(cell, 9.0));
	float base = horizon + 1.5 + 2.0 * sin(cx * .08 + 2.0) + 1.2 * fbm(vec2(cx * .12, 5.0)) - 1.0;
	if (hash(vec2(cell, 5.0)) > .25) {
		float k = (y - base) / h;
		float w = (1.0 - k) * h * .32;
		if (k > 0.0 && k < 1.0 && abs(u - cx) < w) {
			float tier = fract(k * 3.0);
			col = mix(vec3(.13, .27, .22), vec3(.92, .96, 1.0), step(.72, tier) * .9);
		}
		if (abs(u - cx) < .12 && y > base - .6 && y < base) col = vec3(.30, .22, .17);
	}

	// Snowfield down to the lake shore, with soft blue drifts.
	float field = horizon - 1.0 + .6 * sin(u * .21);
	if (y < field) {
		col = mix(vec3(.80, .87, .95), vec3(.96, .98, 1.0), smoothstep(0.0, field, y));
		col *= .94 + .06 * fbm(vec2(u * .4, y * 1.2));
	}
	ALBEDO = pow(clamp(col + brush, 0.0, 1.0), vec3(2.2));
}
