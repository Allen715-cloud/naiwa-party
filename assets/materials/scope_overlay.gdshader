shader_type canvas_item;
// V101: looking through the rifle's scope. Black round the lens, a soft dark rim inside it, a duplex reticle (thin in the
// middle, heavy posts toward the edge, small range ticks) and a red dot. open: 0 clear .. 1 fully in the scope; aspect:
// screen width / height; kick: recoil (the lens jumps up a little); reticle: black by day, lit red in the dark.
uniform float open = 0.0;
uniform float aspect = 1.78;
uniform float kick = 0.0;
uniform vec3 reticle : source_color = vec3(.02, .02, .025);
void fragment() {
	vec2 p = (UV - .5) * vec2(aspect, 1.0);
	vec2 d = p - vec2(0.0, -kick * .035);
	float r = length(d);
	float R = .46;
	float black = smoothstep(R - .008, R + .004, r);
	float rim = smoothstep(R - .10, R, r) * .6;
	float px = 1.0 / 900.0;
	// thin hairs, heavy posts from .2 out to the rim
	float wx = mix(.9, 3.6, step(.20, abs(d.x))) * px;
	float wy = mix(.9, 3.6, step(.20, abs(d.y))) * px;
	float hair = max(1.0 - smoothstep(wx, wx + px, abs(d.y)), 1.0 - smoothstep(wy, wy + px, abs(d.x)));
	// range ticks every .05 along the lower thin hair and across the thin horizontal
	float tick_v = (1.0 - smoothstep(.008, .008 + px, abs(d.x))) * (1.0 - smoothstep(px, 2.0 * px, abs(mod(d.y + .025, .05) - .025))) * step(.02, d.y) * step(d.y, .19);
	float tick_h = (1.0 - smoothstep(.008, .008 + px, abs(d.y))) * (1.0 - smoothstep(px, 2.0 * px, abs(mod(d.x + .025, .05) - .025))) * step(.02, abs(d.x)) * step(abs(d.x), .19);
	float lines = max(hair, max(tick_v, tick_h));
	float dot_c = 1.0 - smoothstep(.0035, .0035 + px, r);
	vec3 col = mix(vec3(0.0), reticle, lines * (1.0 - black));
	col = mix(col, vec3(1.0, .12, .08), dot_c);
	float a = max(max(black, rim), max(lines, dot_c));
	COLOR = vec4(col, a * open);
}
