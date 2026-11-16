extends BView
## Takeover fight (S8a): art option A, Icebreaker Rig, as the baseline layout (DECISIONS 2026-11-15) with the Deface
## v3 seams named for art (TAKEOVER_PORT_SPEC): `Wheel` (corp enamel: wedges, pointers, hub), `StickerLayer` (your
## status stickers), `PencilLayer` (grease pencil: forecast marks, hover arrows with resolution numbers, aim line,
## legal loops, can't-stick slash), the runner rig on the left (health, RAM, statuses, LOADED programs, QUEUE /
## SPENT / DELETED, ROLLBACK), the corp SCHEDULE on the right with the HUD (OWNED, the totals line, the hover step
## list, the aim line) and COMMIT. The END TURN forecast is TakeoverForecast on a copy (forecast = result).
## Input: click a program then a wedge, or a number key plays that program at the wedge under the mouse (ruling
## 11-01); Space = COMMIT, Z = ROLLBACK, Esc / right-click = put it back. Intents: `play:HI[@SEG|@+1|@-1]`, `end`,
## `undo`, `continue`.

## A view-found refusal (a wedge the held program cannot target): the game shows it on the refusal line.
signal refused(text: String)

const CENTER := Vector2(640, 340)
const R_OUT := 268.0
const R_IN := 96.0
const SLOT_DEG := 30.0
const LEFT_X := 10.0
const RIGHT_X := 958.0
const CARD := Vector2(148, 78)

## Hand index of the held program (-1 = none) and the wedge under the mouse (-1 = none): view state only.
var held: int = -1
var hover: int = -1
var fs: TakeoverSession = null
## The END TURN forecast of the shown state (TakeoverForecast.of on a copy).
var fc: Dictionary = {}
var _wheel: Control = null
var _pencil: Control = null
var _stickers: Control = null
var _hud_steps: Label = null
var _hud_aim: Label = null


func _rebuild() -> void:
	clear(self)
	fs = gs.ss.fs
	var s: TakeoverState = fs.s
	fc = TakeoverForecast.of(s.copy(), fs.C)
	if held >= s.deck.hand.size():
		held = -1
	_wheel = _layer("Wheel", _draw_wheel)
	_wheel.mouse_filter = Control.MOUSE_FILTER_STOP
	_wheel.gui_input.connect(_wheel_input)
	_stickers = _layer("StickerLayer", _draw_stickers)
	_pencil = _layer("PencilLayer", _draw_pencil)
	_build_rig(s)
	_build_corp(s)
	if s.outcome != "":
		_build_outcome(s)


func _layer(n: String, f: Callable) -> Control:
	var c := Control.new()
	c.name = n
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(f)
	add_child(c)
	return c


# ---------------------------------------------------------------- rig (left)

func _build_rig(s: TakeoverState) -> void:
	var op: BOperativeState = gs.ss.runner()
	var v := VBoxContainer.new()
	v.name = "Rig"
	v.position = Vector2(LEFT_X, 4)
	v.custom_minimum_size = Vector2(320, 0)
	add_child(v)
	var hp_line: String = tr("%s  RUN HEALTH  %d") % [op.cs if op != null else "?", s.rhp]
	if int(fc["hp_after"]) != s.rhp:
		hp_line += "  ->  %d" % int(fc["hp_after"])
	v.add_child(make_label(hp_line, UiTheme.font_px(UiTheme.LABEL), PENCIL_RED if int(fc["hp_after"]) < s.rhp else INK))
	v.add_child(make_label(tr("RAM  %d") % s.en, UiTheme.font_px(UiTheme.LABEL), PENCIL_YELLOW))
	if not s.rs.is_empty():
		v.add_child(make_label(_status_line(s.rs), UiTheme.font_px(UiTheme.CAPTION), TEAL))
	var grid := GridContainer.new()
	grid.name = "Loaded"
	grid.columns = 2
	v.add_child(grid)
	for hi in s.deck.hand.size():
		grid.add_child(_card_face(hi, s.deck.hand[hi]))
	v.add_child(make_label(tr("LOADED %d   QUEUE %d   SPENT %d   DELETED %d") % [s.deck.hand.size(), s.deck.draw.size(),
		s.deck.discard.size(), s.deck.exh.size()], UiTheme.font_px(UiTheme.CAPTION), DIM))
	var rb := make_move_button(tr("ROLLBACK [Z]"), "undo", "" if not fs.history.is_empty() else tr("Nothing to roll back."))
	v.add_child(rb)


func _card_face(hi: int, c: TakeoverCardState) -> Control:
	var d: BCardData = fs.C.card(c.k)
	var w: Dictionary = fs.why_not(c)
	var b := Button.new()
	b.name = "Card_%d" % hi
	b.custom_minimum_size = CARD
	b.toggle_mode = true
	b.button_pressed = hi == held
	var cost: String = "X" if fs.is_x(c) else str(fs.card_cost(c))
	var plate: String = d.archetype_name if d.archetype_name != "" else d.kind
	b.text = "%d  %s%s\n%s   RAM %s" % [hi + 1, card_name(c.k), "+".repeat(c.up), plate.to_upper(), cost]
	b.tooltip_text = TextDb.t(d, ["text_base", "text_up1", "text_up2"][clampi(c.up, 0, 2)])
	var box := VBoxContainer.new()
	box.add_child(b)
	if not w.is_empty():
		b.modulate = Palette.DISABLED
		box.add_child(make_label(BWords.why(w), UiTheme.font_px(UiTheme.CAPTION), PENCIL_RED))
	b.pressed.connect(func() -> void: press_card(hi))
	return box


func _status_line(st: Dictionary) -> String:
	var keys: Array = st.keys()
	IdSort.sort_ids(keys)
	var parts: PackedStringArray = []
	for k in keys:
		parts.append("%s %s" % [String(k).to_upper(), str(st[k])])
	return "  ".join(parts)


# ---------------------------------------------------------------- corp (right) and HUD

func _build_corp(s: TakeoverState) -> void:
	var v := VBoxContainer.new()
	v.name = "Corp"
	v.position = Vector2(RIGHT_X, 4)
	v.custom_minimum_size = Vector2(310, 0)
	add_child(v)
	var wd: BWheelData = fs.C.wheels.get(s.cfg.arch, null)
	var wname: String = TextDb.t(wd, "display_name") if wd != null else s.cfg.arch
	var kind: String = tr("ELITE") if s.cfg.elite else (tr("BOSS") if s.cfg.boss else tr("FIGHT"))
	v.add_child(make_label("%s   %s" % [wname.to_upper(), kind], UiTheme.font_px(UiTheme.LABEL), TEAL))
	v.add_child(make_label(tr("TURN %d    ESCALATION from turn %d") % [s.turn, s.cfg.esc_from], UiTheme.font_px(UiTheme.CAPTION), INK))
	v.add_child(make_label(tr("SCHEDULE"), UiTheme.font_px(UiTheme.CAPTION), DIM))
	for k in 3:
		var nm: String = TakeoverRules.plan_step_name(s, s.turn + k, fs.C)
		var tag: String = tr("NOW") if k == 0 else "T+%d" % k
		v.add_child(make_label("%s  %s" % [tag, nm.to_upper() if nm != "" else "-"], 18 if k == 0 else 15,
			PENCIL_YELLOW if k == 0 else INK))
	var armed: PackedStringArray = []
	for t in TakeoverRules.armed_types(s.copy(), fs.C):
		armed.append(String(t))
	v.add_child(make_label(tr("ARMED  %s") % (", ".join(armed) if not armed.is_empty() else "-"), 14, INK))
	if not s.cs.is_empty():
		v.add_child(make_label(_status_line(s.cs), UiTheme.font_px(UiTheme.CAPTION), TEAL))
	v.add_child(HSeparator.new())
	v.add_child(make_label(tr("OWNED  %d / 12  ->  %d") % [int(fc["owned_before"]), int(fc["owned_after"])], UiTheme.font_px(UiTheme.LABEL), INK))
	var totals := make_label(tr("COMMIT FORECAST  +%d taken  -%d lost   health %d -> %d") % [int(fc["taken"]),
		int(fc["lost"]), int(fc["hp_before"]), int(fc["hp_after"])], UiTheme.font_px(UiTheme.CAPTION), PENCIL_YELLOW)
	totals.name = "Totals"
	totals.autowrap_mode = TextServer.AUTOWRAP_WORD
	totals.custom_minimum_size = Vector2(300, 0)
	v.add_child(totals)
	_hud_aim = make_label("", UiTheme.font_px(UiTheme.CAPTION), INK)
	_hud_aim.name = "AimLine"
	_hud_aim.autowrap_mode = TextServer.AUTOWRAP_WORD
	_hud_aim.custom_minimum_size = Vector2(300, 0)
	v.add_child(_hud_aim)
	_hud_steps = make_label("", UiTheme.font_px(UiTheme.CAPTION), INK)
	_hud_steps.name = "StepList"
	v.add_child(_hud_steps)
	if held >= 0 and fs.C.card(s.deck.hand[held].k).target == TakeoverSession.T_DIR:
		var row := HBoxContainer.new()
		row.add_child(make_move_button(tr("SPIN +1"), "play:%d@+1" % held))
		row.add_child(make_move_button(tr("SPIN -1"), "play:%d@-1" % held))
		v.add_child(row)
	var commit := Button.new()
	commit.name = "Commit"
	commit.text = tr("COMMIT\nEND TURN [SPACE]")
	commit.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.TITLE))
	commit.position = Vector2(1080, 580)
	commit.custom_minimum_size = Vector2(180, 80)
	commit.disabled = s.outcome != ""
	commit.pressed.connect(func() -> void: intent.emit(TakeoverSession.MOVE_END))
	add_child(commit)
	_update_hud()


func _build_outcome(s: TakeoverState) -> void:
	var p := PanelContainer.new()
	p.name = "Outcome"
	p.position = CENTER - Vector2(150, 60)
	p.custom_minimum_size = Vector2(300, 120)
	add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(make_label(tr("FIGHT WON") if s.outcome == "won" else tr("FIGHT LOST"), UiTheme.font_px(UiTheme.HEADING),
		PENCIL_YELLOW if s.outcome == "won" else PENCIL_RED))
	v.add_child(make_move_button(tr("CONTINUE"), "continue"))


func _update_hud() -> void:
	if _hud_steps == null:
		return
	var s: TakeoverState = fs.s
	_hud_aim.text = ""
	_hud_steps.text = ""
	if held >= 0:
		var c: TakeoverCardState = s.deck.hand[held]
		var keys: String = tr("click a looped wedge or press its number again  [Esc] put it back")
		if hover >= 0:
			var w: Dictionary = fs.target_why(c, hover)
			if w.is_empty():
				var seq: PackedStringArray = []
				for j in fs.preview_targets(c, hover):
					seq.append("%s %d" % [s.segs[j].type, j])
				_hud_aim.text = tr("%s on %s") % [card_name(c.k), " > ".join(seq)] + "\n" + keys
			else:
				_hud_aim.text = BWords.why(w)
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
	_pencil.queue_redraw()
	_wheel.queue_redraw()


func _wheel_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		set_hover(wedge_at((e as InputEventMouseMotion).position))
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed:
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_drop()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			var i: int = wedge_at(mb.position)
			if i >= 0:
				click_wedge(i)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or fs == null:
		return
	if k.keycode >= KEY_1 and k.keycode <= KEY_9:
		press_card(k.keycode - KEY_1)
	elif k.keycode == KEY_SPACE:
		intent.emit(TakeoverSession.MOVE_END)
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


## Tab / Shift+Tab: the hover steps to the next / previous wedge the held program can target (any wedge when none is
## held), clockwise on screen from the current one. Handled before the GUI so focus navigation never takes it.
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
		var i: int = TakeoverState.wrap(k - fs.s.rot)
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
func slot_of(i: int) -> int:
	return TakeoverState.wrap(i + fs.s.rot)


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
	return TakeoverState.wrap(k - fs.s.rot)


func _wedge_poly(i: int, r0: float, r1: float) -> PackedVector2Array:
	var a: float = slot_angle(slot_of(i))
	var h: float = deg_to_rad(SLOT_DEG / 2.0 - 0.8)
	var pts := PackedVector2Array()
	for t in 7:
		pts.append(CENTER + Vector2.from_angle(a - h + 2.0 * h * t / 6.0) * r1)
	for t in 7:
		pts.append(CENTER + Vector2.from_angle(a + h - 2.0 * h * t / 6.0) * r0)
	return pts


func _draw_wheel() -> void:
	var s: TakeoverState = fs.s
	var font: Font = get_theme_default_font()
	_wheel.draw_circle(CENTER, R_OUT + 10, TEAL.darkened(0.5))
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		var col: Color = PUNK.darkened(0.15) if g.is_ours() else ENAMEL
		if TakeoverEffects.is_sealed(s, i):
			col = col.darkened(0.45)
		if i == hover:
			col = col.lightened(0.15)
		_wheel.draw_colored_polygon(_wedge_poly(i, R_IN, R_OUT), col)
		var mid: Vector2 = seg_point(i, (R_IN + R_OUT) / 2.0 + 30)
		_wheel.draw_string(font, mid + Vector2(-20, 4), str(g.hp), HORIZONTAL_ALIGNMENT_CENTER, 40, UiTheme.font_px(UiTheme.HEADING), INK)
		_wheel.draw_string(font, mid + Vector2(-40, 24), g.type, HORIZONTAL_ALIGNMENT_CENTER, 80, UiTheme.font_px(UiTheme.CAPTION), INK)
		if TakeoverEffects.is_sealed(s, i):
			_wheel.draw_string(font, mid + Vector2(-40, -26), tr("SEALED"), HORIZONTAL_ALIGNMENT_CENTER, 80, UiTheme.font_px(UiTheme.CAPTION), TEAL)
	_draw_walls(_wheel, s.walls, TEAL, false)
	_draw_walls(_wheel, s.pw, PUNK, false)
	for p in TakeoverRules.ptrs(s):
		var a: Vector2 = Vector2.from_angle(slot_angle(int(p)))
		var tip: Vector2 = CENTER + a * (R_OUT - 6)
		var base: Vector2 = CENTER + a * (R_OUT + 26)
		var n: Vector2 = a.orthogonal() * 14
		_wheel.draw_colored_polygon(PackedVector2Array([tip, base + n, base - n]), INK.darkened(0.3))
	_wheel.draw_circle(CENTER, R_IN - 6, Palette.NIGHT_STREET)
	var spin: int = TakeoverState.wrap(int((fc["state"] as TakeoverState).rot) - s.rot)
	spin = spin - TakeoverState.N if spin > TakeoverState.N / 2 else spin
	_wheel.draw_string(font, CENTER + Vector2(-60, -24), tr("CORP SPIN"), HORIZONTAL_ALIGNMENT_CENTER, 120, UiTheme.font_px(UiTheme.CAPTION), DIM)
	_wheel.draw_string(font, CENTER + Vector2(-60, 22), TextDb.signed(spin), HORIZONTAL_ALIGNMENT_CENTER, 120, UiTheme.font_px(UiTheme.DISPLAY),
		PENCIL_YELLOW)


## The angle (radians) of boundary `b` (between segment b and b + 1) on screen.
func boundary_angle(b: int) -> float:
	return slot_angle(slot_of(b)) + deg_to_rad(SLOT_DEG / 2.0)


## Wall bars on the boundaries `walls` (corp walls teal, yours punk; `ghost`: the forecast's new walls, pencil outline).
func _draw_walls(on: Control, walls: Array, col: Color, ghost: bool) -> void:
	for b in walls:
		var a: Vector2 = Vector2.from_angle(boundary_angle(int(b)))
		var p0: Vector2 = CENTER + a * (R_IN - 4)
		var p1: Vector2 = CENTER + a * (R_OUT + 8)
		if ghost:
			on.draw_dashed_line(p0, p1, col, 3.0, 8.0)
		else:
			on.draw_line(p0, p1, Palette.SHADOW, 12.0)
			on.draw_line(p0, p1, col, 7.0)


## Status stickers (yours punk, the corp's teal) with their values; virus counts (art seam: sticker set, A-120 4).
func _draw_stickers() -> void:
	var s: TakeoverState = fs.s
	var font: Font = get_theme_default_font()
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		var parts: PackedStringArray = []
		if g.virus > 0:
			parts.append(tr("VIRUS x%d") % g.virus)
		var keys: Array = g.st.keys()
		IdSort.sort_ids(keys)
		for k in keys:
			parts.append("%s %s" % [String(k).to_upper(), str(g.st[k])])
		if parts.is_empty():
			continue
		var p: Vector2 = seg_point(i, R_IN + 22)
		_stickers.draw_string(font, p + Vector2(-50, 0), " ".join(parts), HORIZONTAL_ALIGNMENT_CENTER, 100, UiTheme.font_px(UiTheme.CAPTION),
			PUNK.lightened(0.4) if g.is_ours() else TEAL.lightened(0.3))


## Grease pencil: forecast marks at rest, numbered hover arrows, legal loops and the WORM order while a program is
## held, the circle-and-slash on a wedge it cannot target.
func _draw_pencil() -> void:
	var s: TakeoverState = fs.s
	var t: TakeoverState = fc["state"]
	var font: Font = get_theme_default_font()
	if held < 0:
		for i in s.segs.size():
			var a: TakeoverSegmentState = s.segs[i]
			var b: TakeoverSegmentState = t.segs[i]
			var p: Vector2 = seg_point(i, R_OUT + 44)
			if a.is_ours() and not b.is_ours():
				_pencil_word(font, p, tr("LOST"), PENCIL_RED)
			elif not a.is_ours() and b.is_ours():
				_pencil_word(font, p, tr("TAKEN"), PENCIL_YELLOW)
			elif a.hp != b.hp:
				var good: bool = (b.hp < a.hp) != a.is_ours()
				_pencil_word(font, p, "> %d" % b.hp, PENCIL_YELLOW if good else PENCIL_RED)
		_draw_walls(_pencil, t.walls.filter(func(b: Variant) -> bool: return not s.walls.has(b)), PENCIL_YELLOW, true)
		if hover >= 0:
			var n: int = 0
			for e in fc["trace"]:
				if int(e["target"]) != hover:
					continue
				n += 1
				var to: Vector2 = seg_point(hover, (R_IN + R_OUT) / 2.0)
				var from: Vector2 = seg_point(int(e["src_seg"]), (R_IN + R_OUT) / 2.0) if int(e["src_seg"]) >= 0 else CENTER
				var kd: String = String(e["kind"])
				var bad: bool = kd == "health" or (kd == "flip" and int(e["amount"]) != 1) or ((kd == "damage") == s.segs[hover].is_ours())
				var col: Color = PENCIL_RED if bad else PENCIL_YELLOW
				_pencil.draw_line(from, to, col, 4.0)
				var mid: Vector2 = from.lerp(to, 0.5) + Vector2(0, -10 * n)
				_pencil.draw_circle(mid, 14, Palette.SHADOW)
				_pencil.draw_arc(mid, 14, 0, TAU, 20, col, 2.0)
				_pencil.draw_string(font, mid + Vector2(-14, 5), String(e["n"]), HORIZONTAL_ALIGNMENT_CENTER, 28, UiTheme.font_px(UiTheme.CAPTION), col)
		return
	var c: TakeoverCardState = s.deck.hand[held]
	for i in s.segs.size():
		if fs.can_target(c, i):
			_pencil.draw_arc(seg_point(i, (R_IN + R_OUT) / 2.0), 30, 0, TAU, 28, PENCIL_YELLOW, 3.0)
	if hover < 0:
		return
	var w: Dictionary = fs.target_why(c, hover)
	var hp: Vector2 = seg_point(hover, (R_IN + R_OUT) / 2.0)
	if not w.is_empty():
		_pencil.draw_arc(hp, 34, 0, TAU, 28, PENCIL_RED, 5.0)
		_pencil.draw_line(hp + Vector2(-24, 24), hp + Vector2(24, -24), PENCIL_RED, 5.0)
		return
	var prev: Vector2 = Vector2(LEFT_X + 320, 300)
	var k: int = 0
	for j in fs.preview_targets(c, hover):
		k += 1
		var q: Vector2 = seg_point(int(j), (R_IN + R_OUT) / 2.0)
		_pencil.draw_line(prev, q, PENCIL_YELLOW, 3.0)
		_pencil.draw_arc(q, 30, 0, TAU, 28, PENCIL_YELLOW, 5.0)
		_pencil.draw_string(font, q + Vector2(18, -18), str(k), HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.TITLE), PENCIL_YELLOW)
		prev = q


func _pencil_word(font: Font, p: Vector2, w: String, col: Color) -> void:
	_pencil.draw_string(font, p + Vector2(-50, 6), w, HORIZONTAL_ALIGNMENT_CENTER, 100, UiTheme.font_px(UiTheme.LABEL), col)
