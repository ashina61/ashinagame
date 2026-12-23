shader_type canvas_item;
// The cover comes alive: the sea runs in slow waves and glints, light drifts
// through the evening haze over the town.
uniform float shore = 0.70;

void fragment() {
	vec4 still = texture(TEXTURE, UV);
	float sea = smoothstep(shore, shore + 0.02, UV.y) * smoothstep(0.02, 0.16, still.b - still.r);
	vec2 p = UV * vec2(1080.0, 2400.0);
	vec2 wave = vec2(sin(p.y * 0.075 + TIME * 1.4) + 0.5 * sin(p.y * 0.021 + p.x * 0.012 - TIME * 0.8), cos(p.x * 0.03 + p.y * 0.05 + TIME * 1.1));
	COLOR = texture(TEXTURE, UV + wave * vec2(2.6, 1.8) * sea / vec2(1080.0, 2400.0));
	float glint = sin(p.x * 0.10 + TIME * 1.9) * sin(p.y * 0.22 - TIME * 1.4 + p.x * 0.03) * sin((p.x - p.y) * 0.017 + TIME * 0.7);
	COLOR.rgb += vec3(1.0, 0.86, 0.60) * smoothstep(0.55, 0.95, glint) * 0.34 * sea;
	// Broad shafts of light from the setting sun on the left.
	vec2 d = UV - vec2(0.06, 0.27);
	float a = atan(d.y, d.x);
	float ray = 0.5 + 0.5 * sin(a * 17.0 + TIME * 0.16) * sin(a * 7.0 - TIME * 0.11);
	COLOR.rgb += vec3(1.0, 0.74, 0.42) * ray * 0.13 * smoothstep(0.62, 0.05, length(d * vec2(0.8, 1.0))) * (1.0 - sea);
}
