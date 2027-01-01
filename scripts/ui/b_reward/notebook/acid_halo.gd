class_name AcidHalo
extends ColorRect
## Reward A2: the ONE selection treatment on a notebook page. CO2 batch 1 (pencil: one wax pencil for state outlines,
## STYLE_GUIDE 5.6): it is a grease pencil hand loop round the picked thing (SelectionLoop), no longer the acid glow
## (acid_halo.gdshader, a glow plate). A page has one; `frame_on(target)` moves it onto the target (any Control on the
## same parent) or hides it (null). A die-cut sticker (`set_halo(on)`) draws the loop round its own body. The wax
## writes on once and stays still (no breathing). It never takes the mouse. Look: NotebookLook. View only.

var look: NotebookLook = NotebookLook.shared()
## r3: a target that draws the mark itself (a die-cut sticker: `set_halo(on)`): this rect stays hidden.
var _shaped: Control = null
## Kept for callers of the r3 API (the old glow's breath); the wax does not breathe.
var breath: float = 1.0


func _init() -> void:
	name = "AcidHalo"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Palette.CLEAR
	visible = false


## Frames `target` (its rect in this halo's parent's space, rotation ignored), or hides the mark when null.
func frame_on(target: Control) -> void:
	if _shaped != null and is_instance_valid(_shaped):
		_shaped.call(&"set_halo", false)
	_shaped = null
	if target == null or not is_instance_valid(target):
		visible = false
		SelectionLoop.show(self, Rect2(), 0, false)
		return
	if target.has_method(&"set_halo"):
		_shaped = target
		target.call(&"set_halo", true)
		visible = false
		SelectionLoop.show(self, Rect2(), 0, false)
		return
	var r := Rect2(target.position, target.size)
	position = r.position - Vector2.ONE * look.halo_pad
	size = r.size + Vector2.ONE * look.halo_pad * 2.0
	visible = true
	var seed: int = absi(String(target.name).hash())
	var box: Rect2 = SelectionLoop.title_box(target)
	if box.has_area():  # CO2 batch 2: a choice column (the terminal page): the loop rings its title line, not the column
		SelectionLoop.show_strokes(self, SelectionLoop.text_strokes(Rect2(box.position + Vector2.ONE * look.halo_pad, box.size), seed), seed)
	else:
		SelectionLoop.show(self, Rect2(Vector2.ONE * look.halo_pad, r.size), seed, true)
