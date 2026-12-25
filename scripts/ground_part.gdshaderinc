// The ground is one picture of the country round the town and, over it, two sharper ones of the town
// itself (data/city_layout.json "ground_halves", tools/gorsel/sehir3d/oyuna.py). "part": where this
// one lies on the whole ground (x, y, width, height, in shares of it); the whole is 0, 0, 1, 1.
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
// How far it melts into what lies under it at its left, top, right and bottom edge, in shares of itself.
uniform vec4 melt = vec4(0.0);

vec2 on_ground(vec2 uv) {
	return part.xy + uv * part.zw;
}

float melting(vec2 uv) {
	vec4 d = vec4(uv, 1.0 - uv) / max(melt, vec4(0.00001));
	vec4 a = smoothstep(vec4(0.0), vec4(1.0), d);
	return a.x * a.y * a.z * a.w;
}
