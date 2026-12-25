shader_type canvas_item;
// The town at the end of this stage over the town at its beginning. "reveal"
// holds, texel by texel, the Divan level at which that spot changes (0 = the
// same in both).
uniform sampler2D bare : filter_linear_mipmap;
uniform sampler2D reveal : filter_nearest;
uniform float level = 1.0;
// The country round the town stays as it is.
uniform bool grows = true;
// Size of the picture on the map: wind and waves are measured in it.
uniform vec2 extent = vec2(2760.0, 3120.0);
#include "res://scripts/snow.gdshaderinc"
#include "res://scripts/ground_part.gdshaderinc"
#include "res://scripts/water.gdshaderinc"

float built(vec2 uv) {
	return clamp(level - texture(reveal, uv).r * 255.0 + 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 whole = on_ground(UV);
	float there = 0.0;
	if (grows) {
		vec2 size = vec2(textureSize(reveal, 0));
		vec2 at = UV * size - 0.5;
		vec2 f = fract(at);
		vec2 step = 1.0 / size;
		vec2 uv = (floor(at) + 0.5) * step;
		there = mix(mix(built(uv), built(uv + vec2(step.x, 0.0)), f.x),
			mix(built(uv + vec2(0.0, step.y)), built(uv + step), f.x), f.y);
		// Grass does not end as if cut with a knife where new ground begins.
		vec2 far = step * 3.0;
		float round_ = built(UV + vec2(far.x, 0.0)) + built(UV - vec2(far.x, 0.0)) + built(UV + vec2(0.0, far.y)) + built(UV - vec2(0.0, far.y));
		vec2 near = step * 1.6;
		round_ += built(UV + near) + built(UV - near) + built(UV + vec2(near.x, -near.y)) + built(UV + vec2(-near.x, near.y));
		there = there * 0.2 + round_ * 0.1;
	}
	// What moves in the picture: the sea, and the leaves in the wind.
	vec4 still = grows ? mix(texture(bare, UV), texture(TEXTURE, UV), there) : texture(TEXTURE, UV);
	vec2 p = whole * extent;
	Water w = water(whole, p, TIME);
	w.sea *= smoothstep(0.02, 0.12, still.b - still.r);
	float leaf = smoothstep(0.03, 0.10, still.g - max(still.r, still.b)) * (1.0 - w.sea);
	vec2 wind = vec2(sin(TIME * 1.6 + p.x * 0.013 + p.y * 0.021) + 0.5 * sin(TIME * 3.7 + p.x * 0.31), 0.0) * 0.75 * leaf;
	vec2 moved = UV + (w.bend * 3.4 * w.sea + wind) / (extent * part.zw);
	COLOR = grows ? mix(texture(bare, moved), texture(TEXTURE, moved), there) : texture(TEXTURE, moved);
	if (snow > 0.0) {
		COLOR.rgb = snowed(COLOR.rgb, p, 0.62, w.sea, 0.95);
	}
	COLOR.rgb = watered(COLOR.rgb, w, p, TIME, 1.0);
	COLOR.a = melting(UV);
}
