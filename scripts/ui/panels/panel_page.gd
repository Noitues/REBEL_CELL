class_name PanelPage
extends Control
## One page of the panels always within reach. What lands first goes into `first`, everything else into `rest`; PanelLayer moves both.
## A page shows, it never changes the game.

## Its own way out was pressed.
signal done
## It asks for another panel, `at` as in PanelLayer.open.
signal turn(id: StringName, at: Variant)
## One of the offers was taken: what for (PanelFacts.choice's "of" and "at") and its id.
signal picked(of: StringName, at: Variant, id: String)

var first := Control.new()
var rest := Control.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for c: Control in [rest, first]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(c)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## Builds the page for `mode` (PanelLayer.MODES) from the facts. Called once, in the tree.
func fill(_mode: StringName, _facts: PanelFacts) -> void:
	pass


## The game changed under the page: it is read again.
func again() -> void:
	pass


## True while a question lies on the page: it is answered before anything else hears a key or a press.
func asks() -> bool:
	return false


## The ARCHIVE's [kind, id] of what lies under the pointer on the page, empty for nothing.
func found(_at: Vector2) -> PackedStringArray:
	return PackedStringArray()


## A key while the page is open. True when it was the page's own.
func take_key(_event: InputEvent) -> bool:
	return false


## Turns to leaf `i` of the page, when it has leaves.
func turn_to(_i: int) -> void:
	pass


## True where a press belongs to the page and must not close it.
func holds(at: Vector2) -> bool:
	for box: Control in [first, rest]:
		for c in box.get_children():
			if c is Control and (c as Control).is_visible_in_tree() and (c as Control).mouse_filter != MOUSE_FILTER_IGNORE \
					and (c as Control).get_global_rect().has_point(at):
				return true
	return false


## The page comes onto the picture: `t` of the opening is over.
func arrive(t: float, look: PanelLook) -> void:
	land(_ease(t, look.beat_first), _ease(t, look.beat_rest), look)


## The page goes: `t` of a turn to another panel or of the closing is over.
func go(t: float, look: PanelLook) -> void:
	var gone := 1.0 - clampf(t / look.gone_by, 0.0, 1.0)
	land(gone, gone, look)


static func _ease(t: float, span: Vector2) -> float:
	return 1.0 - pow(1.0 - clampf((t - span.x) / (span.y - span.x), 0.0, 1.0), 3.0)


## Moves the things: 0 is not here, 1 is landed, for the first beat and for the rest.
func land(one: float, two: float, look: PanelLook) -> void:
	_put(first, one, look)
	_put(rest, two, look)


func _put(c: Control, share: float, look: PanelLook) -> void:
	c.visible = share > 0.0
	c.modulate.a = clampf(share * 1.6, 0.0, 1.0)
	c.pivot_offset = size * 0.5
	c.scale = Vector2.ONE * (1.0 + look.loom * (1.0 - share))
	c.position.y = -look.drop * (1.0 - share) + look.over * sin(PI * share) * share


## Everything that moves on this page is at its end. Only here: what stands still under the panel goes on when it closes.
func be_still() -> void:
	for h in MotionSkip.running(self):
		if h == self or is_ancestor_of(h):
			h.call(&"complete_motion")
