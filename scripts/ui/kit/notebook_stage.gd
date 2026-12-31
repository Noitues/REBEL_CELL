class_name NotebookStage
extends Control
## PNC1 (2.4): the host structure of a notebook that opens from a closed cover. It does not draw the motion (NotebookOpenMotion does,
## swappable): it owns the STATES (PARKED: the cover at home, closed; SLIDING: the cover slides up and the book opens; OPEN; CLOSING),
## the PARKING (`home`: where the closed book rests, `park`: where it slides up to), the INPUT (a press on the cover opens it, a press
## during the slide or the close completes it at once: MotionSkip) and the style per host (SPLAY: two pages side by side; FOLD: the
## cover folded back to one page). A host adds a stage over the screen it builds the open book in, hands it the open book and calls
## `open()` / `close()`. View only: it changes no game state; the host reacts to `opened` / `closed`.

signal opened
signal closed

enum State { PARKED, SLIDING, OPEN, CLOSING }

## Which hosts open as a splay and which as a folded-back cover (designer 2.4: pick per host). The spreads with two pages (the roster,
## the archive's pages, the stolen documents) splay; the SLAP STACK (one page over the pegboard / the fight) folds back.
const HOST_STYLE := {
	&"ROSTER": NotebookOpenMotion.Style.SPLAY,
	&"ARCHIVE": NotebookOpenMotion.Style.SPLAY,
	&"SLAP_STACK_SHOP": NotebookOpenMotion.Style.FOLD,
	&"SLAP_STACK_FIGHT": NotebookOpenMotion.Style.FOLD,
}

var state: State = State.PARKED
var style: NotebookOpenMotion.Style = NotebookOpenMotion.Style.SPLAY
var cover: ClosedNotebook = null
var content: Control = null
## The closed book's rest rect and the rect it parks at on the way open (in this stage's px).
var home: Rect2 = Rect2()
var park: Rect2 = Rect2()


func _init() -> void:
	name = "NotebookStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## The style of a host (`HOST_STYLE`; SPLAY for an unknown one).
static func style_of(host_id: StringName) -> NotebookOpenMotion.Style:
	return HOST_STYLE.get(host_id, NotebookOpenMotion.Style.SPLAY)


## The rest rect of a book `book_size` px parked at the bottom of a screen `screen_size` px: only its top `peek_h` px show (its black
## band and the title box), the rest is below the screen edge. `x` is the book's left edge.
static func bottom_home(screen_size: Vector2, book_size: Vector2, x: float, peek_h: float) -> Rect2:
	return Rect2(Vector2(x, screen_size.y - peek_h), book_size)


## Call Down: hands the stage the closed `p_cover` (it is added here at `p_home`), the open `p_content` (built by the host at its final
## rect, hidden until the book opens) and where the closed book parks on the way open. Starts PARKED.
func attach(p_cover: ClosedNotebook, p_content: Control, p_style: NotebookOpenMotion.Style, p_home: Rect2, p_park: Rect2) -> NotebookStage:
	cover = p_cover
	content = p_content
	style = p_style
	home = p_home
	park = p_park
	cover.position = home.position
	add_child(cover)
	content.visible = false
	state = State.PARKED
	MotionSkip.register(self)
	cover.pressed.connect(open)
	return self


## Opens the book (PARKED only): the cover slides up and parks, the book opens. `opened` when it is.
func open() -> void:
	if state != State.PARKED or cover == null:
		return
	state = State.SLIDING
	if style == NotebookOpenMotion.Style.SPLAY:
		_open_fx()  # FXW1 item 5: the cover-open effect (FxESeams.book); falls back to NotebookOpenMotion when it does not play
		return
	NotebookOpenMotion.play_open(self, cover, content, style, park, _on_open)


## Closes the book (OPEN only): it folds shut and the cover slides home. `closed` when it is.
func close() -> void:
	if state != State.OPEN or cover == null:
		return
	state = State.CLOSING
	if style == NotebookOpenMotion.Style.SPLAY and _close_fx():
		return
	NotebookOpenMotion.play_close(self, cover, content, style, home, _on_close)


## The end state at once (an open in progress ends open, a close ends parked).
func skip() -> void:
	if _fx != null and is_instance_valid(_fx):
		var p: FxNotebookOpen = _fx
		_fx = null
		p.finished.disconnect(_fx_done)
		p.complete_motion()
	match state:
		State.SLIDING:
			NotebookOpenMotion.skip(self, cover, content, true, park)
			_on_open()
		State.CLOSING:
			NotebookOpenMotion.skip(self, cover, content, false, home)
			_on_close()


## True while the cover slides or the book opens / closes.
func moving() -> bool:
	return state == State.SLIDING or state == State.CLOSING


## MotionSkip: a press completes the motion.
func motion_running() -> bool:
	return moving()


## MotionSkip: the end state at once.
func complete_motion() -> void:
	skip()


func _on_open() -> void:
	if state != State.SLIDING:
		return
	state = State.OPEN
	opened.emit()


func _on_close() -> void:
	if state != State.CLOSING:
		return
	state = State.PARKED
	closed.emit()


# ---------------------------------------------------------------- FXW1 item 5: the cover-open effect

## The open book's spread in this stage's px (the two pages' box); empty = the content's own rect. A host whose content is larger than the
## book (the archive's whole page) sets it.
var spread_rect: Rect2 = Rect2()
## The running effect, and the still of the cover kept from the open (the close plays the same effect backwards).
var _fx: FxNotebookOpen = null
var _cover_still: Texture2D = null


## The screen with the open book on it, drawn beforehand by a host that can: without it the open book shows for one frame before it opens.
var pages_image: Image = null
## The effect a host asks for, empty for the cover's own.
var fx_event: StringName = &""


## The effect's event id: what the host asked for, the ARCHIVE's door or the ROSTER.
func _fx_event() -> StringName:
	if fx_event != &"":
		return fx_event
	return &"archive_door" if cover.style == NotebookCoverArt.STYLE_ARCHIVE else &"roster"


## The spread rect (stage px).
func _spread() -> Rect2:
	if spread_rect.size != Vector2.ZERO:
		return spread_rect
	var xf: Transform2D = get_global_transform().affine_inverse()
	var a: Vector2 = xf * content.get_global_position()
	return Rect2(a, content.size)


## `r` (stage px) cut out of `img` (the screen's image) as a texture; null when it is empty.
func _crop(img: Image, r: Rect2) -> Texture2D:
	var g: Transform2D = get_global_transform()
	var k: float = float(img.get_width()) / maxf(1.0, get_viewport().get_visible_rect().size.x)
	var gr: Rect2 = g * r
	var ir := Rect2i(Vector2i(floori(gr.position.x * k), floori(gr.position.y * k)), Vector2i(ceili(gr.size.x * k), ceili(gr.size.y * k)))
	ir = ir.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if ir.size.x < 2 or ir.size.y < 2:
		return null
	return ImageTexture.create_from_image(img.get_region(ir))


## Opens through the FX: stills of the cover (now) and of the two pages (the content drawn for a frame), then the effect plays over
## them; the real book shows when it ends. Not live (or no still): the plain NotebookOpenMotion.
func _open_fx() -> void:
	var still: Texture2D = FxESeams.still(self)
	if still == null:
		NotebookOpenMotion.play_open(self, cover, content, style, park, _on_open)
		return
	var img: Image = still.get_image()
	var cover_rect := Rect2(cover.position, cover.size)
	_cover_still = _crop(img, cover_rect)
	cover.visible = false
	var pages: Image = pages_image
	if pages == null:
		content.visible = true
		content.modulate.a = 1.0
		content.scale = Vector2.ONE
		await RenderingServer.frame_post_draw
		if state != State.SLIDING or not is_inside_tree():
			return
		pages = get_viewport().get_texture().get_image()
	var sp: Rect2 = _spread()
	var half := Vector2(sp.size.x * 0.5, sp.size.y)
	var left: Texture2D = _crop(pages, Rect2(sp.position, half))
	var right: Texture2D = _crop(pages, Rect2(sp.position + Vector2(half.x, 0.0), half))
	content.visible = false
	var pk: Rect2 = park if park.size != Vector2.ZERO else Rect2(sp.position + (sp.size - cover.size) * 0.5, cover.size)
	_fx = FxESeams.book(self, _fx_event(), _cover_still, left, right, pk, sp, false)
	if _fx == null:
		cover.visible = true
		NotebookOpenMotion.play_open(self, cover, content, style, park, _on_open)
		return
	_fx.finished.connect(_fx_done)


## Closes through the FX when a cover still was kept; false when it does not play.
func _close_fx() -> bool:
	var still: Texture2D = FxESeams.still(self)
	if still == null or _cover_still == null:
		return false
	var sp: Rect2 = _spread()
	var img: Image = still.get_image()
	var half := Vector2(sp.size.x * 0.5, sp.size.y)
	var left: Texture2D = _crop(img, Rect2(sp.position, half))
	var right: Texture2D = _crop(img, Rect2(sp.position + Vector2(half.x, 0.0), half))
	var pk: Rect2 = park if park.size != Vector2.ZERO else Rect2(sp.position + (sp.size - cover.size) * 0.5, cover.size)
	_fx = FxESeams.book(self, _fx_event(), _cover_still, left, right, pk, sp, true)
	if _fx == null:
		return false
	content.visible = false
	cover.visible = false
	_fx.finished.connect(_fx_done)
	return true


## The effect ended (played out): the real end state.
func _fx_done() -> void:
	_fx = null
	match state:
		State.SLIDING:
			NotebookOpenMotion.skip(self, cover, content, true, park)
			_on_open()
		State.CLOSING:
			NotebookOpenMotion.skip(self, cover, content, false, home)
			_on_close()

