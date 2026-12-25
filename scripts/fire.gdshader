shader_type canvas_item;
// One blaze, painted into a rectangle: tongues that lick upwards, white-yellow at the
// root, red at the tips. The colour it is drawn with carries: r = its own seed, a = strength.

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 1.7) * 0.2;
}

varying vec4 tone;
void vertex() { tone = COLOR; }

void fragment() {
	float seed = tone.r * 40.0;
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 1.35 + seed;
	// The tongues sway more the higher they reach.
	p.x += (noise(vec2(t * 0.9, p.y * 2.2 + seed)) - 0.5) * 0.7 * p.y;
	float n = fbm(vec2(p.x * 3.2 + seed, p.y * 2.6 - t * 1.9));
	float wide = 0.92 * pow(max(0.0, 1.0 - p.y), 0.62) * smoothstep(-0.02, 0.10, p.y);
	float body = 1.0 - smoothstep(wide * 0.35, wide + 0.001, abs(p.x));
	float f = body * (n * 1.55 + 0.42 - p.y * 0.95);
	float a = smoothstep(0.20, 0.46, f);
	vec3 c = mix(vec3(0.80, 0.13, 0.03), vec3(1.0, 0.48, 0.08), smoothstep(0.28, 0.52, f));
	c = mix(c, vec3(1.0, 0.84, 0.36), smoothstep(0.50, 0.78, f));
	c = mix(c, vec3(1.0, 0.97, 0.82), smoothstep(0.80, 1.08, f));
	COLOR = vec4(c, a * tone.a * 0.94);
}
