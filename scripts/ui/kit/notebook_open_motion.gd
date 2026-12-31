class_name NotebookOpenMotion
extends RefCounted
## PNC1 (2.4): the ONE swappable seam for a closed notebook's open and close motion. NotebookStage owns the states, the parking and the
## input and calls only these statics; the art-pass winner of FX2-E (A: two pages splayed side by side, B: the cover folds back to
## show one page, C: a variant) replaces the bodies, nothing else moves.
## The contract: `play_open(host, cover, content, style, park, done)`: `cover` is the closed book (a Control at its rest place in the
## host's px), `content` the open book (built, at its final rect), `park` the rect the cover slides up to (more of it shows); when the
## motion ends, `content` is shown and `cover` is hidden, and `done` is called once. `play_close` is the reverse, back to `home` (the
## cover's rest rect). `skip` puts an end state at once and cancels a running play (its `done` is not called). Not live (headless,
## reduce effects, entry off): the end state at once and `done` called.
## The default here is plain: the cover slides up and parks (the motion table's `pcn2_nb_rise`), then the open book swings out of it
## (`page_flip` seconds): from its middle for a splay, from its spine edge for a folded-back cover. Look: art owns it.

## How a host's book opens.
enum Style { SPLAY, FOLD }

const SLIDE_ID := &"pcn2_nb_rise"
const OPEN_ID := &"page_flip"
## The open book's swing starts this narrow (a share of its width).
const SWING_FROM := 0.06
const GEN := &"nb_open_gen"


static func _gen(host: Node) -> int:
	return int(host.get_meta(GEN, 0))


static func _bump(host: Node) -> int:
	var g: int = _gen(host) + 1
	host.set_meta(GEN, g)
	return g


## Plays the open: slide the cover up to `park`, then open the book. `done` runs when `content` is shown.
static func play_open(host: Control, cover: Control, content: Control, style: Style, park: Rect2, done: Callable) -> void:
	var g: int = _bump(host)
	if not (Motion.live(SLIDE_ID) and Motion.live(OPEN_ID)) or not host.is_inside_tree():
		skip(host, cover, content, true, park)
		done.call()
		return
	cover.visible = true
	cover.modulate.a = 1.0
	content.visible = true
	content.modulate.a = 0.0
	content.pivot_offset = Vector2(0.0, content.size.y * 0.5) if style == Style.FOLD else content.size * 0.5
	content.scale = Vector2(SWING_FROM, 1.0)
	var tw: Tween = Motion.run(SLIDE_ID, cover, ^"position", park.position)
	var swing := func() -> void:
		if _gen(host) != g:
			return
		var secs: float = Motion.seconds(OPEN_ID)
		var t2: Tween = host.create_tween().set_parallel(true)
		t2.tween_property(content, "scale:x", 1.0, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t2.tween_property(content, "modulate:a", 1.0, secs * 0.5)
		t2.tween_property(cover, "modulate:a", 0.0, secs)
		t2.chain().tween_callback(func() -> void:
			if _gen(host) != g:
				return
			skip(host, cover, content, true, park)
			done.call())
	if tw == null:
		swing.call()
	else:
		tw.finished.connect(swing, CONNECT_ONE_SHOT)


## Plays the close: the book folds shut into the cover, which slides back down to `home`. `done` runs when the cover is home.
static func play_close(host: Control, cover: Control, content: Control, style: Style, home: Rect2, done: Callable) -> void:
	var g: int = _bump(host)
	if not (Motion.live(SLIDE_ID) and Motion.live(OPEN_ID)) or not host.is_inside_tree():
		skip(host, cover, content, false, home)
		done.call()
		return
	cover.visible = true
	cover.modulate.a = 0.0
	content.pivot_offset = Vector2(0.0, content.size.y * 0.5) if style == Style.FOLD else content.size * 0.5
	var secs: float = Motion.seconds(OPEN_ID)
	var t1: Tween = host.create_tween().set_parallel(true)
	t1.tween_property(content, "scale:x", SWING_FROM, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t1.tween_property(content, "modulate:a", 0.0, secs)
	t1.tween_property(cover, "modulate:a", 1.0, secs * 0.5)
	t1.chain().tween_callback(func() -> void:
		if _gen(host) != g:
			return
		content.visible = false
		var tw: Tween = Motion.run(SLIDE_ID, cover, ^"position", home.position)
		var finish := func() -> void:
			if _gen(host) != g:
				return
			skip(host, cover, content, false, home)
			done.call()
		if tw == null:
			finish.call()
		else:
			tw.finished.connect(finish, CONNECT_ONE_SHOT))


## The end state at once (and any running play of `host` cancelled): `opened` = the content shown whole and the cover hidden at `at`;
## else the content hidden and the cover shown at `at`.
static func skip(host: Control, cover: Control, content: Control, opened: bool, at: Rect2) -> void:
	_bump(host)
	Motion.stop(cover)
	cover.position = at.position
	cover.modulate.a = 1.0
	cover.visible = not opened
	content.scale = Vector2.ONE
	content.modulate.a = 1.0
	content.visible = opened
