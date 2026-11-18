class_name BRaidRoster
extends Control
## SC5c: the crew as a row of polaroids (designer B5 hybrid, top left under the HUD tapes): the operative's bust, the callsign
## on the lip, a class badge on the top left corner, a state chip on the photo (PINNED / BACKUP / AT HQ / DEFENDS / FELL
## BACK / OFF, from RaidCrewStates), up to MAX_TAGS weapon stickers on the top right corner, and a yellow outline round the
## holder while their weapon is held. OFF is a desaturated photo struck by one red pencil line. Tilts are fixed per place.
## Screen-anchored HUD; reads the raid look's roster entries (RaidLookMarks.roster) and states; never changes state.

const NODE_NAME := "Roster"
## The polaroid at the 1920 reference (px): card, photo window, side margin, chip height, badge, weapon sticker.
const CARD := Vector2(122, 150)
const PHOTO := Vector2(106, 100)
const MARGIN := 7.0
const CHIP_H := 24.0
const BADGE := 32.0
const TAG := Vector2(72, 32)
const TAG_STEP := 12.0
const TILT_DEG := 2.5
const PITCH := 136.0
const LEFT := 92.0
const CENTER_Y := 244.0
const NAME_PX := 23
const CHIP_PX := 22
const MAX_TAGS := 2
const CREAM := Palette.PAPER
const OFF_GREY := 0.1
const HOLDER_PX := 4.0

var look: RaidLook = RaidLook.shared()
var rk: RaidContent = null
## The scale of the 1920 reference to this view's width.
var u: float = 1.0


## The chip word of a RaidCrewStates id (the names pass: PINNED, BACKUP; "" = no chip).
static func state_word(st: String) -> String:
	match st:
		RaidCrewStates.HERE:
			return TranslationServer.translate("PINNED")
		RaidCrewStates.HELPS:
			return TranslationServer.translate("BACKUP")
		RaidCrewStates.AT_HQ:
			return TranslationServer.translate("AT HQ")
		RaidCrewStates.DEFENDS:
			return TranslationServer.translate("DEFENDS")
		RaidCrewStates.FELL_BACK:
			return TranslationServer.translate("FELL BACK")
		RaidCrewStates.OFF:
			return TranslationServer.translate("OFF")
	return ""


func _px(base: float) -> int:
	return maxi(9, roundi(base * u))


## Lays the polaroids: `roster` = RaidLookMarks.roster entries, `states` = crew id -> RaidCrewStates id, `holder` = the crew
## id whose weapon is held (-1 = none).
func show_roster(roster: Array[Dictionary], states: Dictionary, holder: int, p_u: float) -> void:
	u = p_u
	for ch in get_children():
		ch.queue_free()
	var n: int = roster.size()
	for i in n:
		add_child(_polaroid(i, roster[i], String(states.get(int(roster[i]["id"]), "")), int(roster[i]["id"]) == holder))
	custom_minimum_size = Vector2(LEFT + PITCH * n, CENTER_Y + CARD.y) * u
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _polaroid(i: int, e: Dictionary, st: String, holder: bool) -> Control:
	var card := Panel.new()
	card.name = "Polaroid_%d" % int(e["id"])
	card.size = CARD * u
	card.position = Vector2(LEFT + PITCH * i, CENTER_Y) * u - card.size * 0.5
	card.pivot_offset = card.size * 0.5
	card.rotation = deg_to_rad(TILT_DEG * (1.0 if i % 2 == 0 else -1.0))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.tooltip_text = "%s  %s" % [String(e["cs"]), state_word(st)] if st != "" else String(e["cs"])
	var sb: StyleBoxFlat = BRewardLook.box(CREAM, Palette.INK, 1.0, 2)
	sb.shadow_color = BRewardLook.SHADOW
	sb.shadow_size = maxi(2, roundi(4.0 * u))
	sb.shadow_offset = BRewardLook.SHADOW_OFFSET * u * 0.5
	if holder:
		sb.border_color = Palette.NOTE_YELLOW
		sb.set_border_width_all(maxi(2, roundi(HOLDER_PX * u)))
	card.add_theme_stylebox_override("panel", sb)
	var photo: Control = BHqLook.bust(String(e["cls"]), String(e["cs"]), PHOTO * u)
	photo.position = Vector2(MARGIN * u, MARGIN * u)
	if st == RaidCrewStates.OFF:
		photo.modulate = Color(OFF_GREY + 0.45, OFF_GREY + 0.45, OFF_GREY + 0.45)
	card.add_child(photo)
	if st == RaidCrewStates.OFF:
		var strike := ColorRect.new()
		strike.color = Palette.PENCIL_THREAT
		strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var strike_len: float = PHOTO.length() * u
		strike.size = Vector2(strike_len, maxf(2.0, 2.0 * u))
		strike.pivot_offset = strike.size * 0.5
		strike.position = photo.position + PHOTO * u * 0.5 - strike.size * 0.5
		strike.rotation = atan2(PHOTO.y, PHOTO.x)
		card.add_child(strike)
	var nm := BRewardLook.text(String(e["cs"]), Palette.pencil(), _px(NAME_PX), Palette.INK)
	nm.position = Vector2(MARGIN * u, (MARGIN + PHOTO.y) * u + 1.0)
	nm.size = Vector2((CARD.x - MARGIN * 2.0) * u, (CARD.y - MARGIN - PHOTO.y) * u - 2.0)
	nm.clip_text = true
	card.add_child(nm)
	if st != "":
		var chip: PanelContainer = BRewardLook.tag_box(state_word(st), Palette.display(), _px(CHIP_PX),
			look.crew_state_inks.get(st, Palette.INK), look.crew_state_fills.get(st, Palette.TEXT_LO))
		chip.name = "StateChip"
		chip.add_theme_stylebox_override("panel", _chip_box(look.crew_state_fills.get(st, Palette.TEXT_LO)))
		card.add_child(chip)
		chip.reset_size()
		chip.position = photo.position + PHOTO * u - chip.size - Vector2(2.0, 2.0)
	var badge: Control = BHqLook.class_badge(String(e["cls"]), BADGE * u)
	badge.position = Vector2(-BADGE * u * 0.35, -BADGE * u * 0.35)
	card.add_child(badge)
	var gear: Array = e.get("weapons", [])
	for t in mini(MAX_TAGS, gear.size()):
		card.add_child(_tag(gear[t] as Dictionary, t))
	return card


func _chip_box(fill: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = BRewardLook.box(fill, Palette.INK, 1.0, 2)
	sb.content_margin_left = 6.0 * u
	sb.content_margin_right = 6.0 * u
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	return sb


## A small vinyl weapon sticker pinned to the top right corner, tilted.
func _tag(w: Dictionary, t: int) -> Control:
	var pn := PanelContainer.new()
	pn.name = "WeaponTag"
	pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pn.size = TAG * u
	pn.custom_minimum_size = TAG * u
	pn.pivot_offset = pn.size * 0.5
	pn.rotation = deg_to_rad(8.0)
	pn.position = Vector2((CARD.x - TAG.x * 0.55) * u, (-TAG.y * 0.4 + TAG_STEP * t) * u)
	pn.add_theme_stylebox_override("panel", BRewardLook.box(BRewardLook.BODY, BRewardLook.DIE_CUT, 2.0, 3))
	var key: String = String(w.get("key", ""))
	if rk != null and key != "":
		var ic: Control = BHqLook.icon(rk, key, false, Vector2(TAG.x * 0.55, TAG.y * 0.7) * u, Palette.PAPER)
		pn.add_child(ic)
	return pn
