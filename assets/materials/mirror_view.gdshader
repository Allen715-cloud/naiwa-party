shader_type spatial;
// V76 mirror maze: a mirror panel showing its reflection camera's view (scripts/mirrors.gd). The picture is
// placed by world position on the panel (the reflection camera's off-axis frustum covers exactly the panel),
// so no UV or flip bookkeeping. The mirror camera renders with a linear tonemap; the scene's own tonemap
// is then applied once, here, like any other surface.
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform vec3 centre;
uniform vec3 right;
uniform vec3 up;
uniform vec2 size;
uniform vec3 tint = vec3(.93, .97, .98);
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 d = world - centre;
	vec2 uv = vec2(dot(d, right) / size.x + .5, .5 - dot(d, up) / size.y);
	vec3 c = texture(view, uv).rgb * tint;
	// A faint sheen toward grazing angles, like real glass on silver.
	float graze = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(c, vec3(.85, .9, .92), graze * graze * .25);
}
