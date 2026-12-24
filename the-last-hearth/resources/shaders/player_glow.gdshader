shader_type canvas_item;
render_mode unshaded;
// A10: Maren seen through whatever hides her: a warm line round her and her own picture inside.

uniform vec4 line_color : source_color = vec4(1.0, 0.72, 0.34, 0.95);
uniform float body_alpha = 0.5;

varying float fade;

void vertex() {
	fade = COLOR.a;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	if (art.a >= 0.5) {
		COLOR = vec4(mix(art.rgb, line_color.rgb, 0.18), body_alpha * fade);
	} else {
		float near = 0.0;
		near = max(near, texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
		near = max(near, texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
		near = max(near, texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
		near = max(near, texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
		COLOR = vec4(line_color.rgb, line_color.a * step(0.5, near) * fade);
	}
}
