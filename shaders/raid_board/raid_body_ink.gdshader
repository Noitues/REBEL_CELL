shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_draw_always;
// The ink line round a small figure: its own parts, grown and turned inside out, so every piece is lined where it stands before another. UV and UV2.x = the way out at a corner.
#include "res://shaders/lib/rc_common.gdshaderinc"
#include "raid_board.gdshaderinc"
#include "raid_dent.gdshaderinc"
uniform float width = 0.16;
uniform float back = 0.15; // a little behind the figure (world units)
uniform float seen = 1.0;
uniform float sunk = -100.0;
uniform mat4 from_world = mat4(1.0);
uniform float foamed = 0.0; // as in raid_body.gdshader
uniform float whole = 0.0;
uniform float gone = 0.0;
uniform vec4 gone_way = vec4(0.0, 0.7407, 0.0, 0.0); // which end of it goes first (rb_left)
uniform vec4 deck = vec4(0.0);
uniform vec2 deck_size = vec2(1.5, 1.0);
varying vec3 at;
varying vec3 fig;
varying float up;
uniform vec3 ink : source_color = vec3(0.01, 0.01, 0.03);

void vertex() {
	fig = whole > 0.5 ? (from_world * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX;
	up = fig.y;
	VERTEX += vec3(UV, UV2.x) * width + inverse(mat3(MODEL_MATRIX)) * rb_pushed((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX -= inverse(mat3(MODEL_MATRIX)) * INV_VIEW_MATRIX[2].xyz * (back - rb_limb_over(foamed));
}

void fragment() {
	if (up < max(sunk, foamed * 0.8) || (seen < 1.0 && rb_unseen(FRAGCOORD.xy, seen)) || rb_decked(at, deck, deck_size.x, deck_size.y) || (gone > 0.0 && rb_left(fig, gone_way) < gone)) discard;
	ALBEDO = ink;
	ALPHA = 1.0; // drawn after the blueprint, which shows through walls
}
