shader_type canvas_item;
// Ash Fog (R1): dark haze over the forest except around the player, in lit rooms and around extra
// lights (the boss's burning antlers in R4). Drawn as one rectangle over the whole layout.

uniform vec2 player_pos;
uniform float radius = 88.0;
uniform float softness = 28.0;
uniform vec4 fog_color : source_color = vec4(0.086, 0.078, 0.11, 0.9);
uniform float lit_room_clear = 0.88;
uniform vec4 lit_rects[16];
uniform int lit_count = 0;
uniform vec3 lights[10];
uniform int light_count = 0;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float clear = 1.0 - smoothstep(radius - softness, radius, distance(world_pos, player_pos));
	for (int i = 0; i < lit_count; i++) {
		vec4 r = lit_rects[i];
		if (world_pos.x >= r.x && world_pos.y >= r.y && world_pos.x <= r.x + r.z && world_pos.y <= r.y + r.w) {
			clear = max(clear, lit_room_clear);
		}
	}
	for (int i = 0; i < light_count; i++) {
		vec3 l = lights[i];
		clear = max(clear, 1.0 - smoothstep(l.z * 0.6, l.z, distance(world_pos, l.xy)));
	}
	COLOR = vec4(fog_color.rgb, fog_color.a * (1.0 - clear));
}
