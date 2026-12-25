shader_type canvas_item;
// The ground of a town under attack. The neighbourhood's houses are part of the picture; "who" says
// which house drew a point (red + 200 green, 0 = none). A house that falls sinks into its own
// outline and leaves what the picture of the ruined town shows there.
uniform sampler2D ruins : filter_linear_mipmap;
uniform sampler2D who : filter_nearest;
// One texel for each house: r = how far it has sunk, g = soot, b = its height in 1/255 of the picture.
uniform sampler2D state : filter_nearest;
// Where "ruins" and "who" begin and end, in the picture's own height.
uniform vec2 span = vec2(0.09, 0.84);
uniform vec2 extent = vec2(2760.0, 3120.0);
#include "res://scripts/ground_part.gdshaderinc"
#include "res://scripts/water.gdshaderinc"

float number(vec2 q) {
	vec2 c = floor(texture(who, q).rg * 255.0 + 0.5);
	return c.r < 0.5 ? 0.0 : c.r + 200.0 * c.g;
}

vec3 house(float n) {
	return n < 0.5 ? vec3(0.0) : texelFetch(state, ivec2(int(n + 0.5) - 1, 0), 0).rgb;
}

void fragment() {
	vec2 g = on_ground(UV);
	vec4 whole = texture(TEXTURE, UV);
	Water w = water(g, g * extent, TIME);
	w.sea *= smoothstep(0.02, 0.12, whole.b - whole.r);
	if (w.sea > 0.0) {
		whole = texture(TEXTURE, UV + w.bend * 3.4 * w.sea / (extent * part.zw));
	}
	vec2 q = vec2(g.x, (g.y - span.x) / (span.y - span.x));
	if (q.y > 0.0 && q.y < 1.0) {
		vec2 size = vec2(textureSize(who, 0));
		vec2 at = q * size - 0.5;
		vec2 f = fract(at);
		vec2 one = 1.0 / size;
		vec2 c = (floor(at) + 0.5) * one;
		float near = 0.0, most = -1.0, down = 0.0, soot = 0.0;
		vec3 its = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			vec2 o = vec2(float(i % 2), float(i / 2));
			float n = number(c + o * one);
			vec3 h = house(n);
			float w = mix(1.0 - f.x, f.x, o.x) * mix(1.0 - f.y, f.y, o.y);
			soot += w * h.g;
			if (h.r > 0.0) {
				down += w;
				if (w > most) { most = w; near = n; its = h; }
			}
		}
		whole.rgb *= 1.0 - 0.6 * soot;
		if (down > 0.0) {
			// What is left standing has slid down by as much as the house has sunk.
			vec2 up = vec2(q.x, q.y - its.r * its.b / (span.y - span.x));
			bool still = its.r < 1.0 && abs(number(up) - near) < 0.5;
			vec3 seen = still ? textureLod(TEXTURE, (vec2(up.x, mix(span.x, span.y, up.y)) - part.xy) / part.zw, 0.0).rgb * (1.0 - 0.6 * its.g) : textureLod(ruins, q, 0.0).rgb;
			whole.rgb = mix(whole.rgb, still ? seen : texture(ruins, q).rgb, smoothstep(0.25, 0.75, down));
		}
	}
	COLOR.rgb = watered(whole.rgb, w, g * extent, TIME, 1.0);
	COLOR.a = melting(UV);
}
