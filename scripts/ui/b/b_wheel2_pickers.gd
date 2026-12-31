class_name BWheel2Pickers
extends PanelContainer
## PTT2 (wheel2): the two small picks the wheel2 stickers wait on, one panel for every screen that hosts them. SECOND HOLSTER: per
## operative whose wheel holds it, one button per payload of its deck (`holster:OPID:KEY`, the chosen one lit; the rules' refusal is
## the tooltip: BCampaignSession.holster_keys / holster_why). MENDER: while `c.mend_q` waits, one button per cracked /root wedge
## (`mend:W`; BCellDoctrine.mend_why is the refusal). A view: the moves go up as `intent`, nothing here changes state.

signal intent(move: String)

const PAD := 10
const BORDER := 3
const BG_A := 0.92
const HEAD_PX := 14
const BTN_PX := 12
const BTN_MIN := Vector2(64.0, 30.0)

var gs: BCampaignSession = null
## `holster` / `mender`: which picks this host shows (the netrun reward page has the MENDER pick only).
var show_holster: bool = true
var show_mender: bool = true
var buttons: Dictionary = {}


## The operatives whose wheel holds SECOND HOLSTER, in crew order.
static func holster_ops(c: BCampaignState) -> Array[BOperativeState]:
	var out: Array[BOperativeState] = []
	if c == null or c.w2 == 0:
		return out
	for o in c.crew:
		var op: BOperativeState = o
		if TalentWheel2.is_w2(op.wheel) and (op.wheel["seg"] as Array).has(TalentWheel2.HOLSTER):
			out.append(op)
	return out


## True when this panel has something to show (nothing waiting: the host adds nothing).
static func needed(g: BCampaignSession, with_holster: bool = true, with_mender: bool = true) -> bool:
	if g == null or g.c == null or g.c.w2 == 0:
		return false
	return (with_holster and not holster_ops(g.c).is_empty()) or (with_mender and g.c.mend_q > 0 and not g.c.root_dmg.is_empty())


## The payload in `op`'s second holster: the picked one, else the fight's default, the first by id.
static func holster_of(g: BCampaignSession, op: BOperativeState) -> String:
	var keys := g.holster_keys(op)
	return op.holster if op.holster != "" or keys.is_empty() else String(keys[0])


## The four-wedge card in `op`'s second holster: the picked one, else the family's signature.
static func fw_holster_of(g: BCampaignSession, op: BOperativeState) -> String:
	if op.fw_holster != "":
		return op.fw_holster
	var lo: Dictionary = FwStreetAdapter.loadout(op, PackedStringArray(), 0, FwSeamConfigData.shipped(), FwContent.shared(), FwCampaignMapData.shipped(), g.c.seed)
	var fd: FwFamilyData = FwSeamConfigData.shipped().family(String(lo["family"]))
	return fd.signature if fd != null else ""


## What a card of the four-wedge fight is called.
static func fw_card_name(key: String) -> String:
	var cd := FwContent.shared().cards.get(key) as FwCardData
	return cd.display_name if cd != null and cd.display_name != "" else key


func _init() -> void:
	name = "Wheel2Pickers"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Palette.TOON_INK, BG_A)
	sb.border_color = Palette.CELL_ACID
	sb.set_border_width_all(BORDER)
	sb.set_content_margin_all(PAD)
	add_theme_stylebox_override(&"panel", sb)


## Call Down: builds the panel for session `p_gs`.
func setup(p_gs: BCampaignSession, with_holster: bool = true, with_mender: bool = true) -> BWheel2Pickers:
	gs = p_gs
	show_holster = with_holster
	show_mender = with_mender
	var v := VBoxContainer.new()
	v.name = "Picks"
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	if show_holster:
		for op in holster_ops(gs.c):
			if gs.netrun_fight == FwSeamConfigData.FIGHT_FOUR_WEDGE:
				_fw_holster_row(v, op)
			_holster_row(v, op)
	if show_mender and gs.c.mend_q > 0 and not gs.c.root_dmg.is_empty():
		_mender_row(v)
	return self


func _head(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", Palette.display())
	l.add_theme_font_size_override(&"font_size", HEAD_PX)
	l.add_theme_color_override(&"font_color", Palette.CELL_ACID)
	return l


func _btn(text: String, move: String, why: String, on: bool) -> Button:
	var b := Button.new()
	b.name = "Move_" + move.replace(":", "_")
	b.text = text
	b.toggle_mode = true
	b.button_pressed = on
	b.disabled = why != "" and not on
	b.custom_minimum_size = BTN_MIN
	b.add_theme_font_size_override(&"font_size", BTN_PX)
	b.add_theme_color_override(&"font_color", Palette.TOON_INK)
	b.add_theme_color_override(&"font_pressed_color", Palette.TOON_INK)
	b.add_theme_color_override(&"font_disabled_color", Color(Palette.TOON_INK, 0.55))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.CELL_PINK if on else Palette.PAPER
	sb.border_color = Palette.TOON_INK
	sb.set_border_width_all(2)
	for st in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		b.add_theme_stylebox_override(st, sb)
	b.set_meta("move", move)
	if why != "":
		UiTip.note(b, why)
	b.pressed.connect(func() -> void:
		if why == "":
			intent.emit(move))
	buttons[move] = b
	return b


func _holster_row(v: VBoxContainer, op: BOperativeState) -> void:
	v.add_child(_head("%s: %s" % [op.cs.to_upper(), tr("SECOND HOLSTER, PICK A PAYLOAD")]))
	var row := HFlowContainer.new()
	row.name = "Holster_%d" % op.id
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 4)
	v.add_child(row)
	var cur: String = holster_of(gs, op)
	for key in gs.holster_keys(op):
		var mv: String = "%s:%d:%s" % [BCampaignSession.HOLSTER_MOVE, op.id, String(key)]
		var d: BCardData = gs.K.card(String(key))
		row.add_child(_btn(TextDb.t(d, "display_name") if d != null else String(key), mv, gs.holster_why("%d:%s" % [op.id, String(key)]), String(key) == cur))


## FWB14 (G4): the four-wedge SECOND HOLSTER: one button per card of the operative's fight deck (`fwholster:OPID:KEY`), the picked one lit
## (the family signature card until one is picked). Shown while the netrun fight is four-wedge; the pick stays until changed.
func _fw_holster_row(v: VBoxContainer, op: BOperativeState) -> void:
	v.add_child(_head("%s: %s" % [op.cs.to_upper(), tr("SECOND HOLSTER, PICK THE CARD THAT STARTS IN YOUR HAND")]))
	var row := HFlowContainer.new()
	row.name = "FwHolster_%d" % op.id
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 4)
	v.add_child(row)
	var cur: String = fw_holster_of(gs, op)
	for key in gs.fw_holster_keys(op):
		var mv: String = "%s:%d:%s" % [BCampaignSession.FW_HOLSTER_MOVE, op.id, String(key)]
		row.add_child(_btn(fw_card_name(String(key)), mv, gs.fw_holster_why("%d:%s" % [op.id, String(key)]), String(key) == cur))


func _mender_row(v: VBoxContainer) -> void:
	v.add_child(_head(tr("MENDER: MEND A CRACKED /ROOT WEDGE (%d WAITING)") % gs.c.mend_q))
	var row := HFlowContainer.new()
	row.name = "Mender"
	row.add_theme_constant_override("h_separation", 4)
	v.add_child(row)
	for w in gs.c.root_dmg:
		row.add_child(_btn("/ROOT %d" % int(w), "%s:%d" % [BCampaignSession.MEND_MOVE, int(w)], gs.cell.mend_why(str(int(w))), false))
