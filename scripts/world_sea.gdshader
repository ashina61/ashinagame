shader_type canvas_item;
// The open sea: one painted wave texture sliding over itself, with slow
// patches of lighter and darker water so the repeat does not show.
uniform sampler2D waves : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 extent = vec2(6000.0, 4000.0);

void fragment() {
	vec2 p = UV * extent;
	vec3 a = texture(waves, p / 620.0 + vec2(TIME * 0.006, TIME * 0.003)).rgb;
	vec3 b = texture(waves, p.yx / 910.0 - vec2(TIME * 0.004, TIME * 0.005)).rgb;
	vec3 sea = mix(a, b, 0.5);
	float patch_ = sin(p.x * 0.0021 + 1.3) * sin(p.y * 0.0029 + 0.4) + 0.6 * sin(p.x * 0.0047 + p.y * 0.0038);
	sea *= 1.0 + patch_ * 0.12;
	COLOR = vec4(sea, 1.0);
}
