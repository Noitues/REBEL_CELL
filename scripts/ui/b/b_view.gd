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
	b.pressed.connect(func() -> void: intent.emit(move))
	box.add_child(b)
	if why != "":
		box.add_child(make_label(why, UiTheme.font_px(UiTheme.CAPTION), PENCIL_RED))
	return box


## Removes every child built by `_rebuild` under `holder`.
static func clear(holder: Node) -> void:
	for ch in holder.get_children():
		holder.remove_child(ch)
		ch.queue_free()


## The display name of a Campaign B card key (content text through TextDb).
func card_name(k: String) -> String:
	var d: BCardData = gs.K.card(k) if gs != null else null
	return TextDb.t(d, "display_name") if d != null else k


## The display name of an implant id.
func implant_name(k: String) -> String:
	var d: Resource = gs.K.implants.get(k, null) if gs != null else null
	return TextDb.t(d, "display_name") if d != null else k
