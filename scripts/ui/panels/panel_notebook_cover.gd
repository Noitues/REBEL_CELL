class_name PanelNotebookCover
extends Control
## The shut book while it is thrown on or lifted off, and its front board while it opens or falls shut: over the right half, about the gutter.


func _init() -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED  # marble and spray are tiled
	name = "Cover"
	mouse_filter = MOUSE_FILTER_IGNORE
	var b := NotebookKit.look.book
	position = Vector2(NotebookKit.look.spine(), b.position.y)
	size = Vector2(b.size.x * 0.5, b.size.y)
	hide()


## The board stands open so far: 1 lies on the page, 0 is on edge.
func stand(share: float) -> void:
	visible = share > 0.0
	pivot_offset = Vector2(0, size.y * 0.5)
	rotation = 0.0
	position = Vector2(NotebookKit.look.spine(), NotebookKit.look.book.position.y)
	modulate.a = 1.0
	NotebookKit.look.put_on_edge(self, share)


## The shut book on its way: 0 is where it comes from, 1 is on the picture.
func fly(share: float) -> void:
	stand(1.0)
	var look := NotebookKit.look
	var far := 1.0 - share
	pivot_offset = size * 0.5
	position += look.throw_from * far
	scale = Vector2.ONE * (1.0 + look.throw_loom * far)
	rotation = deg_to_rad(look.throw_turn) * far


func _draw() -> void:
	NotebookKit.cover(self, Rect2(Vector2.ZERO, size))
