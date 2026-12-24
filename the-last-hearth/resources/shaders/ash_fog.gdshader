shader_type canvas_item;
// Ash Fog (R1): haze over the forest except around the player, in lit rooms and around extra
// lights (the boss's burning antlers in R4). Drawn as one rectangle over the whole layout.
#include "res://resources/shaders/ash_fog_clear.gdshaderinc"

uniform vec4 fog_color : source_color = vec4(0.086, 0.078, 0.11, 0.9);

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR = vec4(fog_color.rgb, fog_color.a * (1.0 - fog_clear(world_pos)));
}
