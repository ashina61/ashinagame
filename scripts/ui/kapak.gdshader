shader_type canvas_item;
// The cover comes alive: the sea runs in slow waves and glints, light drifts
// through the evening haze over the town.
uniform float shore = 0.70;

float glitter(vec2 p, vec2 cell, float t) {
	// One small streak of sun in every cell, each at its own place and moment.
	vec2 id = floor(p / cell);
	vec4 h = fract(sin(vec4(dot(id, vec2(12.9, 78.2)), dot(id, vec2(39.3, 11.1)), dot(id, vec2(73.1, 52.2)), dot(id, vec2(27.6, 57.5)))) * 43758.5453);
	vec2 d = (fract(p / cell) - mix(vec2(0.25), vec2(0.75), h.xy)) * cell;
	float spot = smoothstep(1.0, 0.0, length(d / vec2(cell.x * 0.16, cell.y * 0.10)));
	return spot * pow(max(0.0, sin(t * (0.7 + h.z) + h.w * 6.283)), 10.0);
}

void fragment() {
	vec4 still = texture(TEXTURE, UV);
	float sea = smoothstep(shore, shore + 0.02, UV.y) * smoothstep(0.02, 0.16, still.b - still.r);
	vec2 p = UV * vec2(1080.0, 2400.0);
	vec2 wave = vec2(sin(p.y * 0.075 + TIME * 1.4) + 0.5 * sin(p.y * 0.021 + p.x * 0.012 - TIME * 0.8), cos(p.x * 0.03 + p.y * 0.05 + TIME * 1.1));
	COLOR = texture(TEXTURE, UV + wave * vec2(2.6, 1.8) * sea / vec2(1080.0, 2400.0));
	COLOR.rgb += vec3(1.0, 0.86, 0.60) * (glitter(p, vec2(74.0, 30.0), TIME) + glitter(p + 31.0, vec2(113.0, 44.0), TIME * 0.8)) * 0.6 * sea;
	// Broad shafts of light from the setting sun on the left.
	vec2 d = UV - vec2(0.06, 0.27);
	float a = atan(d.y, d.x);
	float ray = 0.5 + 0.5 * sin(a * 17.0 + TIME * 0.16) * sin(a * 7.0 - TIME * 0.11);
	COLOR.rgb += vec3(1.0, 0.74, 0.42) * ray * 0.075 * smoothstep(0.62, 0.05, length(d * vec2(0.8, 1.0))) * smoothstep(0.02, 0.20, length(d)) * (1.0 - sea);
}
