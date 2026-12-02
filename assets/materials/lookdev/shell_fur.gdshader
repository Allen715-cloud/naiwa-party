shader_type spatial;
// V117 lookdev: one shell of shell-texture fur. Chain ~20 of these through next_pass,
// each with its own `shell` (0 = skin, 1 = tips). Works on the skinned mesh as is.
render_mode cull_back, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D strands : filter_nearest, repeat_enable;
uniform float shell = 0.5;
uniform float fur_len = 0.06;
uniform float density = 1.6;
uniform float droop = 0.35;

void vertex() {
	VERTEX += NORMAL * fur_len * shell;
	VERTEX.y -= shell * shell * fur_len * droop;
}

void fragment() {
	float n = texture(strands, UV * density).r;
	// Strands taper: each texel is one hair, thinner toward the tip.
	vec2 cell = fract(UV * density * vec2(textureSize(strands, 0)));
	float r = length(cell - 0.5) * 2.0;
	if (n < shell * 0.85 + 0.05 || r > (1.0 - shell) * 1.2 + 0.15) discard;
	vec3 c = texture(base_tex, UV).rgb;
	ALBEDO = c * mix(0.5, 1.08, shell);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	BACKLIGHT = c * 0.25 * shell;
}
