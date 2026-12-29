class_name RaidBoardView
extends Control
## The slow-burn raid screen (look B2, art ruling A-164): the real city, dimmed, under a blueprint of the raid's own
## streets, with the raid written on it. The papers stand at the sides, so the map keeps the full height. It draws
## frames (RaidBoardModel) and emits what the player does; whoever owns the rules answers with the next frame.

## START in planning, one step while they walk.
signal go_pressed
## Trap `kind` was set down on `corner`.
signal trap_placed(kind: String, corner: int)

const LOOK := preload("res://content/config/raid_board_look.tres")
const CARDS := [["WALL", "ROADBLOCK"], ["JAM", "JAM"], ["FOAM", "FOAM"], ["ORDERS", "FALSE ORDERS"], ["FIRE", "CAR FIRE"], ["DARK", "BLACKOUT"]] # TR
const EDGE := 18.0
const PAPER_W := 196.0
const FUSE_W := 560.0
const HAND_GAP := 9
const CREW_ROW := 32.0
const CREW_R := 12.0

var look: RaidBoardLookData = LOOK
var stage: RaidBoardStage
var marks: RaidBoardMarks
var fuse: RaidBoardFuse
var go: RaidSticker
var cards: Dictionary = {}  # kind -> RaidBoardCard
var model: RaidBoardModel
var _hud := Control.new()
var _column: RaidBoardColumn
var _paper: RaidPaper
var _frame: Dictionary = {}


func _init(p_look: RaidBoardLookData = LOOK) -> void:
	look = p_look
	name = "RaidBoard"
	stage = RaidBoardStage.new(look)
	marks = RaidBoardMarks.new(look, stage)
	for c: Control in [stage, marks, _hud]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in marks.get_children():
		if c is Control:
			(c as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.name = "Hud"
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_crew)


## Opens the raid `p_model` at frame `at`.
func open(p_model: RaidBoardModel, at: int = 0) -> void:
	model = p_model
	stage.show_raid(model, size)
	_build_hud()
	show_frame(at, true)


## Shows frame `i`; `jump` without the walk from the one before.
func show_frame(i: int, jump: bool = false) -> void:
	_frame = model.frames[clampi(i, 0, model.frames.size() - 1)]
	marks.show_frame(model, _frame, jump)
	fuse.show_evidence(int(_frame["evidence"]), int(model.data["evidence"]), model.data["bands"])
	_column.show_units(_frame["units"], int(_frame["round"]))
	var plan: bool = _frame["phase"] == "plan"
	for kind: String in cards:
		var stock: Dictionary = _frame["stock"]
		(cards[kind] as RaidBoardCard).set_count(int(stock["roadblocks"]) if kind == "WALL" else int((stock["traps"] as Dictionary).get(kind, 0)))
	if not plan:
		_hold("")
	_say_go("START" if plan else "STEP") # TR
	go.visible = _frame["phase"] != "done"
	_hud.queue_redraw()


func _build_hud() -> void:
	for c in _hud.get_children():
		_hud.remove_child(c)
		c.queue_free()
	cards.clear()
	_paper = RaidPaper.new(look.corporation, (model.data["targets"] as Array).map(func(g: Dictionary) -> String: return g["name"]).front())
	_paper.custom_minimum_size = Vector2(PAPER_W, 0)
	_paper.position = Vector2(EDGE, EDGE)
	if String(model.data["start"]) != "":
		_paper.add_row("FROM", model.data["start"]) # TR
	_column = RaidBoardColumn.new(look)
	_paper.body.add_child(_column)
	_hud.add_child(_paper)
	fuse = RaidBoardFuse.new()
	fuse.size = Vector2(FUSE_W, fuse.custom_minimum_size.y)
	fuse.position = Vector2((size.x - FUSE_W) * 0.5, EDGE)
	_hud.add_child(fuse)
	var hand := GridContainer.new()
	hand.name = "Hand"
	hand.columns = 2
	hand.add_theme_constant_override("h_separation", HAND_GAP)
	hand.add_theme_constant_override("v_separation", HAND_GAP)
	for c: Array in CARDS:
		var card := RaidBoardCard.new(c[0], c[1], look.border if c[0] == "WALL" else look.trap_color(c[0]))
		card.pressed.connect(func() -> void: _hold(card.kind if card.button_pressed else ""))
		cards[c[0]] = card
		hand.add_child(card)
	hand.position = Vector2(size.x - EDGE - RaidBoardCard.SIZE.x * 2 - HAND_GAP, EDGE)
	_hud.add_child(hand)
	go = null
	marks.keep_clear = [Rect2(fuse.position, fuse.size), Rect2(hand.position, Vector2(RaidBoardCard.SIZE.x * 2 + HAND_GAP, RaidBoardCard.SIZE.y * 3 + HAND_GAP * 2)),
		Rect2(0, 0, PAPER_W + EDGE * 2, size.y)]


func _place_go() -> void:
	go.position = Vector2(size.x - EDGE - RaidBoardCard.SIZE.x - HAND_GAP * 0.5 - go.size.x * 0.5, size.y - EDGE * 1.5 - go.size.y)


## The big sticker's word: a sticker is printed once, so another word is another sticker.
func _say_go(word: String) -> void:
	if go != null and go.text == word:
		return
	if go != null:
		go.queue_free()
	go = RaidSticker.new(word, UiTheme.DISPLAY)
	go.name = "Go"
	go.pressed.connect(func() -> void: go_pressed.emit())
	_hud.add_child(go)
	go.resized.connect(_place_go)
	_place_go()


func _hold(kind: String) -> void:
	marks.held = kind if kind != "WALL" else ""
	for c: RaidBoardCard in cards.values():
		c.set_pressed_no_signal(c.kind == kind)
		c.queue_redraw()
	if kind == "":
		marks.carried = Vector2.INF
		marks.point_at(-1)


## The held sticker is carried to screen pixel `p`: a yellow circle where it may go, a red slash where it may not.
func carry(p: Vector2) -> void:
	marks.carried = p
	var slot := marks.slot_at(p)
	marks.point_at(slot, -1 if slot >= 0 else marks.corner_at(p))


func _gui_input(e: InputEvent) -> void:
	if marks.held == "":
		return
	if e is InputEventMouseMotion:
		carry((e as InputEventMouseMotion).position)
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var n := marks.slot_at((e as InputEventMouseButton).position)
		if n >= 0:
			trap_placed.emit(marks.held, n)


## The crew at the lower left: who holds which site (the beacons say it on the map; this says it for sites off it).
func _draw_crew() -> void:
	if model == null:
		return
	var crew: Array = model.data["crew"]
	var y := size.y - EDGE - CREW_ROW * crew.size()
	var font := Palette.display()
	for q: Dictionary in crew:
		var kind := ""
		var here := false
		for s: Dictionary in model.data["sites"]:
			if (s["who"] as Array).has(q["sign"]):
				kind = s["kind"]
				for g: Dictionary in model.data["targets"]:
					here = here or g["name"] == s["name"]
		var c := look.border if here else Palette.TEXT_MID
		var at := Vector2(EDGE + CREW_R, y + CREW_ROW * 0.5)
		_hud.draw_circle(at, CREW_R, Palette.NET_BG_OUTER, true, -1.0, true)
		_hud.draw_arc(at, CREW_R, 0, TAU, 28, c, 2.0, true)
		if kind != "":
			RaidBoardGlyphs.site(_hud, kind, at, CREW_R * 0.55, c)
		var p := at + Vector2(CREW_R * 1.6, CREW_R * 0.5)
		_hud.draw_string_outline(font, p, q["sign"], HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.LABEL), 5, Palette.VINYL_EXTRUDE)
		_hud.draw_string(font, p, q["sign"], HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.LABEL), c)
		y += CREW_ROW
