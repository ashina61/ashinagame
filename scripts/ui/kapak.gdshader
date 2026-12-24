shader_type canvas_item;
// The cover comes alive. The mask (tools/gorsel/kapak_maske.py) tells the shader what
// is what: red = how near (the hero most), green = cloth in the wind, blue = water.
uniform sampler2D mask : filter_linear, hint_default_black;
uniform vec2 sun = vec2(0.02, 0.35);
const vec2 DOTS = vec2(1080.0, 2376.0);

float glitter(vec2 p, vec2 cell, float t) {
	// One small streak of sun in every cell, each at its own place and moment.
	vec2 id = floor(p / cell);
	vec4 h = fract(sin(vec4(dot(id, vec2(12.9, 78.2)), dot(id, vec2(39.3, 11.1)), dot(id, vec2(73.1, 52.2)), dot(id, vec2(27.6, 57.5)))) * 43758.5453);
	vec2 d = (fract(p / cell) - mix(vec2(0.25), vec2(0.75), h.xy)) * cell;
	float spot = smoothstep(1.0, 0.0, length(d / vec2(cell.x * 0.16, cell.y * 0.10)));
	return spot * pow(max(0.0, sin(t * (0.7 + h.z) + h.w * 6.283)), 10.0);
}

void fragment() {
	vec3 what = texture(mask, UV).rgb;
	vec2 p = UV * DOTS;
	// The eye sways a little: near things move against the far ones.
	vec2 sway = vec2(sin(TIME * 0.42), 0.45 * sin(TIME * 0.31 + 1.0)) * 9.0 * (what.r - 0.35);
	vec2 wave = vec2(sin(p.y * 0.075 + TIME * 1.4) + 0.5 * sin(p.y * 0.021 + p.x * 0.012 - TIME * 0.8), cos(p.x * 0.03 + p.y * 0.05 + TIME * 1.1)) * vec2(2.4, 1.6) * what.b;
	float run = p.x * 0.030 + p.y * 0.012 - TIME * 3.4;
	vec2 wind = vec2(0.6 * cos(run), sin(run) + 0.4 * sin(run * 1.9 + 1.0)) * 5.0 * what.g;
	COLOR = texture(TEXTURE, UV + (sway + wave + wind) / DOTS);
	COLOR.rgb *= 1.0 + 0.09 * what.g * cos(run);
	COLOR.rgb += vec3(1.0, 0.86, 0.60) * (glitter(p, vec2(74.0, 30.0), TIME) + glitter(p + 31.0, vec2(113.0, 44.0), TIME * 0.8)) * 0.6 * what.b;
	// Broad shafts of light from the setting sun on the left; the hero stands before them.
	vec2 d = UV - sun;
	float a = atan(d.y, d.x);
	float ray = 0.5 + 0.5 * sin(a * 17.0 + TIME * 0.16) * sin(a * 7.0 - TIME * 0.11);
	COLOR.rgb += vec3(1.0, 0.74, 0.42) * ray * 0.11 * smoothstep(0.75, 0.05, length(d * vec2(0.8, 1.0))) * smoothstep(0.02, 0.20, length(d)) * (1.0 - 0.8 * what.r);
}
