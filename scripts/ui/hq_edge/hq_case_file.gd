class_name HqCaseFile
extends HqEdge
## H6, the case file over the city seen from afar. Lost: their folder comes down on our dark city, is opened and stamped (`AuditDossier`,
## today's file). Stopped: the same, from below, for we lay it there ourselves. Won: nobody files anything any more, the Core
## empties its papers over our lights, the report about us lands loose and torn, and the city says whose it is: their stamp stays the only word on their paper. The same facts in all three.

signal main_menu_pressed
signal new_campaign_pressed

enum End { WON, LOST, STOPPED }

const OURS := "OURS"
const DROP := 760.0

var end := End.LOST
var file: AuditDossier
var snow: PaperSnow
var cars: SkyCars
## What still lies over the city from the edge before (H3's word and row): it goes down in the first beat.
var leaving: Control
var _report: LooseSheet
var _beside: Array[LooseSheet] = []
var _ours: VinylSticker
var _buttons: Array[VinylButton] = []
var _dust: Control
var _late := 0.0  # seconds since it came to rest: papers still fall


## Which end it is, what the file says and its prints; before `setup`.
func with_file(p_end: End, p_facts: DossierFacts, prints: Array[Dictionary]) -> void:
	end = p_end
	file = AuditDossier.new(p_facts, prints)
	file.main_menu_pressed.connect(func() -> void: main_menu_pressed.emit())
	file.new_campaign_pressed.connect(func() -> void: new_campaign_pressed.emit())


func panel_mode() -> StringName:
	return &"over"


func _build() -> void:
	world.show_from(HqPose.far().world_pose(world.look.metre))
	world.core.set_gate(1.0)
	_buttons = [file.main_menu_button, file.new_campaign_button]
	var won := end == End.WON
	var colors: Array[Color] = [Palette.PAPER, Palette.NET_CYAN, Palette.CELL_PINK]
	if not won:
		colors = [Palette.PAPER, Palette.TALENT_TEAL]
	cars = SkyCars.new(LOOK, colors, world.look.metre, 1.0 if won else LOOK.lost_cars)
	world.add_place(cars)
	if won:
		_loosen()
	else:
		_folder()
	file.case_stamp.font_size = roundi(LOOK.stamp_px)
	file.case_stamp.tilt = -LOOK.stamp_lean
	file.case_stamp.refit()
	_verbs()


## Both verbs in one row under the sheets, the same for every end.
func _verbs() -> void:
	var right := LOOK.buttons_at
	for i in [1, 0]:
		var b := _buttons[i]
		b.get_parent().remove_child(b)
		add_child(b)
		b.sticker.font_step = roundi(LOOK.button_px.y if i == 1 else LOOK.button_px.x)
		b.refit()
		b.position = right - b.size
		right.x -= b.size.x + LOOK.button_gap


func _loosen() -> void:
	world.core.set_powers([])
	world.core.set_ours(1.0, 1.0)
	world.set_wide_front(facts.theirs(), GenomeCore.SITE, LOOK.city_far)
	world.set_won()
	snow = PaperSnow.new()
	add_child(snow)
	snow.setup(world, LOOK)
	(file.report.find_child("Signature", true, false) as Label).text = ""
	if file.has_annex():
		_beside.append(LooseSheet.new(file.annex, LOOK.crew_at, LOOK.crew_wide, 1.5, false))
	_beside.append(LooseSheet.new(file.personnel, LOOK.crew_at, LOOK.crew_wide, -2.0, false))
	for s in _beside:
		add_child(s)
		s.resized.connect(_stack)
	if file.story_view != null:
		_open_story.call_deferred()
	_report = LooseSheet.new(file.report, LOOK.report_at, LOOK.report_wide, LOOK.report_turn, true)
	add_child(_report)
	file.case_stamp.get_parent().remove_child(file.case_stamp)
	_report.add_child(file.case_stamp)
	_ours = _word(OURS, VinylSticker.Fill.YELLOW, LOOK.ours_px, LOOK.ours_at, -6.0)
	_knocks = [Vector2(LOOK.sheet_lands.y, LOOK.knock_px * 0.6), Vector2(LOOK.sticker_slap.y, LOOK.knock_px * 0.8)]


## The crew's sheet from its place down, the story's under it.
func _stack() -> void:
	var crew: LooseSheet = _beside.back()
	var story := _beside[0]
	crew.middle = LOOK.crew_at + Vector2(0, crew.size.y * 0.5)
	if story != crew:
		story.middle = Vector2(LOOK.crew_at.x + 8.0, LOOK.crew_at.y + crew.size.y + story.size.y * 0.5 + LOOK.story_under)
	_show(_t)


## A loose sheet is as long as its story, as long as that fits.
func _open_story() -> void:
	var whole := (file.story_view.get_child(0) as Control).get_combined_minimum_size().y
	file.story_hint.set_view_min(minf(whole, LOOK.story_high))
	file.story_hint.refresh()


func _folder() -> void:
	world.core.set_ours(0.0)
	world.drop_fronts(HqFacts.everywhere())
	world.set_wide_front(facts.ours, GenomeCore.SITE, 0.0, false)  # nothing is ours any more
	_dust = Control.new()
	_dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dust.draw.connect(_draw_dust)
	add_child(_dust)
	file.over_city = true
	file.held = true
	add_child(file)
	file.size.x = LOOK.folder_wide
	file.page_top = LOOK.folder_at.y
	_knocks = [Vector2(LOOK.folder_drops.y, LOOK.knock_px * 1.2), Vector2(LOOK.stamp_seen(), LOOK.knock_px * 0.6)]


func length() -> float:
	return LOOK.won_buttons.y if end == End.WON else LOOK.lost_buttons.y


func _show(t: float) -> void:
	cars.seek(part(t, LOOK.cars_come))
	if leaving != null and is_instance_valid(leaving):
		var gone := part(t, LOOK.words_go)
		leaving.position.y = 420.0 * gone * gone
		leaving.visible = gone < 1.0
	if end == End.WON:
		snow.seek(t + _late)
		_report.land(part(t, LOOK.sheet_lands), 1.0, Vector2(-180, -520))
		world.modulate = Palette.NO_TINT.darkened(LOOK.under_sheets * part(t, LOOK.sheet_lands))
		_slap(_ours, part(t, LOOK.sticker_slap))
		for i in _beside.size():
			_beside[i].land(part(t, LOOK.rest_lands - Vector2.ONE * 0.08 * i), 0.0, Vector2(-160, 60))
	else:
		var k := part(t, LOOK.folder_drops)
		var fall := k * k if end == End.LOST else 1.0 - pow(1.0 - k, 3.0)
		file.visible = k > 0.0
		file.position = LOOK.folder_at + Vector2(0.0, (-DROP if end == End.LOST else DROP) * (1.0 - fall))
		file.seek(part(t, LOOK.folder_plays))
		if file.story_hint != null:
			file.story_hint.modulate.a = 1.0 if t >= LOOK.stamp_seen() else 0.0
		_dust.queue_redraw()
	var v := part(t, LOOK.won_buttons if end == End.WON else LOOK.lost_buttons)
	for b in _buttons:
		b.modulate.a = v
		b.disabled = v < 1.0


func _process(delta: float) -> void:
	super(delta)
	if _report != null:
		file.case_stamp.position = file.free_spot(_report)  # the sheet finds its length by and by
	if not motion_running() and _t >= length() and Motion.animating() and not MotionSkip.pause_open(self):
		_late += minf(delta, STEP_MOST)
		if snow != null:
			snow.seek(_t + _late)
		_stir()


## The wind over the roofs gets under the loose papers, one after another.
func _stir() -> void:
	for i in file.notes.size():
		file.notes[i].rotation_degrees = file.notes[i].tilt + LOOK.stir_note * _wind(i)
	if end == End.WON:
		var loose: Array[LooseSheet] = [_report]
		loose.append_array(_beside)
		for i in loose.size():
			loose[i].rotation_degrees = loose[i].turn + LOOK.stir_sheet * _wind(i)


## Gusts, -1 to 1, that reach paper `i` a little later than the one before; none at the start.
func _wind(i: int) -> float:
	var t := maxf(_late - i * 0.35, 0.0)
	return sin(t * 2.6) * maxf(0.0, sin(t * 0.7))


## A flat line of dust that runs out from under the folder as it lands.
func _draw_dust() -> void:
	var k := part(_t, Vector2(LOOK.folder_drops.y, LOOK.folder_drops.y + LOOK.dust_seconds))
	if k <= 0.0 or k >= 1.0:
		return
	var r := Rect2(file.position + Vector2(12, 0), Vector2(file.size.x - 24.0, file.folder.size.y))
	for i in 22:
		var side := -1.0 if i % 2 else 1.0
		var out := (24.0 + 13.0 * (i * 7 % 11)) * (1.0 - pow(1.0 - k, 3.0))
		var at := Vector2(r.position.x if side < 0.0 else r.end.x, r.end.y - 6.0 - (i * 5 % 13) * 3.0) + Vector2(side * out, 0)
		var high := (3.0 + i % 5 * 2.0) * (1.0 - k)
		_dust.draw_rect(Rect2(at - Vector2(high * 2.0, high * 0.5), Vector2(high * 4.0, high)), Color(Palette.PAPER.darkened(0.45), 0.8))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(cars):
		cars.queue_free()  # not as it leaves the tree: it changes its place there for the way home
	if what == NOTIFICATION_PREDELETE and is_instance_valid(file) and file.get_parent() == null:
		file.free()
