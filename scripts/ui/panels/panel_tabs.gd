class_name PanelTabs
extends Control
## The three stickers at the top edge, in the same place in every mode: PAUSE, HQ, CREW, each with its key.

signal pressed(id: StringName)

const IDS: Array[StringName] = [&"pause", &"hq", &"crew"]
const ACTIONS := {&"pause": &"open_settings", &"hq": &"open_hq", &"crew": &"open_crew"}
const TILTS: Array[float] = [-4.0, 3.0, -3.0]

var look: PanelLook
var open: StringName = &"":
	set(v):
		open = v
		_show()
## The panels on which a choice waits: their tabs carry the sign, small.
var waits: Array[StringName] = []:
	set(v):
		waits = v
		_show()
## The panels there are where the player is now; the others have no tab and no key.
var shown: Array[StringName] = IDS:
	set(v):
		shown = v
		_show()
var tabs: Array[PanelTab] = []
var _over := -1


func _init(p_look: PanelLook) -> void:
	look = p_look
	name = "PanelTabs"
	add_to_group(MotionSkip.PANEL_STICKERS)
	position = look.tabs_at.position
	size = look.tabs_at.size
	focus_mode = FOCUS_NONE
	mouse_filter = MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void: _hover(-1))
	Settings.hints_changed.connect(queue_redraw)
	for i in IDS.size():
		var t := PanelTab.new(IDS[i], look, TILTS[i])
		t.position = tab_rect(i).position
		t.show_behind_parent = true  # the keys stay in front
		tabs.append(t)
		add_child(t)


## The panels that still answer something in `mode` (PanelLayer.MODES): a campaign that is over has no HQ and no crew any more (their file has both), one without its first operative none yet.
static func of_mode(mode: StringName) -> Array[StringName]:
	return [&"pause"] as Array[StringName] if mode in [&"over", &"first"] else IDS


## The tab's rectangle on the sheet.
func tab_rect(i: int) -> Rect2:
	return Rect2(Vector2(i * (look.tab_size.x + look.tab_gap), look.tab_drop), look.tab_size)


## The tab under a point of the screen, &"" for none.
func tab_at(at: Vector2) -> StringName:
	for i in IDS.size():
		if shown.has(IDS[i]) and tab_rect(i).has_point(at - global_position):
			return IDS[i]
	return &""


func _get_tooltip(at: Vector2) -> String:
	match tab_at(at + global_position):
		&"pause":
			return "Pause: options, codex, save and quit."
		&"hq":
			return "HQ: what is ours"
		&"crew":
			return "Crew: who we are, deck and talents"
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover(IDS.find(tab_at((event as InputEventMouseMotion).global_position)))


func _hover(i: int) -> void:
	if i == _over:
		return
	if _over >= 0:
		tabs[_over].fx.hover_exit()
	_over = i
	if i >= 0:
		tabs[i].fx.hover_enter(tabs[i].get_local_mouse_position())


func _show() -> void:
	for t in tabs:
		t.visible = shown.has(t.id)
		t.lit = t.id == open
		t.waits = waits.has(t.id)
	queue_redraw()


## The keys, small, beside their stickers.
func _draw() -> void:
	var font := Palette.display()
	for i in IDS.size():
		if shown.has(IDS[i]):
			var r := tab_rect(i)
			var words := InputPrompt.chip_text(ACTIONS[IDS[i]]).trim_prefix("[").trim_suffix("]")
			var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.tab_letter).x
			CityViewSigns.words(self, words, Vector2(r.end.x - w, r.end.y - 1.0), look.tab_letter, Palette.TEXT_HI)
