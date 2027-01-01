class_name UiTip
extends RefCounted
## Tooltips (H20): Godot's tooltip is a TooltipPanel popup parented to the hovered
## control, so it takes the screen's theme (UiTheme: terminal glass, pink edge, scaled
## mono text). Its label never wraps, so long descriptions are broken into lines here
## before they are set. `make` builds the same look for kit controls that draw their own
## tooltip (_make_custom_tooltip). UI helper only; no game state.

## Characters per tooltip line at text scale 1.0 (fewer at larger text).
const COLUMNS := 56


## PRT1 (designer 2026-11-24 4A): the game shows no hover tooltips. A control's one-line note (what a tooltip used to say) is
## kept as metadata for the playtest bridge and the tests; nothing draws it. The rule text lives on the page / post-it.
const NOTE_META := &"note"


## Keeps `text` as `c`'s note (never a hover popup); an empty text clears it.
static func note(c: Control, text: String) -> void:
	if c == null:
		return
	if text == "":
		c.remove_meta(NOTE_META)
	else:
		c.set_meta(NOTE_META, text)


## The note kept on `c` ("" when none).
static func noted(c: Control) -> String:
	return String(c.get_meta(NOTE_META, "")) if c != null else ""


## `text` with line breaks so no line runs past COLUMNS / text scale characters. Existing
## line breaks are kept.
static func fold(text: String) -> String:
	return fold_to(text, maxi(24, roundi(COLUMNS / maxf(1.0, Settings.text_scale))))


## `text` folded to at most `cols` characters a line (a longer word stays whole); existing
## line breaks are kept (ANIM-R2: FocusTip folds a tip narrower when it covers something).
static func fold_to(text: String, cols: int) -> String:
	if text == "":
		return ""
	var out := PackedStringArray()
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" ", false):
			if line != "" and line.length() + 1 + word.length() > cols:
				out.append(line)
				line = word
			else:
				line = word if line == "" else line + " " + word
		out.append(line)
	return "\n".join(out)


## A tooltip body: an optional terminal header (the title in mono caps over a cyan rule,
## ART-2 2D, ART_BIBLE v2 §4.13), then the wrapped text in the body face (Plex), in the
## theme's tooltip size (the popup around it is the theme's TooltipPanel).
static func make(text: String, title: String = "") -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	if title != "":
		var head := Label.new()
		head.name = "TipHeader"
		head.theme_type_variation = &"TooltipLabel"
		head.text = "> " + title.to_upper()
		head.add_theme_font_override("font", HudSkin.mono())
		head.add_theme_color_override("font_color", HudSkin.TERMINAL_HI)
		box.add_child(head)
		var rule := ColorRect.new()
		rule.color = PaletteSkins.chrome(HudSkin.TERMINAL_EDGE)
		rule.custom_minimum_size = Vector2(0, 1)
		box.add_child(rule)
	var body := Label.new()
	body.theme_type_variation = &"TooltipLabel"
	body.text = fold(text)
	body.add_theme_font_override("font", HudSkin.body())
	box.add_child(body)
	return box

