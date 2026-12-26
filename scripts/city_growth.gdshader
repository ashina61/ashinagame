shader_type canvas_item;
// The town at the end of this stage over the town at its beginning. "mask" (city_mask.gdshader)
// says how far the new picture shows in every spot, now (r) and one level before (g).
// This paint covers the whole screen, on phones too: a spot reads only the pictures it needs.
uniform sampler2D bare : filter_linear_mipmap;
uniform sampler2D mask : filter_linear;
// 0 = the level before, 1 = this level.
uniform float grown = 1.0;
// The country round the town stays as it is.
uniform bool grows = true;
// Where the two halves of the town cover the country altogether (left, top, right, bottom in UV).
uniform vec4 covered = vec4(2.0, 2.0, 2.0, 2.0);
// Size of the picture on the map: wind and waves are measured in it.
uniform vec2 extent = vec2(2760.0, 3120.0);
#include "res://scripts/snow.gdshaderinc"
#include "res://scripts/ground_part.gdshaderinc"
#include "res://scripts/water.gdshaderinc"

void fragment() {
	if (UV.x > covered.x && UV.x < covered.z && UV.y > covered.y && UV.y < covered.w) {
		discard;
	}
	vec2 whole = on_ground(UV);
	float there = 1.0;
	if (grows) {
		vec2 m = texture(mask, UV).rg;
		there = mix(m.g, m.r, grown);
	}
	vec4 c = there > 0.004 ? texture(TEXTURE, UV) : vec4(0.0);
	if (there < 0.996) {
		c = mix(texture(bare, UV), c, there);
	}
	// What moves in the picture: the sea, and the leaves in the wind.
	vec2 p = whole * extent;
	float blue = smoothstep(0.02, 0.12, c.b - c.r);
	Water w;
	w.sea = 0.0;
	if (blue > 0.0) {
		w = water(whole, p, TIME);
		w.sea *= blue;
	}
	float leaf = smoothstep(0.03, 0.10, c.g - max(c.r, c.b)) * (1.0 - w.sea);
	vec2 wind = vec2(sin(TIME * 1.6 + p.x * 0.013 + p.y * 0.021) + 0.5 * sin(TIME * 3.7 + p.x * 0.31), 0.0) * 0.75 * leaf;
	vec2 moved = UV + (w.sea > 0.0 ? w.bend * 3.4 * w.sea : vec2(0.0)) / (extent * part.zw) + wind / (extent * part.zw);
	if (leaf + w.sea > 0.02) {
		c = there > 0.004 ? texture(TEXTURE, moved) : vec4(0.0);
		if (there < 0.996) {
			c = mix(texture(bare, moved), c, there);
		}
	}
	COLOR = c;
	if (snow > 0.0) {
		COLOR.rgb = snowed(COLOR.rgb, p, 0.62, w.sea, 0.95);
	}
	COLOR.rgb = watered(COLOR.rgb, w, p, TIME, 1.0);
	COLOR.a = c.a * melting(UV);
}
