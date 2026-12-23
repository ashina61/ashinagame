shader_type canvas_item;
// The open sea: one painted wave texture sliding over itself, with slow
// patches of lighter and darker water so the repeat does not show.
uniform sampler2D waves : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 extent = vec2(6000.0, 4000.0);

float glitter(vec2 p, vec2 cell, float t) {
	// One small streak of sun in every cell, each at its own place and moment.
	vec2 id = floor(p / cell);
	vec4 h = fract(sin(vec4(dot(id, vec2(12.9, 78.2)), dot(id, vec2(39.3, 11.1)), dot(id, vec2(73.1, 52.2)), dot(id, vec2(27.6, 57.5)))) * 43758.5453);
	vec2 d = (fract(p / cell) - mix(vec2(0.25), vec2(0.75), h.xy)) * cell;
	float spot = smoothstep(1.0, 0.0, length(d / vec2(cell.x * 0.16, cell.y * 0.10)));
	return spot * pow(max(0.0, sin(t * (0.7 + h.z) + h.w * 6.283)), 10.0);
}

void fragment() {
	vec2 p = UV * extent;
	vec3 a = texture(waves, p / 620.0 + vec2(TIME * 0.006, TIME * 0.003)).rgb;
	vec3 b = texture(waves, p.yx / 910.0 - vec2(TIME * 0.004, TIME * 0.005)).rgb;
	vec3 sea = mix(a, b, 0.5);
	float patch_ = sin(p.x * 0.0021 + 1.3) * sin(p.y * 0.0029 + 0.4) + 0.6 * sin(p.x * 0.0047 + p.y * 0.0038);
	sea *= 1.0 + patch_ * 0.12;
	sea += vec3(1.0, 0.95, 0.82) * (glitter(p, vec2(64.0, 30.0), TIME) + glitter(p + 23.0, vec2(97.0, 41.0), TIME * 0.8)) * 0.30;
	COLOR = vec4(sea, 1.0);
}
