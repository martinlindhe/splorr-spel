shader_type canvas_item;
// Paints a sprite plain white for a moment when it is hit.

void fragment() {
	COLOR = vec4(1.0, 1.0, 1.0, texture(TEXTURE, UV).a);
}
