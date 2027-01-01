shader_type canvas_item;
#include "res://shaders/lib/rc_common.gdshaderinc"
// FX5-3 (ART-FX1, notes #126-#128): the notebook's page turn (FxNotebookOpen). One canvas item draws the whole turn:
// the sheet's front (the page as it was: a still of the screen taken before the book was rebuilt, the item's TEXTURE)
// and its back (the page it lands as: the real, rebuilt book under this item, read from the screen copy). The vertex UV
// says which: UV.x in [0, 1] samples the still, UV.x in [2, 3] the screen (UV - (2, 0)). Both are screen UVs. Plain
// coloured polygons (the shadows) carry UV 0 and sample the default white texture. The vertex colour is the light on
// the paper (taken in vertex(): fragment's COLOR already holds the texture's sample).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

varying vec4 light;

void vertex() {
	light = COLOR;
}

void fragment() {
	vec4 c;
	if (UV.x > 1.5) {
		c = vec4(texture(screen_tex, UV - vec2(2.0, 0.0)).rgb, 1.0);
	} else {
		c = texture(TEXTURE, UV);
	}
	COLOR = c * light;
}
