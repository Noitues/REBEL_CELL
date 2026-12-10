extends BView
## Takeover fight (S8a): art option A, Icebreaker Rig, as the baseline layout (DECISIONS 2026-11-15), skinned in the
## Deface v3 look (TAKEOVER_PORT_SPEC; v3 plates; numbers in DefaceLook, `content/config/deface_look.tres`) on its
## seams: `Wheel` (corp enamel wedges, your wedges as vinyl, corp seals as the enamel lid, corp walls as steel bars,
## pointers, hub), `StickerLayer` (your status stickers on the wedges' outer edge, your wall planks), `PencilLayer`
## (grease pencil on the kit's one wax, PencilSet: forecast marks, numbered hover arrows, the aim line, legal loops,
## the WORM picks numbered in the session's order, the can't-stick circle-and-slash with the rule's words, status
## values, the COMMIT replay's played steps, the win ring and OURS NOW), `FxLayer` (the held sticker, the replay's
## corp bits and temporary RETAKEN label, the result stamp). The runner rig on the left (health, RAM pips, runner
## status stickers, the LOADED programs as die-cut stickers, QUEUE / SPENT / DELETED, ROLLBACK), the corp SCHEDULE
## on the right with the HUD (OWNED, the totals line, the hover step list, the aim line) and SEND IT over COMMIT.
## Everything drawn comes from the session's view API, the fight state and TakeoverForecast (forecast = result);
## what to draw is DefaceMarks', the replay DefaceReplay's. The view never changes game state.
## Input: click a program then a wedge, or a number key plays that program at the wedge under the mouse (ruling
## 11-01), Tab / Shift+Tab cycle the legal wedges and Enter plays there; Space = COMMIT, Z = ROLLBACK, Esc / right-click = put it back; during the replay any key or click skips it.
## Intents: `play:HI[@SEG|@+1|@-1]`, `end`, `undo`, `continue`.

## ESC with nothing held or dragged: the host opens its menu (PTB1 CB24).
signal menu_requested()

## SC7a (A4): the wheel sits high so the half-page hand can lie under it; the plates stand either side.
const CENTER := Vector2(640, 280)
const R_OUT := 222.0
const R_IN := 80.0
const SLOT_DEG := 30.0
const LEFT_X := 10.0
const RIGHT_X := 980.0
## A payload sticker's box on the page.
const CARD := Vector2(118, 86)
## The HandPage's top-left in the view (its lower part runs off the screen) and the pixel drag distance that peels
## a sticker (a click short of it plays as before).
const PAGE_POS := Vector2(264, 521)
const DRAG_PX := 8.0
## PTH1: the sheet's modes, its top edge in the view and its least height (px, a view not yet laid out).
const SHEET_DELETED := "deleted"
const SHEET_STACK := "stack"
const SHEET_TOP := 60.0
const SHEET_MIN_H := 560.0
## PTH1 CB25: the nudge arrows' distance from the wheel's rim (px).
const NUDGE_GAP := 24.0
## The bottom corners' plates (UNDO left, SEND IT / CONTINUE right), the title block's corner and the forecast's.
const UNDO_POS := Vector2(40, 580)
const SEND_POS := Vector2(1030, 552)
const LEFT_W := 290.0
## AV1: the top of the bench assists plaque in the right column.
const ASSIST_Y := 64.0
## The dropped sticker's end scale as it dissolves into its target.
const DISSOLVE_SCALE := 0.4
## The runner status row's height.
const RAM_H := 40.0
## FX1: the title block stands right of the wheel's upper-right wedge marks (they sit outside the rim).
const TITLE_POS := Vector2(860, 4)
const TITLE_W := 410.0
## FX1: a forecast mark outside the rim keeps this gap from the rim band (px), clear of the segment labels and glyphs.
const MARK_RIM_GAP := 16.0
## The segment's type label sits this far below its integrity numeral (px; clear of the armed tick at the rim).
const LABEL_DROP := 24.0
const FORECAST_POS := Vector2(980, 150)
## A drop on the wheel counts this far outside its rim (untargeted payloads play anywhere on it).
const DROP_PAD := 24.0
## The drop readout's offset from the carried sticker.
const READOUT_OFFSET := Vector2(44, 30)
## Seeds of the pencil marks (each mark kind its own hand).
const SEED_LOOP := 5
const SEED_ARROW := 11
const SEED_SLASH := 17
const SEED_RING := 23
## The wedge content's radial offset from the band's middle and its drop (px; `_draw_wheel` draws the numeral there).
const CONTENT_OUT := 30.0
const CONTENT_DROP := 7.0
## Tags outside the rim: the first tag's distance (in step circles) and the stagger share between tags.
const TAG_OUT_SHARE := 1.5
const TAG_STEP_SHARE := 1.6
## Tags sit this many abreast along the rim (a share of a wedge's arc apart) before the next ring out.
const TAGS_ABREAST := 3
const TAG_SPREAD_SHARE := 0.6
## CO2-b4: a step tag's circle never rises above this many step circles from the view's top edge (the HUD bar's underside), so a
## tag on a wedge near the top is never clipped by the bar; a ring pushed down by it steps sideways instead.
const TAG_TOP_SHARE := 1.3

## Hand index of the held program (-1 = none) and the wedge under the mouse (-1 = none): view state only.
var held: int = -1
var hover: int = -1
var fs: TakeoverSession = null
## The END TURN forecast of the shown state (TakeoverForecast.of on a copy).
var fc: Dictionary = {}
## The look (read-only content).
var look: DefaceLook = DefaceLook.shared()
## The COMMIT replay playing now (null = none).
var replay: DefaceReplay = null
## PSA1: the SEND IT playback over the replay (BFightPlay: each resolved step's animation in resolver order; null = none) and
## the share of a slot its spin has turned the wheel so far (seg_angle).
var play: BFightPlay = null
var spin_off: float = 0.0
var _wheel: Control = null
var _pencil: Control = null
var _pen: PencilSet = null
var _stickers: Control = null
var _fx: Control = null
var _hud_steps: Label = null
var _hud_aim: Label = null
var _ram: Control = null
var _faces: Array[Control] = []
var _commit: Button = null
## PTF1: the mouse is over SEND IT (the whole turn's forecast shows).
var _send_hot: bool = false
## SC7a: the hand page (null on the win), its slots ({c: card or null once peeled, k: the card's id}), the turn the page
## shows (-1 = none yet) and the fight it belongs to, the flip playing now, the carry (a drag in progress), the
## sticker dissolving into its target and the drop readout.
var _page: HandPage = null
var _slots: Array[Dictionary] = []
var _page_turn: int = -1
var _page_fs: TakeoverSession = null
var _flip: PageFlip = null
var _carry_hi: int = -1
var _held_prev_idx: int = -1
var _held_prev_id: int = -1
var _carrying: bool = false
var _drag_hi: int = -1
var _drag_from: Vector2 = Vector2.ZERO
var _carry_override: Vector2 = Vector2.INF
var _ghost: DragGhost = null
var _readout: Label = null
## PTH1 CB11: how far the carried sticker has peeled (0 = just lifted by its hover dog-ear, 1 = fully peeled), the carried
## index it was counted for, and the ghost's face (redrawn as the peel opens).
var _peel_t: float = 0.0
var _peel_for: int = -1
var _carry_face: Control = null
## PTH1 CB7 / CB8: the sticker sheet over the wheel ("" = closed, SHEET_DELETED, SHEET_STACK) and the page it shows.
var _sheet: StickerSheet = null
var _sheet_mode: String = ""
var _sheet_page: int = 0
## PTH1 CB25: the two nudge arrows (shown while a direction sticker is held or carried).
var _nudges: Array[NudgeArrow] = []
## PTH1 CB4: the carried sticker is over the wheel's drop zone (the hub circle's hero state).
var _hub_hot: bool = false
var _pending_dissolve: Dictionary = {}
var _dissolve_node: Control = null
## The program under the mouse (-1 = none): its RAM cost hatches.
var _card_hot: int = -1
## The fight as the last rebuild showed it (the replay's board before COMMIT): {fs, turn, outcome, state, trace}.
var _prev: Dictionary = {}
## Set when this view sent COMMIT: the next rebuild replays it.
var _committing: bool = false
var _clock: float = 0.0
var _replay_clock: float = 0.0
## Set when the pencil must be laid again (rebuild, hover); `_process` / `flush_pencil` lays it.
var _pencil_dirty: bool = false
## PCN2: the owned segments the entry's cascade has not filled yet (seg index -> true; the wheel shows them as the corp's), the win's
## TAKEN slap share (1 = landed) and the cinematic playing.
var _enter_hold: Dictionary = {}
var _win_slap: float = 1.0
var _cine: BFightCine = null
## BV1: the AUTOCLAVE readout and dev panel (kept across rebuilds; null outside a boss1 fight).
var _b1panel: Boss1Panel = null
## BOSSUI1: the dev strip is on (b_game sets it from F2): the boss panel then shows its site toggles.
var dev: bool = false


func _rebuild() -> void:
	# The pencil layer and SEND IT stay in the tree across rebuilds (PencilSet keeps the marks still laid, wipes the
	# rest; the sticker bakes once): only the rest is freed, and the kept two are moved back into their layer order
	# (move_child, so their subtrees never leave and re-enter the tree).
	fs = gs.ss.fs
	var s: TakeoverState = fs.s
	if fs != _page_fs:
		_page_fs = fs
		_page_turn = -1
		_slots.clear()
	_start_replay(s)
	# SC7a: a new hand drawn flips the page: the old page's pixels are taken before its nodes go
	var still: Image = _page_still(s)
	for ch in get_children():
		if ch != _pencil and ch != _commit and ch != _flip and ch != _cine and ch != _b1panel and not (ch is BFightPlay) and not (ch is FxPlayer):  # PSA1 / FX1a: they free themselves
			bury(ch)
	_faces.clear()
	_page = null
	_ghost = null
	_readout = null
	_carry_face = null
	_sheet = null
	_nudges.clear()
	fc =TakeoverForecast.of(s.copy(), fs.C)
	var was_outcome: String = String(_prev.get("outcome", "")) if _prev.get("fs", null) == fs else ""
	_prev = {"fs": fs, "turn": s.turn, "outcome": s.outcome, "state": s.copy(), "trace": fc["trace"], "after": fc["state"], "ev": fc["ev"]}
	if held >= s.deck.hand.size() or s.outcome != "":
		held = -1
	# PTB1 CB23: a held program that was played (the SPIN pair plays it without clearing `held`) leaves the next
	# drawn sticker at its index: the same index with another card in it is not held, it goes to the page.
	if held >= 0 and held == _held_prev_idx and s.deck.hand[held].id != _held_prev_id:
		held = -1
	_held_prev_idx = held
	_held_prev_id = s.deck.hand[held].id if held >= 0 else -1
	_backdrop()
	_wheel = _layer("Wheel", _draw_wheel)
	_wheel.mouse_filter = Control.MOUSE_FILTER_STOP
	_wheel.gui_input.connect(_wheel_input)
	_stickers = _layer("StickerLayer", _draw_stickers)
	_build_rig(s)
	_build_corp(s)
	_build_page(s)
	if still != null:
		_start_flip(still)
	if _pencil == null:
		_pencil = _layer("PencilLayer", _draw_pencil)
		_pen = PencilSet.under(_pencil)
	else:
		move_child(_pencil, -1)
	if _flip != null and is_instance_valid(_flip) and _flip.get_parent() == self:
		move_child(_flip, -1)
	_build_carry(s)
	_build_nudge(s)
	_build_sheet()
	_pencil.visible = _sheet == null  # the pencil's wheel marks stay off the sheet that rises over the wheel
	_fx = _layer("FxLayer", _draw_fx)
	_fx.texture_filter = CardIcons.MIP_FILTER
	if s.outcome != "" and replay == null:
		_build_outcome(s)
		if s.outcome == "won" and was_outcome != "won" and _cine == null:
			_play_win()  # CB27
	if _cine != null and is_instance_valid(_cine):
		move_child(_cine, -1)
	if play != null and is_instance_valid(play) and play.get_parent() == self:
		move_child(play, -1)
	if not _pending_dissolve.is_empty():
		_spawn_dissolve()
	_pencil_dirty = true
	set_process(true)


## Critic fight r1 (G3): the street behind the board is blurred and dimmed (DefaceLook.backdrop_dim) so the wheel, the
## stickers and the wax own the frame, as the v3 plates keep it.
func _backdrop() -> void:
	var sc := GlassScrim.new()
	sc.name = "Backdrop"
	var behind: bool = bool(get_meta(&"room_behind", false))
	sc.dim_alpha = look.room_backdrop_dim if behind else look.backdrop_dim  # PCN2: the entered room stays readable behind the wheel
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sc)
	move_child(sc, 0)
	sc.sync()
	if behind and sc.material != null:
		(sc.material as ShaderMaterial).set_shader_parameter(&"blur_px", look.room_backdrop_blur_px)


func _layer(n: String, f: Callable) -> Control:
	var c := Control.new()
	c.name = n
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(f)
	add_child(c)
	return c


## Lays the pencil now if a rebuild or hover asked for it (tests; the view itself lays it once per frame).
func flush_pencil() -> void:
	if _pencil_dirty:
		_pencil_dirty = false
		_lay_pencil()


func _ready() -> void:
	MotionSkip.register_passive(self)  # a press ends the dissolving sticker at once


## MotionSkip: a sticker dissolves into its target.
func motion_running() -> bool:
	return _dissolve_node != null and is_instance_valid(_dissolve_node) and _dissolve_node.is_inside_tree()


## MotionSkip: the dissolved sticker is gone at once.
func complete_motion() -> void:
	if _dissolve_node != null and is_instance_valid(_dissolve_node):
		_dissolve_node.queue_free()
	_dissolve_node = null


func _process(delta: float) -> void:
	_clock += delta
	flush_pencil()  # many rebuilds / hovers within one frame lay the pencil once (its strokes are the costly nodes)
	if replay != null:
		_fx.queue_redraw()  # PSA1: BFightPlay drives the replay (its clock, its landings, its end)
	if _carrying and _wheel != null:
		set_hover(wedge_at(_carry_pos()))
	if _ghost != null or _readout != null:
		_move_carry()
	if _carry_face != null and is_instance_valid(_carry_face) and _peel_t < 1.0:  # CB11: the dog-ear opens as the sticker peels
		_peel_t = minf(1.0, _peel_t + delta / maxf(0.01, Motion.seconds(NotebookLook.shared().peel_motion)))
		_carry_face.queue_redraw()
	_track_drop_zone()


# ---------------------------------------------------------------- hand page, carry, flip (SC7a)

## The page's slots after `hand`: a card still in the hand keeps its slot, a played one leaves its die-cut empty
## (`c` null), and a hand with a card no slot knows (a new draw, an undo) lays the page afresh.
func _sync_slots(hand: Array) -> void:
	var found: int = 0
	for sl in _slots:
		if sl["c"] == null:
			continue
		if hand.has(sl["c"]):
			found += 1
		else:
			sl["c"] = null
	if found == hand.size():
		return
	_slots.clear()
	for c in hand:
		_slots.append({"c": c, "k": (c as TakeoverCardState).k})


## The HandPage: the top of our notebook page with the payload stickers (up to the hand size of slots); none on the win.
## During the COMMIT replay it keeps showing the old hand (its stickers only sit there) until the new hand flips in.
func _build_page(s: TakeoverState) -> void:
	if s.outcome == "won":
		return
	if replay == null:
		_sync_slots(s.deck.hand)
		_page_turn = s.turn
	var shown: TakeoverState = shown_state()
	var page := HandPage.new()
	page.position = PAGE_POS
	page.heading = tr("STICKERS")  # PTS1 CB5: the word sits at the centre of the page's header
	page.loaded_text = ""  # PTS1 CB6: no "LOADED . KEYS 1-5" line
	page.piles_text = ""  # PTH1 CB7: the deleted count is the page's top-right dog-ear tab
	add_child(page)
	_page = page
	var ordinal: int = 0
	for k in _slots.size():
		var sl: Dictionary = _slots[k]
		var at: Vector2 = HandPage.slot_center(k, _slots.size()) - CARD * 0.5
		var c: TakeoverCardState = sl["c"]
		if c == null:
			var gap := Control.new()
			gap.name = "Peeled_%d" % k
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gap.position = at
			gap.size = CARD
			# PTS1 CB26: a peeled sticker leaves a bare page, no pencilled die-cut outline
			page.slots.add_child(gap)
			continue
		var hi: int = s.deck.hand.find(c) if replay == null else ordinal
		ordinal += 1
		var face: Control = _card_face(hi, c, replay == null)
		face.position = at
		page.slots.add_child(face)
	page.refresh_ink()
	if replay == null:
		var corner: Rect2 = HandPage.page_rect()
		var stack := DogEarTab.new(tr("Slap Stack"), false)  # CB8: every sticker in the deck
		stack.name = "SlapStackTab"
		stack.position = corner.position
		stack.pressed.connect(open_sheet.bind(SHEET_STACK))
		page.add_child(stack)
		var gone := DogEarTab.new(tr("Deleted %d") % shown.deck.exh.size(), true)  # CB7: the deleted stickers
		gone.name = "DeletedTab"
		gone.position = Vector2(corner.end.x - gone.size.x, corner.position.y)
		gone.pressed.connect(open_sheet.bind(SHEET_DELETED))
		page.add_child(gone)


## The part of the page the flip peels, in the view (the page's visible part below its header strip: the board runs off the
## screen's foot, and the title and counters stay put).
func _flip_rect() -> Rect2:
	var h: float = HandPage.FLIP_HEADER_H
	return Rect2(PAGE_POS + Vector2(0.0, h), Vector2(HandPage.BOARD_SIZE.x, maxf(0.0, minf(HandPage.BOARD_SIZE.y, size.y - PAGE_POS.y) - h)))


## The old page's pixels when a new hand was just drawn and the flip plays (live motion, a real display); null otherwise
## (the new hand then shows at once: tests, bots, headless, reduce effects).
func _page_still(s: TakeoverState) -> Image:
	if _page == null or not is_instance_valid(_page) or replay != null or s.outcome != "" or _page_turn < 0 or s.turn == _page_turn:
		return null
	if not is_inside_tree() or not Motion.live(PageFlip.ID) or _flip_rect().size.y < DROP_PAD:
		return null
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return null
	var k: Vector2 = Vector2(img.get_size()) / get_viewport().get_visible_rect().size
	var xf: Transform2D = get_global_transform_with_canvas()
	var r: Rect2 = _flip_rect()
	var a: Vector2 = (xf * r.position) * k
	var b: Vector2 = (xf * r.end) * k
	var region: Rect2i = Rect2i(Vector2i(a), Vector2i(b - a)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if region.size.x < 2 or region.size.y < 2:
		return null
	var still: Image = img.get_region(region)
	still.convert(Image.FORMAT_RGB8)  # the screen has no transparency: never draw the old page through a zero alpha
	return still


## Plays the page flip over the new page (a flip still running ends first); the new page shows at once when it cannot.
func _start_flip(still: Image) -> void:
	if _flip != null and is_instance_valid(_flip):
		_flip.complete_motion()
	var f := PageFlip.new()
	if f.start(self, _flip_rect(), still):
		_flip = f
		f.finished.connect(func() -> void:
			if _flip == f:
				_flip = null)
	else:
		f.free()


## The payload being carried: the held one, else a peeled one that plays wherever it is dropped on the wheel (-1 = none).
func _carried() -> int:
	return held if held >= 0 else _carry_hi


## Where the carried sticker is (view px): under the mouse, or at the spot `carry_to` set.
func _carry_pos() -> Vector2:
	return get_local_mouse_position() if _carry_override == Vector2.INF else _carry_override


## Puts the carried sticker at `p` (view px) instead of under the mouse (tests and the capture tool).
func carry_to(p: Vector2) -> void:
	_carry_override = p
	_move_carry()


func _move_carry() -> void:
	var at: Vector2 = _carry_pos()
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.position = at
	if _readout != null and is_instance_valid(_readout):
		var room: Vector2 = size - _readout.get_combined_minimum_size()
		_readout.position = (at + READOUT_OFFSET).clamp(Vector2.ZERO, Vector2(maxf(room.x, 0.0), maxf(room.y, 0.0)))


## The carried sticker: the kit's drag ghost over the view (it trails the cursor and tilts with its speed) and the
## drop readout in the gutter beside it; the grease loops on the wheel are the pencil layer's.
func _build_carry(s: TakeoverState) -> void:
	var hi: int = _carried()
	if hi < 0 or hi >= s.deck.hand.size() or replay != null or s.outcome != "":
		_peel_for = -1
		return
	if hi != _peel_for:  # CB11: a new pick starts peeling from its hover dog-ear
		_peel_for = hi
		_peel_t = 0.0 if Motion.animating() else 1.0
	var c: TakeoverCardState = s.deck.hand[hi]
	var face := Control.new()
	face.size = CARD
	face.custom_minimum_size = CARD
	face.texture_filter = CardIcons.MIP_FILTER
	face.draw.connect(func() -> void: _program_sticker(face, CARD * 0.5, CARD, c, hi, 0.0, look.held_lift, StickerCorner.share(look, true, _peel_t)))
	_carry_face = face
	_cost_pen(face, c, CARD, 0.0)
	_ghost = DragGhost.new(face)
	_ghost.name = "CarryGhost"
	add_child(_ghost)
	_readout = _mono(make_label("", UiTheme.font_px(UiTheme.CAPTION), INK))
	_readout.name = "Readout"
	_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_readout.add_theme_stylebox_override("normal", _glass_box(TEAL))
	add_child(_readout)
	_update_hud()
	_move_carry()


## A press on a sticker of the page: a short click plays or holds it as ever (`pressed`); pulling it past DRAG_PX peels it.
func _sticker_input(e: InputEvent, hi: int) -> void:
	if replay != null or fs == null:
		return
	var mb := e as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_drag_hi = hi
			_drag_from = get_local_mouse_position()
		else:
			_drag_hi = -1
		return
	var mm := e as InputEventMouseMotion
	if mm != null and _drag_hi == hi and not _carrying and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 \
			and get_local_mouse_position().distance_to(_drag_from) >= DRAG_PX:
		begin_carry(hi)


## Peels payload `hi` off the page and carries it (a targeted or direction one is held; the others play where they
## are dropped on the wheel). Nothing when it cannot be used.
func begin_carry(hi: int) -> void:
	_drag_hi = -1
	var s: TakeoverState = fs.s
	if hi < 0 or hi >= s.deck.hand.size() or s.outcome != "" or replay != null:
		return
	var c: TakeoverCardState = s.deck.hand[hi]
	if not fs.why_not(c).is_empty():
		return
	var d: BCardData = fs.C.card(c.k)
	_carrying = true
	_carry_hi = hi
	_carry_override = Vector2.INF
	if TakeoverSession.TARGETED.has(d.target) or d.target == TakeoverSession.T_DIR:
		held = hi
	_rebuild()


## The drop: on a wheel target the payload dissolves into it and plays (`play:HI@SEG`, the same intent a click makes);
## anywhere else it goes back on the page.
func finish_carry() -> void:
	var hi: int = _carry_hi
	var at: Vector2 = _carry_pos()
	_carrying = false
	_carry_hi = -1
	_carry_override = Vector2.INF
	if hi < 0 or hi >= fs.s.deck.hand.size() or replay != null or fs.s.outcome != "":
		held = -1
		_rebuild()
		return
	var c: TakeoverCardState = fs.s.deck.hand[hi]
	var d: BCardData = fs.C.card(c.k)
	if TakeoverSession.TARGETED.has(d.target):
		var seg: int = wedge_at(at)
		if seg >= 0:
			_pending_dissolve = {"c": c, "hi": hi, "at": at}
			click_wedge(seg)
			_pending_dissolve = {}
		if held >= 0:  # off the wheel, or refused (its reason is shown): back on the page
			held = -1
			_rebuild()
		return
	if d.target == TakeoverSession.T_DIR:
		for n in _nudges:  # CB25: dropped on an arrow, the wheel turns that way
			if n.takes(at):
				nudge(n.dir)
				return
		_rebuild()  # still held: a click on an arrow plays it
		return
	if (at - CENTER).length() <= R_OUT + DROP_PAD:
		_pending_dissolve = {"c": c, "hi": hi, "at": at}
		held = -1
		intent.emit("play:%d" % hi)
		_pending_dissolve = {}
	else:
		_rebuild()


## The sticker dissolving into its target (the entry `sticker_dissolve`): it fades and shrinks where it was dropped.
func _spawn_dissolve() -> void:
	var data: Dictionary = _pending_dissolve
	_pending_dissolve = {}
	if not Motion.live(&"sticker_dissolve"):
		return
	var c: TakeoverCardState = data["c"]
	var hi: int = int(data["hi"])
	var n := Control.new()
	n.name = "Dissolve"
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.size = CARD
	n.position = (data["at"] as Vector2) - CARD * 0.5
	n.pivot_offset = CARD * 0.5
	n.texture_filter = CardIcons.MIP_FILTER
	n.draw.connect(func() -> void: _program_sticker(n, CARD * 0.5, CARD, c, hi, 0.0, 0.0, 0.0, false))
	add_child(n)
	_dissolve_node = n
	var tw: Tween = Motion.run(&"sticker_dissolve", n, ^"modulate:a", 0.0)
	Motion.run(&"sticker_dissolve", n, ^"scale", Vector2.ONE * DISSOLVE_SCALE)
	if tw != null:
		tw.finished.connect(n.queue_free)


# ---------------------------------------------------------------- sheets, nudge arrows, drop zone (PTH1)

## CB7 / CB8: turns the fight page over to the sticker sheet `mode` (SHEET_DELETED: the deleted stickers, SHEET_STACK: the
## whole deck). It rises over the wheel; its Back dog-ear (or ESC) returns to the fight page.
func open_sheet(mode: String) -> void:
	if replay != null or fs == null or _sheet_mode == mode:
		return
	_sheet_mode = mode
	_sheet_page = 0
	_drop()
	_rebuild()


## Turns back to the fight page.
func close_sheet() -> void:
	if _sheet_mode == "":
		return
	_sheet_mode = ""
	_rebuild()


## The sticker sheet's entries for `mode`: one per sticker, duplicates counted ("x2").
func sheet_entries(mode: String) -> Array[Dictionary]:
	var s: TakeoverState = shown_state()
	var cards: Array[TakeoverCardState] = []
	if mode == SHEET_DELETED:
		cards.append_array(s.deck.exh)
	else:
		for pile in [s.deck.hand, s.deck.draw, s.deck.discard, s.deck.exh]:
			cards.append_array(pile)
	var pairs: Array = []
	for c in cards:
		pairs.append({"k": c.k, "up": c.up})
	return StickerSheet.group(pairs, func(k: String) -> BCardData: return fs.C.card(k))


func _build_sheet() -> void:
	if _sheet_mode == "":
		return
	var sh := StickerSheet.new()
	sh.position = Vector2(PAGE_POS.x, SHEET_TOP)
	sh.size = Vector2(HandPage.BOARD_SIZE.x, maxf(size.y - SHEET_TOP, SHEET_MIN_H))
	sh.setup(tr("Deleted") if _sheet_mode == SHEET_DELETED else tr("Slap Stack"), sheet_entries(_sheet_mode), _sheet_page)
	sh.back_pressed.connect(close_sheet)
	sh.page_turned.connect(func(p: int) -> void: _sheet_page = p)
	add_child(sh)
	_sheet = sh


## CB25: the two arrows beside the wheel while a direction sticker (NUDGE) is held or carried.
func _build_nudge(s: TakeoverState) -> void:
	var hi: int = _carried()
	if hi < 0 or hi >= s.deck.hand.size() or replay != null or s.outcome != "":
		return
	if fs.C.card(s.deck.hand[hi].k).target != TakeoverSession.T_DIR:
		return
	var box: Vector2 = NudgeArrow.BOX
	for dir in [-1, 1]:
		var a := NudgeArrow.new(dir, PENCIL_YELLOW)
		a.position = CENTER + Vector2((R_OUT + NUDGE_GAP) * float(dir) - (box.x if dir < 0 else 0.0), -box.y * 0.5)
		a.chosen.connect(nudge)
		add_child(a)
		_nudges.append(a)


## CB25: plays the carried or held direction sticker, the wheel turning `dir` (+1 clockwise, -1 counter-clockwise).
## Any stickers it draws go to the page (the carried one is gone: it never lands under the cursor).
func nudge(dir: int) -> void:
	var hi: int = _carried()
	if fs == null or hi < 0 or hi >= fs.s.deck.hand.size() or replay != null:
		return
	var c: TakeoverCardState = fs.s.deck.hand[hi]
	var at: Vector2 = CENTER + Vector2((R_OUT + NUDGE_GAP + NudgeArrow.BOX.x * 0.5) * float(dir), 0.0)
	_pending_dissolve = {"c": c, "hi": hi, "at": at}
	held = -1
	_carrying = false
	_carry_hi = -1
	_carry_override = Vector2.INF
	intent.emit("play:%d@%s" % [hi, "+1" if dir > 0 else "-1"])
	_pending_dissolve = {}
	# FX3-C seam: the board already shows the nudged wheel; it ratchets over from where it was (one hop, tick, thunk)
	var fd: float = float(dir)
	WheelRatchet.play(&"nudge", {"seed": hash(["nudge", hi, dir]), "amt": fd, "center": CENTER, "r_out": R_OUT,
		"slot_deg": SLOT_DEG, "shake": self, "turn": func(off: float) -> void: set_spin_off(off - fd)}, self)


## True when the carried sticker is over the wheel's drop zone (a sticker without an aim plays there).
func carry_in_zone() -> bool:
	return (_carry_pos() - CENTER).length() <= R_OUT + DROP_PAD


## Keeps the nudge arrows' glow and the hub circle's hero state in step with the carried sticker.
func _track_drop_zone() -> void:
	var at: Vector2 = _carry_pos()
	for n in _nudges:
		n.hot = n.takes(at) or n.get_global_rect().has_point(get_global_mouse_position())
	var hot: bool = _carry_hi >= 0 and carry_in_zone()
	if hot != _hub_hot:
		_hub_hot = hot
		_pencil_dirty = true


# ---------------------------------------------------------------- COMMIT replay

func _start_replay(s: TakeoverState) -> void:
	var was: bool = _committing
	_committing = false
	if not was or _prev.is_empty() or _prev["fs"] != fs or (_prev["trace"] as Array).is_empty():
		return
	if s.turn == int(_prev["turn"]) and s.outcome == String(_prev["outcome"]):
		return
	if not Motion.animating():
		return
	replay = DefaceReplay.make(_prev["state"], _prev["trace"])
	_replay_clock = 0.0
	# PSA1: each resolved step plays as its own animation; nothing to play (motion off, an empty timeline) = the end state at once
	var p := BFightPlay.new()
	if not p.play(self, replay, _prev["after"], _prev["ev"], fs.C):
		p.free()
		replay = null
		return
	play = p


func _end_replay() -> void:
	if replay == null:
		return
	replay = null
	spin_off = 0.0
	var p: BFightPlay = play
	play = null
	if p != null and is_instance_valid(p):
		p.stop()
	if _pencil != null:
		_pencil.visible = true
	_rebuild()


## PSA1: the playback landed a step (the board moved on): the wheel, the stickers and the pencil show it.
func play_landed() -> void:
	if _wheel == null:
		return
	_lay_pencil()
	_wheel.queue_redraw()
	_stickers.queue_redraw()
	_fx.queue_redraw()


## PSA1: the playback's spin turned the wheel `off` of a slot so far (redrawn now; the pencil hides while it turns).
func set_spin_off(off: float) -> void:
	spin_off = off
	if _pencil != null:
		_pencil.visible = is_zero_approx(off) and _sheet == null
	if _wheel != null:
		_wheel.queue_redraw()
		_stickers.queue_redraw()


func _commit_pressed() -> void:
	if replay != null:
		_end_replay()
		return
	_committing = true
	# FX5-1 (#71): the SEND IT sticker peels from its top-right corner, slaps on the wheel core and dissolves into code
	# bits; then the SEND IT sequence runs. Motion off: at once.
	FxFamPressIn.send_it({"seed": 1, "press": _commit, "at": _commit.position + _commit.size * 0.5, "size": _commit.size,
		"core": CENTER, "shake": _wheel}, self, func() -> void: intent.emit(TakeoverSession.MOVE_END))


## The fight the wheel shows: the one before COMMIT while the replay runs, else the fight now.
func shown_state() -> TakeoverState:
	if replay != null and play != null:
		return play.now  # PSA1: the board as the playback has landed it so far
	return replay.before if replay != null else fs.s


# ---------------------------------------------------------------- rig (left)

func _build_rig(s: TakeoverState) -> void:
	var v := VBoxContainer.new()
	v.name = "Rig"
	v.position = Vector2(LEFT_X, 4)
	v.custom_minimum_size = Vector2(LEFT_W, 0)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	if s.outcome == "won":
		return
	# PTS1 CB19: no health / RAM panel (twin rings in the wheel's hub show them); only the runner's status stickers remain
	_ram = Control.new()
	_ram.name = "Ram"
	_ram.custom_minimum_size = Vector2(LEFT_W - 20.0, RAM_H)
	_ram.draw.connect(_draw_ram)
	if not DefaceMarks.runner_stickers(s, fs.C, look).is_empty():
		v.add_child(_plaque(_ram))
	else:
		v.add_child(_ram)
		_ram.custom_minimum_size = Vector2.ZERO
	var tl: Control = _talent_list()
	if tl != null:
		v.add_child(tl)
	_build_assists(s)
	_build_undo()


## AV1: the "Bench assists" plaque (lever assist2, one free move each) in the right column, clear of the left column's talent list, the
## sticker page and UNDO. Not built when the fight has no bench or is over.
func _build_assists(s: TakeoverState) -> void:
	if s.outcome != "" or BFightAssistPanel.data(s).is_empty():
		return
	var ap: BFightAssistPanel = BFightAssistPanel.new().setup(s, fs.C)
	ap.intent.connect(func(m: String) -> void: intent.emit(m))
	var pl: PanelContainer = _plaque(ap)
	pl.name = "AssistPlaque"
	pl.position = Vector2(RIGHT_X, ASSIST_Y)
	pl.custom_minimum_size = Vector2(LEFT_W, 0.0)
	add_child(pl)


## PTT2 (wheel2): the "active from talents" list of the runner in this fight (TalentWheel2.fight_list: only the stickers whose netrun
## line acts now), a glass plaque of name + line. Null outside a wheel2 campaign or when no sticker acts.
func _talent_list() -> Control:
	var rows: Array = talent_rows()
	if rows.is_empty():
		return null
	var box := VBoxContainer.new()
	box.name = "TalentList"
	box.add_theme_constant_override("separation", 2)
	box.add_child(_mono(make_label(tr("ACTIVE FROM TALENTS"), UiTheme.font_px(UiTheme.CAPTION), PENCIL_YELLOW)))
	for r in rows:
		# VP1 (3A): a pictogram and the sticker's name; the netrun line is the hover
		var l: BIconRow = BIconRow.of_talent(String(r["id"]), gs.RK, false, INK, UiTheme.font_px(UiTheme.CAPTION))
		l.name = "Talent_%s" % String(r["id"])
		box.add_child(l)
	return _plaque(box)


## PTT2: the fight list rows ([{id, name, line, raid}]) for the runner that fights, [] outside a wheel2 campaign.
func talent_rows() -> Array:
	if gs == null or gs.c == null or gs.c.w2 == 0:
		return []
	var op: BOperativeState = gs.c.op(gs.c.fighter)
	if op == null:
		return []
	var deck: Array = []
	var skip: Dictionary = {}
	for cd in op.deck:
		deck.append({"k": cd.k, "id": cd.id})
		var d: BCardData = gs.K.card(cd.k)
		if d == null or d.junk or d.ops_tags.has(TakeoverEffects.TAG_ANSWER):
			skip[cd.k] = true
	return TalentWheel2.fight_list({"wheel": op.wheel, "holster": op.holster}, deck, skip)


## PTS1 CB18: UNDO is a vinyl sticker in the bottom-left corner (SEND IT's kit piece, yellow, a smaller word), greyed
## while there is nothing to undo. Same move (`undo`) and button name (`Move_undo`) as before; Z still undoes.
func _build_undo() -> void:
	var b := SendItSticker.new(tr("UNDO"), "", HudSkin.VINYL_YELLOW, UiTheme.font_px(UiTheme.HEADING))
	b.name = "Move_undo"
	b.system_word = ""
	b.system_line = ""
	b.set_meta("move", "undo")
	b._fit_size()
	b.position = UNDO_POS
	b.disabled = fs.history.is_empty()
	UiTip.note(b, tr("Nothing to undo.") if b.disabled else tr("UNDO [Z]"))
	b.pressed.connect(func() -> void: intent.emit("undo"))
	add_child(b)


## The corp SCHEDULE plate: the plan part (or SCHEDULE), NOW / T+1 / T+2 tickets, the armed types and the corp's statuses.
func _schedule_plate(s: TakeoverState) -> Control:
	var box := VBoxContainer.new()
	box.name = "Schedule"
	# critic fight r1 (G2): one SCHEDULE caption (with the plan part when there is one), never two
	var part: String = _plan_part_word(s)
	box.add_child(_mono(make_label(part if part != "" else tr("SCHEDULE"), UiTheme.font_px(UiTheme.CAPTION), DIM)))
	for k in 3:
		var tag: String = tr("NOW") if k == 0 else "T+%d" % k
		box.add_child(_ticket("%s  %s" % [tag, _schedule_name(s, s.turn + k)], k))
	var armed: PackedStringArray = []
	for t in TakeoverRules.armed_types(s.copy(), fs.C):
		armed.append(String(t))
	box.add_child(_mono(make_label(tr("ARMED  %s") % (", ".join(armed) if not armed.is_empty() else "-"), UiTheme.font_px(UiTheme.CAPTION), INK)))
	if not s.cs.is_empty():
		box.add_child(_mono(make_label(_status_line(s.cs), UiTheme.font_px(UiTheme.CAPTION), TEAL)))
	return _plaque(box)


## FX1: what the corp does on turn `t`: its plan step, else (a turn with no plan step) the spin the rules will give the
## wheel that turn (the state's own intent: the first spin and the spin back when there is one), "-" when neither is known.
func _schedule_name(s: TakeoverState, t: int) -> String:
	var nm: String = TakeoverRules.plan_step_name(s, t, fs.C)
	if nm != "":
		return nm.to_upper()
	if t < 1 or t > s.intent.size():
		return "-"
	var a: int = s.intent[t - 1]
	var b: int = s.intent2[t - 1] if t <= s.intent2.size() else 0
	if b != 0:
		return tr("SPIN %s THEN %s") % [TextDb.signed(a), TextDb.signed(b)]
	return tr("SPIN %s") % TextDb.signed(a)


## A glass plaque (the Hud card's glass, the teal edge) round `c`.
func _plaque(c: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _glass_box(TEAL))
	p.add_child(c)
	return p


func _mono(l: Label) -> Label:
	l.add_theme_font_override("font", Palette.mono())
	return l


## The runner's status stickers with their pencil values (the RAM and health are the hub's rings, `_draw_hub_rings`).
func _draw_ram() -> void:
	var s: TakeoverState = fs.s
	var x: float = 0.0
	for st in DefaceMarks.runner_stickers(s, fs.C, look):
		var body: Vector2 = DefaceDraw.word_body(String(st["word"]), look.status_px)
		DefaceDraw.word_sticker(_ram, Vector2(x + body.x * 0.5, RAM_H * 0.5), String(st["word"]), st["color"], look.status_px,
			_tilt(String(st["id"]).hash()), look)
		x += body.x + look.value_gap * 2.0 + (PencilSet.word_size(String(st["value"]), look.pencil_num_step).x if st["value"] != "" else 0.0)


## Payload `hi`'s sticker on the page: a Button (click to play or hold, press and drag to peel and carry it). `live` is
## false while the COMMIT replay shows the old hand (the stickers only sit there).
func _card_face(hi: int, c: TakeoverCardState, live: bool = true) -> Control:
	var d: BCardData = fs.C.card(c.k)
	var w: Dictionary = fs.why_not(c) if live else {}
	var b := Button.new()
	b.name = "Card_%d" % hi
	b.custom_minimum_size = CARD
	b.toggle_mode = true
	b.flat = true
	b.button_pressed = live and hi == held
	UiTip.note(b, BCardText.plain(TextDb.t(d, ["text_base", "text_up1", "text_up2"][clampi(c.up, 0, 2)]), BCardText.glossary()))
	if not w.is_empty():
		UiTip.note(b, UiTip.noted(b) + "\n" + BWords.why(w))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	ArchiveLookup.tag(b, ArchiveLookup.STICKERS, c.k)  # PHB1: right-click looks the sticker up
	var face := Control.new()
	face.name = "Face"
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = CardIcons.MIP_FILTER
	face.draw.connect(_draw_face.bind(face, hi, c, live))
	b.add_child(face)
	if not (live and hi == _carried()):  # the peeled sticker's cost goes with it (the ghost carries its own)
		_cost_pen(b, c, CARD, _tilt(hi * 7 + 3))
	_faces.append(face)
	# PTS1 CB1: no words under a sticker that cannot be used; its greyed vinyl says it (the reason is its tooltip's)
	var box := VBoxContainer.new()
	box.add_child(b)
	if not live:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return box
	b.pressed.connect(func() -> void: press_card(hi))
	b.gui_input.connect(_sticker_input.bind(hi))
	b.mouse_entered.connect(func() -> void: _set_card_hot(hi))
	b.mouse_exited.connect(func() -> void: _set_card_hot(-1))
	return box


func _set_card_hot(hi: int) -> void:
	_card_hot = hi
	if _wheel != null:
		_wheel.queue_redraw()  # the hovered sticker's RAM cost hatches the hub's RAM ring
	for f in _faces:
		f.queue_redraw()


## Payload `hi`'s sticker on the page (placeholder silhouette per card kind): only the die-cut's outline while it is
## peeled off (the carried sticker is the ghost's), greyscale vinyl when it cannot be used.
func _draw_face(face: Control, hi: int, c: TakeoverCardState, live: bool) -> void:
	var size: Vector2 = face.size if face.size != Vector2.ZERO else CARD
	if live and hi == _carried():
		return  # PTS1 CB26: the peeled sticker leaves a bare page (the ghost carries it)
	var bob: float = 0.0  # PTS1 CB9: stickers at rest do not float
	var lift: float = look.held_lift * 0.5 if live and hi == _card_hot else 0.0
	var curl: float = StickerCorner.share(look, live and hi == _card_hot and fs.why_not(c).is_empty(), 0.0)  # PTH1 CB10: hover dog-ears the corner
	_program_sticker(face, size * 0.5 + Vector2(0, bob - lift), size, c, hi, _tilt(hi * 7 + 3), lift, curl, live)
	# PRT1 item 2 (no tooltips): a refused sticker under the pointer says why in one short pencil word at its foot
	if live and hi == _card_hot and not _never_playable(c):  # PT5b: junk that can never be played has no pencil note
		var why: Dictionary = fs.why_not(c)
		if not why.is_empty():
			var word: String = BWords.short(why)
			var pen: Font = Palette.mono()
			var px: int = look.plate_px + 2
			var ww: float = pen.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var at := Vector2(size.x * 0.5 - ww * 0.5, size.y - 2.0)
			face.draw_string_outline(pen, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, Palette.PENCIL_SHADOW)
			face.draw_string(pen, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.PENCIL_PLAN)


## Draws payload `c` (the hand's number `hi`) as a sticker centred on `at` in a box of `size` on `ci`.
func _program_sticker(ci: CanvasItem, at: Vector2, size: Vector2, c: TakeoverCardState, hi: int, tilt_deg: float, lift: float,
		curl: float = 0.0, live: bool = true) -> void:
	var d: BCardData = fs.C.card(c.k)
	var greyed: bool = (live and not fs.why_not(c).is_empty()) or _never_playable(c)  # PT5b: never-playable junk is always grey
	var body: Vector2 = size * 0.8
	var shape: PackedVector2Array = DefaceDraw.silhouette(look.kind_shape(d.kind), body)
	ci.draw_set_transform(at, deg_to_rad(tilt_deg), Vector2.ONE)
	DefaceDraw.die_cut(ci, shape, look.kind_color(d.kind), look, look.die_cut_for(look.name_px), greyed, lift)
	# the card's pictogram on the sticker's top edge (CardIconLook; none drawn when the card has no icon)
	var icons: CardIconLook = CardIconLook.shared()
	CardIcons.draw(ci, icons, c.k, body * icons.hand_at, body.y * icons.hand_share, icons.hand_keyline_share,
		DefaceDraw.grey(Palette.NO_TINT, look.disabled_alpha) if greyed else Palette.NO_TINT)
	var disp: Font = Palette.display()
	var nm: String = card_name(c.k)  # PTK2 UP1: an upgrade is the UPGRADE tag, not a "+"
	var npx: int = look.name_px
	while npx > look.plate_px and disp.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x > body.x * 0.9:
		npx -= 1
	var nw: float = disp.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x
	var key: Color = DefaceDraw.grey(look.keyline, look.disabled_alpha) if greyed else look.keyline
	var white: Color = DefaceDraw.grey(look.die_cut, look.disabled_alpha) if greyed else look.die_cut
	var base := Vector2(-nw * 0.5, npx * 0.3)
	ci.draw_string_outline(disp, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, int(look.keyline_px * 3.0), key)
	ci.draw_string(disp, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, white)
	var frame := Transform2D(deg_to_rad(tilt_deg), at)
	if c.up > 0:
		UpgradeTag.draw(ci, frame, base, nw, npx, look)
	var plate: String = (d.archetype_name if d.archetype_name != "" else d.kind).to_upper()
	var pw: float = disp.get_string_size(plate, HORIZONTAL_ALIGNMENT_LEFT, -1, look.plate_px).x + 8.0
	var pr := Rect2(Vector2(-pw * 0.5, npx * 0.45), Vector2(pw, look.plate_px + 4.0))
	var pcol: Color = look.plate_aimed if TakeoverSession.TARGETED.has(d.target) else look.plate_free
	ci.draw_rect(pr, DefaceDraw.grey(pcol, look.disabled_alpha) if greyed else pcol)
	ci.draw_string(disp, pr.position + Vector2(4, look.plate_px + 1.0), plate, HORIZONTAL_ALIGNMENT_LEFT, -1, look.plate_px, key)
	# PTS1 RW13: no printed cost coin; the cost is a circled grease-pen number over the corner (`_cost_pen`)
	var kr := Rect2(body * 0.5 - Vector2(14, 16), Vector2(18, 18))
	ci.draw_rect(kr, look.keyline)
	ci.draw_rect(kr, white, false, 1.0)
	ci.draw_string(Palette.mono(), kr.position + Vector2(4, 14), str(hi + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, look.key_px, white)
	StickerCorner.draw(ci, shape, curl, look.die_cut, look.keyline)  # PTH1 CB10 / CB11: the one dog-ear (hover, peel)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## PT5b: junk that no rule ever lets the player play (GLITCH, BURN, ...): grey, cost "-", no pencil reason.
func _never_playable(c: TakeoverCardState) -> bool:
	var j: BJunkData = fs.C.junk.get(c.k, null)
	return fs.C.card(c.k).junk and (j == null or not j.playable_junk)


## PTS1 RW13: payload `c`'s RAM cost circled in grease pen over the top-left corner of its sticker in a box of `box`
## (turned `tilt_deg` with it), on `host`.
func _cost_pen(host: Control, c: TakeoverCardState, box: Vector2, tilt_deg: float) -> void:
	var corner: Vector2 = -box * 0.8 * 0.5 + Vector2.ONE * look.cost_dot_px * 0.4
	var word: String = "-" if _never_playable(c) else ("X" if fs.is_x(c) else str(fs.card_cost(c)))  # PT5b: junk has no cost
	BCostPen.attach(host, word, box * 0.5 + corner.rotated(deg_to_rad(tilt_deg)), look.cost_dot_px + 2.0)


## A sticker's resting tilt from `h` (deterministic, within ± tilt_max_deg).
func _tilt(h: int) -> float:
	return (float(absi(h) % 1000) / 999.0 * 2.0 - 1.0) * look.tilt_max_deg


# ---------------------------------------------------------------- corp (right) and HUD

## v45 fight plans (page renderFight): which part of its fixed plan the corp is in, "" without a plan or after the fight.
func _plan_part_word(s: TakeoverState) -> String:
	if s.outcome != "":
		return ""
	var pp: Dictionary = TakeoverPlan.plan_part(s, s.turn, fs.C)
	if pp.is_empty():
		return ""
	# NAME_MAP E (SY5): the page's "enrage" is ESCALATION here (ENRAGE is a wheel status)
	match String(pp["part"]):
		TakeoverPlan.PART_OPENING:
			return tr("SCHEDULE: opening %d/%d") % [int(pp["i"]), int(pp["n"])]
		TakeoverPlan.PART_ENRAGE:
			return tr("SCHEDULE: escalation")
	return tr("SCHEDULE: loop, escalation next turn") if String(pp["next"]) == TakeoverPlan.PART_ENRAGE else tr("SCHEDULE: loop")

## The title block (top right): the corp's drawing of its own wheel: its name and fight kind, the turn and where
## ESCALATION starts.
func _build_title(s: TakeoverState) -> void:
	var wd: BWheelData = fs.C.wheels.get(s.cfg.arch, null)
	var wname: String = TextDb.t(wd, "display_name") if wd != null else s.cfg.arch
	var kind: String = tr("ELITE") if s.cfg.elite else (tr("BOSS") if s.cfg.boss else tr("FIGHT"))
	var box := VBoxContainer.new()
	var title := make_label("%s   %s" % [wname.to_upper(), kind], UiTheme.font_px(UiTheme.HEADING), TEAL)
	title.add_theme_font_override("font", Palette.display())
	box.add_child(title)
	box.add_child(_mono(make_label(tr("TURN %d    ESCALATION from turn %d") % [s.turn, s.cfg.esc_from], UiTheme.font_px(UiTheme.CAPTION), INK)))
	# FX1: the corp's strength on the session's own wheel: its segments and their integrity
	var segs: int = 0
	var integrity: int = 0
	for g in s.segs:
		if not g.is_ours():
			segs += 1
			integrity += g.hp
	box.add_child(_mono(make_label(tr("CORP  %d segments  integrity %d") % [segs, integrity], UiTheme.font_px(UiTheme.LABEL), TEAL)))
	var plate := _plaque(box)
	plate.name = "Title"
	plate.position = TITLE_POS
	plate.custom_minimum_size = Vector2(TITLE_W, 0)
	add_child(plate)


## The corp's side (SC7a): the title block, then the COMMIT FORECAST plate (the exact second read) with the drop
## readout's words.
func _build_corp(s: TakeoverState) -> void:
	# PTS1 CB16 / PTK1 CB31: no title panel; the turn is the centre number of the hub
	var v := VBoxContainer.new()
	v.name = "Corp"
	v.position = FORECAST_POS
	v.custom_minimum_size = Vector2(290, 0)
	add_child(v)
	var hud := PanelContainer.new()
	hud.name = "Hud"
	# the exact forecast is the corp's own readout used against it: an amber frame on the cold glass
	hud.add_theme_stylebox_override("panel", _glass_box(PENCIL_YELLOW))
	v.add_child(hud)
	var h := VBoxContainer.new()
	hud.add_child(h)
	if s.outcome != "" and replay == null:
		if s.outcome == "won":
			# CO2-b4: the WHEEL TAKEN stamp says the win and the visitor record keeps the health: no FIGHT WON box beside them
			v.remove_child(hud)
			hud.free()  # off the tree and never shared: freed now, not at the frame's end (a headless flow runs many moves per frame)
		else:
			_result_card(h, s)
		_hud_aim = null
		_hud_steps = null
		_after_hud(v, s)
		return
	# PTS1 CB15: the commit forecast panel is not shown; its labels stay (the forecast data is core's, CB14 draws it on the wheel)
	hud.visible = false
	var head := _mono(make_label(tr("COMMIT FORECAST"), UiTheme.font_px(UiTheme.LABEL), PENCIL_YELLOW))
	head.name = "ForecastHead"
	h.add_child(head)
	h.add_child(_mono(make_label(tr("exact"), UiTheme.font_px(UiTheme.CAPTION), DIM)))
	var owned := make_label(tr("OWNED  %d / 12  →  %d") % [int(fc["owned_before"]), int(fc["owned_after"])], UiTheme.font_px(UiTheme.HEADING), INK)
	owned.add_theme_font_override("font", Palette.display())
	h.add_child(owned)
	var totals := _mono(make_label(tr("+%d taken  -%d lost\nhealth %d → %d") % [int(fc["taken"]),
		int(fc["lost"]), int(fc["hp_before"]), int(fc["hp_after"])], UiTheme.font_px(UiTheme.CAPTION), PENCIL_YELLOW))
	totals.name = "Totals"
	# FX1: the exact second read in the display face at a readable size (UiTheme)
	totals.add_theme_font_override("font", Palette.display())
	totals.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.TITLE))
	totals.autowrap_mode = TextServer.AUTOWRAP_WORD
	totals.custom_minimum_size = Vector2(290, 0)
	h.add_child(totals)
	_hud_aim = _mono(make_label("", UiTheme.font_px(UiTheme.CAPTION), INK))
	_hud_aim.name = "AimLine"
	_hud_aim.autowrap_mode = TextServer.AUTOWRAP_WORD
	_hud_aim.custom_minimum_size = Vector2(290, 0)
	h.add_child(_hud_aim)
	_hud_steps = _mono(make_label("", UiTheme.font_px(UiTheme.CAPTION), INK))
	_hud_steps.name = "StepList"
	h.add_child(_hud_steps)
	_after_hud(v, s)


## The corp board's parts under the Hud card: SEND IT.
func _after_hud(v: VBoxContainer, s: TakeoverState) -> void:
	# PTH1 CB25: no SPIN +1 / -1 buttons: a direction sticker is dropped on one of the two arrows beside the wheel
	if s.outcome == "" or replay != null:
		# One SEND IT for the view's life (its vinyl bakes once): kept across rebuilds like the pencil layer.
		if _commit == null:
			_commit = SendItSticker.new(tr("SEND IT"), "[SPACE]", Palette.STICKER_COMMIT, UiTheme.font_px(UiTheme.DISPLAY))
			_commit.name = "Commit"
			# CO2-b7 (A-210): the corner shows the one verb of the step, SEND IT and its key; no ghost COMMIT word, no END TURN line
			(_commit as SendItSticker).system_word = ""
			(_commit as SendItSticker).system_line = ""
			(_commit as SendItSticker)._fit_size()
			_commit.position = SEND_POS
			_commit.pressed.connect(_commit_pressed)
			_commit.mouse_entered.connect(_set_send_hot.bind(true))
			_commit.mouse_exited.connect(_set_send_hot.bind(false))
		_commit.disabled = replay != null
		if _commit.get_parent() == self:
			move_child(_commit, -1)
		else:
			add_child(_commit)
	elif _commit != null:
		bury(_commit)
		_commit = null
	_update_hud()


## The navy terminal glass of the Hud card and the rig's plaques (opaque enough that the street never reads through).
func _glass_box(edge: Color) -> GlassPanel:
	return GlassPanel.make(edge, Color(PANEL, look.glass_alpha), 8.0)


## Critic fight r1 (fight_06 #1, v3_win): the Hud card's RESULT once the fight is over: the result word, what it means,
## run health kept (CO2-b1: the result word says it; no second sentence).
func _result_card(h: VBoxContainer, s: TakeoverState) -> void:
	var won: bool = s.outcome == "won"
	h.add_child(_mono(make_label(tr("RESULT"), UiTheme.font_px(UiTheme.CAPTION), DIM)))
	var w := make_label(tr("FIGHT WON") if won else tr("FIGHT LOST"), UiTheme.font_px(UiTheme.HEADING), PENCIL_YELLOW if won else PENCIL_RED)
	w.name = "ResultWord"
	w.add_theme_font_override("font", Palette.display())
	h.add_child(w)
	h.add_child(_mono(make_label(tr("health %d / %d kept for the street") % [s.rhp, s.cfg.rhp_max] if won else tr("health %d") % s.rhp,
		UiTheme.font_px(UiTheme.CAPTION), TEAL)))


## A SCHEDULE ticket (enamel): NOW lit with the schedule's edge, T+1 and T+2 stepped down.
func _ticket(text: String, k: int) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = look.enamel_corp if k > 0 else look.enamel_bevel
	sb.border_color = PENCIL_YELLOW if k == 0 else look.enamel_bevel
	sb.set_border_width_all(2 if k == 0 else 1)
	sb.set_content_margin_all(4)
	sb.content_margin_left = 6 + k * 6
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_mono(make_label(text, UiTheme.font_px(UiTheme.LABEL) if k == 0 else UiTheme.font_px(UiTheme.CAPTION), INK if k == 0 else DIM)))
	return p


func _status_line(st: Dictionary) -> String:
	var keys: Array = st.keys()
	IdSort.sort_ids(keys)
	var parts: PackedStringArray = []
	for k in keys:
		parts.append("%s %s" % [String(k).to_upper(), str(st[k])])
	return "  ".join(parts)


## The result (v3_win): the stamp on the hub and the pencil are drawn by FxLayer / PencilLayer; CONTINUE is the pink
## verb sticker where SEND IT stood.
func _build_outcome(s: TakeoverState) -> void:
	var o := Control.new()
	o.name = "Outcome"
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(o)
	var b := SendItSticker.new(tr("CONTINUE"), "", Palette.STICKER_COMMIT, UiTheme.font_px(UiTheme.DISPLAY))
	b.name = "Move_continue"
	b.system_word = ""
	b.system_line = ""
	b.fold_room = true
	b.set_meta("move", "continue")
	b._fit_size()
	b.position = SEND_POS
	b.pressed.connect(func() -> void: intent.emit("continue"))
	o.add_child(b)


func _update_hud() -> void:
	if _hud_steps == null:
		return
	var s: TakeoverState = fs.s
	_hud_aim.text = ""
	_hud_steps.text = ""
	if replay != null:
		var hub: Dictionary = replay.hub()
		var done: PackedStringArray = []
		for e in replay.played():
			done.append(String(e["n"]))
		_hud_aim.text = tr("COMMIT REPLAY  step %s of %d") % [String(hub.get("n", "-")), replay.trace.size()] + "\n" + tr("any key: skip the replay")
		_hud_steps.text = tr("done %s") % " ".join(done)
		return
	if held >= 0:
		# CO2-b1 (A-210): no instruction line; a refusal is the pencil's circle-and-slash alone (never a second box).
		# CO2-b4: no "<PROGRAM> on <WEDGE>" statement either: the held sticker is the program and the pencil loop with its number
		# is the wedge, so the words said it a second time ("TIME LOCK on NODE 1"); the gutter readout stays empty.
		if _readout != null:
			_readout.text = ""
			_readout.visible = false
		return
	if hover >= 0:
		var lines: PackedStringArray = []
		for e in fc["trace"]:
			if int(e["target"]) == hover:
				lines.append("%s  %s  %s %s" % [e["n"], e["label"], e["kind"], str(e["amount"])])
		_hud_steps.text = tr("Wedge %d: nothing changes it.") % hover if lines.is_empty() else "\n".join(lines)


# ---------------------------------------------------------------- input

## Press program `hi` (a click on its sticker or its number key): untargeted programs run at once, aimed ones are
## held (or run at the wedge under the mouse when it is legal).
func press_card(hi: int) -> void:
	var s: TakeoverState = fs.s
	if _sheet_mode != "":
		return  # a sticker sheet is over the page: its stickers are only read
	if replay != null:
		_end_replay()
		return
	if hi < 0 or hi >= s.deck.hand.size() or s.outcome != "":
		return
	var c: TakeoverCardState = s.deck.hand[hi]
	var w: Dictionary = fs.why_not(c)
	if not w.is_empty():
		_fx3a_refuse(&"card", hi)
		return
	var d: BCardData = fs.C.card(c.k)
	if TakeoverSession.TARGETED.has(d.target):
		if hover >= 0 and fs.can_target(c, hover):
			held = -1
			_fx_card(hi, hover)
			intent.emit("play:%d@%d" % [hi, hover])
			return
		held = -1 if held == hi else hi
		_rebuild()
		queue_redraw()
		return
	if d.target == TakeoverSession.T_DIR:
		held = hi
		_rebuild()
		return
	held = -1
	_fx_card(hi, -1)
	intent.emit("play:%d" % hi)


## FX4 seam (ART-FX1, code_bits card_play): hand sticker `hi` lifts off its card, slaps down on wedge `i` (-1: the
## hub) and decompiles into code bits that sink into it; the board already shows the result. Motion off: nothing plays.
func _fx_card(hi: int, i: int) -> void:
	FxFamCodeBits.play(&"card_play", FxFightCtx.of_card(self, hi, i), self, &"", true)


## FX3-A seam: a refused card (`what` = &"card", `i` = hand index) or wedge (&"wedge", `i` = wedge): the pink pen X over it
## (FxRefuse, whisper, nothing moves). Motion off: nothing plays and the refusal shows as before.
func _fx3a_refuse(what: StringName, i: int) -> void:
	var k: Dictionary = (get_script() as Script).get_script_constant_map()
	var ctx: Dictionary = {"seed": hash([String(what), i, fs.s.turn])}
	if what == &"card":
		var card: Control = find_child("Card_%d" % i, true, false) as Control
		if card == null:
			return
		var r := Rect2(card.get_global_rect().position - get_global_rect().position, card.get_global_rect().size)
		ctx["at"] = r.get_center()
		ctx["poly"] = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	else:
		ctx["at"] = seg_point(i, (float(k["R_IN"]) + float(k["R_OUT"])) * 0.5)
		ctx["poly"] = wedge_poly(i, float(k["R_IN"]), float(k["R_OUT"]))
	FxRefuse.play(ctx, self, false, what)


## FX3-A seam: a BLOCK sticker lands on wedge `i` (the status gain's landing): the sticker_slap `block` drop, the wheel layer
## (never this view: shaking the view blanked the FX layer for a frame) taking the 2 px shake. Colour: the owner's.
func fx3a_block(i: int, word: String, color: Color) -> void:
	var k: Dictionary = (get_script() as Script).get_script_constant_map()
	var chord: float = 2.0 * (float(k["R_IN"]) + float(k["R_OUT"])) * 0.5 * sin(deg_to_rad(float(k["SLOT_DEG"])) * 0.5)
	var ctx: Dictionary = {"seed": hash(["block", i, fs.s.turn]), "label": word, "poly_color": color, "accent": color,
		"at": seg_point(i, (float(k["R_IN"]) + float(k["R_OUT"])) * 0.5),
		"size": Vector2(maxf(chord * 0.9, 66.0), maxf((float(k["R_OUT"]) - float(k["R_IN"])) * 0.35, 30.0)), "shake": _wheel,
		"poly": wedge_poly(i, float(k["R_IN"]), float(k["R_OUT"])), "center": CENTER}  # FX5-1 (#3, #8): the crystal first
	FxStickerSlap.play(ctx, self, false, &"block")


## A click on wedge `i`: the held program runs there, or the reason it cannot is shown.
func click_wedge(i: int) -> void:
	if replay != null:
		_end_replay()
		return
	if held < 0:
		return
	var c: TakeoverCardState = fs.s.deck.hand[held]
	var w: Dictionary = fs.target_why(c, i)
	if not w.is_empty():
		_fx3a_refuse(&"wedge", i)
		return
	var hi: int = held
	held = -1
	_fx_card(hi, i)
	intent.emit("play:%d@%d" % [hi, i])


## The mouse is over wedge `i` (-1 = off the wheel).
func set_hover(i: int) -> void:
	if i == hover:
		return
	hover = i
	_update_hud()
	_pencil_dirty = true
	_wheel.queue_redraw()
	_fx.queue_redraw()


## PHB1 look-up seam (the HUD dock asks on a right-click): [kind, id] of the corp wedge under the global point `g`, empty when the
## point is on none or a program is held (a right-click then puts it back).
func lookup_at(g: Vector2) -> PackedStringArray:
	if fs == null or _wheel == null or held >= 0 or _carrying:
		return PackedStringArray()
	var i: int = wedge_at(_wheel.get_global_transform().affine_inverse() * g)
	if i < 0 or i >= fs.s.segs.size():
		return PackedStringArray()
	var seg: TakeoverSegmentState = fs.s.segs[i]
	if seg.owner != TakeoverSegmentState.OWNER_CORP:
		return PackedStringArray()
	return PackedStringArray([ArchiveLookup.ENEMIES, seg.type])


func _wheel_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		set_hover(wedge_at((e as InputEventMouseMotion).position))
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed:
		if replay != null:
			_end_replay()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_drop()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			var i: int = wedge_at(mb.position)
			if i >= 0:
				click_wedge(i)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or fs == null:
		return
	if replay != null:
		_end_replay()
	elif k.keycode >= KEY_1 and k.keycode <= KEY_9:
		press_card(k.keycode - KEY_1)
	elif k.keycode == KEY_SPACE:
		if fs.s.outcome == "":
			_commit_pressed()
	elif k.keycode == KEY_Z:
		intent.emit("undo")
	elif k.keycode == KEY_ESCAPE:
		if _sheet_mode != "":
			close_sheet()  # PTH1: ESC on a sticker sheet turns back to the fight page
		elif held >= 0 or _carry_hi >= 0:
			_drop()  # ESC while a sticker is held or dragged cancels it
		else:
			menu_requested.emit()  # PTB1 CB24: ESC with nothing in hand opens the menu
	elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		if hover >= 0:
			click_wedge(hover)
	else:
		return
	accept_event()


## Tab / Shift+Tab (S8a2): the hover steps to the next / previous wedge the held program can target (any wedge when none
## is held), clockwise on screen from the current one; Enter then plays it there. Handled before the GUI so focus
## navigation never takes it.
func _input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and _carrying and not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		finish_carry()
		get_viewport().set_input_as_handled()
		return
	var k := e as InputEventKey
	if k == null or not k.pressed or k.keycode != KEY_TAB or fs == null or not is_visible_in_tree():
		return
	cycle_hover(-1 if k.shift_pressed else 1)
	get_viewport().set_input_as_handled()


## Steps the hover `dir` (+1 / -1) slots to the next legal wedge (see _input); returns the new hover (-1: none legal).
func cycle_hover(dir: int) -> int:
	var c: TakeoverCardState = fs.s.deck.hand[held] if held >= 0 else null
	var k0: int = slot_of(hover) if hover >= 0 else (-1 if dir > 0 else 0)
	for step in TakeoverState.N:
		var k: int = posmod(k0 + dir * (step + 1), TakeoverState.N)
		var i: int = TakeoverState.wrap(k - shown_rot())
		if c == null or fs.can_target(c, i):
			set_hover(i)
			return i
	return -1


func _drop() -> void:
	if held >= 0 or _carry_hi >= 0:
		held = -1
		_carrying = false
		_carry_hi = -1
		_rebuild()


# ---------------------------------------------------------------- wheel geometry

## The screen slot of segment `i` (the wheel turned by `rot`; pointers stay on their slots).
## Critic fight r1: the centre of wedge `i`'s content (its numeral and type word, as `_draw_wheel` places them), which
## the wax rings frame and never cross.
func content_point(i: int) -> Vector2:
	return seg_point(i, (R_IN + R_OUT) / 2.0 + CONTENT_OUT) + Vector2(0, CONTENT_DROP)


## Critic fight r1: a wax tag's spot outside the rim of wedge `i`, `k` tags out.
func rim_tag(i: int, k: int) -> Vector2:
	var across: int = k % TAGS_ABREAST - floori(TAGS_ABREAST / 2.0)
	var r: float = R_OUT + look.step_circle_px * TAG_OUT_SHARE + floori(k / float(TAGS_ABREAST)) * look.step_stagger * TAG_STEP_SHARE
	return CENTER + Vector2.from_angle(seg_angle(i) + deg_to_rad(SLOT_DEG * TAG_SPREAD_SHARE * across)) * r


## PTK1 CB29: the turn the wheel shows: the fight's own plus the NUDGE already played (it turns the wheel at once; the END TURN
## spin then runs from there, so the final turn is unchanged). A jammed, stalled or locked spin ignores the nudge, so it shows none.
func shown_rot() -> int:
	var st: TakeoverState = shown_state()
	var n: int = 0 if (st.jam or st.stall or TakeoverRules.lock_on(st)) else st.nudge
	return TakeoverState.wrap(st.rot + n)


func slot_of(i: int) -> int:
	return TakeoverState.wrap(i + shown_rot())


## The angle (radians) of the middle of slot `k` (slot 0 at the top, clockwise).
static func slot_angle(k: int) -> float:
	return deg_to_rad(-90.0 + k * SLOT_DEG)


## The angle (radians) of the middle of segment `i` on screen: its slot's, plus the share of a slot the SEND IT playback's
## spin has turned the wheel so far (PSA1 `spin_off`, 0 when nothing plays; the pointers never turn with it).
func seg_angle(i: int) -> float:
	return slot_angle(slot_of(i)) + deg_to_rad(SLOT_DEG * spin_off)


## PSA1: segment `i`'s wedge between radii `r0` and `r1` (the playback's overlay draws copies of it).
func wedge_poly(i: int, r0: float, r1: float) -> PackedVector2Array:
	return _wedge_poly(i, r0, r1)


## A point at radius `r` in the middle of segment `i`.
func seg_point(i: int, r: float) -> Vector2:
	return CENTER + Vector2.from_angle(seg_angle(i)) * r


## The segment under point `p` (view coordinates), -1 off the ring.
func wedge_at(p: Vector2) -> int:
	var d: Vector2 = p - CENTER
	if d.length() < R_IN or d.length() > R_OUT:
		return -1
	var k: int = posmod(roundi((rad_to_deg(d.angle()) + 90.0) / SLOT_DEG), TakeoverState.N)
	return TakeoverState.wrap(k - shown_rot())


## The angle (radians) of boundary `b` (between segment b and b + 1).
func boundary_angle(b: int) -> float:
	return seg_angle(b) + deg_to_rad(SLOT_DEG / 2.0)


func _wedge_poly(i: int, r0: float, r1: float, gap_deg: float = 0.8) -> PackedVector2Array:
	var a: float = seg_angle(i)
	var h: float = deg_to_rad(SLOT_DEG / 2.0 - gap_deg)
	var pts := PackedVector2Array()
	for t in 7:
		pts.append(CENTER + Vector2.from_angle(a - h + 2.0 * h * t / 6.0) * r1)
	for t in 7:
		pts.append(CENTER + Vector2.from_angle(a + h - 2.0 * h * t / 6.0) * r0)
	return pts


## Owner and integrity of segment `i` as the wheel shows them (the replay's board while it runs).
func _shown_seg(i: int) -> Dictionary:
	if replay != null:
		var b: Dictionary = replay.board()
		return {"ours": String(b["owners"][i]) == TakeoverSegmentState.OWNER_US, "hp": int(b["hp"][i])}
	var g: TakeoverSegmentState = fs.s.segs[i]
	return {"ours": g.is_ours() and not _enter_hold.has(i), "hp": g.hp}


func _draw_wheel() -> void:
	var s: TakeoverState = shown_state()
	var mono: Font = Palette.mono()
	var disp: Font = Palette.display()
	_wheel.draw_circle(CENTER, R_OUT + 14, look.enamel_rim)
	# critic fight r1 (G4): the rim's notched band (the plates' striped rope)
	var notches: int = int(360.0 / look.rim_notch_deg)
	for k in notches:
		var d := Vector2.from_angle(TAU * k / notches)
		_wheel.draw_line(CENTER + d * (R_OUT + 7), CENTER + d * (R_OUT + 13), look.enamel_bevel, 2.0)
	_wheel.draw_circle(CENTER, R_OUT + 6, look.enamel_lid)
	var armed: PackedStringArray = []
	if replay == null and s.outcome == "":
		for t in TakeoverRules.armed_types(s.copy(), fs.C):
			armed.append(String(t))
	# PRP2 CB22: the segments that act this round (the forecast's fires of yours) and those a pointer makes act twice
	var twice_set: Dictionary = {}
	var acts_n: Dictionary = {}
	var fc_all_act: bool = false
	if replay == null and s.outcome == "" and not fc.is_empty():
		var fev: TakeoverEvent = fc["ev"]
		if s.cfg.pointed_acts > 1:
			for k in fev.pointed:
				twice_set[int(k)] = true
		fc_all_act = fs.C.lv("corpAllAct") != 0
		for k in fev.cn.keys():  # SY35 (CORPACT, corpAllAct 1): the corp wedges that really act (the forecast's own count), per wedge
			acts_n[int(k)] = int(fev.cn[k])
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		var sh: Dictionary = _shown_seg(i)
		var kind: String = DefaceMarks.wedge_kind(bool(sh["ours"]), TakeoverEffects.is_sealed(s, i))
		var hot: bool = i == hover and replay == null
		var poly: PackedVector2Array = _wedge_poly(i, R_IN, R_OUT)
		var mid: Vector2 = seg_point(i, (R_IN + R_OUT) / 2.0 + CONTENT_OUT)
		var num_col: Color = look.engraved
		match kind:
			DefaceMarks.WEDGE_OURS:
				_wheel.draw_colored_polygon(poly, look.vinyl_ours.lightened(0.1) if hot else look.vinyl_ours)
				_draw_dots(i)
				var cut := poly.duplicate()
				cut.append(poly[0])
				_wheel.draw_polyline(cut, look.die_cut, 4.0, true)
				_wheel.draw_polyline(_wedge_outline(i, R_IN - 2, R_OUT + 2), look.keyline, look.keyline_px, true)
				# PT5a: no "will act" outline: every wedge of yours acts each turn (PRP2), so it marked nothing
				num_col = look.ink_on_vinyl
				if TakeoverBoss1.on(s) and TakeoverEffects.is_sealed(s, i):
					# BV1: your own wedge under the quarantine: the enamel lid's steel frame over the vinyl and its own word
					_wheel.draw_polyline(_wedge_outline(i, R_IN + 6, R_OUT - 6), look.enamel_steel, 3.0, true)
					_wheel.draw_string(mono, mid + Vector2(-40, -30), TextDb.ui_text("B_B1_QUARANTINED"), HORIZONTAL_ALIGNMENT_CENTER, 80,
						UiTheme.font_px(UiTheme.CAPTION), look.ink_on_vinyl)
			DefaceMarks.WEDGE_SEALED:
				_wheel.draw_colored_polygon(poly, look.enamel_lid)
				_wheel.draw_polyline(_wedge_outline(i, R_IN + 6, R_OUT - 6), look.enamel_steel, 2.0, true)
				_wheel.draw_string(mono, mid + Vector2(-40, -30), TextDb.ui_text("B_WEDGE_SEALED"), HORIZONTAL_ALIGNMENT_CENTER, 80,
					UiTheme.font_px(UiTheme.CAPTION), look.enamel_rim)
			_:
				_wheel.draw_colored_polygon(poly, look.enamel_corp.lightened(0.12) if hot else look.enamel_corp)
				_wheel.draw_polyline(_wedge_outline(i, R_IN + 3, R_OUT - 3), look.enamel_bevel, 2.0, true)
		_wheel.draw_string(disp, mid + Vector2(-20, 8), str(int(sh["hp"])), HORIZONTAL_ALIGNMENT_CENTER, 40,
			UiTheme.font_px(UiTheme.HEADING), num_col)
		_wheel.draw_string(mono, mid + Vector2(-40, LABEL_DROP), g.type, HORIZONTAL_ALIGNMENT_CENTER, 80, UiTheme.font_px(UiTheme.CAPTION), num_col)
		# critic fight r1 (G4): the type pictogram on the inner band; armed types get a red tick inside the rim
		DefaceSegGlyph.draw(_wheel, g.type, seg_point(i, R_IN + look.glyph_in), look.glyph_px, num_col)
		if twice_set.has(i) and kind == DefaceMarks.WEDGE_OURS:
			_draw_twice_tag(i, num_col)
		# SY35: at corpAllAct 1 the tick is per wedge (the forecast's acts, a second tick for two); at 0 it is per armed type
		var ticks: int = int(acts_n.get(i, 0)) if fc_all_act else (1 if armed.has(g.type) else 0)
		for tk in mini(ticks, 2):
			var a0: float = seg_angle(i)
			var half: float = deg_to_rad(SLOT_DEG * look.armed_tick_share * 0.5)
			_wheel.draw_arc(CENTER, R_OUT - look.armed_tick_in - tk * look.armed_tick_px * 2.0, a0 - half, a0 + half, 12, PENCIL_RED, look.armed_tick_px, true)
	for b in s.walls:
		var a: float = boundary_angle(int(b))
		_wheel.draw_line(CENTER + Vector2.from_angle(a) * (R_IN + 4), CENTER + Vector2.from_angle(a) * (R_OUT - 2),
			look.enamel_steel, look.steel_px)
	for p in TakeoverRules.ptrs(s):
		var a: Vector2 = Vector2.from_angle(slot_angle(int(p)))
		var tip: Vector2 = CENTER + a * (R_OUT - 6)
		var base: Vector2 = CENTER + a * (R_OUT + 26)
		var n: Vector2 = a.orthogonal() * 14
		_wheel.draw_colored_polygon(PackedVector2Array([tip, base + n, base - n]), look.enamel_steel if replay == null else PENCIL_YELLOW)
	_wheel.draw_circle(CENTER, R_IN - 4, look.enamel_rim)
	_wheel.draw_circle(CENTER, R_IN - 10, Palette.NIGHT_STREET)
	if fs.s.outcome != "" and replay == null:
		return
	# PSA1: the step readout only once a traced step has landed; before that (a spin, a shatter, a block first) and on any beat
	# with no traced step the hub keeps its rings and turn number (never an empty COMMIT)
	var hub: Dictionary = replay.hub() if replay != null else {}
	if not hub.is_empty():
		_wheel.draw_string(mono, CENTER + Vector2(-60, -28), String(hub["title"]), HORIZONTAL_ALIGNMENT_CENTER, 120,
			UiTheme.font_px(UiTheme.CAPTION), DIM)
		_wheel.draw_string(disp, CENTER + Vector2(-60, 16), String(hub.get("n", "")), HORIZONTAL_ALIGNMENT_CENTER, 120,
			UiTheme.font_px(UiTheme.DISPLAY), PENCIL_YELLOW)
		_wheel.draw_string(mono, CENTER + Vector2(-60, 40), String(hub.get("label", "")), HORIZONTAL_ALIGNMENT_CENTER, 120,
			UiTheme.font_px(UiTheme.CAPTION), INK)
		return
	_draw_hub_rings(s)
	# PTK1 CB31: the centre number is the turn (number only)
	var tpx: int = UiTheme.font_px(look.hub_turn_step)
	_wheel.draw_string(disp, CENTER + Vector2(-40, float(tpx) * look.hub_turn_drop), str(s.turn), HORIZONTAL_ALIGNMENT_CENTER, 80, tpx, PENCIL_YELLOW)


## PRP2 CB22: a wedge a pointer is on acts twice this round: its "x2" (activations, not a multiplier) beside its pictogram.
func _draw_twice_tag(i: int, col: Color) -> void:
	var at: Vector2 = seg_point(i, R_IN + look.glyph_in) + Vector2(look.glyph_px * 0.5 + 1.0, look.glyph_px * 0.35)
	_wheel.draw_string(Palette.mono(), at, "x%d" % fs.s.cfg.pointed_acts, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.CAPTION), col)


## PTS1 CB19 (ruling 3B) + PTK1 CB31: the run Integrity (outer ring) and the RAM (inner ring) in the wheel's hub, one tick per point
## (radii, widths and gaps are DefaceLook's). Integrity: lit, the forecast's loss in pencil yellow, spent dark; its right-most
## `hub_text_ticks` ticks are replaced by "now/max". RAM: lit, the hovered or held sticker's cost in pencil yellow, spent dark; the
## ring leaves `hub_ram_reserve_deg` free at the right-middle for "now/max".
func _draw_hub_rings(s: TakeoverState) -> void:
	var top: int = maxi(s.cfg.rhp_max, s.rhp)
	var after: int = int(fc["hp_after"])
	var hp_cols: Array[Color] = []
	for k in top:
		hp_cols.append(Palette.GAIN if k < after else (PENCIL_YELLOW if k < s.rhp else Palette.DESK_METAL))
	var span: float = TAU / float(maxi(1, top))
	# PTK2 FC6: the "now/max" texts read left to right; the ticks nearest `hub_health_text_deg` (clockwise from the right) are
	# written over, the RAM ring's free gap sits at `hub_ram_text_deg`
	var k0: int = posmod(roundi(fposmod(look.hub_health_text_deg + 90.0, 360.0) / 360.0 * float(top) - float(look.hub_text_ticks) * 0.5), maxi(1, top))
	var skip: Dictionary = {}
	for d in look.hub_text_ticks:  # PTK1 CB31
		skip[posmod(k0 + d, maxi(1, top))] = true
	_ring_ticks(look.hub_health_r, hp_cols, look.hub_health_px, look.hub_ring_gap_deg, skip)
	if top > 0:
		var mid_a: float = -PI * 0.5 + span * (float(k0) + float(look.hub_text_ticks) * 0.5)
		_ring_text("%d/%d" % [s.rhp, s.cfg.rhp_max], CENTER + Vector2.from_angle(mid_a) * look.hub_health_r, Palette.GAIN)
	var pips: int = maxi(s.en, s.cfg.energy)
	var cost: int = 0
	var hi: int = _carried() if _carried() >= 0 else _card_hot
	if hi >= 0 and hi < s.deck.hand.size() and fs.why_not(s.deck.hand[hi]).is_empty():
		cost = fs.card_cost(s.deck.hand[hi])
	var ram_cols: Array[Color] = []
	for k in pips:
		ram_cols.append(TEAL.darkened(0.7) if k >= s.en else (PENCIL_YELLOW if k >= s.en - cost else TEAL))
	var reserve: float = deg_to_rad(look.hub_ram_reserve_deg)
	var ram_a: float = deg_to_rad(look.hub_ram_text_deg)
	_ring_ticks(look.hub_ram_r, ram_cols, look.hub_ram_px, look.hub_ram_gap_deg, {}, ram_a + PI * 0.5 + reserve * 0.5, TAU - reserve)
	_ring_text("%d/%d" % [s.en, pips], CENTER + Vector2.from_angle(ram_a) * look.hub_ram_r, TEAL)


## Ticks of colours `cols` round the hub at radius `r`, `px` wide with `gap_deg` between, clockwise from the top (`from_a`
## radians past it) over `sweep` radians; ticks whose index is a key of `skip` are left out.
func _ring_ticks(r: float, cols: Array[Color], px: float, gap_deg: float, skip: Dictionary = {}, from_a: float = 0.0, sweep: float = TAU) -> void:
	var n: int = cols.size()
	if n == 0:
		return
	var gap: float = deg_to_rad(minf(gap_deg, rad_to_deg(sweep) / float(n) * 0.5))
	var span: float = sweep / float(n)
	for k in n:
		if skip.has(k):
			continue
		var a0: float = -PI * 0.5 + from_a + span * k + gap * 0.5
		_wheel.draw_arc(CENTER, r, a0, a0 + span - gap, 8, cols[k], px, true)


## PTK2 FC6: `text` centred on `at`, upright (left to right), never turned with the ring.
func _ring_text(text: String, at: Vector2, col: Color) -> void:
	var px: int = UiTheme.font_px(look.hub_text_step)
	var font: Font = Palette.mono()
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_wheel.draw_string(font, at + Vector2(-w * 0.5, float(px) * look.hub_text_drop), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _wedge_outline(i: int, r0: float, r1: float) -> PackedVector2Array:
	var p: PackedVector2Array = _wedge_poly(i, r0, r1)
	p.append(p[0])
	return p


## The halftone dots on your vinyl wedge `i`.
func _draw_dots(i: int) -> void:
	var a: float = seg_angle(i)
	var h: float = deg_to_rad(SLOT_DEG / 2.0 - 2.0)
	var r: float = R_IN + look.dot_step
	while r < R_OUT - look.dot_step * 0.5:
		var n: int = maxi(1, int(2.0 * h * r / look.dot_step))
		for k in n + 1:
			var t: float = a - h + 2.0 * h * k / maxf(1.0, n)
			_wheel.draw_circle(CENTER + Vector2.from_angle(t) * r, look.dot_px, look.vinyl_dot)
		r += look.dot_step


## Where the k-th sticker of wedge `i` sits (stacked in from the rim) and where its pencil value goes (beside it).
func sticker_spot(i: int, k: int, word: String) -> Dictionary:
	var a: float = seg_angle(i)
	var r: float = R_OUT - look.status_inset - k * (look.status_px * 2.0 + 4.0)
	var at: Vector2 = CENTER + Vector2.from_angle(a) * r
	var tan: Vector2 = Vector2.from_angle(a + PI * 0.5)
	var half: float = DefaceDraw.word_body(word, look.status_px).x * 0.5 + look.die_cut_for(look.status_px)
	return {"at": at, "value_at": at + tan * (half + look.value_gap), "tan": tan}


## Your status stickers on the wedges' outer edge and your wall planks (values are pencil, PencilLayer).
func _draw_stickers() -> void:
	var s: TakeoverState = shown_state()
	if fs.s.outcome == "won" and replay == null:
		return
	for i in s.segs.size():
		var list: Array[Dictionary] = DefaceMarks.status_stickers(s, i, fs.C, look)
		for k in list.size():
			var st: Dictionary = list[k]
			if play != null and is_instance_valid(play) and play.lifted(i, String(st["id"])):
				continue  # PSA1: the playback carries this sticker (it lifts, runs, stamps)
			var spot: Dictionary = sticker_spot(i, k, String(st["word"]))
			DefaceDraw.word_sticker(_stickers, spot["at"], String(st["word"]), st["color"], look.status_px,
				_tilt(hash([i, String(st["id"])])), look)
	for b in s.pw:
		var a: float = boundary_angle(int(b))
		var at: Vector2 = CENTER + Vector2.from_angle(a) * ((R_IN + R_OUT) * 0.5)
		_stickers.draw_set_transform(at, a, Vector2.ONE)
		DefaceDraw.die_cut(_stickers, DefaceDraw.rect_poly(Rect2(-look.plank_size * 0.5, look.plank_size), 3.0), look.plank_color,
			look, look.die_cut_for(look.status_px))
		_stickers.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- pencil

func _draw_pencil() -> void:
	pass


func _ink(k: String) -> GreasePencilMark.Ink:
	return GreasePencilMark.Ink.THREAT if k == DefaceMarks.INK_THREAT else GreasePencilMark.Ink.PLAN


## PT5a (designer 2026-11-30): no yellow grease-pen writing on the wheel. A PLAN-ink word is dropped here; the loops, arrows and the
## red / green / blue / white words stay.
func _pen_word(key: String, text: String, at: Vector2, step: int, ink: GreasePencilMark.Ink, alpha: float, pa: float) -> void:
	if ink == GreasePencilMark.Ink.PLAN:
		return
	_pen.word(key, text, at, step, ink, alpha, pa)


## The pencil progress a mark is laid at: written on (AUTO) while motion animates; fully written (driven, 1.0) when
## nothing animates (headless, reduced motion), so a retired mark is freed at once instead of waiting on a wipe.
func _pa() -> float:
	return PencilSet.AUTO if Motion.animating() else 1.0


## Lays the grease pencil for what shows now (PencilSet: marks kept between passes write on once, gone ones wipe).
func _lay_pencil() -> void:
	if _pen == null:
		return
	var s: TakeoverState = shown_state()
	_pen.begin()
	if fs.s.outcome == "won" and replay == null:
		_sync_boss1(s)
		_lay_win()
		_pen.end()
		return
	_lay_values(s)
	_sync_boss1(s)
	if replay != null:
		_lay_replay()
	elif held >= 0:
		_lay_aim()
	elif _carry_hi >= 0:
		_lay_hub()
	else:
		_lay_forecast(s)
	if replay == null:
		Boss1Pen.lay(self, _pen, s, fs.C, fc, _send_hot, _pa())
	_pen.end()


## BV1: the AUTOCLAVE panel for the state now (made on the first boss1 pass, gone with the fight's end); the refusal of a sealed
## wedge is worded in it while a program is held over that wedge.
func _sync_boss1(s: TakeoverState) -> void:
	if not TakeoverBoss1.on(s) or s.outcome != "":
		if _b1panel != null and is_instance_valid(_b1panel):
			bury(_b1panel)
		_b1panel = null
		return
	if _b1panel == null or not is_instance_valid(_b1panel):
		_b1panel = Boss1Panel.new()
		_b1panel.intent.connect(func(m: String) -> void: intent.emit(m))
	if _b1panel.get_parent() != self:
		add_child(_b1panel)
	var refuse: String = ""
	if held >= 0 and hover >= 0 and held < s.deck.hand.size() and replay == null:
		var why: Dictionary = fs.target_why(s.deck.hand[held], hover)
		if String(why.get("code", "")) == TakeoverSession.TW_SEALED:
			refuse = Boss1Panel.sealed_why(s, hover)
	_b1panel.dev = dev
	_b1panel.sync(s, fs.C, fs.last_end, refuse)


## Status values beside their stickers, "1 turn" by your walls.
func _lay_values(s: TakeoverState) -> void:
	for i in s.segs.size():
		var list: Array[Dictionary] = DefaceMarks.status_stickers(s, i, fs.C, look)
		for k in list.size():
			var st: Dictionary = list[k]
			if String(st["value"]) == "":
				continue
			var spot: Dictionary = sticker_spot(i, k, String(st["word"]))
			var w: Vector2 = PencilSet.word_size(String(st["value"]), look.pencil_num_step)
			_pen_word("val_%d_%s" % [i, st["id"]], String(st["value"]), (spot["value_at"] as Vector2) + (spot["tan"] as Vector2) * w.x * 0.5,
				look.pencil_num_step, GreasePencilMark.Ink.PLAN, 1.0, _pa())
	for b in s.pw:
		var a: float = boundary_angle(int(b))
		_pen_word("wall_%d" % int(b), DefaceMarks.wall_text(), CENTER + Vector2.from_angle(a) * (R_OUT - look.status_inset),
			look.pencil_num_step, GreasePencilMark.Ink.PLAN, 1.0, _pa())


## PTF1 CB14: nothing forecast while idle; a hovered wedge shows its own effects in and out, SEND IT's hover the whole turn's
## order, struck values and gains / losses.
func _lay_forecast(s: TakeoverState) -> void:
	if s.outcome != "" or fc.is_empty():
		return
	if hover >= 0:
		_lay_hover_forecast(s)
	elif _send_hot:
		_lay_send_forecast(s)


## The rim position of the k-th forecast word of wedge `i` (k fills across the wedge, then rows outward).
func _fc_tag(i: int, k: int) -> Vector2:
	var across: int = k % TAGS_ABREAST - floori(TAGS_ABREAST / 2.0)
	var r: float = R_OUT + look.fc_word_gap + floori(k / float(TAGS_ABREAST)) * look.fc_word_row
	var c: Vector2 = CENTER + Vector2.from_angle(seg_angle(i) + deg_to_rad(SLOT_DEG * TAG_SPREAD_SHARE * across)) * r
	if c.y < look.fc_word_top:
		# clamped under the screen's top: the rows fan out sideways instead of stacking
		var row: int = floori(k / float(TAGS_ABREAST))
		c.y = look.fc_word_top
		c.x += (1.0 if c.x >= CENTER.x else -1.0) * row * look.fc_word_row * 2.4
	return c


## The centre of wedge `i`'s value number (the numeral `_draw_wheel` draws).
func _num_at(i: int) -> Vector2:
	return seg_point(i, (R_IN + R_OUT) / 2.0 + CONTENT_OUT) + look.fc_num_center


## The wedge's type icon (the pictogram on its inner band).
func _icon_at(i: int) -> Vector2:
	return seg_point(i, R_IN + look.glyph_in)


## PTK1 CB30: a pen arrow from `a` to `b` (written beside nothing: the caller's word sits at `b`), cut short by `gap_a` at its
## start and `gap_b` at its head; null-length arrows are not drawn.
func _arrow_between(key: String, a: Vector2, b: Vector2, gap_a: float, gap_b: float, ink: GreasePencilMark.Ink, j: int) -> void:
	var d: Vector2 = b - a
	if d.length() < gap_a + gap_b + look.fc_arrow_head_px:
		return
	var u: Vector2 = d.normalized()
	_pen.stroke(key, _arrow(a + u * gap_a, b - u * gap_b), ink, _pa(), 0.0, false, SEED_LOOP + j)


## The hovered wedge: its "#N" in white, and each effect going in or out of it (PTK1 CB30, PTK2 FC1-FC3). A damage / heal: a pen
## arrow from the source wedge's icon to the target's number, "-2" written BESIDE the number as large as the number. A BLOCK: a blue
## arrow from the source icon to the target wedge's NAME, "BLOCK x3" written above the line (no sticker tag: that comes once SEND IT
## resolves). A status: an arrow from the source icon to the target's icon, its name and amount written outside the rim, bigger.
## Red damage, green heal, blue block, purple the rest. A flip is not worded (the green oval of SEND IT says it).
func _lay_hover_forecast(s: TakeoverState) -> void:
	var t: TakeoverState = fc["state"]
	var n: int = DefaceMarks.order_of(fc["trace"], hover)
	if n > 0:
		_lay_order("fo_%d" % hover, hover, n)
	var per: Dictionary = {}
	var marks: Array[Dictionary] = DefaceMarks.hover_forecast(fc["trace"], s, t, hover, fs.C)
	for j in marks.size():
		var m: Dictionary = marks[j]
		var to: int = int(m["to"])
		var from: int = int(m["from"])
		var kind: String = String(m["kind"])
		var pk: String = "%d_%s" % [to, kind]  # a row counter per target and kind: a value mark never waits for a BLOCK's slot
		var k: int = int(per.get(pk, 0))
		per[pk] = k + 1
		var ink: GreasePencilMark.Ink = DefaceMarks.cat_ink(String(m["cat"]))
		var wd: String = String(m["word"])
		var src: Vector2 = _icon_at(from) if from >= 0 else Vector2.INF
		var at: Vector2
		var step: int = look.pencil_step
		var end: Vector2
		var gap_b: float = look.fc_num_gap
		match kind:
			DefaceMarks.FK_VALUE:
				step = look.fc_value_step
				var side: float = 1.0 if _num_at(to).x >= CENTER.x else -1.0
				end = _num_at(to)
				at = end + Vector2(side * (look.fc_value_dx + PencilSet.word_size(wd, step).x * 0.5), float(k) * look.fc_value_row)
			DefaceMarks.FK_BLOCK:
				step = look.fc_block_step
				end = _name_at(to)
				gap_b = _name_w(to) * 0.5 + look.fc_name_gap
				at = end + Vector2(0.0, -look.fc_block_off)
				if from >= 0 and from != to:
					var line: Vector2 = end - src
					var u: Vector2 = line.normalized()
					var mid: Vector2 = src + u * look.fc_icon_gap + (line - u * (look.fc_icon_gap + gap_b)) * 0.5
					var perp: Vector2 = u.orthogonal()
					if perp.y > 0.0:
						perp = -perp
					at = mid + perp * look.fc_block_off
			DefaceMarks.FK_STATUS:
				step = look.fc_status_step
				at = _fc_tag(to, k)
				end = _icon_at(to)
				gap_b = look.fc_icon_gap
			_:
				at = CENTER + Vector2(-R_IN * 0.5, R_IN + look.step_circle_px + k * look.step_stagger * 1.6)
				end = at
				gap_b = PencilSet.word_size(wd, step).x * 0.5 + look.fc_arrow_head_px
		_pen_word("fh_%d_w" % j, wd, at, step, ink, 1.0, _pa())
		if from >= 0 and from != to:
			_arrow_between("fh_%d_a" % j, src, end, look.fc_icon_gap, gap_b, ink, j)


## PTK2 FC2: the centre of wedge `i`'s NAME (its type word under the number) and the word's width (px).
func _name_at(i: int) -> Vector2:
	return seg_point(i, (R_IN + R_OUT) / 2.0 + CONTENT_OUT) + look.fc_name_center


func _name_w(i: int) -> float:
	return Palette.mono().get_string_size(fs.s.segs[i].type, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.CAPTION)).x


## The strokes of an arrow from `a` to `b`: the shaft and the two head barbs.
func _arrow(a: Vector2, b: Vector2) -> Array[PackedVector2Array]:
	var back: Vector2 = (a - b).normalized() * look.fc_arrow_head_px
	var spread: float = deg_to_rad(look.fc_arrow_head_deg)
	return [PackedVector2Array([a, b]), PackedVector2Array([b + back.rotated(spread), b, b + back.rotated(-spread)])] as Array[PackedVector2Array]


## "#n" in white outside wedge `i`'s rim.
func _lay_order(key: String, i: int, n: int) -> void:
	var at: Vector2 = CENTER + Vector2.from_angle(seg_angle(i)) * (R_OUT + look.fc_order_gap)
	at.y = maxf(at.y, look.fc_word_top)
	_pen_word(key, "#%d" % n, at, look.pencil_step, GreasePencilMark.Ink.NOTE, 1.0, _pa())


## SEND IT hovered (PTK2 FC4/FC5/FC7): "#N" outside each acting wedge; each wedge whose integrity changes has its change ("-2") written
## beside its number, unstruck (designer 2026-11-25; no final value written); a red X from corner to opposite corner of each wedge to be lost;
## a green oval enclosing the whole of each wedge to be gained.
func _lay_send_forecast(s: TakeoverState) -> void:
	var f: Dictionary = DefaceMarks.send_forecast(fc["trace"], s, fc["state"])
	for i in f["order"]:
		_lay_order("fs_o%d" % int(i), int(i), int(f["order"][i]))
	for e in f["strike"]:
		var i: int = int(e["seg"])
		var delta: int = int(e["to"]) - int(e["from"])
		var wd: String = TextDb.signed(delta)
		var side: float = 1.0 if _num_at(i).x >= CENTER.x else -1.0
		var w: float = PencilSet.word_size(wd, look.fc_value_step).x
		var at: Vector2 = _num_at(i) + Vector2(side * (look.fc_value_dx + w * 0.5), 0.0)
		var good: bool = (delta < 0) != s.segs[i].is_ours()
		_pen_word("fs_v%d" % i, wd, at, look.fc_value_step, GreasePencilMark.Ink.GAIN if good else GreasePencilMark.Ink.THREAT, 1.0, _pa())
	for i in f["lose"]:
		var a: float = seg_angle(int(i))
		var h: float = deg_to_rad(SLOT_DEG / 2.0 - look.fc_x_inset.y)
		var r0: float = R_IN + look.fc_x_inset.x
		var r1: float = R_OUT - look.fc_x_inset.x
		var strokes: Array[PackedVector2Array] = [
			PackedVector2Array([CENTER + Vector2.from_angle(a - h) * r1, CENTER + Vector2.from_angle(a + h) * r0]),
			PackedVector2Array([CENTER + Vector2.from_angle(a + h) * r1, CENTER + Vector2.from_angle(a - h) * r0])]
		_pen.stroke("fs_l%d" % int(i), strokes, GreasePencilMark.Ink.THREAT, _pa(), 0.0, false, SEED_LOOP + int(i))
	for i in f["gain"]:
		var ax: float = seg_angle(int(i))
		var lo: Vector2 = Vector2(INF, INF)
		var hi: Vector2 = Vector2(-INF, -INF)
		var u: Vector2 = Vector2.from_angle(ax)
		var v: Vector2 = u.orthogonal()
		for p in _wedge_poly(int(i), R_IN, R_OUT):
			var q := Vector2((p - CENTER).dot(u), (p - CENTER).dot(v))
			lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
			hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
		var half: Vector2 = (hi - lo) * 0.5
		var mid: Vector2 = (hi + lo) * 0.5
		# the smallest ellipse (axes in the wedge's own ratio) over every outline point: slide its centre along the wedge, scale the
		# half axes to the farthest point, keep the centre that needs the least
		var kk: float = INF
		var best_x: float = mid.x
		for step in 41:
			var cx: float = lo.x + (hi.x - lo.x) * float(step) / 40.0
			var far: float = 1.0
			for p in _wedge_poly(int(i), R_IN, R_OUT):
				var q := Vector2((p - CENTER).dot(u) - cx, (p - CENTER).dot(v) - mid.y)
				far = maxf(far, sqrt(pow(q.x / half.x, 2.0) + pow(q.y / half.y, 2.0)))
			if far < kk:
				kk = far
				best_x = cx
		mid.x = best_x
		var radii: Vector2 = half * kk * (1.0 + look.fc_oval_pad)
		var oval: PackedVector2Array = PencilShapes.hand_circle(CENTER + u * mid.x + v * mid.y, radii, SEED_LOOP + int(i), -1.0, ax)
		_pen.stroke("fs_g%d" % int(i), [oval] as Array[PackedVector2Array], GreasePencilMark.Ink.GAIN, _pa(), 0.0, false, SEED_LOOP + int(i), true)


func _set_send_hot(on: bool) -> void:
	if on == _send_hot:
		return
	_send_hot = on
	_pencil_dirty = true


## Numbered pencil circles for `steps` ({n, src_seg, target, word, ink}) in their order: the k-th step on a wedge sits
## on a ladder down the wedge from the rim (its resolution number in a pencil circle, the effect beside it, along the
## rim); no arrows (A-210: no pointing marks). Steps with no target wedge (health) go on a ladder by the hub.
func _lay_steps(steps: Array, prefix: String) -> void:
	var per: Dictionary = {}
	for st in steps:
		var t: int = int(st["target"])
		var k: int = int(per.get(t, 0))
		per[t] = k + 1
		var c: Vector2
		if t >= 0:
			c = rim_tag(t, k)
			var top: float = look.step_circle_px * TAG_TOP_SHARE
			if c.y < top:
				var row: int = floori(k / float(TAGS_ABREAST))
				c.y = top
				c.x += signf(c.x - CENTER.x if c.x != CENTER.x else 1.0) * row * look.step_circle_px * 2.4
		else:
			c = CENTER + Vector2(-R_IN * 0.5, R_IN + look.step_circle_px + k * look.step_stagger * 1.6)
		var ink: GreasePencilMark.Ink = _ink(String(st["ink"]))
		var key: String = "%s_%s" % [prefix, st["n"]]
		_pen.circle(key + "_c", c, Vector2.ONE * look.step_circle_px, ink, SEED_LOOP + k, _pa())
		_pen_word(key + "_n", String(st["n"]), c, look.pencil_num_step, ink, 1.0, _pa())
		# CO2-b6 (A-210): the effect word beside the ring (RETARG / TAKEN / 16.2) is the COMMIT FORECAST list's line; the numbered ring stays


## PTH1 CB4: a carried sticker that is not aimed at a segment targets the corp's centre: the grease-pen circle goes round the
## wheel's hub (the hero stroke while the sticker is over the wheel's drop zone).
func _lay_hub() -> void:
	var c: TakeoverCardState = fs.s.deck.hand[_carry_hi] if _carry_hi < fs.s.deck.hand.size() else null
	if c == null:
		return
	var d: BCardData = fs.C.card(c.k)
	if TakeoverSession.TARGETED.has(d.target) or d.target == TakeoverSession.T_DIR:
		return
	_pen.circle("hub", CENTER, Vector2.ONE * (R_IN - look.hub_circle_inset), GreasePencilMark.Ink.PLAN, SEED_RING, _pa(), _hub_hot)


## The aim while a program is held: the legal loops and, on a legal wedge, the carried sticker over a grease-pen circle
## round each pick (PTH1 CB12: no arrow, no circled number, no result line), or the circle-and-slash for a refusal.
func _lay_aim() -> void:
	var c: TakeoverCardState = fs.s.deck.hand[held]
	var a: Dictionary = DefaceMarks.aim(fs, c, hover)
	var picked: Dictionary = {}
	for p in a["picks"]:
		picked[int(p["seg"])] = int(p["n"])
	var refused: bool = hover >= 0 and not (a["why"] as Dictionary).is_empty()
	for i in a["legal"]:
		if not picked.has(int(i)):
			# a refused hover: the legal loops step back so the "no" leads (the pencil alpha share)
			_pen.circle("loop_%d" % int(i), content_point(int(i)), Vector2(look.loop_radius, look.loop_radius * 0.9),
				GreasePencilMark.Ink.PLAN, SEED_LOOP + int(i), _pa() * (look.loop_refused_alpha if refused else 1.0))
	if hover < 0:
		return
	if not (a["why"] as Dictionary).is_empty():
		return  # PTS1 CB3: a refused wedge shows no black circle or cross; the legal loops (yellow) are the whole answer
	# critic fight r1: the route runs outside the rim (smooth curves from tag to tag, an arrow into each), the order
	# numbers sit in their own circles on the rim, the rings frame each pick's content
	for p in a["picks"]:
		var sg: int = int(p["seg"])
		var rr: float = look.pick_radius
		_pen.circle("pick_%d" % sg, content_point(sg), Vector2(rr, rr * 0.9), GreasePencilMark.Ink.PLAN, SEED_LOOP + int(p["n"]), _pa(),
			int(p["n"]) == 1)


## The COMMIT replay: the played steps stay as numbered pencil.
func _lay_replay() -> void:
	var steps: Array = []
	var played: Array = replay.played()
	# critic fight r1: only the step playing now is wax on the wheel; the steps done are the HUD's list
	for k in range(maxi(0, played.size() - 1), played.size()):
		var e: Dictionary = played[k]
		steps.append({"n": String(e["n"]), "src_seg": int(e["src_seg"]), "target": int(e["target"]), "word": DefaceMarks.step_word(e),
			"ink": DefaceMarks.INK_THREAT if replay.bad_at(k) else DefaceMarks.INK_PLAN})
	_lay_steps(steps, "rp")


## The win: PCN2 CB27, no grease pen circle round the wheel; the TAKEN sticker (FxLayer) says it.
func _lay_win() -> void:
	pass


## PCN2 NR13: plays the room-to-combat entry (the wheel un-dissolves, the rim fills, the notebook rises and flips, SEND IT slaps)
## after the room's camera has landed; `instant` (a press skipped the camera) or no live motion: the end state at once.
func play_enter(instant: bool = false) -> void:
	if _cine != null and is_instance_valid(_cine):
		_cine.complete_motion()
	_cine = null
	if instant or not is_inside_tree():
		return
	var c := BFightCine.new()
	if c.play(self, BFightCine.Mode.ENTER):
		_cine = c
		c.finished.connect(func() -> void: _cine = null)
	else:
		c.free()


## PCN2 CB27: the TAKEN sticker slaps onto the wheel, the wheel shakes, a pause, then the game's CONTINUE (the reward page rises).
func _play_win() -> void:
	var c := BFightCine.new()
	if not c.play(self, BFightCine.Mode.WIN):
		c.free()
		return
	_cine = c
	var o: Node = get_node_or_null("Outcome")
	if o != null:
		(o as CanvasItem).visible = false
	c.finished.connect(func() -> void:
		_cine = null
		if is_inside_tree() and fs != null and fs.s.outcome == "won":
			intent.emit("continue"))


## PCN2: the owned segments the entry cascade has not reached (their wedges show the corp's until it does); {} = none.
func set_enter_hold(h: Dictionary) -> void:
	_enter_hold = h
	if _wheel != null and is_instance_valid(_wheel):
		_wheel.queue_redraw()


## PCN2 CB27: the TAKEN sticker's slap at share `k` (0..1; 1 = landed): it drops from `pcn2_taken_slap`'s amplitude as a scale.
func set_win_slap(k: float) -> void:
	_win_slap = k
	if _fx == null or not is_instance_valid(_fx):
		return
	_fx.pivot_offset = CENTER
	var e: float = CityZoomMotion.eased(k, Tween.TRANS_BACK, Tween.EASE_OUT)
	_fx.scale = Vector2.ONE * (lerpf(maxf(Motion.amplitude(&"pcn2_taken_slap"), 1.0), 1.0, e) if k < 1.0 else 1.0)
	_fx.modulate.a = clampf(k / 0.4, 0.0, 1.0)


# ---------------------------------------------------------------- FX (held sticker, bits, temporary label, stamp)

func _draw_fx() -> void:
	var s: TakeoverState = fs.s
	if replay != null:
		# PSA1: the step's own bits are BFightPlay's (the overlay); the RETAKEN label stays while it reads
		var lab: Dictionary = replay.temp_label()
		if not lab.is_empty():
			var hold: float = Motion.amplitude(&"temp_label")
			var fade: float = Motion.seconds(&"temp_label")
			var shown: float = play.since_land() if play != null and is_instance_valid(play) else 0.0
			if shown < hold + fade:
				DefaceDraw.word_sticker(_fx, seg_point(int(lab["seg"]), (R_IN + R_OUT) / 2.0 - 10.0), String(lab["word"]), PUNK,
					look.status_px + 4, _tilt(int(lab["seg"])), look, false, 0.0)
		return
	if s.outcome != "":
		var st: Dictionary = DefaceMarks.outcome_stamp(s)
		DefaceDraw.word_sticker(_fx, CENTER, String(st["stamp"]), look.stamp_win if bool(st["won"]) else look.stamp_loss, look.stamp_px,
			-look.tilt_max_deg * 0.5, look)
		return


func _one(p: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = [p]
	return out
