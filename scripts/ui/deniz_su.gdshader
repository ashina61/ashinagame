shader_type canvas_item;
// The open water of a sea battle. The same ripples as the bay of the painted town
// (scripts/water.gdshaderinc), so that the one goes over into the other without a seam; further out
// the swell is longer, the water deeper, and the wind draws its streaks and breaks the crests white.
// The upper left corner of this sheet and its size, in the units of the town.
uniform vec2 corner = vec2(0.0);
uniform vec2 extent = vec2(2000.0, 2000.0);
uniform vec2 wind = vec2(1.0, 0.0);
// From this line on the sea is open.
uniform float open_from = 1500.0;
uniform vec3 bay = vec3(0.1735, 0.4305, 0.4875);
uniform vec3 deep = vec3(0.098, 0.318, 0.400);
#include "res://scripts/water.gdshaderinc"

void fragment() {
	vec2 p = corner + UV * extent;
	float far = smoothstep(open_from, open_from + 700.0, p.y);
	Water w;
	w.sea = 1.0;
	w.shore = 160.0;
	vec4 a = texture(ripples, vec2(p.x * 0.0052 + p.y * 0.0016, p.y * 0.0150 - p.x * 0.0012) + TIME * vec2(0.010, 0.016));
	vec4 b = texture(ripples, vec2(p.x * 0.0098 - p.y * 0.0031, p.y * 0.0271 + p.x * 0.0022) + TIME * vec2(-0.017, 0.021));
	w.crest = (a.r + b.r) - 1.0;
	w.bend = (a.gb * 0.6 + b.gb * 0.4 - 0.5) * 2.0;
	// Long swell and broad patches of light and dark, too large to be seen twice.
	float swell = texture(ripples, p * vec2(0.00052, 0.00131) + TIME * vec2(0.0016, 0.0022)).r;
	float broad = texture(ripples, p.yx * vec2(0.00037, 0.00021) + 0.31).r;
	vec3 c = mix(bay, deep, far * 0.85);
	c *= 1.0 + far * ((swell - 0.5) * 0.42 + (broad - 0.5) * 0.36);
	c = watered(c, w, p, TIME, 1.0);
	if (far > 0.0) {
		// Streaks along the wind, and here and there a crest that breaks.
		vec2 along = vec2(dot(p, wind), dot(p, vec2(-wind.y, wind.x)) * 1.4);
		float streak = texture(ripples, along * vec2(0.0011, 0.0125) - vec2(TIME * 0.012, 0.0)).a;
		c += vec3(0.75, 0.90, 0.95) * smoothstep(0.56, 0.82, streak) * smoothstep(0.42, 0.70, swell) * 0.10 * far;
		float crest = smoothstep(0.62, 0.80, w.crest + 0.55 * swell);
		float lace = texture(ripples, p * 0.034 + vec2(TIME * 0.016, TIME * 0.009)).a;
		c = mix(c, vec3(0.93, 0.97, 0.97), crest * smoothstep(0.42, 0.68, lace) * 0.48 * far);
	}
	COLOR = vec4(c, 1.0);
}
