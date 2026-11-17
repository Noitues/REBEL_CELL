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

## A view-found refusal (a wedge the held program cannot target): the game shows it on the refusal line.
signal refused(text: String)

const CENTER := Vector2(640, 340)
const R_OUT := 268.0
const R_IN := 96.0
const SLOT_DEG := 30.0
const LEFT_X := 10.0
const RIGHT_X := 958.0
const CARD := Vector2(152, 92)
## Seeds of the pencil marks (each mark kind its own hand).
const SEED_LOOP := 5
const SEED_ARROW := 11
const SEED_SLASH := 17
const SEED_RING := 23
## The run health strip on the rig (px: width, tick height, gap).
const HEALTH_W := 300.0
const HEALTH_TICK_H := 12.0
const HEALTH_GAP := 2.0
## The wedge content's radial offset from the band's middle and its drop (px; `_draw_wheel` draws the numeral there).
const CONTENT_OUT := 30.0
const CONTENT_DROP := 7.0
## Tags outside the rim: the first tag's distance (in step circles) and the stagger share between tags.
const TAG_OUT_SHARE := 1.5
const TAG_STEP_SHARE := 1.6
## Tags sit this many abreast along the rim (a share of a wedge's arc apart) before the next ring out.
const TAGS_ABREAST := 3
const TAG_SPREAD_SHARE := 0.6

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


func _rebuild() -> void:
	# The pencil layer and SEND IT stay in the tree across rebuilds (PencilSet keeps the marks still laid, wipes the
	# rest; the sticker bakes once): only the rest is freed, and the kept two are moved back into their layer order
	# (move_child, so their subtrees never leave and re-enter the tree).
	for ch in get_children():
		if ch != _pencil and ch != _commit:
			bury(ch)
	_faces.clear()
	fs = gs.ss.fs
	var s: TakeoverState = fs.s
	_start_replay(s)
	fc = TakeoverForecast.of(s.copy(), fs.C)
	_prev = {"fs": fs, "turn": s.turn, "outcome": s.outcome, "state": s.copy(), "trace": fc["trace"]}
	if held >= s.deck.hand.size() or s.outcome != "":
		held = -1
	_backdrop()
	_wheel = _layer("Wheel", _draw_wheel)
	_wheel.mouse_filter = Control.MOUSE_FILTER_STOP
	_wheel.gui_input.connect(_wheel_input)
	_stickers = _layer("StickerLayer", _draw_stickers)
	_build_rig(s)
	_build_corp(s)
	if _pencil == null:
		_pencil = _layer("PencilLayer", _draw_pencil)
		_pen = PencilSet.under(_pencil)
	else:
		move_child(_pencil, -1)
	_fx = _layer("FxLayer", _draw_fx)
	_fx.texture_filter = CardIcons.MIP_FILTER
	if s.outcome != "" and replay == null:
		_build_outcome(s)
	_pencil_dirty = true
	set_process(true)


## Critic fight r1 (G3): the street behind the board is blurred and dimmed (DefaceLook.backdrop_dim) so the wheel, the
## stickers and the wax own the frame, as the v3 plates keep it.
func _backdrop() -> void:
	var sc := GlassScrim.new()
	sc.name = "Backdrop"
	sc.dim_alpha = look.backdrop_dim
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sc)
	move_child(sc, 0)
	sc.sync()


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


func _process(delta: float) -> void:
	_clock += delta
	flush_pencil()  # many rebuilds / hovers within one frame lay the pencil once (its strokes are the costly nodes)
	if replay != null:
		_replay_clock += delta
		if _replay_clock >= look.replay_step_s:
			_replay_clock = 0.0
			if not replay.advance():
				_end_replay()
				return
			_lay_pencil()
			_wheel.queue_redraw()
		_fx.queue_redraw()
	if Motion.live(&"sticker_corner_flutter"):
		for f in _faces:
			if is_instance_valid(f):
				f.queue_redraw()


# ---------------------------------------------------------------- COMMIT replay

func _start_replay(s: TakeoverState) -> void:
	var was: bool = _committing
	_committing = false
	if not was or _prev.is_empty() or _prev["fs"] != fs or (_prev["trace"] as Array).is_empty():
		return
	if s.turn == int(_prev["turn"]) and s.outcome == String(_prev["outcome"]):
		return
	if not Motion.animating() or look.replay_step_s <= 0.0:
		return
	replay = DefaceReplay.make(_prev["state"], _prev["trace"])
	_replay_clock = 0.0


func _end_replay() -> void:
	if replay == null:
		return
	replay = null
	_rebuild()


func _commit_pressed() -> void:
	if replay != null:
		_end_replay()
		return
	_committing = true
	intent.emit(TakeoverSession.MOVE_END)


## The fight the wheel shows: the one before COMMIT while the replay runs, else the fight now.
func shown_state() -> TakeoverState:
	return replay.before if replay != null else fs.s


# ---------------------------------------------------------------- rig (left)

func _build_rig(s: TakeoverState) -> void:
	var op: BOperativeState = gs.ss.runner()
	var won: bool = s.outcome == "won"
	var v := VBoxContainer.new()
	v.name = "Rig"
	v.position = Vector2(LEFT_X, 4)
	v.custom_minimum_size = Vector2(320, 0)
	add_child(v)
	var hp_line: String = tr("%s  RUN HEALTH  %d") % [op.cs if op != null else "?", s.rhp]
	if int(fc["hp_after"]) != s.rhp:
		hp_line += "  →  %d" % int(fc["hp_after"])
	v.add_child(_health_plaque(s, hp_line))
	if won:
		v.add_child(_plaque(_piles(s)))
		return
	_ram = Control.new()
	_ram.name = "Ram"
	_ram.custom_minimum_size = Vector2(320, 30)
	_ram.draw.connect(_draw_ram)
	v.add_child(_ram)
	var grid := GridContainer.new()
	grid.name = "Loaded"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for hi in s.deck.hand.size():
		grid.add_child(_card_face(hi, s.deck.hand[hi]))
	v.add_child(_plaque(_piles(s)))
	var rb := make_move_button(tr("ROLLBACK [Z]"), "undo")
	for b in rb.find_children("*", "Button", true, false):
		var bb := b as Button
		bb.add_theme_font_override("font", Palette.mono())
		# critic fight r1 (G1): nothing to roll back greys the plaque; the words are its tooltip
		bb.disabled = fs.history.is_empty()
		bb.tooltip_text = tr("Nothing to roll back.") if bb.disabled else ""
		bb.add_theme_stylebox_override("normal", _glass_box(TEAL))
		bb.add_theme_stylebox_override("disabled", _glass_box(DIM))
		bb.add_theme_stylebox_override("hover", _glass_box(Palette.CELL_ACID))
	v.add_child(rb)


## Critic fight r1 (G5, v3_board): run health on a glass plaque, the name line in the display face and a strip of one
## tick per health point (lit, the forecast's loss in red, spent dark).
func _health_plaque(s: TakeoverState, line: String) -> Control:
	var box := VBoxContainer.new()
	box.name = "Health"
	var l := make_label(line, UiTheme.font_px(UiTheme.TITLE), PENCIL_RED if int(fc["hp_after"]) < s.rhp else INK)
	l.add_theme_font_override("font", Palette.display())
	box.add_child(l)
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(HEALTH_W, HEALTH_TICK_H)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top: int = maxi(s.cfg.rhp_max, s.rhp)
	var after: int = int(fc["hp_after"])
	var now: int = s.rhp
	strip.draw.connect(func() -> void:
		var n: int = maxi(1, top)
		var w: float = (strip.size.x - (n - 1) * HEALTH_GAP) / n
		for k in n:
			var col: Color = Palette.GAIN if k < after else (PENCIL_RED if k < now else Palette.DESK_METAL)
			strip.draw_rect(Rect2(k * (w + HEALTH_GAP), 0, w, HEALTH_TICK_H), col))
	box.add_child(strip)
	return _plaque(box)


## A glass plaque (the Hud card's glass, the teal edge) round `c`.
func _plaque(c: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _glass_box(TEAL))
	p.add_child(c)
	return p


func _piles(s: TakeoverState) -> Label:
	return _mono(make_label(tr("LOADED %d   QUEUE %d   SPENT %d   DELETED %d") % [s.deck.hand.size(), s.deck.draw.size(),
		s.deck.discard.size(), s.deck.exh.size()], UiTheme.font_px(UiTheme.CAPTION), DIM))


func _mono(l: Label) -> Label:
	l.add_theme_font_override("font", Palette.mono())
	return l


## RAM pips (terminal) with the hovered or held program's cost hatched, then your runner status stickers with their
## pencil values.
func _draw_ram() -> void:
	var s: TakeoverState = fs.s
	var f: Font = Palette.mono()
	var px: int = UiTheme.font_px(UiTheme.CAPTION)
	_ram.draw_string(f, Vector2(0, 20), tr("RAM"), HORIZONTAL_ALIGNMENT_LEFT, -1, px, TEAL)
	var pips: int = maxi(s.en, s.cfg.energy)
	var cost: int = 0
	var hi: int = held if held >= 0 else _card_hot
	if hi >= 0 and hi < s.deck.hand.size() and fs.why_not(s.deck.hand[hi]).is_empty():
		cost = fs.card_cost(s.deck.hand[hi])
	var x: float = 40.0
	for k in pips:
		var r := Rect2(x, 8, 16, 16)
		var lit: bool = k < s.en
		_ram.draw_rect(r, TEAL if lit else TEAL.darkened(0.7), lit)
		if lit and k >= s.en - cost:
			for d in 3:
				_ram.draw_line(r.position + Vector2(d * 6, 16), r.position + Vector2(d * 6 + 6, 0), PENCIL_YELLOW, 2.0)
		x += 20.0
	_ram.draw_string(f, Vector2(x + 4, 22), "%d/%d" % [s.en, pips], HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.LABEL), INK)
	x += 64.0
	for st in DefaceMarks.runner_stickers(s, fs.C, look):
		var body: Vector2 = DefaceDraw.word_body(String(st["word"]), look.status_px)
		DefaceDraw.word_sticker(_ram, Vector2(x + body.x * 0.5, 16), String(st["word"]), st["color"], look.status_px,
			_tilt(String(st["id"]).hash()), look)
		x += body.x + look.value_gap * 2.0 + (PencilSet.word_size(String(st["value"]), look.pencil_num_step).x if st["value"] != "" else 0.0)


func _card_face(hi: int, c: TakeoverCardState) -> Control:
	var d: BCardData = fs.C.card(c.k)
	var w: Dictionary = fs.why_not(c)
	var b := Button.new()
	b.name = "Card_%d" % hi
	b.custom_minimum_size = CARD
	b.toggle_mode = true
	b.flat = true
	b.button_pressed = hi == held
	b.tooltip_text = TextDb.t(d, ["text_base", "text_up1", "text_up2"][clampi(c.up, 0, 2)])
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var face := Control.new()
	face.name = "Face"
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = CardIcons.MIP_FILTER
	face.draw.connect(_draw_face.bind(face, hi))
	b.add_child(face)
	_faces.append(face)
	var box := VBoxContainer.new()
	box.add_child(b)
	if not w.is_empty():
		var note := Control.new()
		note.name = "Reason"
		note.custom_minimum_size = Vector2(CARD.x, PencilSet.word_size("A", look.pencil_num_step).y)
		box.add_child(note)
		var ps := PencilSet.under(note)
		ps.begin()
		ps.word("why", BWords.why(w), Vector2(CARD.x * 0.5, note.custom_minimum_size.y * 0.5), look.pencil_num_step,
			GreasePencilMark.Ink.THREAT)
		ps.end()
	b.pressed.connect(func() -> void: press_card(hi))
	b.mouse_entered.connect(func() -> void: _set_card_hot(hi))
	b.mouse_exited.connect(func() -> void: _set_card_hot(-1))
	return box


func _set_card_hot(hi: int) -> void:
	_card_hot = hi
	if _ram != null:
		_ram.queue_redraw()
	for f in _faces:
		f.queue_redraw()


## Program `hi`'s die-cut sticker on the glass (placeholder silhouette per card kind): the liner outline only while it
## is held (the sticker itself is drawn held, top right), greyscale vinyl when it cannot be used.
func _draw_face(face: Control, hi: int) -> void:
	var s: TakeoverState = fs.s
	if hi >= s.deck.hand.size():
		return
	var c: TakeoverCardState = s.deck.hand[hi]
	var size: Vector2 = face.size if face.size != Vector2.ZERO else CARD
	if hi == held:
		var shape: PackedVector2Array = DefaceDraw.silhouette(look.kind_shape(fs.C.card(c.k).kind), size * 0.8)
		var liner := PackedVector2Array()
		for p in shape:
			liner.append(p + size * 0.5)
		liner.append(liner[0])
		face.draw_polyline(liner, Color(look.die_cut, 0.25), 1.5, true)
		return
	var bob: float = 0.0
	if Motion.live(&"sticker_corner_flutter") and look.bob_period > 0.0:
		bob = sin((_clock / look.bob_period + hi * 0.37) * TAU) * look.bob_px
	var lift: float = look.held_lift * 0.5 if hi == _card_hot else 0.0
	_program_sticker(face, size * 0.5 + Vector2(0, bob - lift), size, hi, _tilt(hi * 7 + 3), lift)


## Draws program `hi` as a sticker centred on `at` in a box of `size` on `ci`.
func _program_sticker(ci: CanvasItem, at: Vector2, size: Vector2, hi: int, tilt_deg: float, lift: float, curl: float = 0.0) -> void:
	var s: TakeoverState = fs.s
	var c: TakeoverCardState = s.deck.hand[hi]
	var d: BCardData = fs.C.card(c.k)
	var greyed: bool = not fs.why_not(c).is_empty()
	var body: Vector2 = size * 0.8
	var shape: PackedVector2Array = DefaceDraw.silhouette(look.kind_shape(d.kind), body)
	ci.draw_set_transform(at, deg_to_rad(tilt_deg), Vector2.ONE)
	DefaceDraw.die_cut(ci, shape, look.kind_color(d.kind), look, look.die_cut_for(look.name_px), greyed, lift)
	# the card's pictogram on the sticker's top edge (CardIconLook; none drawn when the card has no icon)
	var icons: CardIconLook = CardIconLook.shared()
	CardIcons.draw(ci, icons, c.k, body * icons.hand_at, body.y * icons.hand_share, icons.hand_keyline_share,
		DefaceDraw.grey(Palette.NO_TINT, look.disabled_alpha) if greyed else Palette.NO_TINT)
	var disp: Font = Palette.display()
	var nm: String = card_name(c.k) + "+".repeat(c.up)
	var npx: int = look.name_px
	while npx > look.plate_px and disp.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x > body.x * 0.9:
		npx -= 1
	var nw: float = disp.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x
	var key: Color = DefaceDraw.grey(look.keyline, look.disabled_alpha) if greyed else look.keyline
	var white: Color = DefaceDraw.grey(look.die_cut, look.disabled_alpha) if greyed else look.die_cut
	var base := Vector2(-nw * 0.5, npx * 0.3)
	ci.draw_string_outline(disp, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, int(look.keyline_px * 3.0), key)
	ci.draw_string(disp, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, white)
	var plate: String = (d.archetype_name if d.archetype_name != "" else d.kind).to_upper()
	var pw: float = disp.get_string_size(plate, HORIZONTAL_ALIGNMENT_LEFT, -1, look.plate_px).x + 8.0
	var pr := Rect2(Vector2(-pw * 0.5, npx * 0.45), Vector2(pw, look.plate_px + 4.0))
	var pcol: Color = look.plate_aimed if TakeoverSession.TARGETED.has(d.target) else look.plate_free
	ci.draw_rect(pr, DefaceDraw.grey(pcol, look.disabled_alpha) if greyed else pcol)
	ci.draw_string(disp, pr.position + Vector2(4, look.plate_px + 1.0), plate, HORIZONTAL_ALIGNMENT_LEFT, -1, look.plate_px, key)
	var dot: Vector2 = -body * 0.5 + Vector2(look.cost_dot_px * 0.4, look.cost_dot_px * 0.4)
	ci.draw_circle(dot, look.cost_dot_px + 2.0, white)
	ci.draw_circle(dot, look.cost_dot_px, look.cost_dot_off if greyed else look.cost_dot)
	var cost: String = "X" if fs.is_x(c) else str(fs.card_cost(c))
	var cw: float = disp.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, look.name_px - 4).x
	ci.draw_string(disp, dot + Vector2(-cw * 0.5, (look.name_px - 4) * 0.36), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, look.name_px - 4, look.keyline)
	var kr := Rect2(body * 0.5 - Vector2(14, 16), Vector2(18, 18))
	ci.draw_rect(kr, look.keyline)
	ci.draw_rect(kr, white, false, 1.0)
	ci.draw_string(Palette.mono(), kr.position + Vector2(4, 14), str(hi + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, look.key_px, white)
	if curl > 0.0:
		var r: Rect2 = PencilShapes.bounds(shape)
		var k: float = r.size.y * curl
		var corner := Vector2(r.end.x, r.position.y)
		ci.draw_colored_polygon(PackedVector2Array([corner + Vector2(-k, 0), corner + Vector2(0, k), corner + Vector2(-k, k)]),
			look.die_cut.darkened(0.15))
		ci.draw_polyline(PackedVector2Array([corner + Vector2(-k, 0), corner + Vector2(-k, k), corner + Vector2(0, k)]), look.keyline, 1.5)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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

func _build_corp(s: TakeoverState) -> void:
	var v := VBoxContainer.new()
	v.name = "Corp"
	v.position = Vector2(RIGHT_X, 4)
	v.custom_minimum_size = Vector2(310, 0)
	add_child(v)
	var wd: BWheelData = fs.C.wheels.get(s.cfg.arch, null)
	var wname: String = TextDb.t(wd, "display_name") if wd != null else s.cfg.arch
	var kind: String = tr("ELITE") if s.cfg.elite else (tr("BOSS") if s.cfg.boss else tr("FIGHT"))
	var title := make_label("%s   %s" % [wname.to_upper(), kind], UiTheme.font_px(UiTheme.HEADING), TEAL)
	title.add_theme_font_override("font", Palette.display())
	v.add_child(title)
	v.add_child(_mono(make_label(tr("TURN %d    ESCALATION from turn %d") % [s.turn, s.cfg.esc_from], UiTheme.font_px(UiTheme.CAPTION), INK)))
	var part: String = _plan_part_word(s)
	if s.outcome == "":
		# critic fight r1 (G2): one SCHEDULE caption (with the plan part when there is one), never two
		v.add_child(_mono(make_label(part if part != "" else tr("SCHEDULE"), UiTheme.font_px(UiTheme.CAPTION), DIM)))
		for k in 3:
			var nm: String = TakeoverRules.plan_step_name(s, s.turn + k, fs.C)
			var tag: String = tr("NOW") if k == 0 else "T+%d" % k
			v.add_child(_ticket("%s  %s" % [tag, nm.to_upper() if nm != "" else "-"], k))
		var armed: PackedStringArray = []
		for t in TakeoverRules.armed_types(s.copy(), fs.C):
			armed.append(String(t))
		v.add_child(_mono(make_label(tr("ARMED  %s") % (", ".join(armed) if not armed.is_empty() else "-"), UiTheme.font_px(UiTheme.CAPTION), INK)))
		if not s.cs.is_empty():
			v.add_child(_mono(make_label(_status_line(s.cs), UiTheme.font_px(UiTheme.CAPTION), TEAL)))
	var hud := PanelContainer.new()
	hud.name = "Hud"
	hud.add_theme_stylebox_override("panel", _glass_box(TEAL))
	v.add_child(hud)
	var h := VBoxContainer.new()
	hud.add_child(h)
	if s.outcome != "" and replay == null:
		_result_card(h, s)
		_hud_aim = null
		_hud_steps = null
		_after_hud(v, s)
		return
	var owned := make_label(tr("OWNED  %d / 12  →  %d") % [int(fc["owned_before"]), int(fc["owned_after"])], UiTheme.font_px(UiTheme.HEADING), INK)
	owned.add_theme_font_override("font", Palette.display())
	h.add_child(owned)
	var totals := _mono(make_label(tr("COMMIT FORECAST  +%d taken  -%d lost\nhealth %d → %d") % [int(fc["taken"]),
		int(fc["lost"]), int(fc["hp_before"]), int(fc["hp_after"])], UiTheme.font_px(UiTheme.CAPTION), PENCIL_YELLOW))
	totals.name = "Totals"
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


## The corp board's parts under the Hud card: the SPIN pair of a held direction program, SEND IT.
func _after_hud(v: VBoxContainer, s: TakeoverState) -> void:
	if held >= 0 and fs.C.card(s.deck.hand[held].k).target == TakeoverSession.T_DIR:
		var row := HBoxContainer.new()
		row.add_child(make_move_button(tr("SPIN +1"), "play:%d@+1" % held))
		row.add_child(make_move_button(tr("SPIN -1"), "play:%d@-1" % held))
		v.add_child(row)
	if s.outcome == "" or replay != null:
		# One SEND IT for the view's life (its vinyl bakes once): kept across rebuilds like the pencil layer.
		if _commit == null:
			_commit = SendItSticker.new(tr("SEND IT"), "[SPACE]", Palette.STICKER_COMMIT, UiTheme.font_px(UiTheme.DISPLAY))
			_commit.name = "Commit"
			(_commit as SendItSticker).system_word = "COMMIT"
			(_commit as SendItSticker).system_line = "END TURN"
			(_commit as SendItSticker)._fit_size()
			_commit.position = Vector2(RIGHT_X + 20, 560)
			_commit.pressed.connect(_commit_pressed)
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
func _glass_box(edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PANEL, look.glass_alpha)
	sb.border_color = edge
	sb.set_border_width_all(2)
	sb.set_content_margin_all(8)
	return sb


## Critic fight r1 (fight_06 #1, v3_win): the Hud card's RESULT once the fight is over: the result word, what it means,
## run health kept.
func _result_card(h: VBoxContainer, s: TakeoverState) -> void:
	var won: bool = s.outcome == "won"
	h.add_child(_mono(make_label(tr("RESULT"), UiTheme.font_px(UiTheme.CAPTION), DIM)))
	var w := make_label(tr("FIGHT WON") if won else tr("FIGHT LOST"), UiTheme.font_px(UiTheme.HEADING), PENCIL_YELLOW if won else PENCIL_RED)
	w.name = "ResultWord"
	w.add_theme_font_override("font", Palette.display())
	h.add_child(w)
	h.add_child(_mono(make_label(tr("the room is yours") if won else tr("the runner is out"), UiTheme.font_px(UiTheme.LABEL), INK)))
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
	b.position = Vector2(RIGHT_X + 20, 560)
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
		var c: TakeoverCardState = s.deck.hand[held]
		var keys: String = tr("click a looped wedge or press its number again  [Esc] put it back")
		if hover >= 0:
			var a: Dictionary = DefaceMarks.aim(fs, c, hover)
			if (a["why"] as Dictionary).is_empty():
				var seq: PackedStringArray = []
				for p in a["picks"]:
					seq.append("%s %d" % [s.segs[int(p["seg"])].type, int(p["seg"])])
				_hud_aim.text = tr("%s on %s") % [card_name(c.k), " > ".join(seq)] + "\n" + keys
			else:
				_hud_aim.text = String(a["reason"])
		else:
			_hud_aim.text = tr("%s held") % card_name(c.k) + "\n" + keys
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
	if replay != null:
		_end_replay()
		return
	if hi < 0 or hi >= s.deck.hand.size() or s.outcome != "":
		return
	var c: TakeoverCardState = s.deck.hand[hi]
	var w: Dictionary = fs.why_not(c)
	if not w.is_empty():
		refused.emit(BWords.why(w))
		return
	var d: BCardData = fs.C.card(c.k)
	if TakeoverSession.TARGETED.has(d.target):
		if hover >= 0 and fs.can_target(c, hover):
			held = -1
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
	intent.emit("play:%d" % hi)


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
		refused.emit(BWords.why(w))
		return
	var hi: int = held
	held = -1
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
		_drop()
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
		var i: int = TakeoverState.wrap(k - shown_state().rot)
		if c == null or fs.can_target(c, i):
			set_hover(i)
			return i
	return -1


func _drop() -> void:
	if held >= 0:
		held = -1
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
	return CENTER + Vector2.from_angle(slot_angle(slot_of(i)) + deg_to_rad(SLOT_DEG * TAG_SPREAD_SHARE * across)) * r


func slot_of(i: int) -> int:
	return TakeoverState.wrap(i + shown_state().rot)


## The angle (radians) of the middle of slot `k` (slot 0 at the top, clockwise).
static func slot_angle(k: int) -> float:
	return deg_to_rad(-90.0 + k * SLOT_DEG)


## A point at radius `r` in the middle of segment `i`.
func seg_point(i: int, r: float) -> Vector2:
	return CENTER + Vector2.from_angle(slot_angle(slot_of(i))) * r


## The segment under point `p` (view coordinates), -1 off the ring.
func wedge_at(p: Vector2) -> int:
	var d: Vector2 = p - CENTER
	if d.length() < R_IN or d.length() > R_OUT:
		return -1
	var k: int = posmod(roundi((rad_to_deg(d.angle()) + 90.0) / SLOT_DEG), TakeoverState.N)
	return TakeoverState.wrap(k - shown_state().rot)


## The angle (radians) of boundary `b` (between segment b and b + 1).
func boundary_angle(b: int) -> float:
	return slot_angle(slot_of(b)) + deg_to_rad(SLOT_DEG / 2.0)


func _wedge_poly(i: int, r0: float, r1: float, gap_deg: float = 0.8) -> PackedVector2Array:
	var a: float = slot_angle(slot_of(i))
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
	return {"ours": g.is_ours(), "hp": g.hp}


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
				num_col = look.ink_on_vinyl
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
		_wheel.draw_string(mono, mid + Vector2(-40, 28), g.type, HORIZONTAL_ALIGNMENT_CENTER, 80, UiTheme.font_px(UiTheme.CAPTION), num_col)
		# critic fight r1 (G4): the type pictogram on the inner band; armed types get a red tick inside the rim
		DefaceSegGlyph.draw(_wheel, g.type, seg_point(i, R_IN + look.glyph_in), look.glyph_px, num_col)
		if armed.has(g.type):
			var a0: float = slot_angle(slot_of(i))
			var half: float = deg_to_rad(SLOT_DEG * look.armed_tick_share * 0.5)
			_wheel.draw_arc(CENTER, R_OUT - look.armed_tick_in, a0 - half, a0 + half, 12, PENCIL_RED, look.armed_tick_px, true)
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
	if replay != null:
		var hub: Dictionary = replay.hub()
		_wheel.draw_string(mono, CENTER + Vector2(-60, -28), String(hub.get("title", tr("COMMIT"))), HORIZONTAL_ALIGNMENT_CENTER, 120,
			UiTheme.font_px(UiTheme.CAPTION), DIM)
		_wheel.draw_string(disp, CENTER + Vector2(-60, 16), String(hub.get("n", "")), HORIZONTAL_ALIGNMENT_CENTER, 120,
			UiTheme.font_px(UiTheme.DISPLAY), PENCIL_YELLOW)
		_wheel.draw_string(mono, CENTER + Vector2(-60, 40), String(hub.get("label", "")), HORIZONTAL_ALIGNMENT_CENTER, 120,
			UiTheme.font_px(UiTheme.CAPTION), INK)
		return
	var spin: int = TakeoverState.wrap(int((fc["state"] as TakeoverState).rot) - s.rot)
	spin = spin - TakeoverState.N if spin > TakeoverState.N / 2 else spin
	_wheel.draw_string(mono, CENTER + Vector2(-60, -24), tr("CORP SPIN"), HORIZONTAL_ALIGNMENT_CENTER, 120, UiTheme.font_px(UiTheme.CAPTION), DIM)
	_wheel.draw_string(disp, CENTER + Vector2(-60, 22), TextDb.signed(spin), HORIZONTAL_ALIGNMENT_CENTER, 120, UiTheme.font_px(UiTheme.DISPLAY),
		PENCIL_YELLOW)


func _wedge_outline(i: int, r0: float, r1: float) -> PackedVector2Array:
	var p: PackedVector2Array = _wedge_poly(i, r0, r1)
	p.append(p[0])
	return p


## The halftone dots on your vinyl wedge `i`.
func _draw_dots(i: int) -> void:
	var a: float = slot_angle(slot_of(i))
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
	var a: float = slot_angle(slot_of(i))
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
		_lay_win()
		_pen.end()
		return
	_lay_values(s)
	if replay != null:
		_lay_replay()
	elif held >= 0:
		_lay_aim()
	else:
		_lay_forecast(s)
	_pen.end()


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
			_pen.word("val_%d_%s" % [i, st["id"]], String(st["value"]), (spot["value_at"] as Vector2) + (spot["tan"] as Vector2) * w.x * 0.5,
				look.pencil_num_step, GreasePencilMark.Ink.PLAN, 1.0, _pa())
	for b in s.pw:
		var a: float = boundary_angle(int(b))
		_pen.word("wall_%d" % int(b), DefaceMarks.wall_text(), CENTER + Vector2.from_angle(a) * (R_OUT - look.status_inset),
			look.pencil_num_step, GreasePencilMark.Ink.PLAN, 1.0, _pa())


## The forecast at rest (wedge marks) and, on hover, the numbered arrows feeding the wedge.
func _lay_forecast(s: TakeoverState) -> void:
	for m in DefaceMarks.forecast_marks(s, fc["state"]):
		var i: int = int(m["seg"])
		var p: Vector2 = seg_point(i, look.mark_radius)
		var ink: GreasePencilMark.Ink = _ink(String(m["ink"]))
		var w: Vector2 = PencilSet.word_size(String(m["text"]), look.pencil_step)
		if bool(m["arrow"]):
			var x0: Vector2 = p + Vector2(-w.x * 0.5 - look.mark_arrow_px - 4.0, 0)
			_pen.stroke("fa_%d" % i, PencilShapes.arrow(PackedVector2Array([x0, x0 + Vector2(look.mark_arrow_px, 0)]),
				look.mark_arrow_px * 0.4, SEED_ARROW + i), ink, _pa())
		_pen.word("fm_%d" % i, String(m["text"]), p, look.pencil_step, ink, 1.0, _pa())
	_lay_steps(DefaceMarks.hover_steps(fc["trace"], s, hover), "hv")


## Numbered pencil arrows for `steps` ({n, src_seg, target, word, ink}) in their order: the k-th step on a wedge sits
## on a ladder down the wedge from the rim (its resolution number in a pencil circle, the effect beside it, along the
## rim); a step from another wedge gets an arrow from that wedge's rim, round the outside, to its circle. Steps with
## no target wedge (health) go on a ladder by the hub.
func _lay_steps(steps: Array, prefix: String) -> void:
	var per: Dictionary = {}
	for st in steps:
		var t: int = int(st["target"])
		var k: int = int(per.get(t, 0))
		per[t] = k + 1
		var c: Vector2
		var tan: Vector2 = Vector2.RIGHT
		if t >= 0:
			var a: float = slot_angle(slot_of(t))
			c = rim_tag(t, k)
			tan = Vector2.from_angle(a + PI * 0.5)
		else:
			c = CENTER + Vector2(-R_IN * 0.5, R_IN + look.step_circle_px + k * look.step_stagger * 1.6)
		var src: int = int(st["src_seg"])
		var ink: GreasePencilMark.Ink = _ink(String(st["ink"]))
		var key: String = "%s_%s" % [prefix, st["n"]]
		if src >= 0 and src != t and t >= 0:
			var from: Vector2 = seg_point(src, R_OUT + look.step_circle_px * 0.5)
			var mid: Vector2 = CENTER + (from.lerp(c, 0.5) - CENTER).normalized() * (R_OUT + look.step_stagger * 2.0)
			_pen.stroke(key + "_a", PencilShapes.arrow(PencilShapes.bezier(from, mid, c + (c - mid).normalized() * -look.step_circle_px, 24),
				look.mark_arrow_px * 0.6, SEED_ARROW + k), ink, _pa())
		_pen.circle(key + "_c", c, Vector2.ONE * look.step_circle_px, ink, SEED_LOOP + k, _pa())
		_pen.word(key + "_n", String(st["n"]), c, look.pencil_num_step, ink, 1.0, _pa())
		var ww: Vector2 = PencilSet.word_size(String(st["word"]), look.pencil_num_step)
		var side: Vector2 = tan if tan.x >= 0.0 else -tan
		_pen.word(key + "_w", String(st["word"]), c + side * (look.step_circle_px + 4.0 + ww.x * 0.5), look.pencil_num_step, ink, 1.0, _pa())


## The aim while a program is held: legal loops, the WORM picks numbered in the session's order with one line through
## them from the sticker, or the circle-and-slash with the rule's words.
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
	var hp: Vector2 = content_point(hover)
	if not (a["why"] as Dictionary).is_empty():
		var r: float = look.slash_radius
		_pen.circle("slash_c", hp, Vector2(r, r), GreasePencilMark.Ink.THREAT, SEED_SLASH, _pa())
		_pen.stroke("slash_l", _one(PackedVector2Array([hp + Vector2(-r, r) * 0.7, hp + Vector2(r, -r) * 0.7])), GreasePencilMark.Ink.THREAT, _pa())
		_pen.word("slash_w", String(a["reason"]), seg_point(hover, R_OUT + look.step_stagger * 2.0), look.pencil_step,
			GreasePencilMark.Ink.THREAT, 1.0, _pa())
		return
	# critic fight r1: the route runs outside the rim (smooth curves from tag to tag, an arrow into each), the order
	# numbers sit in their own circles on the rim, the rings frame each pick's content
	var prev: Vector2 = look.held_at
	for p in a["picks"]:
		var sg: int = int(p["seg"])
		var q: Vector2 = content_point(sg)
		var tag: Vector2 = rim_tag(sg, 0)
		var bend: Vector2 = CENTER + (prev.lerp(tag, 0.5) - CENTER).normalized() * (R_OUT + look.step_stagger * 2.5)
		var leg: PackedVector2Array = PencilShapes.bezier(prev, bend, tag - (tag - bend).normalized() * look.step_circle_px, 24)
		# the first leg (from the held sticker) keeps the aim line's key
		var leg_key: String = "aim" if prev == look.held_at else "aim_%d" % sg
		_pen.stroke(leg_key, PencilShapes.arrow(leg, look.mark_arrow_px * 0.6, SEED_ARROW + int(p["n"])), GreasePencilMark.Ink.PLAN, _pa())
		var rr: float = look.pick_radius
		_pen.circle("pick_%d" % sg, q, Vector2(rr, rr * 0.9), GreasePencilMark.Ink.PLAN, SEED_LOOP + int(p["n"]), _pa(), int(p["n"]) == 1)
		_pen.circle("pick_c_%d" % sg, tag, Vector2.ONE * look.step_circle_px, GreasePencilMark.Ink.PLAN, SEED_RING + int(p["n"]), _pa())
		_pen.word("pick_n_%d" % sg, str(int(p["n"])), tag, look.pencil_step, GreasePencilMark.Ink.PLAN, 1.0, _pa())
		prev = tag + (CENTER - tag).normalized() * -look.step_circle_px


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


## The win: a yellow pencil ring round the wheel and OURS NOW.
func _lay_win() -> void:
	var st: Dictionary = DefaceMarks.outcome_stamp(fs.s)
	var r: float = R_OUT + look.win_ring_pad
	_pen.circle("win_ring", CENTER, Vector2(r, r), GreasePencilMark.Ink.PLAN, SEED_RING, _pa(), true)
	_pen.word("win_word", String(st["pencil"]), CENTER + Vector2(-R_OUT * 0.75, -R_OUT - look.win_ring_pad), look.pencil_big_step,
		GreasePencilMark.Ink.PLAN, 1.0, _pa(), 0.0, -0.08, true)


# ---------------------------------------------------------------- FX (held sticker, bits, temporary label, stamp)

func _draw_fx() -> void:
	var s: TakeoverState = fs.s
	if replay != null:
		var e: Dictionary = replay.current()
		var t: float = clampf(_replay_clock / maxf(0.01, look.replay_step_s), 0.0, 1.0)
		if not e.is_empty() and replay.corp_bits():
			var src: int = int(e["src_seg"])
			var tg: int = int(e["target"])
			var a1: float = slot_angle(slot_of(tg)) if tg >= 0 else -PI * 0.5
			var a0: float = slot_angle(slot_of(src)) if src >= 0 else a1 - PI * 0.5
			DefaceDraw.rim_bits(_fx, CENTER, R_OUT + 8, a0, a1, t, String(e["n"]).hash(), look, look.bits_hot_s / maxf(0.01, look.replay_step_s))
		var lab: Dictionary = replay.temp_label()
		if not lab.is_empty():
			var hold: float = Motion.amplitude(&"temp_label")
			var fade: float = Motion.seconds(&"temp_label")
			var shown: float = _replay_clock
			if shown < hold + fade:
				DefaceDraw.word_sticker(_fx, seg_point(int(lab["seg"]), (R_IN + R_OUT) / 2.0 - 10.0), String(lab["word"]), PUNK,
					look.status_px + 4, _tilt(int(lab["seg"])), look, false, 0.0)
		return
	if s.outcome != "":
		var st: Dictionary = DefaceMarks.outcome_stamp(s)
		DefaceDraw.word_sticker(_fx, CENTER, String(st["stamp"]), look.stamp_win if bool(st["won"]) else look.stamp_loss, look.stamp_px,
			-look.tilt_max_deg * 0.5, look)
		return
	if held >= 0 and held < s.deck.hand.size():
		_program_sticker(_fx, look.held_at, CARD, held, 0.0, look.held_lift, look.peel_curl)


func _one(p: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = [p]
	return out
