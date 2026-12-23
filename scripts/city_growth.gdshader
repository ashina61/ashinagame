shader_type canvas_item;
// The painted town with everything its stage will ever have, over the same
// ground still empty. "reveal" holds, texel by texel, the Divan level at which
// the house, tree or well painted there appears (0 = always there).
uniform sampler2D bare : filter_linear_mipmap;
uniform sampler2D reveal : filter_nearest;
uniform float level = 1.0;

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
	COLOR = mix(texture(bare, UV), texture(TEXTURE, UV), there);
}
