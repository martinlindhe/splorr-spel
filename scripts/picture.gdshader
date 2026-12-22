shader_type canvas_item;
// Snaps every pixel of the finished picture to the palette, so half see-through rain
// stays in it. Fades go in steps, each colour swapped for a darker palette colour.

// Fading step, 0 for none. The lookup picture comes from Palette.shades().
uniform int dim = 0;
uniform sampler2D shades : filter_nearest;
// The nearest palette colour for any colour, from Palette.nearest().
uniform sampler2D nearest : filter_nearest;

void fragment() {
	ivec3 mixed = ivec3(texture(TEXTURE, UV).rgb * 255.0 + 0.5) / 8;
	vec4 c = texelFetch(nearest, ivec2(mixed.r + mixed.b * 32, mixed.g), 0);
	if (dim > 0) {
		ivec3 key = ivec3(c.rgb * 255.0 + 0.5) / 8;
		c = texelFetch(shades, ivec2(key.r + key.b * 32, key.g + (dim - 1) * 32), 0);
	}
	COLOR = c;
}
