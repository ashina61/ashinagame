shader_type canvas_item;
// The painted sea of the battle film: the water sways and glitters, the rocks stand still.

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 still = texture(TEXTURE, UV);
	float water = smoothstep(0.05, 0.16, still.b - still.r);
	vec2 p = UV * vec2(18.0, 52.0);
	vec2 sway = vec2(noise(p + vec2(TIME * 0.5, TIME * 0.2)), noise(p * 1.3 - vec2(TIME * 0.35, 0.0))) - 0.5;
	vec4 c = mix(still, texture(TEXTURE, UV + sway * vec2(0.012, 0.008)), water);
	// Small bright flecks along the ripples, and slow broad patches of light.
	vec2 q = UV * vec2(70.0, 210.0);
	float ripple = noise(q + vec2(TIME * 1.1, -TIME * 0.6)) * noise(q * 1.7 + vec2(-TIME * 0.8, TIME * 0.9));
	float patch_ = smoothstep(0.35, 0.75, noise(UV * vec2(5.0, 9.0) + vec2(TIME * 0.08, 0.0)));
	c.rgb += water * (smoothstep(0.50, 0.72, ripple) * patch_ * vec3(0.30, 0.33, 0.32) + sway.x * 0.05);
	COLOR = vec4(c.rgb, 1.0);
}
