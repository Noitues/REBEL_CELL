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
	NotebookOpenMotion.play_open(self, cover, content, style, park, _on_open)


## Closes the book (OPEN only): it folds shut and the cover slides home. `closed` when it is.
func close() -> void:
	if state != State.OPEN or cover == null:
		return
	state = State.CLOSING
	NotebookOpenMotion.play_close(self, cover, content, style, home, _on_close)


## The end state at once (an open in progress ends open, a close ends parked).
func skip() -> void:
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
