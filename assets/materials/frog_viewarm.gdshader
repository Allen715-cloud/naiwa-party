shader_type spatial;
// 奶蛙 first-person arm: the baked skin with two clean-ups for what a punch turns toward the camera.
// V83: the bake has thin dark vertical streaks in the yellow band below the brown hand-to-arm fade; a short blur
// across them (along u, the streaks run along v) removes them and keeps the fade, skipping the black atlas background
// so island edges don't darken, and staying off the hand (vertex colour green).
// V81: the upper arm (vertex colour red, set by tools/frog_viewarm_v30.gd) takes the arm's own skin colour - the bake is
// dark where the inner upper arm met the body.
// V98: the hand closes into a fist. The arm has no finger bones, so the fingers are bent here, in the hand bone's own
// frame (hand_to_model / model_to_hand, set every frame by scripts/cat_feedback.gd): y runs wrist -> fingertips, the
// fingers spread across z (thumb on +z), the palm faces -x. Each finger bends at three joints (knuckle, middle, tip
// joint - hinges on the palm side), the thumb folds across the front of the curled fingers. curl 0 = open, 1 = fist;
// grip_open widens the fist round something thick (a bottle).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 skin : source_color = vec3(.95, .78, .3);
uniform float roughness_value = .6;
uniform float specular_value = .5;
uniform mat4 hand_to_model = mat4(1.0);
uniform mat4 model_to_hand = mat4(1.0);
uniform float curl = 0.0;
uniform float grip_open = 0.0;
// V100: the handle lies diagonally across the palm as in a real grip (index side further along the hand, little-finger
// side nearer the wrist), so the finger hinges run along a line tilted grip_tilt degrees from the hand's z; joint_y is
// measured in that tilted frame. An item can then point well forward without a wrist bent out of shape.
uniform float grip_tilt = 20.0;
uniform vec3 joint_y = vec3(.193, .24, .278);
uniform vec3 joint_deg = vec3(80.0, 95.0, 100.0);
uniform float pivot_x = -.075;
uniform float thumb_z = .072;
// V107: the closed hand's middle (hand frame): its fingers' normals lean out from here, so it shades as one smooth form
// and not every fold in the bent mesh.
uniform vec3 fist_center = vec3(-.09, .19, -.03);
uniform float fist_round = .6;
// V99: past the hand's brown fade the arm is plain skin (distance from the wrist; the elbow is at .305): the bake's inner
// elbow is a grey and orange patch where the arm was cut from the body, and a thumb-up grip turns it to the camera.
uniform float skin_from = .16;
varying float wrist_d;
// V99: the thumb swings from its root across the near side of the handle, next to the index finger (the top of the grip).
uniform vec3 thumb_root = vec3(-.02, .135, .095);
uniform vec3 thumb_rest = vec3(-.025, .09, .025);
uniform vec3 thumb_wrap = vec3(-.10, .025, -.065);

vec3 bend(vec3 p, float y0, float px, float a) {
	// a hinge across the hand (axis along z) at height y0 on the palm side; past it the finger turns toward -x
	float w = smoothstep(y0 - .03, y0 + .03, p.y);   // V107: wide, a tight fold crumpled the mesh
	float ang = a * w;
	vec2 d = vec2(p.x - px, p.y - y0);
	float c = cos(ang), s = sin(ang);
	return vec3(px + c * d.x - s * d.y, y0 + s * d.x + c * d.y, p.z);
}
mat3 axis_rot(vec3 axis, float a) {
	axis = normalize(axis);
	float c = cos(a), s = sin(a), t = 1.0 - c;
	return mat3(vec3(t * axis.x * axis.x + c, t * axis.x * axis.y + s * axis.z, t * axis.x * axis.z - s * axis.y),
		vec3(t * axis.x * axis.y - s * axis.z, t * axis.y * axis.y + c, t * axis.y * axis.z + s * axis.x),
		vec3(t * axis.x * axis.z + s * axis.y, t * axis.y * axis.z - s * axis.x, t * axis.z * axis.z + c));
}
vec3 fist_point(vec3 q) {
	float k = curl * (1.0 - .35 * grip_open);
	vec3 a = radians(joint_deg) * k;
	float thumb = smoothstep(thumb_z - .012, thumb_z + .012, q.z) * (1.0 - smoothstep(.235, .25, q.y));
	float tc = cos(radians(grip_tilt)), ts = sin(radians(grip_tilt));
	vec3 f = vec3(q.x, q.y * tc - q.z * ts, q.y * ts + q.z * tc);
	f = bend(f, joint_y.z, pivot_x, a.z);
	f = bend(f, joint_y.y, pivot_x, a.y);
	f = bend(f, joint_y.x, pivot_x, a.x);
	f = vec3(f.x, f.y * tc + f.z * ts, f.z * tc - f.y * ts);
	vec3 d0 = normalize(thumb_rest);
	vec3 d1 = normalize(thumb_wrap);
	float along = dot(q - thumb_root, d0);
	float turn = acos(clamp(dot(d0, d1), -1.0, 1.0)) * curl * (1.0 - .4 * grip_open) * smoothstep(-.01, .03, along);
	vec3 t = axis_rot(cross(d0, d1), turn) * (q - thumb_root) + thumb_root;
	return mix(f, t, thumb);
}
void vertex() {
	vec3 q = (model_to_hand * vec4(VERTEX, 1.0)).xyz;
	wrist_d = length(q);
	if (curl > 0.001 && COLOR.g > .05) {
		vec3 qn = normalize(mat3(model_to_hand) * NORMAL);
		vec3 f = fist_point(q);
		vec3 fn = normalize(fist_point(q + qn * .002) - f);
		float hw = clamp(COLOR.g / 1.5, 0.0, 1.0);
		VERTEX = mix(VERTEX, (hand_to_model * vec4(f, 1.0)).xyz, hw);
		float fingers = smoothstep(.13, .19, q.y) * curl * fist_round;
		fn = normalize(mix(fn, normalize(f - fist_center), fingers));
		NORMAL = normalize(mix(NORMAL, normalize(mat3(hand_to_model) * fn), hw));
	}
}
void fragment() {
	vec2 px = 1.0 / vec2(textureSize(albedo_tex, 0));
	vec3 c = texture(albedo_tex, UV).rgb;
	vec3 acc = vec3(0.0);
	float weight = 0.0;
	for (int i = -6; i <= 6; i++) {
		vec3 s = texture(albedo_tex, UV + vec2(float(i) * px.x, 0.0)).rgb;
		float w = step(.04, dot(s, vec3(.33)));
		acc += s * w;
		weight += w;
	}
	if (weight > 0.0) c = mix(acc / weight, c, COLOR.g);   // not on the hand (vertex colour green)
	// V99: the whole upper-arm zone is plain skin (the rolled grip turns its inner side to the camera: the bake there is
	// a grey and orange patch where the arm was cut from the body, not only dark texels).
	ALBEDO = mix(c, skin, max(COLOR.r, smoothstep(skin_from, skin_from + .06, wrist_d) * (1.0 - COLOR.g)));
	ROUGHNESS = roughness_value;
	SPECULAR = specular_value;
}
