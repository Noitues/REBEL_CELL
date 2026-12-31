class_name NbTexHold
extends RefCounted
## NB1m: keeps every texture a canvas item drew alive until that item draws again.
##
## Why: `draw_texture*` records only the texture's RID in the canvas item's command list, not a reference. The kit's texture caches
## (`DripPass`, `NbMotifs`) clear when full; a texture dropped from a cache while an earlier-drawn item still lists its RID was freed,
## and the renderer then draws that command with its default white texture: a solid rectangle in the draw's modulate colour (white
## motif squares, a solid drip box under a title, coloured slabs for tags). Holding the reference on the item makes the draw safe
## whatever order or how many covers are drawn; the cache size then only decides speed, never the picture.
##
## The hold is reset on the first `keep` of a new frame (a redraw clears the item's old commands before its `_draw` runs), so it never
## grows past one draw pass of textures.

const META := &"_nb_tex_hold"
const META_FRAME := &"_nb_tex_hold_frame"


## Holds `tex` on `ci` (call next to the draw call that uses it). Returns `tex`.
static func keep(ci: CanvasItem, tex: Texture2D) -> Texture2D:
	if ci == null or tex == null:
		return tex
	var frame: int = Engine.get_process_frames()
	var held: Array = ci.get_meta(META, []) as Array
	if int(ci.get_meta(META_FRAME, -1)) != frame:
		held = []
		ci.set_meta(META_FRAME, frame)
	if not held.has(tex):
		held.append(tex)
	ci.set_meta(META, held)
	return tex


## The textures `ci` holds now.
static func held(ci: CanvasItem) -> Array:
	return ci.get_meta(META, []) as Array
