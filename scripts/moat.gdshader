shader_type canvas_item;
// The moat before the wall: its water stirs a little and carries the sky, all else stands still.
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
#include "res://scripts/snow.gdshaderinc"
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// Water is the only thing here that is greener than it is red.
	float wet = smoothstep(0.0, 0.035, c.g - c.r) * c.a;
	if (wet > 0.0) {
		vec4 a = texture(ripples, at * vec2(0.011, 0.017) + TIME * vec2(0.010, 0.006));
		vec4 b = texture(ripples, at.yx * vec2(0.023, 0.015) - TIME * vec2(0.013, 0.009));
		float crest = a.r + b.r - 1.0;
		c.rgb *= 1.0 + crest * 0.45 * wet;
		c.rgb += vec3(0.42, 0.52, 0.50) * smoothstep(0.10, 0.62, crest + (a.g - 0.5)) * 0.32 * wet;
		c.rgb += vec3(1.0, 0.95, 0.8) * smoothstep(0.42, 0.58, a.g * b.b) * 0.35 * wet;
	}
	if (snow > 0.0) {
		c.rgb = snowed(c.rgb, at, 0.4, wet, 0.8);
	}
	COLOR = c;
}
