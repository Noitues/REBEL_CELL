extends GutTest
## CO1 (cohesion pass part 1): one glass dialect and one button family on the Campaign B screens. A static lint of the screen
## scripts (scripts/ui/b, b_hq, b_reward, b_end, b_menu, raid; art's look folders raid/look and b_reward/notebook are not
## scanned): (1) no rounded StyleBoxFlat (a corner radius) outside ALLOWED, each with its reason: glass is GlassPanel (the
## cut corner), paper / sticker / tile looks are art's; (2) glass fills (BHqLook.GLASS) never go through the rounded `box`
## helpers; (3) every `Button.new()` is given the kit's look within a few lines (GlassPanel.style_chip, a VinylButton / sticker
## for a primary verb, or one of the screen looks' button styles), never left as the default Godot button.

const DIRS: Array[String] = ["res://scripts/ui/b", "res://scripts/ui/b_hq", "res://scripts/ui/b_reward", "res://scripts/ui/b_end",
	"res://scripts/ui/b_menu", "res://scripts/ui/raid"]
const SKIP_PARTS: Array[String] = ["/raid/look/", "/b_reward/notebook/"]
## How many lines after a `Button.new()` may carry its look.
const LOOK_WINDOW := 30
const LOOK_WORDS: Array[String] = ["style_chip", "add_theme_stylebox_override", "plate_button", "tab_button", "service_button", "flat = true",
	"_kit_chip", "_style_key", "_undo_style", "_row_look", "StyleBoxEmpty", "_pick_button", "_look(", "BuyButton", "_style_tile",
	"TideFx.style_", "ChoiceSticker.theme_for"]  # ChoiceSticker.theme_for: the kit sticker theme (all-empty boxes, the plate drawn by ChoiceSticker)
## file -> reason: its buttons are never drawn (an invisible seam for tests and bots).
const NEVER_DRAWN := {"scripts/ui/raid/b_raid_shelf.gd": "the placed pieces' hold / LIFT seam is `visible = false`"}
const BUTTON_NEW := "(?<![A-Za-z])Button\\.new\\("
## file -> reason: a corner radius that is not glass.
const ALLOWED := {
	"scripts/ui/b/netrun_n3d_marks.gd": "ART: the street picks' die-cut backing under the ChoiceSticker plate (N3D spike 4; the white cut edge is a sticker, not glass)",
	"scripts/ui/b/b_advance_sticker.gd": "ART: the STAY / GO die-cut sticker's body",
	"scripts/ui/b/hand_page.gd": "ART: the fight page's soft drop shadow on the desk",
	"scripts/ui/b/shop_c2_dress.gd": "ART: the shop's pick wash on a deck sticker",
	"scripts/ui/b_hq/b_hq_look.gd": "ART: the paper / card / tile box helper (glass goes through BHqLook.glass)",
	"scripts/ui/b_hq/b_hq_screen.gd": "ART (HQ A8): the slate panels' cut corners, die-cut stickers, price pills, chips, plates and focus ring (the cell's side is never glass)",
}


func _scripts() -> Array[String]:
	var out: Array[String] = []
	for d in DIRS:
		_walk(d, out)
	out.sort()
	return out


func _walk(dir: String, out: Array[String]) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	for f in da.get_files():
		if f.ends_with(".gd"):
			var p: String = dir + "/" + f
			var skip: bool = false
			for part in SKIP_PARTS:
				if p.contains(part):
					skip = true
			if not skip:
				out.append(p)
	for sub in da.get_directories():
		_walk(dir + "/" + sub, out)


func _lines(p: String) -> PackedStringArray:
	return FileAccess.get_file_as_string(p).split("\n")


func test_the_glass_class_is_the_cut_corner() -> void:
	var g := GlassPanel.make(Palette.CELL_ACID)
	var o: PackedVector2Array = GlassPanel.outline(Rect2(0, 0, 100, 40))
	assert_eq(o.size(), 6, "a cut-corner outline: six points")
	assert_eq(o[0], Vector2(GlassPanel.CUT, 0.0), "the top-left corner is cut")
	assert_eq(g.edge, Palette.CELL_ACID)
	assert_true(BStreetFrame.new() is GlassPanel, "the street frame draws with the kit's glass")


func test_no_rounded_style_box_outside_the_art_looks() -> void:
	var bad: Array[String] = []
	for p in _scripts():
		var rel: String = p.trim_prefix("res://")
		if ALLOWED.has(rel):
			continue
		var n: int = 0
		for ln in _lines(p):
			var code: String = ln.get_slice("#", 0)
			if code.contains("corner_radius"):
				bad.append("%s:%d" % [rel, n + 1])
			n += 1
	assert_true(bad.is_empty(), "rounded StyleBoxFlat (use GlassPanel, or add the file to ALLOWED with a reason): " + ", ".join(bad))


func test_glass_fills_never_use_the_rounded_box() -> void:
	var bad: Array[String] = []
	for p in _scripts():
		var n: int = 0
		for ln in _lines(p):
			var code: String = ln.get_slice("#", 0)
			if (code.contains("Look.box(") and code.contains("GLASS")) or code.contains("UiTheme.terminal_box("):
				bad.append("%s:%d" % [p.trim_prefix("res://"), n + 1])
			n += 1
	assert_true(bad.is_empty(), "glass is BHqLook.glass / GlassPanel, not a rounded box: " + ", ".join(bad))


func test_no_bare_default_button() -> void:
	var bad: Array[String] = []
	for p in _scripts():
		var ls: PackedStringArray = _lines(p)
		var re := RegEx.create_from_string(BUTTON_NEW)
		for i in ls.size():
			var code: String = ls[i].get_slice("#", 0)
			if re.search(code) == null:
				continue
			if NEVER_DRAWN.has(p.trim_prefix("res://")) and code.contains("var b := Button.new()") and ls[i - 1].contains("continue"):
				continue
			var ok: bool = false
			for j in range(i, mini(ls.size(), i + LOOK_WINDOW)):
				for w in LOOK_WORDS:
					if ls[j].contains(w):
						ok = true
			if not ok:
				bad.append("%s:%d" % [p.trim_prefix("res://"), i + 1])
	assert_true(bad.is_empty(), "a Button with no kit look (GlassPanel.style_chip, a sticker, or the screen look's styles): " + ", ".join(bad))
