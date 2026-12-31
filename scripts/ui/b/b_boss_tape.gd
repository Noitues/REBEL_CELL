class_name BBossTape
extends Control
## BOSSUI1: the tape label on a tier 3 site of the campaign map: the short name of the boss ability the site switches off (the abilities
## have no pictogram, so the name is the label). Struck through when the site is held (the ability is off). A view: it draws what it
## is given and changes nothing. `pairs()` is the rules' site -> ability table the map and the boss screen both read.

const TILT := -0.05
const PAD := Vector2(5.0, 2.0)
const PX := UiTheme.CAPTION

var site: String = ""
var words: String = ""
var off: bool = false


## The rules' site -> ability pairs: [{site, id, name}] in the table's order (TakeoverBoss1.abilities_of via the content).
static func pairs(C: TakeoverContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a in C.boss1_abilities:
		out.append({"site": String(a["site"]), "id": String(a["id"]), "name": ContentText.ui_text("B_B1_" + String(a["id"]))})
	return out


## The pairs to show on the map for campaign sites `sites`: only while the campaign's HQ boss is the AUTOCLAVE; `off` = that site is held.
static func tapes(sites: Array[Dictionary], campaign_seed: int, C: TakeoverContent, top_tier: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var spec: Dictionary = TakeoverBoss1.hq_spec(sites, campaign_seed, C, top_tier)
	if spec.is_empty():
		return out
	var held: Array = spec["held"]
	for p in pairs(C):
		var q: Dictionary = p.duplicate()
		q["off"] = held.has(String(p["site"]))
		out.append(q)
	return out


## Call Down: sets the tape's words and struck state.
func setup(p_site: String, p_words: String, p_off: bool) -> BBossTape:
	site = p_site
	words = p_words
	off = p_off
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "BossTape_" + p_site
	var f: Font = Palette.mono()
	var px: int = UiTheme.font_px(PX)
	custom_minimum_size = f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px) + PAD * 2.0
	size = custom_minimum_size
	pivot_offset = size * 0.5
	rotation = TILT
	queue_redraw()
	return self


func _draw() -> void:
	var f: Font = Palette.mono()
	var px: int = UiTheme.font_px(PX)
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(Palette.PAPER, 0.85 if off else 0.95))
	draw_rect(r, Palette.INK, false, 1.0)
	var col: Color = Color(Palette.INK, 0.8) if off else Palette.INK
	draw_string(f, Vector2(PAD.x, PAD.y + f.get_ascent(px)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	if off:
		var y: float = size.y * 0.5
		draw_line(Vector2(2.0, y), Vector2(size.x - 2.0, y), Palette.INK, 2.0)
