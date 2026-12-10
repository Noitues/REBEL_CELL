class_name NotebookChip
extends Control
## Reward A2: an implant on the notebook's implant tab / page (concept alt_A2_implants: CAPACITOR, GYRO STABILIZER as
## large chips): the firmware die (MainframeArt `chip_part`, the shop's implant die) with the implant's initial on its
## face (BShopLook.draw_die: no Campaign B implant pictograms exist yet), its rarity on a small kraft tag beside it in
## the rarity's ink, and its name in marker caps under it. `lifted`: the die lights and rises with a grey pen ring left
## where it sat (the page's one acid halo frames it: AcidHalo, placed by the layout). Look: NotebookLook. View only.

const RING_GROW := 1.18
const LIFT_PX := 5.0
const NAME_GAP := 4.0
## paint(): the die's paper shadow (offset, size and rounding as shares of the die) and the rarity tick's span.
const SHADOW_OFFSET := Vector2(0.1, 0.12)
const SHADOW_SHARE := Vector2(0.84, 0.84)
const SHADOW_ROUND := 0.22
const TICK_FROM := 0.22
const TICK_TO := 0.78

var look: NotebookLook = NotebookLook.shared()
var implant_name: String = ""
var perk_id: String = ""   ## FWB31: the implant's perk-art key (PerkArt); "" keeps the letter die
var rarity: String = ""
var lifted: bool = false:
	set(v):
		lifted = v
		queue_redraw()


func _init(p_name: String = "", p_rarity: String = "") -> void:
	implant_name = p_name
	rarity = p_rarity
	name = "NotebookChip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = Palette.hand()
	var nw: float = f.get_string_size(implant_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, look.label_px + 4).x
	size = Vector2(maxf(look.chip_px * 1.6, nw), look.chip_px + NAME_GAP + f.get_height(look.label_px + 4))
	custom_minimum_size = size


## The die's rect (local px).
func die_rect() -> Rect2:
	return Rect2(Vector2((size.x - look.chip_px) * 0.5, LIFT_PX), Vector2.ONE * look.chip_px)


func _draw() -> void:
	var L := look
	var d: Rect2 = die_rect()
	if lifted:
		# where it sat: a grey felt-tip ring on the page
		NotebookInk.circle(self, d.get_center(), d.size * 0.5 * RING_GROW, L.grey_pen, L.mark_px * 0.7, 1.0, absi(implant_name.hash()) % 1000, L)
		d.position.y -= LIFT_PX
	if perk_id == "" or not PerkArt.draw(self, perk_id, d):
		BShopLook.draw_die(self, d, implant_name.substr(0, 1).to_upper(), lifted, Palette.NO_TINT)
	# the rarity tag (kraft, tilted) at the die's right shoulder
	if rarity != "":
		var f: Font = Palette.hand()
		var word: String = rarity.to_lower()
		var tw: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, L.chip_tag_px).x
		var at := Vector2(d.end.x - tw * 0.3, d.position.y + d.size.y * 0.55)
		draw_set_transform(at, deg_to_rad(L.chip_tag_tilt), Vector2.ONE)
		draw_rect(Rect2(Vector2(-3, -L.chip_tag_px), Vector2(tw + 6, L.chip_tag_px + 5)), L.kraft_light)
		draw_string(f, Vector2(0, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, L.chip_tag_px, L.rarity_ink(rarity))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var nf: Font = Palette.hand()
	var nm: String = implant_name.to_upper()
	var nw: float = nf.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, L.label_px + 4).x
	draw_string(nf, Vector2((size.x - nw) * 0.5, d.end.y + LIFT_PX + NAME_GAP + nf.get_ascent(L.label_px + 4)), nm,
		HORIZONTAL_ALIGNMENT_LEFT, -1, L.label_px + 4, L.pen)


## SC5b's chip painter (the page's implant chips, the fore-edge tab's and the terminal's): the firmware die in `r` with
## the implant's `letter`, lit when `lit`, on a soft paper shadow, and a short felt-tip tick in the rarity's ink under it
## (the rarity word itself is the layout's). Stands in for BRewardLook.draw_chip on the notebook.
## FWB31: `perk_id` (a content id or a perks_v24 key) swaps the letter die for the perk's chip-die sticker (PerkArt) when it has one.
static func paint(ci: CanvasItem, r: Rect2, letter: String, rarity: String, lit: bool, perk_id: String = "") -> void:
	var L: NotebookLook = NotebookLook.shared()
	var sb := StyleBoxFlat.new()
	sb.bg_color = L.chip_shadow
	sb.set_corner_radius_all(roundi(r.size.x * SHADOW_ROUND))
	ci.draw_style_box(sb, Rect2(r.position + r.size * SHADOW_OFFSET, r.size * SHADOW_SHARE))
	if perk_id == "" or not PerkArt.draw(ci, perk_id, r):
		BShopLook.draw_die(ci, r, letter, lit, Palette.NO_TINT)
	var y: float = r.end.y + L.mark_px * 2.0
	NotebookInk.stroke(ci, Vector2(r.position.x + r.size.x * TICK_FROM, y), Vector2(r.position.x + r.size.x * TICK_TO, y),
		L.rarity_ink(rarity), L.mark_px, absi(letter.hash() + rarity.hash()) % 1000, L)
