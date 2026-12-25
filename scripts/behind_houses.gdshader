shader_type canvas_item;
// People in the streets, hidden by the houses they walk behind.
#include "res://scripts/behind_houses.gdshaderinc"

void vertex() {
	STANDS
}

void fragment() {
	if (hidden()) {
		COLOR.a = 0.0;
	}
}
