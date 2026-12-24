// Fresh snow on a painted picture: it lies on tiles, lead, leaves and open
// ground where the light falls, thins out in patches and leaves walls almost bare.
uniform float snow = 0.0;

float flake_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float drift(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(flake_hash(i), flake_hash(i + vec2(1.0, 0.0)), f.x), mix(flake_hash(i + vec2(0.0, 1.0)), flake_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 snowed(vec3 c, vec2 at, float open_ground, float keep) {
	float lum = dot(c, vec3(0.30, 0.59, 0.11));
	float tile = smoothstep(0.08, 0.20, c.r - c.b) * smoothstep(0.03, 0.10, c.r - c.g);
	float leaf = smoothstep(0.03, 0.12, c.g - c.b) * smoothstep(-0.06, 0.0, c.g - c.r);
	float lead = smoothstep(0.0, 0.05, c.b - c.r) * smoothstep(0.22, 0.42, lum);
	float lit = smoothstep(0.16, 0.50, lum);
	float hold = max(max(tile * 0.95, lead * 0.85), max(leaf * 0.85, open_ground));
	vec2 turned = vec2(at.x * 0.8 - at.y * 0.6, at.x * 0.6 + at.y * 0.8);
	float patches = smoothstep(0.18, 0.66, drift(turned * 0.017) * 0.40 + drift(at * 0.047) * 0.30 + drift(turned * 0.13) * 0.30);
	float a = clamp(hold * mix(0.45, 1.0, patches) * mix(0.55, 1.0, lit), 0.0, 1.0) * snow * (1.0 - keep);
	return mix(c, vec3(0.89, 0.93, 1.0) * (0.50 + 0.60 * lum), a);
}
