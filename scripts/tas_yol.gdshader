shader_type canvas_item;
// The earth roads of an island paved with stones where the grey map `roads` says so.
uniform sampler2D roads : filter_linear_mipmap;

float cell(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }

void fragment() {
	vec4 c = COLOR;
	float on = texture(roads, UV).r;
	if (on > 0.02) {
		vec2 q = UV / TEXTURE_PIXEL_SIZE / vec2(10.0, 7.0);      // flat stones seen from a slant
		q.x += cell(vec2(floor(q.y), 3.0));
		vec2 f = abs(fract(q) - 0.5);
		float fine = clamp(1.5 - 2.0 * fwidth(UV.y / TEXTURE_PIXEL_SIZE.y / 7.0), 0.0, 1.0);      // from far away the stones run together
		float stone = 0.95 + 0.34 * (cell(floor(q)) - 0.5) * fine;
		float joint = smoothstep(0.36, 0.5, max(f.x, f.y));
		float light = dot(c.rgb, vec3(0.3, 0.59, 0.11)) / 0.46;
		vec3 paved = vec3(0.66, 0.61, 0.53) * stone * (1.0 - 0.26 * mix(0.25, joint, fine)) * clamp(light, 0.45, 1.25);
		c.rgb = mix(c.rgb, paved, 0.88 * smoothstep(0.15, 0.6, on));
	}
	COLOR = c;
}
