shader_type canvas_item;
// VFX batch V1: fire-coloured pixels (palette #1 fire core, #2 fire yellow, #3 fire orange,
// #31 gold) are pushed over 1.0 so the 2D glow picks them up: enemy eyes, flames, coal.
// Other pixels (skin, ash white, wood) are left alone. COLOR already holds texture × modulate
// (sRGB values), so code-drawn flames glow too.

uniform float energy = 1.0;

void fragment() {
	vec4 c = COLOR;
	if (c.a > 0.0 && c.r > 0.83 && c.b < 0.75 && (c.g > 0.85 || c.b < 0.4)) {
		COLOR.rgb = c.rgb * energy;
	}
}
