class_name BView
extends Control
## Base of the Campaign B screens (S8a). A view reads the session and emits `intent(move)` upward (Signal Up); the
## game root (BGame) applies the move to the session and calls `refresh` (Call Down). A view never changes state.
## Placeholder look: art owns the final look (ART_CANDIDATES; S9), the seams are named per screen.

## A move id of the session's vocabulary (BCampaignSession.move).
signal intent(move: String)

## Placeholder palette of the S8a screens (art replaces it; the screens read only these names).
const INK := Palette.TEXT_HI
const DIM := Palette.TEXT_LO
const PUNK := Palette.CELL_PINK
const ENAMEL := Palette.DESK_METAL
const TEAL := Palette.TERMINAL_TEXT
const PENCIL_YELLOW := Palette.PENCIL_PLAN
const PENCIL_RED := Palette.PENCIL_THREAT
const PANEL := Palette.DESK_DARK

var gs: BCampaignSession = null


## PERF2: the lots a campaign view's city dresses in full (CityView3D.detail_rect): the site network's box grown by the city
## config's margin; the whole city (empty rect) with the zone off or no city map.
static func detail_rect_of(p_gs: BCampaignSession) -> Rect2i:
	var cfg: CityConfig = CityView3D.CONFIG
	if p_gs == null or p_gs.city == null or not cfg.detail_zone_on:
		return Rect2i()
	var box: Rect2i = p_gs.city.network_box()
	return Rect2i() if box.size == Vector2i.ZERO else box.grow(cfg.detail_margin_lots)


## Re-reads the session and redraws (BGame calls it after every applied move).
func refresh(p_gs: BCampaignSession) -> void:
	gs = p_gs
	_rebuild()
	queue_redraw()


## Builds the controls from the session (each screen overrides it).
func _rebuild() -> void:
	pass


## A plain label (placeholder kit).
func make_label(text: String, size: int = 16, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A button that emits `move` (its text already translated), disabled with the refusal shown red when `why` is set.
func make_move_button(text: String, move: String, why: String = "") -> Control:
	var box := VBoxContainer.new()
	var b := Button.new()
	b.text = text
	b.name = "Move_" + move.replace(":", "_").replace("@", "_")
	b.set_meta("move", move)
	b.disabled = why != ""
	GlassPanel.style_chip(b)  # CO1: a move button is a glass chip, never the stock Godot button
	b.pressed.connect(func() -> void: intent.emit(move))
	box.add_child(b)
	if why != "":
		box.add_child(make_label(why, UiTheme.font_px(UiTheme.CAPTION), PENCIL_RED))
	return box


## Nodes taken off a screen since the last move, freed at the next one (see `bury`).
static var _graveyard: Array[Node] = []
## No press sends more moves than this. Its button is in its signal until the last one is through.
const MOVES_OF_A_PRESS := 4
static var _moves := 0


## Takes `n` off its parent and frees it at the next applied move (BGame calls `free_buried` first thing): a rebuild runs
## inside the signal of a control it removes (a pressed button, a clicked wheel), which cannot be freed while it emits;
## a queue_free waits for the frame end, and a run of moves without a frame (the flow tests, a replayed save) piled
## thousands of such nodes up (S8a2 orphans).
static func bury(n: Node) -> void:
	if n == null:
		return
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	n.set_meta(&"buried", Vector2i(Engine.get_process_frames(), _moves))
	_graveyard.append(n)


## Frees what the earlier moves buried (their signals have returned by now). Only BGame calls it, before a move.
## `done`: not what this very press may have buried. It may send two moves (CONTINUE with cards and implant both skipped): its button is still in its signal.
static func free_buried(done: bool = false) -> void:
	_moves += 1
	var dead: Array[Node] = _graveyard
	_graveyard = []
	for n in dead:
		if done and is_instance_valid(n):
			var at: Vector2i = n.get_meta(&"buried")
			if at.x == Engine.get_process_frames() and _moves - at.y <= MOVES_OF_A_PRESS:
				_graveyard.append(n)
				continue
		if is_instance_valid(n) and not n.is_queued_for_deletion() and n.get_parent() == null:
			n.free()


## The game goes: what is still buried goes at the end of the frame, since a press may be what ends it.
static func leave_buried() -> void:
	for n in _graveyard:
		if is_instance_valid(n) and n.get_parent() == null:
			n.queue_free()
	_graveyard = []


## Removes every child built by `_rebuild` under `holder` (freed at the next move, `bury`).
static func clear(holder: Node) -> void:
	for ch in holder.get_children():
		bury(ch)


## The display name of a Campaign B card key (content text through TextDb).
func card_name(k: String) -> String:
	var d: BCardData = gs.K.card(k) if gs != null else null
	return TextDb.t(d, "display_name") if d != null else k


## The display name of an implant id.
func implant_name(k: String) -> String:
	var d: Resource = gs.K.implants.get(k, null) if gs != null else null
	return TextDb.t(d, "display_name") if d != null else k
