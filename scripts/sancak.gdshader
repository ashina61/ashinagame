shader_type canvas_item;
// The buildings and walls were painted with red cloth; here every banner, awning
// and flag on them takes the colour of the player's own sancak. Roof tiles,
// brick and pink plaster are far less red than the dyed cloth and stay as they are.
uniform vec4 cloth : source_color = vec4(0.70, 0.15, 0.17, 1.0);

void fragment() {
	vec3 c = COLOR.rgb;
	float r = max(c.r, 0.001);
	float dyed = smoothstep(0.46, 0.41, c.g / r) * smoothstep(0.52, 0.45, c.b / r) * smoothstep(0.22, 0.34, r);
	COLOR.rgb = mix(c, cloth.rgb * min(r * 1.35, 1.3), dyed);
}
