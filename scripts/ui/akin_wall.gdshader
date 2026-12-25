shader_type canvas_item;
// The town wall during an akın: dyed in the owner's colours, and open where a part of it fell.
uniform vec4 cloth : source_color = vec4(0.70, 0.15, 0.17, 1.0);
const int MOST = 56;
// The two ends of every fallen part on the ground, in the units of the town.
uniform vec4 holes[56];
uniform int count = 0;
uniform float high = 40.0;
// Men behind the near half of the wall are hidden by it: it is drawn a second time above them.
// How far from its foot the wall reaches on either side.
uniform float wide = 24.0;
uniform float split = -200.0;
uniform bool near_half = false;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float rough(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float near_line(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return distance(p, a + d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

void fragment() {
	vec3 c = COLOR.rgb;
	float r = max(c.r, 0.001);
	float lit = (1.0 - smoothstep(0.49, 0.54, c.g / r)) * smoothstep(0.64, 0.74, c.b / max(c.g, 0.001)) * smoothstep(0.26, 0.40, r);
	float deep = (1.0 - smoothstep(0.36, 0.42, c.g / r)) * smoothstep(0.50, 0.62, r);
	COLOR.rgb = mix(c, cloth.rgb * min(r * 1.2, 1.3), max(lit, deep));
	if ((at.y > split) != near_half) {
		COLOR.a = 0.0;
	} else {
		float d = 999.0;
		for (int i = 0; i < min(count, MOST); i++) {
			vec4 h = holes[i];
			for (float s = 0.0; s < 1.1; s += 0.5) {
				vec2 up = vec2(0.0, 14.0 - s * (high + 26.0));
				d = min(d, near_line(at, h.xy + up, h.zw + up));
			}
		}
		// The long shadow of what fell goes with it: it lies to the right of the wall that threw it.
		if (COLOR.a < 0.9) {
			for (int i = 0; i < min(count, MOST); i++) {
				vec4 h = holes[i];
				for (float s = 34.0; s < wide * 3.2; s += 30.0) {
					d = min(d, near_line(at - vec2(0.95, -0.30) * s, h.xy, h.zw) + 6.0);
				}
			}
		}
		float edge = wide + 16.0 * rough(at / 13.0) + 6.0 * rough(at / 4.0);
		COLOR.a *= smoothstep(edge - 2.0, edge + 1.0, d);
		COLOR.rgb *= mix(0.45, 1.0, smoothstep(edge, edge + 16.0, d));   // scorched rim
	}
}
