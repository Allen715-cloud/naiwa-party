// V84 night BBQ street boundary walls (all but the brick wall behind the shop): a painted backdrop of the street
// carrying on - a row of shop buildings across the way with lit shopfronts, awnings, windows and neon strips (no
// text), a darker skyline of towers behind, a hazy city night sky; where the road meets the east / west walls it
// runs on into the distance between the buildings. World-space, so the walls read as one street.
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform vec2 arena_half = vec2(28.0, 36.0);
uniform float top = 40.0;
uniform vec2 road = vec2(8.0, 20.0);   // the road's z range (it opens in the east and west walls)

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 window_light(float k) {
	// warm most of the time, now and then a cool TV-blue one
	return k > .86 ? vec3(.62, .72, .92) : mix(vec3(.98, .70, .38), vec3(1.0, .84, .55), fract(k * 7.0));
}

void fragment() {
	bool side_wall = abs(wn.x) > .5;
	float u = side_wall ? wp.z : wp.x;               // along the wall
	float seed = side_wall ? (wn.x > 0.0 ? 11.0 : 23.0) : 37.0;
	float y = wp.y;

	// Night sky: deep blue up high, a warm haze of city light low down, a few stars.
	vec3 col = mix(vec3(.16, .12, .20), vec3(.03, .04, .10), smoothstep(6.0, top, y));
	vec2 sg = vec2(u * 1.1, y * 1.1);
	float st = hash(floor(sg) + seed);
	if (st > .988 && y > 24.0) col += vec3(.75) * (1.0 - smoothstep(.05, .22, length(fract(sg) - .5)));

	// Far skyline: towers with a sparse grid of lit windows.
	float fu = (u + seed * 13.0) / 6.0;
	float fc = floor(fu), fx = fract(fu);
	float fh = 16.0 + 20.0 * hash(vec2(fc, seed));
	if (y < fh && fx > .06 && fx < .94) {
		col = vec3(.07, .07, .12);
		vec2 w = vec2(fx * 6.0, y * .8);
		float lit = hash(floor(w) + vec2(fc * 9.0, seed));
		if (fract(w.x) > .3 && fract(w.x) < .7 && fract(w.y) > .35 && fract(w.y) < .75 && lit > .78) col = window_light(lit) * .45;
	}

	bool road_gap = side_wall && wp.z > road.x && wp.z < road.y;
	// Near row of shop buildings across the street.
	float nu = (u + seed * 7.0) / 10.0;
	float nc = floor(nu), nx = fract(nu);
	float nh = 9.5 + 11.0 * hash(vec2(nc, seed + 4.0));
	if (!road_gap && y < nh) {
		vec3 facade = mix(vec3(.17, .14, .15), vec3(.30, .24, .21), hash(vec2(nc, 11.0)));
		col = facade * (.9 + .1 * noise(vec2(u * 3.0, y * 3.0)));
		if (y > nh - .5) col = facade * 1.35;                                   // parapet
		// upper floors: windows, some lit
		if (y > 5.6 && y < nh - .9) {
			float wx = fract(nx * 4.0), wy = fract((y - 5.6) / 3.6);
			if (wx > .22 && wx < .78 && wy > .25 && wy < .8) {
				float lit = hash(vec2(floor(nx * 4.0) + nc * 7.0, floor((y - 5.6) / 3.6) + seed));
				col = lit > .42 ? window_light(lit) * .8 : vec3(.06, .06, .09);
			}
		}
		// ground floor: a lit shopfront, mullions, a sill; an awning stripe above it
		if (y < 4.4) {
			col = mix(vec3(.85, .58, .30), vec3(.98, .80, .50), noise(vec2(u * 1.5, y * 1.2))) * .78;
			if (fract(nx * 3.0) < .05 || nx < .04 || nx > .96) col = vec3(.08, .08, .09);
			if (y < .7) col = vec3(.13, .12, .13);
		}
		if (y > 4.4 && y < 5.2) {
			float a = hash(vec2(nc, seed + 2.0));
			vec3 awning = a > .66 ? vec3(.62, .12, .10) : (a > .33 ? vec3(.10, .40, .42) : vec3(.70, .52, .12));
			col = fract(u * 1.4) < .5 ? awning : awning * .55;
		}
		// a vertical neon strip on some shops
		float ns = hash(vec2(nc, seed + 8.0));
		if (ns > .45 && nx > .84 && nx < .9 && y > 5.8 && y < 5.8 + (nh - 7.0) * .7) {
			col = ns > .8 ? vec3(1.0, .30, .70) : (ns > .62 ? vec3(.25, .90, 1.0) : vec3(.45, 1.0, .55));
		}
	}

	// Where the road meets the east / west walls it carries on between the buildings toward a low horizon.
	if (road_gap) {
		float zc = (road.x + road.y) * .5, half_w = (road.y - road.x) * .5, hv = 3.2;
		float k = clamp(y / hv, 0.0, 1.0), off = abs(wp.z - zc);
		if (y < hv) {
			if (off < half_w * .62 * (1.0 - k)) {
				col = vec3(.09, .09, .11);
				if (off < .07 * (1.0 - k) + .01 && fract(y * 2.2) < .5) col = vec3(.62, .56, .36);   // centre line
			} else col = vec3(.17, .16, .17);                                                         // pavements
		} else {
			float bc = floor(wp.z * 1.4 + seed);
			float bh = hv + 2.0 + 6.0 * hash(vec2(bc, 5.0)) * (1.0 - off / half_w * .6);
			if (y < bh) {
				col = vec3(.11, .10, .15);
				vec2 w = vec2(wp.z * 6.0, y * 3.0);
				if (hash(floor(w)) > .7 && fract(w.x) > .3 && fract(w.y) > .4) col = window_light(hash(floor(w) + 1.0)) * .55;
			}
		}
	}
	// pavement strip along the foot of the walls
	if (y < .3) col = vec3(.13, .13, .14);
	// Colours above are picked in sRGB; the unshaded output is linear.
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
}
