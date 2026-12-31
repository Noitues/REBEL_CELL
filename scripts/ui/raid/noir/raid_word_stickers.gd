class_name RaidWordStickers
extends Control
## B5 (sweep 5, HOUSE 3.8 on the raid playback: the TARGET / STASHED plates on leader lines and the T / R / A / C boxes
## read as plain boxes): the raid layers' word plates as the kit's vinyl word stickers (VinylSticker, Shape.WORD), the
## same stickers the planning board's lane chips and crew post are. A drawing layer asks for its words while it draws
## (`want`, keyed); the stickers are made, moved and freed after the draw (a node is never added inside a draw). View
## only: it never changes game state, and the stickers never take the pointer.

## [{key, text, at (the body's centre, this layer's px), fill, stock, step}] asked this draw.
var _asked: Array[Dictionary] = []
var _made: Dictionary = {}
var _sync_queued: bool = false


func _init() -> void:
	name = "RaidWordStickers"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The words asked from here on replace the last draw's.
func begin() -> void:
	_asked.clear()


## A word sticker `text` centred on `at`, on `fill` vinyl (or kraft `stock`), lettered at type step `step`.
func want(key: String, text: String, at: Vector2, fill: VinylSticker.Fill, stock: VinylSticker.Stock, step: int) -> void:
	_asked.append({"key": key, "text": text, "at": at, "fill": fill, "stock": stock, "step": step})


## The asked words are laid once the draw is over (made, moved, the ones not asked again freed).
func end() -> void:
	if not _sync_queued:
		_sync_queued = true
		_sync.call_deferred()


## The body size (px) of a word sticker lettering `text` at step `step` (VinylSticker's own sums: the glyph advances,
## the cap height, the die-cut edge and its keyline round them), for the layouts that place a word before it exists.
static func body_size(text: String, step: int) -> Vector2:
	var px: int = UiTheme.font_px(step)
	var f: Font = VinylSticker.art_font()
	var w: float = 0.0
	for i in text.length():
		w += f.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + VinylSticker.TRACK_PX
	w = maxf(w - VinylSticker.TRACK_PX, 0.0)
	var e: float = VinylSticker.edge_for(float(px))
	var reach: float = e + VinylSticker.keyline_for(e)
	return Vector2(w + reach * 2.0, float(px) * VinylSticker.CAP_SHARE + reach * 2.0)


## The stickers laid now, by key (tests read them).
func stickers() -> Dictionary:
	return _made


func _sync() -> void:
	_sync_queued = false
	var used: Dictionary = {}
	for a: Dictionary in _asked:
		var key: String = String(a["key"])
		used[key] = true
		var s: VinylSticker = _made.get(key)
		if s == null or not is_instance_valid(s):
			s = VinylSticker.new()
			s.name = key.validate_node_name()
			s.shape = VinylSticker.Shape.WORD
			s.seed = absi(hash(key)) % 997 + 1
			s.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(s)
			_made[key] = s
		if s.fill != a["fill"]:
			s.fill = a["fill"]
		if s.stock != a["stock"]:
			s.stock = a["stock"]
		if s.font_step != int(a["step"]):
			s.font_step = int(a["step"])
		if s.text != String(a["text"]):
			s.text = String(a["text"])
		s.place_center(a["at"])
	for k: String in _made.keys():
		if not used.has(k):
			var n: Node = _made[k]
			if is_instance_valid(n):
				n.queue_free()
			_made.erase(k)
