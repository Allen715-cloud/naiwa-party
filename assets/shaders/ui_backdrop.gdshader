shader_type canvas_item;
// V48 full-screen map backdrop: slow Ken Burns drift, optional soft blur, vignette and dim.
uniform float blur = 0.0;
uniform float zoom_amp = 0.06;
uniform float speed = 0.07;
uniform float dim = 0.0;
uniform float vignette = 0.5;
uniform float seed = 0.0;

void fragment() {
	float s = TIME * speed + seed;
	float z = 1.04 + zoom_amp * (0.5 - 0.5 * cos(s));
	vec2 drift = vec2(sin(s * 0.7), cos(s * 0.5)) * zoom_amp * 0.18;
	vec2 uv = (UV - 0.5) / z + 0.5 + drift;
	vec4 c = vec4(0.0);
	if (blur > 0.01) {
		float w = 0.0;
		for (int x = -3; x <= 3; x++) {
			for (int y = -3; y <= 3; y++) {
				float k = exp(-float(x * x + y * y) / 6.0);
				c += texture(TEXTURE, uv + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE * blur) * k;
				w += k;
			}
		}
		c /= w;
	} else {
		c = texture(TEXTURE, uv);
	}
	float v = smoothstep(0.95, 0.25, length((UV - 0.5) * vec2(1.0, 0.85)));
	c.rgb *= mix(1.0, v, vignette) * (1.0 - dim);
	COLOR = vec4(c.rgb, 1.0);
}
