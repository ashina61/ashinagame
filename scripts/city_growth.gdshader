shader_type canvas_item;
// The town at the end of this stage over the town at its beginning. "reveal"
// holds, texel by texel, the Divan level at which that spot changes (0 = the
// same in both).
uniform sampler2D bare : filter_linear_mipmap;
uniform sampler2D reveal : filter_nearest;
uniform float level = 1.0;
// Size of the picture on the map: wind and waves are measured in it.
uniform vec2 extent = vec2(2760.0, 3120.0);

float built(vec2 uv) {
	return clamp(level - texture(reveal, uv).r * 255.0 + 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 size = vec2(textureSize(reveal, 0));
	vec2 at = UV * size - 0.5;
	vec2 f = fract(at);
	vec2 step = 1.0 / size;
	vec2 uv = (floor(at) + 0.5) * step;
	float there = mix(mix(built(uv), built(uv + vec2(step.x, 0.0)), f.x),
		mix(built(uv + vec2(0.0, step.y)), built(uv + step), f.x), f.y);
	// What moves in the picture: the sea runs in slow waves, leaves stir in the wind.
	vec4 still = mix(texture(bare, UV), texture(TEXTURE, UV), there);
	vec2 p = UV * extent;
	float shore = smoothstep(extent.y * 0.70, extent.y * 0.78, p.y);
	float sea = smoothstep(0.07, 0.20, still.b - still.r) * shore;
	float leaf = smoothstep(0.03, 0.10, still.g - max(still.r, still.b)) * (1.0 - sea);
	vec2 wave = vec2(sin(p.y * 0.085 + p.x * 0.021 + TIME * 1.25), cos(p.x * 0.047 - p.y * 0.05 + TIME * 0.95)) * 2.6 * sea;
	vec2 wind = vec2(sin(TIME * 1.6 + p.x * 0.013 + p.y * 0.021) + 0.5 * sin(TIME * 3.7 + p.x * 0.31), 0.0) * 0.75 * leaf;
	vec2 moved = UV + (wave + wind) / extent;
	COLOR = mix(texture(bare, moved), texture(TEXTURE, moved), there);
	// Sunlight glinting on the water.
	float g = sin(p.x * 0.23 + TIME * 1.7) * sin(p.y * 0.41 - TIME * 1.3 + p.x * 0.05) * sin((p.x + p.y) * 0.031 + TIME * 0.6);
	COLOR.rgb += vec3(1.0, 0.95, 0.82) * smoothstep(0.62, 0.95, g) * 0.20 * sea;
}
