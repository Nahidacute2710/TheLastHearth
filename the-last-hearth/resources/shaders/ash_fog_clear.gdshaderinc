// What the Ash Fog leaves clear (0 = hidden, 1 = clear): around the player, in lit rooms and around
// extra lights. Shared by the fog and by the tree shapes seen through it, so both agree.

uniform vec2 player_pos;
uniform float radius = 88.0;
uniform float softness = 28.0;
uniform float lit_room_clear = 0.88;
uniform vec4 lit_rects[16];
uniform int lit_count = 0;
uniform vec3 lights[10];
uniform int light_count = 0;

float fog_clear(vec2 world_pos) {
	float clear = 1.0 - smoothstep(radius - softness, radius, distance(world_pos, player_pos));
	for (int i = 0; i < lit_count; i++) {
		vec4 r = lit_rects[i];
		// Fades over the outer wall instead of cutting the trees along a ruled line.
		vec2 out_by = max(max(r.xy - world_pos, world_pos - r.xy - r.zw), vec2(0.0));
		clear = max(clear, lit_room_clear * (1.0 - smoothstep(0.0, 12.0, length(out_by))));
	}
	for (int i = 0; i < light_count; i++) {
		vec3 l = lights[i];
		clear = max(clear, 1.0 - smoothstep(l.z * 0.6, l.z, distance(world_pos, l.xy)));
	}
	return clear;
}
