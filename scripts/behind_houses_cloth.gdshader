shader_type canvas_item;
// As sancak.gdshader, for soldiers of a foreign lord in the streets: houses hide them too.
// The buildings and walls were painted with red cloth; here every banner, awning
// and flag on them takes the colour of the player's own sancak. Roof tiles,
// brick and pink plaster are far less red than the dyed cloth and stay as they are.
uniform vec4 cloth : source_color = vec4(0.70, 0.15, 0.17, 1.0);
// 1 for tents, soldiers and ships, which have no tiles or brick: there even the
// sunlit, faded strips of the cloth are dyed.
uniform float all_cloth = 0.0;
#include "res://scripts/snow.gdshaderinc"
#include "res://scripts/behind_houses.gdshaderinc"

void vertex() {
	stands(MODEL_MATRIX, VERTEX);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float r = max(c.r, 0.001);
	// Lit cloth is a pinkish red; a roof as red as that is always yellower.
	float lit = (1.0 - smoothstep(0.49, 0.54, c.g / r)) * smoothstep(0.64, 0.74, c.b / max(c.g, 0.001)) * smoothstep(0.26, 0.40, r);
	float deep = (1.0 - smoothstep(0.36, 0.42, c.g / r)) * smoothstep(0.50, 0.62, r);
	float dyed = max(lit, deep);
	if (all_cloth > 0.5) {
		float g = c.g / r;
		// Skin and wood are as red as faded cloth, but yellower.
		float hue = mix(0.70, 0.83, smoothstep(0.50, 0.66, g));
		dyed = smoothstep(0.05, 0.42, 1.0 - g) * smoothstep(hue, hue + 0.05, c.b / max(c.g, 0.001));
		dyed = max(dyed, 1.0 - smoothstep(0.36, 0.44, g));
		c = mix(c, vec3(r) * vec3(0.98, 0.96, 0.92), min(dyed * 5.0, 1.0));
	}
	if (snow > 0.0) {
		c = snowed(c, UV / TEXTURE_PIXEL_SIZE, 0.04, dyed, 0.5);
	}
	COLOR.rgb = mix(c, cloth.rgb * min(r * 1.2, 1.3), dyed);
	if (hidden()) {
		COLOR.a = 0.0;
	}
}
