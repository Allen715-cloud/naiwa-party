shader_type spatial;
// V68: pool water - two scrolling wave normal maps, clear turquoise that turns to a mirror-like sheen at
// grazing angles, and soft caustic shimmer. Used for every sunken pool (arena_features swaps it in).
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
uniform vec4 water_color : source_color = vec4(.30, .66, .70, .50);
uniform vec4 sheen_color : source_color = vec4(.78, .92, .94, .86);
uniform sampler2D wave_normal : hint_normal;
uniform sampler2D shimmer : hint_default_black;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = world.xz;
	vec3 a = texture(wave_normal, p * .07 + TIME * vec2(.018, .011)).rgb;
	vec3 b = texture(wave_normal, p * .11 - TIME * vec2(.013, .021)).rgb;
	NORMAL_MAP = normalize(a + b - 1.0);
	NORMAL_MAP_DEPTH = .7;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float glint = texture(shimmer, p * .09 + TIME * vec2(.01, -.014)).r * texture(shimmer, p * .13 - TIME * vec2(.016, .006)).r;
	ALBEDO = mix(water_color.rgb, sheen_color.rgb, fres) + vec3(.9, 1.0, 1.0) * smoothstep(.28, .5, glint) * .22;
	ALPHA = mix(water_color.a, sheen_color.a, fres);
	ROUGHNESS = .04;
	SPECULAR = .75;
}
