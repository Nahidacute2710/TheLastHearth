shader_type canvas_item;
// A10: dim shapes of the trees standing in the Ash Fog. Drawn over the fog, only where it hides the
// real trees: the fog itself stays thick, so creatures and items are as hidden as before.
#include "res://resources/shaders/ash_fog_clear.gdshaderinc"

uniform vec4 shape_color : source_color = vec4(0.05, 0.05, 0.07, 0.86);
// How much of the drawn bark and leaves shows in the shape.
uniform float detail = 0.16;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR = vec4(mix(shape_color.rgb, COLOR.rgb, detail), COLOR.a * shape_color.a * (1.0 - fog_clear(world_pos)));
}
