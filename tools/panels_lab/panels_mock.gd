extends Control
## Mock stills of the panels always within reach (PAUSE, HQ, CREW), laid over real stills of a fight, a street and a raid. Real kit
## pieces, stand-in facts; no rules. Stage 2 replaces it by the shared layer.
##   godot --path . --resolution 1280x720 res://tools/panels_lab/panels_mock.tscn -- --grounds=<dir with fight.png street.png raid.png> --out=<dir> [--only=crew_fight] [--beats]
## --beats renders the in-between pictures of the boards PA_open, PB_switch, PC_close instead.

const DIR := "res://tools/raid_board_lab/fixtures/"
const MODES := ["fight", "street", "raid"]
const PANELS := ["none", "pause", "hq", "crew"]
## The fixed place of the three tabs, and one tab.
const TABS := Rect2(926, 0, 152, 52)
const TAB := Vector2(48, 50)
const TAB_GAP := 4.0
const SETTLE := 14
const DIM := 0.82
const LOOK := preload("res://content/config/raid_board_look.tres")
const FACES := {"FLINT": &"wrecker", "CINDER": &"breaker", "DRIFT": &"ghost", "LATCH": &"rigger"}
const CREW := [["FLINT", "SAPPER", 2], ["CINDER", "GUNNER", 3], ["DRIFT", "HACKER", 2], ["LATCH", "FIXER", 1]]
const POSTS := {"FLINT": ["FREIGHT", "COPPER YARD"], "DRIFT": ["POWER", "FURNACE STATION"], "LATCH": ["RADIO", "HILLTOP MAST"], "CINDER": ["HARBOR", "TAR HARBOR"]}
const HOLDS := [["FREIGHT", ["COPPER YARD", "AXLE YARD"]], ["HARBOR", ["TAR HARBOR"]], ["MARKET", ["SPARROW MARKET"]], ["POWER", ["FURNACE STATION", "TURBINE STATION"]], ["GARAGE", ["MAPLE GARAGE", "RUBBER GARAGE"]], ["RADIO", ["HILLTOP MAST"]]]
const CARRIED := [["NIGHT", 1], ["LIFT", 3], ["MINUTE", 1], ["TALK", 2]]
const HAND := ["jolt", "jolt", "fine_tune", "brute_spin", "jolt"]
const LEFT := ["brute_spin", "fine_tune", "jolt", "mirror_flip", "overdrive"]
const TRAPS := [["WALL", "ROADBLOCK", 2, ["FLINT"], ["GARAGE", "MARKET"]], ["JAM", "JAM", 3, ["CINDER"], []], ["FOAM", "FOAM", 3, ["FLINT"], []], ["ORDERS", "FALSE ORDERS", 2, ["DRIFT"], []], ["FIRE", "CAR FIRE", 1, ["FLINT"], []], ["DARK", "BLACKOUT", 0, ["DRIFT"], []]]
## Shorter than the raid book's words, and without the names of combos nobody has landed (open question 1).
const CARRY_WORDS := {"NIGHT": "BLACKOUT is wider and lasts 10 steps.", "LIFT": "Combos with a container are more than twice as strong. One more container each raid.", "MINUTE": "Only 3 roadblocks while planning. The rest can go up while they walk.", "TALK": "Combos with FALSE ORDERS are more than twice as strong. One more FALSE ORDERS each raid."}
const TRAP_NAMES := {"JAM": "JAM", "FOAM": "FOAM", "ORDERS": "FALSE ORDERS", "FIRE": "CAR FIRE", "DARK": "BLACKOUT"}
## One picture of a board: name, mode, panel, lit tab, how far the light is down, how far the things have landed.
const BEATS := [
	["pa_1", "fight", "crew", "crew", 0.0, 0.0], ["pa_2", "fight", "crew", "crew", 0.5, 0.45], ["pa_3", "fight", "crew", "crew", 1.0, 0.8],
	["pb_1", "fight", "crew", "hq", 1.0, 0.5], ["pb_2", "fight", "hq", "hq", 1.0, 0.55],
	["pc_1", "raid", "hq", "none", 1.0, 0.5], ["pc_2", "raid", "none", "none", 0.5, 0.0], ["pc_3", "raid", "none", "none", 0.0, 0.0]]
## How high above its place a thing starts, px, and how much larger.
const DROP := 26.0
const LOOM := 0.05
const LANDED := ["CRUSH", "WIPEOUT", "PANIC"]

var _book: RaidBoardBook
var _page: Control
var _mode := ""
var _panel := ""


func _ready() -> void:
	var out := ""
	var grounds := ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--grounds="):
			grounds = a.trim_prefix("--grounds=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	_book = RaidBoardBook.read(DIR + "book.json")
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--beats"):
		for b: Array in BEATS:
			_show(grounds.path_join(b[1] + ".png"), b[1], b[2], b[3], b[4], b[5])
			await _keep(out.path_join(b[0] + ".png"))
		print("CAPTURE DONE")
		get_tree().quit()
		return
	for mode: String in MODES:
		for panel: String in PANELS:
			if only != "" and not only.split(",").has("%s_%s" % [panel, mode]):
				continue
			if not FileAccess.file_exists(grounds.path_join(mode + ".png")):
				continue
			_show(grounds.path_join(mode + ".png"), mode, panel)
			await _keep(out.path_join("%s_%s.png" % [panel, mode]))
	print("CAPTURE DONE")
	get_tree().quit()


func _keep(file: String) -> void:
	for i in SETTLE:
		await get_tree().process_frame
	MotionSkip.complete_all(self, null)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)


func _show(ground: String, mode: String, panel: String, lit: String = "", dark: float = 1.0, here: float = 1.0) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_mode = mode
	_panel = lit if lit != "" else panel
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(Image.load_from_file(ground))
	pic.size = size
	add_child(pic)
	if mode == "street":
		# The old top bar's right end: the rooms board takes it down (group_panels.md, section 3).
		var bar := ColorRect.new()
		bar.color = Palette.INK
		bar.position = Vector2(905, 3)
		bar.size = Vector2(362, 50)
		add_child(bar)
	_page = Control.new()
	_page.size = size
	if dark > 0.0 and (panel != "none" or lit != ""):
		var scrim := GlassScrim.new()
		scrim.dim_alpha = DIM * dark
		scrim.sync()
		scrim.size = size
		add_child(scrim)
	add_child(_page)
	_page.visible = here > 0.0
	_page.modulate.a = minf(here * 1.4, 1.0)
	_page.pivot_offset = size * 0.5
	_page.scale = Vector2.ONE * (1.0 + LOOM * (1.0 - here))
	_page.position.y = -DROP * (1.0 - here)
	match panel:
		"pause":
			_pause()
		"hq":
			if mode == "raid":
				_kit()
			else:
				_ours()
		"crew":
			if mode == "raid":
				_posted()
			else:
				_fighter()
	var tabs := Control.new()
	tabs.size = size
	tabs.draw.connect(_draw_tabs.bind(tabs))
	add_child(tabs)
	if panel in ["hq", "crew"] and here >= 1.0:
		tabs.draw.connect(func() -> void:
			var at := Vector2(1112, 27)
			for lid: float in [-1.0, 1.0]:
				tabs.draw_arc(at + Vector2(0, 9 * lid), 17, (0.18 if lid < 0 else 1.18) * PI, (0.82 if lid < 0 else 1.82) * PI, 16, Palette.PENCIL_PLAN, 2.5, true)
			tabs.draw_circle(at, 4.5, Palette.PENCIL_PLAN, true, -1.0, true))
		_pencil("Only looking", Vector2(1136, 16), -1.0)


# --- the three stickers ------------------------------------------------------------------------

func _draw_tabs(on: Control) -> void:
	var names := ["pause", "hq", "crew"]
	var keys := ["Esc", "H", "C"]
	for i in 3:
		var lit: bool = _panel == names[i]
		var r := Rect2(TABS.position + Vector2(i * (TAB.x + TAB_GAP), -6.0 if not lit else 0.0), TAB)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.STICKER_FILL_YELLOW[0] if lit else Palette.VINYL_INK
		sb.border_color = Palette.STICKER_DIE_CUT
		sb.set_border_width_all(3)
		sb.border_width_top = 0
		sb.corner_radius_bottom_left = 10
		sb.corner_radius_bottom_right = 10
		sb.shadow_color = Palette.SHADOW
		sb.shadow_size = 4
		on.draw_style_box(sb, r)
		var ink := Palette.VINYL_INK if lit else Palette.TEXT_HI
		var at := r.position + Vector2(TAB.x * 0.5, 21)
		match i:
			0:
				on.draw_rect(Rect2(at + Vector2(-8, -9), Vector2(6, 18)), ink)
				on.draw_rect(Rect2(at + Vector2(2, -9), Vector2(6, 18)), ink)
			1:
				RaidBoardGlyphs.site(on, "HQ", at, 11.0, ink if lit else Palette.CELL_PINK)
			2:
				for q: Array in [[Vector2(-7, -3), 4.5, 7.0], [Vector2(7, -3), 4.5, 7.0], [Vector2(0, -5), 6.0, 9.0]]:
					var c: Vector2 = at + q[0]
					on.draw_circle(c, q[1] + 1.5, sb.bg_color, true, -1.0, true)
					on.draw_circle(c, q[1], ink, true, -1.0, true)
					var body := PackedVector2Array()
					for k in 13:
						body.append(c + Vector2(cos(PI + PI * k / 12.0) * q[2], q[1] + 9.0 + sin(PI + PI * k / 12.0) * 8.0))
					on.draw_colored_polygon(body, ink)
		_say(on, keys[i], r.position + Vector2(TAB.x * 0.5, 45), 14, Palette.display(), ink, 0.5)


# --- PAUSE -------------------------------------------------------------------------------------

func _pause() -> void:
	var m := PauseMenu.new()
	m.position = Vector2((size.x - PauseMenu.MENU_SIZE.x) * 0.5, 120)
	for s in m.get_children():
		if s is GlassScrim:
			s.hide()
	_page.add_child(m)
	for s in m.find_children("*", "", true, false):
		if s is GlassScrim:
			(s as GlassScrim).hide()


# --- HQ ----------------------------------------------------------------------------------------

func _ours() -> void:
	_page.draw.connect(func() -> void:
		var p := _page
		p.draw_circle(Vector2(104, 112), 38, Palette.CELL_PINK, true, -1.0, true)
		p.draw_arc(Vector2(104, 112), 38, 0, TAU, 40, Palette.STICKER_DIE_CUT, 4.0, true)
		RaidBoardGlyphs.site(p, "HQ", Vector2(104, 112), 20, Palette.VINYL_INK)
		_say(p, "OUR HQ", Vector2(160, 108), 34, Palette.display(), Palette.TEXT_HI)
		for i in 5:
			_heart(p, Vector2(172 + i * 30, 132), 10.0, Palette.CELL_PINK if i < 4 else Palette.VINYL_INK)
		_heat(p, Vector2(470, 118), 34.0)
		var y := 224.0
		for q: Array in HOLDS:
			var names: Array = q[1]
			for i in names.size():
				var at := Vector2(104 - 24 * (names.size() - 1) * 0.5 + i * 24, y + 14)
				p.draw_circle(at, 21, Palette.INK, true, -1.0, true)
				p.draw_circle(at, 18, LOOK.border, true, -1.0, true)
				RaidBoardGlyphs.site(p, q[0], at, 9.5, Palette.VINYL_INK)
			_say(p, " + ".join(names), Vector2(160, y + 6), 20, Palette.display(), LOOK.border)
			_block(p, String(_book.of("sites", q[0])["says"]).get_slice(". ", 0).trim_suffix(".") + ".", Vector2(160, y + 26), 520, 15, Palette.TEXT_HI)
			y += 76.0
		y = 224.0
		for q: Array in HOLDS:
			for who: String in POSTS:
				# One is out on the run, one is free: only two stand somewhere.
				if POSTS[who][0] == q[0] and who in ["FLINT", "DRIFT"]:
					_sign(p, _class_of(who), Vector2(724, y + 12), 19)
					_say(p, who, Vector2(756, y + 20), 22, Palette.display(), Palette.TEXT_HI)
			y += 76.0)
	_leaf(["OURS", "FOR THE RAID"], 0)
	_pencil("What we hold", Vector2(70, 172), -1.5)
	_pencil("Who is there", Vector2(706, 172), -1.5)


func _kit() -> void:
	_page.draw.connect(func() -> void:
		var p := _page
		for i in TRAPS.size():
			var q: Array = TRAPS[i]
			var x := 72.0 + i * 130.0
			var n := 0
			_say(p, str(q[2]), Vector2(x + 43, 306), 34, Palette.display(), Palette.TEXT_HI if q[2] > 0 else Palette.TEXT_LO, 0.5)
			for who: String in q[3]:
				_sign(p, _class_of(who), Vector2(x + 12 + n * 32, 340), 14)
				n += 1
			for site: String in q[4]:
				p.draw_circle(Vector2(x + 12 + n * 32, 340), 14, LOOK.border, true, -1.0, true)
				RaidBoardGlyphs.site(p, site, Vector2(x + 12 + n * 32, 340), 7.5, Palette.VINYL_INK)
				n += 1
		var y := 118.0
		for q: Array in CARRIED:
			_say(p, "%s %d" % [String(_book.of("upgrades", q[0])["name"]), q[1]], Vector2(938, y + 10), 19, Palette.display(), Palette.TEXT_HI)
			_block(p, CARRY_WORDS[q[0]], Vector2(938, y + 31), 318, 15, Palette.TEXT_HI)
			y += 138.0)
	for i in TRAPS.size():
		var q: Array = TRAPS[i]
		var card := RaidBoardCard.new(q[0], q[1], LOOK.border if q[0] == "WALL" else LOOK.trap_color(q[0]))
		card.position = Vector2(72 + i * 130.0, 172)
		_page.add_child(card)
		card.set_count(q[2])
		if q[0] == "WALL":
			card.set_count(2)
	var up := 118.0
	for q: Array in CARRIED:
		var s := RaidUpgradeSticker.new(LOOK, _book, q[0], q[1])
		s.position = Vector2(868, up)
		_page.add_child(s)
		up += 138.0
	var sheet := LinerPanel.new("COMBOS WE LANDED", "%d / %d" % [LANDED.size(), _book.combos.size()])
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sheet.body.add_child(grid)
	sheet.slots_host = grid
	for q: Dictionary in _book.combos:
		var hold := Control.new()
		hold.custom_minimum_size = RaidComboSticker.SIZE * 0.55
		if LANDED.has(q["id"]):
			var s := RaidComboSticker.new(LOOK, _book, q["id"])
			s.pivot_offset = Vector2.ZERO
			s.scale = Vector2.ONE * 0.55
			hold.add_child(s)
		grid.add_child(hold)
	_page.add_child(sheet)
	sheet.position = Vector2(66, 446)
	_leaf(["OURS", "FOR THE RAID"], 1)
	_pencil("from", Vector2(20, 326), -1.5)
	_pencil("Left for this raid", Vector2(70, 120), -1.5)
	_pencil("What we carry", Vector2(866, 68), -1.5)


# --- CREW --------------------------------------------------------------------------------------

func _fighter() -> void:
	var fight := _mode == "fight"
	_photo("CINDER", Vector2(64, 92), Vector2(190, 236), -2.5)
	_page.draw.connect(func() -> void:
		var p := _page
		_say(p, "GUNNER", Vector2(66, 372), 30, Palette.display(), Palette.TEXT_HI)
		_say(p, "LEVEL 3", Vector2(170, 371), 20, Palette.display(), Palette.STICKER_FILL_YELLOW[0])
		_heart(p, Vector2(78, 398), 11, Palette.CELL_ACID)
		_say(p, "60 / 60", Vector2(98, 406), 22, Palette.display(), Palette.TEXT_HI)
		_say(p, "OUT NOW", Vector2(66, 430), 14, Palette.mono(), Palette.NET_CYAN)
		var y0 := 500.0
		for q: Array in [["6", "runs"], ["19", "fights"], ["4", "elites"]]:
			_say(p, q[0], Vector2(92, y0), 20, Palette.display(), Palette.TEXT_HI, 1.0)
			_say(p, q[1], Vector2(102, y0), 16, Palette.body_medium(), Palette.TEXT_HI)
			y0 += 26.0
		var y := 126.0
		for q: Array in [["HARD REBOUND", "The first miss of a fight costs no RAM."], ["STEADY", "One more free nudge each turn."]]:
			_say(p, q[0], Vector2(940, y), 19, Palette.display(), Palette.TEXT_HI)
			_block(p, q[1], Vector2(940, y + 20), 300, 15, Palette.TEXT_HI)
			y += 62.0
		y = 306.0
		for id: String in ["static_coat", "overvolt"]:
			var f := RunManager.lookup().get_content(StringName(id))
			_say(p, String(f.get("display_name")).to_upper(), Vector2(940, y), 19, Palette.display(), Palette.NET_CYAN)
			_block(p, String(f.get("description")), Vector2(940, y + 20), 300, 15, Palette.TEXT_HI)
			y += 62.0
		_sign(p, "GUNNER", Vector2(956, 470), 16)
		_block(p, "2 JAM. " + String(_book.of("classes", "GUNNER")["says"]), Vector2(984, 466), 256, 15, Palette.TEXT_HI)
		var x := 300.0
		for who: Array in CREW:
			if who[0] == "CINDER":
				continue
			_sign(p, who[1], Vector2(x + 144, 586), 15)
			_say(p, who[1], Vector2(x + 166, 592), 18, Palette.display(), Palette.TEXT_HI)
			_say(p, "LEVEL %d" % who[2], Vector2(x + 228, 592), 16, Palette.display(), Palette.STICKER_FILL_YELLOW[0])
			var at: Array = POSTS[who[0]]
			if who[0] == "LATCH":
				_say(p, "FREE, AT HQ", Vector2(x + 128, 628), 18, Palette.display(), LOOK.border)
			else:
				p.draw_circle(Vector2(x + 144, 622), 13, LOOK.border, true, -1.0, true)
				RaidBoardGlyphs.site(p, at[0], Vector2(x + 144, 622), 7, Palette.VINYL_INK)
				_say(p, at[1], Vector2(x + 164, 628), 15, Palette.display(), LOOK.border)
				_say(p, "until the next raid is over", Vector2(x + 128, 650), 13, Palette.body_medium(), Palette.TEXT_MID)
			x += 306.0)
	if fight:
		_pencil("In hand", Vector2(300, 86), -1.5)
		_cards(HAND, Vector2(300, 122), 0.98)
		_pencil("To come, shuffled", Vector2(300, 292), -1.5)
		_cards(LEFT, Vector2(300, 332), 0.98)
	else:
		_pencil("Deck", Vector2(300, 86), -1.5)
		_cards(HAND, Vector2(300, 122), 0.98)
		_cards(LEFT, Vector2(300, 294), 0.98)
	_pencil("So far", Vector2(70, 444), -1.5)
	_leaf(["US", "LOST"], 0)
	_pencil("Talents", Vector2(936, 74), -1.5)
	_pencil("Implants", Vector2(936, 252), -1.5)
	_pencil("At a place, in a raid", Vector2(936, 414), -1.5)
	_pencil("The others", Vector2(70, 566), -1.5)
	var x := 300.0
	for who: Array in CREW:
		if who[0] != "CINDER":
			_photo(who[0], Vector2(x, 560), Vector2(88, 112), 1.5)
			x += 306.0


func _posted() -> void:
	_page.draw.connect(func() -> void:
		var p := _page
		for i in CREW.size():
			var who: Array = CREW[i]
			var x := 72.0 + i * 296.0
			var at: Array = POSTS[who[0]]
			var hit: bool = who[0] == "FLINT"
			p.draw_circle(Vector2(x + 18, 118), 18, LOOK.border, true, -1.0, true)
			RaidBoardGlyphs.site(p, at[0], Vector2(x + 18, 118), 9.5, Palette.VINYL_INK)
			_say(p, at[1], Vector2(x + 44, 125), 20, Palette.display(), LOOK.border)
			if hit:
				_say(p, "RAID HERE", Vector2(x, 90), 20, Palette.display(), Palette.HARM)
				p.draw_arc(Vector2(x + 18, 118), 23, 0, TAU, 32, Palette.HARM, 3.0, true)
			_sign(p, who[1], Vector2(x + 18, 434), 17)
			_say(p, who[1], Vector2(x + 44, 443), 24, Palette.display(), Palette.TEXT_HI)
			_say(p, "LEVEL %d" % who[2], Vector2(x + 140, 442), 18, Palette.display(), Palette.STICKER_FILL_YELLOW[0])
			var y := 474.0
			var brings: Array = _book.of("classes", who[1])["brings"]
			for k in brings.size():
				RaidBoardGlyphs.trap_sticker(p, brings[k], Vector2(x + 18, y + 14 + k * 40), 15, LOOK.trap_color(brings[k]))
				_say(p, String(TRAP_NAMES[brings[k]]), Vector2(x + 46, y + 21 + k * 40), 18, Palette.display(), LOOK.trap_color(brings[k]))
			var says := "One more piece in the DMZ." if who[1] == "HACKER" else String(_book.of("classes", who[1])["says"])
			_block(p, says, Vector2(x, y + (104 if not brings.is_empty() else 16)), 262, 16, Palette.TEXT_HI)
			if who[1] == "FIXER":
				_say(p, "NOT USED YET", Vector2(x, y + 78), 17, Palette.display(), LOOK.border))
	for i in CREW.size():
		_photo(CREW[i][0], Vector2(72 + i * 296.0, 158), Vector2(196, 242), [-2.0, 1.4, -1.2, 1.8][i])


# --- pieces ------------------------------------------------------------------------------------

func _class_of(who: String) -> String:
	for q: Array in CREW:
		if q[0] == who:
			return q[1]
	return ""


func _photo(who: String, at: Vector2, of: Vector2, tilt: float) -> void:
	var f := Polaroid.new(who, "", tilt)
	f.set_operative(FACES[who], StringName(who.to_lower()))
	f.caption = who
	f.position = at
	f.size = of
	f.custom_minimum_size = of
	_page.add_child(f)


func _cards(ids: Array, at: Vector2, s: float) -> void:
	for i in ids.size():
		var data := RunManager.lookup().get_content(StringName(ids[i])) as CardData
		var c := ZineCard.new(TextDb.t(data, "display_name"), data.ram_cost, FaceText.card_text(data), i).scaled(s).with_card(data)
		c.fit_whole = true
		c.hotkey = ""
		c.position = at + Vector2(i * (ZineCard.STICKER_SIZE.x * s + 10.0), 0)
		_page.add_child(c)


func _sign(on: Control, cls: String, at: Vector2, r: float) -> void:
	on.draw_circle(at, r, Palette.NET_BG_OUTER, true, -1.0, true)
	RaidBoardGlyphs.solid(on, cls, at, r * 0.72, Palette.TEXT_HI)
	on.draw_arc(at, r, 0, TAU, 28, Palette.TEXT_HI, 2.0, true)


func _leaf(names: Array, on: int) -> void:
	_page.draw.connect(func() -> void:
		var x := 70.0
		for i in names.size():
			var w := Palette.display().get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 26.0
			var sb := StyleBoxFlat.new()
			sb.bg_color = Palette.STICKER_FILL_YELLOW[0] if i == on else Palette.VINYL_INK
			sb.border_color = Palette.STICKER_DIE_CUT
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(6)
			_page.draw_style_box(sb, Rect2(x, 16, w, 32))
			_say(_page, names[i], Vector2(x + 13, 39), 18, Palette.display(), Palette.VINYL_INK if i == on else Palette.TEXT_HI)
			x += w + 10.0)


func _pencil(words: String, at: Vector2, tilt: float) -> void:
	var w := PencilWords.new(words, tilt)
	w.step = UiTheme.TITLE
	w.position = at
	_page.add_child(w)


func _heat(p: Control, at: Vector2, now: float) -> void:
	const W := 640.0
	_say(p, "HEAT %d" % now, at + Vector2(0, -12), 22, Palette.display(), Palette.HEAT_FLAGGED)
	p.draw_rect(Rect2(at, Vector2(W, 14)), Color(Palette.TEXT_LO, 0.45))
	p.draw_rect(Rect2(at, Vector2(W * now / 100.0, 14)), Palette.HEAT_FLAGGED)
	for q: Array in [[25, "RAID"], [50, "RAID"], [75, "RAID"], [100, "RAID"]]:
		var x: float = at.x + W * q[0] / 100.0
		var past: bool = q[0] <= now
		p.draw_line(Vector2(x, at.y - 5), Vector2(x, at.y + 19), Palette.TEXT_LO if past else Palette.TEXT_HI, 3.0)
		_say(p, "%s %d" % [q[1], q[0]], Vector2(x, at.y + 35), 15, Palette.display(), Palette.TEXT_LO if past else Palette.TEXT_HI, 0.5 if q[0] < 100 else 1.0)


func _heart(p: Control, at: Vector2, r: float, c: Color) -> void:
	var ring := PackedVector2Array()
	for i in 25:
		var t := TAU * i / 24.0
		ring.append(at + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 16.0)
	p.draw_colored_polygon(ring.slice(0, 24), c)
	p.draw_polyline(ring, Palette.STICKER_DIE_CUT, 1.5, true)


func _say(p: Control, words: String, at: Vector2, px: int, font: Font, c: Color, share: float = 0.0) -> void:
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	p.draw_string_outline(font, at - Vector2(w * share, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, Color(0, 0, 0, 0.55) if c.get_luminance() > 0.3 else Color(0, 0, 0, 0))
	p.draw_string(font, at - Vector2(w * share, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _block(p: Control, words: String, at: Vector2, wide: float, px: int, c: Color) -> void:
	p.draw_multiline_string(Palette.body_medium(), at, words, HORIZONTAL_ALIGNMENT_LEFT, wide, px, 6, c)
