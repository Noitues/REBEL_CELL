class_name MousePicture
extends RefCounted
## Is a sign really in the picture? It is taken away for a frame, and what changes in its place is what one saw of it. The moving city behind it does not
## count: only points that are the same before and after.

## How far a colour has to be off to count.
const OFF := 0.06
## Every how many px it looks.
const STEP := 2
## Less of its place than this, and nobody sees it.
const LEAST := 0.02
const ENOUGH := 40


## How much of the place of `c` is drawn by it, 0 to 1; -1: cannot be told (too much moves there).
static func share(c: Control) -> float:
	var vp := c.get_viewport()
	var box := Rect2i(c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)).intersection(Rect2i(vp.get_visible_rect()))
	if not box.has_area():
		return 0.0
	var before := await _taken(vp)
	if not is_instance_valid(c):
		return -1.0
	RenderingServer.canvas_item_set_visible(c.get_canvas_item(), false)  # there and not on the node: many set their own light in every frame
	var without := await _taken(vp)
	if not is_instance_valid(c):
		return -1.0
	RenderingServer.canvas_item_set_visible(c.get_canvas_item(), c.visible)
	var after := await _taken(vp)
	var still := 0
	var its := 0
	for y in range(box.position.y, box.end.y, STEP):
		for x in range(box.position.x, box.end.x, STEP):
			var a := before.get_pixel(x, y)
			if _off(a, after.get_pixel(x, y)):
				continue
			still += 1
			if _off(a, without.get_pixel(x, y)):
				its += 1
	return float(its) / still if still >= ENOUGH else -1.0


static func _off(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > OFF


static func _taken(vp: Viewport) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()
