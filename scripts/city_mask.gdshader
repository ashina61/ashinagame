shader_type canvas_item;
// Painted once for every level of the Divan (city_growth.gd), so that the ground need not ask a dozen
// times for each spot whether it has changed yet: r = how far the new picture shows at this level,
// g = how far it did at the level before. "reveal" holds the level at which a spot changes.
uniform sampler2D reveal : filter_nearest;
uniform float level = 1.0;

vec2 built(vec2 uv) {
	return clamp(vec2(level, level - 1.0) - texture(reveal, uv).r * 255.0 + 1.0, vec2(0.0), vec2(1.0));
}

void fragment() {
	vec2 one = 1.0 / vec2(textureSize(reveal, 0));
	vec2 near = one * 0.5;
	vec2 there = (built(UV + near) + built(UV - near) + built(UV + vec2(near.x, -near.y)) + built(UV + vec2(-near.x, near.y))) * 0.25;
	// Grass does not end as if cut with a knife where new ground begins.
	vec2 far = one * 3.0;
	vec2 round_ = built(UV + vec2(far.x, 0.0)) + built(UV - vec2(far.x, 0.0)) + built(UV + vec2(0.0, far.y)) + built(UV - vec2(0.0, far.y));
	near = one * 1.6;
	round_ += built(UV + near) + built(UV - near) + built(UV + vec2(near.x, -near.y)) + built(UV + vec2(-near.x, near.y));
	COLOR = vec4(there * 0.2 + round_ * 0.1, 0.0, 1.0);
}
