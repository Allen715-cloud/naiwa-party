shader_type spatial;
// V118 map look (from the V117 lookdev): one world-space PBR surface for code-built geometry (no UVs needed).
// Same triplanar convention as StandardMaterial3D world triplanar, plus what the flat
// palette materials lacked: large-scale tone variation, height grime, roughness breakup,
// puddles, bump from noise and analytic corrugation.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float tex_scale = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.6;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float specular : hint_range(0.0, 1.0) = 0.5;

uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_noise : filter_linear_mipmap, repeat_enable;
uniform float macro_scale = 0.03;
uniform float macro_strength = 0.22;
uniform float detail_scale = 0.6;
uniform float rough_var = 0.18;
uniform float bump = 0.25;

uniform vec3 grime_color : source_color = vec3(0.22, 0.19, 0.15);
uniform float grime_height = 3.5;
uniform float grime_strength = 0.0;
uniform float dust = 0.0;

uniform float corrugate = 0.0;
uniform float corrugate_period = 0.8;
uniform float puddles = 0.0;
uniform float scuffs = 0.0;
// Plush/toy look: velvet rim (felt, fabric) and a soft lacquer coat (toy plastic).
uniform float soft_rim = 0.0;
uniform float vertex_color_amount = 1.0; // kit meshes carry baked grime/AO in vertex colour
uniform float coat = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 tri_weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / max(w.x + w.y + w.z, 1e-4);
}

float tri1(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.xy).r * w.z + texture(t, p.xz).r * w.y + texture(t, p.zy).r * w.x;
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec3 w = tri_weights(n);

	// Base colour: same mapping as Godot's world triplanar (y flipped).
	vec3 tp = wpos * tex_scale * vec3(1.0, -1.0, 1.0);
	vec4 tex = texture(albedo_tex, tp.xy) * w.z + texture(albedo_tex, tp.xz) * w.y + texture(albedo_tex, tp.zy * vec2(-1.0, 1.0)) * w.x;
	vec3 base = tex.rgb * albedo.rgb * mix(vec3(1.0), COLOR.rgb, vertex_color_amount);

	float macro = tri1(macro_noise, wpos * macro_scale, w);
	float macro2 = tri1(macro_noise, wpos * macro_scale * 2.7 + vec3(17.0, 3.0, 41.0), w);
	float detail = tri1(detail_noise, wpos * detail_scale, w);

	// Large-scale tone variation breaks the "one flat colour per object" look.
	base *= mix(1.0 - macro_strength, 1.0 + macro_strength * 0.5, macro);

	// Grime collects low on walls and objects; dust settles on top faces.
	float low = 1.0 - smoothstep(0.0, grime_height, wpos.y - 0.02);
	float g = grime_strength * low * smoothstep(0.25, 0.75, macro2 * 0.6 + detail * 0.4) * (1.0 - w.y * 0.6);
	base = mix(base, base * grime_color * 2.2, clamp(g, 0.0, 1.0));
	float d = dust * smoothstep(0.6, 0.95, n.y) * smoothstep(0.35, 0.8, macro2);
	base = mix(base, vec3(0.62, 0.58, 0.52), d * 0.35);

	float r = clamp(roughness + (detail - 0.5) * rough_var * 2.0 + g * 0.25 + d * 0.3, 0.04, 1.0);

	// Floors: scuff marks and shallow puddles (low roughness, slightly darker).
	float sc = scuffs * smoothstep(0.62, 0.7, tri1(detail_noise, wpos * detail_scale * 0.13 + vec3(5.0), w)) * w.y;
	base *= 1.0 - sc * 0.35;
	float p = puddles * smoothstep(0.58, 0.66, macro2) * w.y;
	base *= 1.0 - p * 0.35;
	r = mix(r, 0.06, p);

	// Height field for bump: noise + corrugation across vertical walls.
	float h = detail * bump;
	float vert = 1.0 - smoothstep(0.35, 0.6, abs(n.y));
	if (corrugate > 0.0) {
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n + vec3(1e-4)));
		float s = dot(wpos, t) / corrugate_period;
		float fade = clamp(1.0 - fwidth(s) * 1.6, 0.0, 1.0);
		h += sin(s * 6.2831853) * corrugate * vert * fade;
		// Panel seams catch dirt.
		base *= 1.0 - 0.18 * vert * smoothstep(0.85, 1.0, sin(s * 6.2831853)) * fade;
	}
	// Surface-gradient bump (Mikkelsen), world space, no tangents needed.
	vec3 dpdx = dFdx(wpos);
	vec3 dpdy = dFdy(wpos);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 nb = normalize(abs(det) * n - grad);

	ALBEDO = base;
	ROUGHNESS = r;
	METALLIC = metallic;
	SPECULAR = specular;
	RIM = soft_rim;
	RIM_TINT = 0.6;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(nb, 0.0)).xyz);
}
