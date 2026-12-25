// The sea of the painted ground set moving: ripples that bend the picture, the sky on the backs of the
// waves, foam that runs up the shore, sun on the water.
// "ripples": a tile of soft noise (r) with its slope (g, b) and small bubbles (a);
// "sea_map": over the whole ground, r = how much of a spot is sea, g = how far the shore is (1 = 160 units).
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform sampler2D sea_map : filter_linear;

struct Water {
	float sea;
	float shore;
	float crest;
	vec2 bend;
};

// p: the spot in units of the town.
Water water(vec2 uv, vec2 p, float t) {
	Water w;
	vec2 map = texture(sea_map, uv).rg;
	// At the sides of the picture the still water of its neighbours goes on.
	w.sea = smoothstep(0.35, 0.65, map.r) * smoothstep(0.0, 0.05, uv.x) * smoothstep(0.0, 0.05, 1.0 - uv.x);
	w.shore = map.g * 160.0;
	if (w.sea <= 0.0) {
		return w;
	}
	vec4 a = texture(ripples, vec2(p.x * 0.0052 + p.y * 0.0016, p.y * 0.0150 - p.x * 0.0012) + t * vec2(0.010, 0.016));
	vec4 b = texture(ripples, vec2(p.x * 0.0098 - p.y * 0.0031, p.y * 0.0271 + p.x * 0.0022) + t * vec2(-0.017, 0.021));
	w.crest = (a.r + b.r) - 1.0;
	w.bend = (a.gb * 0.6 + b.gb * 0.4 - 0.5) * 2.0;
	return w;
}

vec3 watered(vec3 c, Water w, vec2 p, float t, float day) {
	if (w.sea <= 0.0) {
		return c;
	}
	// The hollows are deep, the backs of the waves carry the sky.
	c *= 1.0 + w.crest * 0.17 * w.sea;
	float sky = smoothstep(0.22, 0.75, w.crest + w.bend.y * 0.30);
	c = mix(c, vec3(0.62, 0.80, 0.86) * day, sky * 0.20 * w.sea);
	// Foam: a lace that lies along the shore, and lines that come in one after the other.
	vec4 lace = texture(ripples, p * 0.021 + vec2(t * 0.010, -t * 0.006));
	float swell = texture(ripples, p * 0.0021 + t * 0.004).r;
	float near = 1.0 - smoothstep(0.0, 11.0 + 7.0 * sin(t * 0.8 + swell * 14.0), w.shore);
	float run = fract(w.shore / 44.0 + t * 0.085 + swell * 1.6);
	float line = smoothstep(0.0, 0.05, run) * (1.0 - smoothstep(0.05, 0.26, run)) * (1.0 - smoothstep(16.0, 62.0, w.shore));
	float foam = clamp(near * (0.35 + 0.65 * smoothstep(0.38, 0.62, lace.a)) + line * smoothstep(0.42, 0.66, lace.a) * 0.75, 0.0, 1.0);
	c = mix(c, vec3(0.95, 0.98, 0.97) * day, foam * 0.62 * w.sea);
	// The sun breaks on the small slopes that lean its way.
	float lean = texture(ripples, p * vec2(0.017, 0.029) + t * vec2(-0.016, 0.020)).g * texture(ripples, p.yx * vec2(0.031, 0.019) + t * vec2(0.022, 0.011)).b;
	c += vec3(1.0, 0.95, 0.80) * smoothstep(0.40, 0.56, lean) * (0.25 + 0.75 * smoothstep(-0.1, 0.4, w.crest)) * 0.55 * day * w.sea;
	return c;
}
