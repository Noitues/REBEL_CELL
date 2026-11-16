class_name BEndScreen
extends Control
## Campaign B end screen (slice S8b; ART_CANDIDATES 3.8: D1, the corp file-folder memo, ART CALL 47), a placeholder
## folder: won or lost (and how), the campaign facts (seed, moves, the session log in numbers, the sites claimed, HQ
## integrity, the raids by outcome, the operatives lost, the crew left) and a new campaign with a seed. Read only:
## it emits `new_campaign(seed)` or `closed()` (back to the menu). Contract: docs/handoff/STATE_screens_s8b.md.

## Start a new campaign from this seed (the same seed = a seeded restart of the whole campaign).
signal new_campaign(seed: int)
## Back to the main menu.
signal closed()
## Unused here (the end screen has no campaign move); kept so every S8b screen has the same signal contract.
@warning_ignore("unused_signal")
signal intent(move: String)

const SEED_MAX := 999999999
const FOLDER_W := 760.0

var gs: BCampaignSession = null
var seed_box: SpinBox = null
var buttons: Dictionary = {}
## The facts the folder shows, as [caption, value] rows (the flow test reads them).
var facts: Array = []


## Call Down: the finished campaign (screen "end").
func setup(session: BCampaignSession) -> void:
	gs = session
	refresh()


func _ready() -> void:
	theme = UiTheme.build(1.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if gs != null:
		refresh()


## The headline: won, or lost and how (end_kind: boss = the HQ assault failed, cell = no runner left, hq = HQ fell).
func headline() -> String:
	var c: BCampaignState = gs.c
	if c.result == "won":
		return tr("CASE CLOSED: THE CORP HQ FELL TO THE CELL")
	match c.end_kind:
		"boss":
			return tr("CASE OPEN: THE ASSAULT ON THE CORP HQ FAILED")
		"cell":
			return tr("CASE CLOSED: EVERY RUNNER OF THE CELL IS GONE")
		"hq":
			return tr("CASE CLOSED: THE CELL'S HQ WAS OVERRUN")
	return tr("THE CAMPAIGN IS NOT OVER") if c.screen != BCampaignState.SCREEN_END else tr("CASE CLOSED")


## The campaign facts (session log summary, sites, HQ integrity, raids, operatives lost), read from the session.
func campaign_facts() -> Array:
	var c: BCampaignState = gs.c
	var refused: int = 0
	var restarts: int = 0
	for e in gs.log:
		if e.has("n") and not bool(e.get("ok", true)):
			refused += 1
		if String(e.get("k", "")) == "restart":
			restarts += 1
	var claimed: PackedStringArray = PackedStringArray()
	var total: int = 0
	for s in c.sites:
		if String(s["id"]) == BCampaignState.HQ:
			continue
		total += 1
		if String(s["state"]) == "claimed":
			claimed.append(String(s["name"]))
	var grades: Dictionary = {}
	var hq_dmg: int = 0
	for a in c.raids:
		grades[String(a["grade"])] = int(grades.get(String(a["grade"]), 0)) + 1
		hq_dmg += int(a.get("hqDmg", 0))
	var gk: Array = grades.keys()
	IdSort.sort_ids(gk)
	var gl: PackedStringArray = PackedStringArray()
	for k in gk:
		gl.append("%s %d" % [k, int(grades[k])])
	var crew: PackedStringArray = PackedStringArray()
	for o in c.crew:
		crew.append(o.cs)
	var none: String = tr("none")
	return [[tr("Seed"), str(c.seed)], [tr("Corp"), c.corp], [tr("Moves"), str(c.moves)],
		[tr("Refused moves"), str(refused)], [tr("Restarts"), str(restarts)], [tr("Fights"), str(c.fights.size())],
		[tr("Sites claimed"), "%d / %d" % [claimed.size(), total]], [tr("Claimed"), ", ".join(claimed) if not claimed.is_empty() else none],
		[tr("Hacks"), "%d" % c.hacks.size()], [tr("HQ integrity"), "%d / %d" % [c.hq_hp, c.hq_max]],
		[tr("Raids"), "%d  (%s)" % [c.raids.size(), ", ".join(gl) if not gl.is_empty() else none]], [tr("HQ damage from raids"), str(hq_dmg)],
		[tr("Heat at the end"), str(c.heat)], [tr("Operatives lost"), ", ".join(c.lost_ops) if not c.lost_ops.is_empty() else none],
		[tr("Crew at the end"), ", ".join(crew) if not crew.is_empty() else none]]


## Rebuilds the folder from the session.
func refresh() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	buttons.clear()
	if gs == null:
		return
	facts = campaign_facts()
	var bg := ColorRect.new()
	bg.color = Palette.DESK_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var folder := PanelContainer.new()
	folder.custom_minimum_size.x = FOLDER_W
	folder.add_theme_stylebox_override("panel", UiTheme.box(Palette.PAPER_ALT, Palette.INK, 2, UiTheme.SP_L, UiTheme.SP_M))
	center.add_child(folder)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_XS)
	folder.add_child(v)
	var tab := Label.new()
	tab.text = tr("CORP FILE  //  REBEL_CELL  //  [ART: D1 FILE-FOLDER MEMO]")
	tab.add_theme_color_override("font_color", Palette.INK)
	tab.add_theme_font_size_override("font_size", UiTheme.CAPTION)
	v.add_child(tab)
	var stamp := Label.new()
	stamp.text = headline()
	stamp.autowrap_mode = TextServer.AUTOWRAP_WORD
	stamp.add_theme_font_size_override("font_size", UiTheme.TITLE)
	stamp.add_theme_color_override("font_color", Palette.CORP_REBEL_CELL if gs.c.result != "won" else Palette.INK)
	v.add_child(stamp)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiTheme.SP_M)
	v.add_child(grid)
	for row in facts:
		for i in 2:
			var l := Label.new()
			l.text = String(row[i])
			l.add_theme_color_override("font_color", Palette.INK)
			if i == 1:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD
				l.custom_minimum_size.x = FOLDER_W * 0.6
			grid.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	v.add_child(h)
	var sl := Label.new()
	sl.text = tr("Seed")
	sl.add_theme_color_override("font_color", Palette.INK)
	h.add_child(sl)
	seed_box = SpinBox.new()
	seed_box.min_value = 1
	seed_box.max_value = SEED_MAX
	seed_box.value = gs.c.seed + 1
	h.add_child(seed_box)
	_button(h, "new", tr("NEW CAMPAIGN"), func() -> void: new_campaign.emit(int(seed_box.value)))
	_button(h, "replay", tr("SAME SEED AGAIN"), func() -> void: new_campaign.emit(gs.c.seed))
	_button(h, "close", tr("MAIN MENU"), func() -> void: closed.emit())


func _button(parent: Control, id: String, text: String, f: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(f)
	buttons[id] = b
	parent.add_child(b)
