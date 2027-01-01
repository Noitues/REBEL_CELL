class_name FwChipsParity
extends Node
## FWB29: parity of the inverted corp chips against the art kit (NF11). One row per status: the Godot corp chip (FwWheelKitSticker, inverted)
## next to the kit's <STATUS>_corp png at the same scale, and a per-role color comparison (body fill / outline, icon, count) printed as
## PARITY lines. A role whose color differs by more than TOL (per channel, 0..255) is listed as MISMATCH.
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_chips_parity.tscn -- --capture-dir=D:/rc_tmp/fwb29 --kit=<refs/vector/wheel/stickers>

const KIT_DEFAULT := "D:/rc_art/art-pass/docs/handoff/art_fw1/port/refs/vector/wheel/stickers"
const TOL := 6   ## per channel, 0..255 ("a small tolerance")
const SC := 2.0   ## the kit png is 2x of the 106 x 78 viewBox
const VB := Vector2(106, 78)
## [kind, count shown in the kit file (-1 = no count), kit folder name]
const ROWS: Array = [
	["VIRUS", 1, "VIRUS_corp_n1"], ["CORRODE", 2, "CORRODE_corp_n2"], ["WEAKENED", 2, "WEAKENED_corp_n2"], ["TOXIN", 1, "TOXIN_corp_n1"],
	["EXPOSED", 1, "EXPOSED_corp_n1"], ["THORNS", 1, "THORNS_corp_n1"], ["CHARGED", -1, "CHARGED_corp_nocount"], ["CHARGED", 1, "CHARGED_corp_n1"],
]
const BG := Color(0.05, 0.05, 0.07)
const LABEL := Color(0.85, 0.9, 0.95)


## One chip drawn the way the wheel does: the SVG raster (shapes) plus the text through FwSvgText.
class ChipSheet extends Control:
	var cells: Array = []   ## {tex: Texture2D, items: Array[Dictionary], at: Vector2, label: String, kit: Texture2D}

	func _draw() -> void:
		for c: Dictionary in cells:
			var at: Vector2 = c["at"]
			if c["tex"] != null:
				draw_texture(c["tex"], at)
			var place := Transform2D(0.0, Vector2.ONE * FwChipsParity.SC, 0.0, at + FwChipsParity.VB * FwChipsParity.SC * 0.5)
			for it: Dictionary in (c["items"] as Array):
				var moved: Dictionary = it.duplicate()
				moved["xf"] = place * (it["xf"] as Transform2D)
				FwSvgText.draw_item(self, moved)
			if c["kit"] != null:
				draw_texture(c["kit"], at + Vector2(FwChipsParity.VB.x * FwChipsParity.SC + 16.0, 0.0))


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb29"))
	var kit: String = String(args.get("kit", KIT_DEFAULT))
	DirAccess.make_dir_recursive_absolute(dir)
	FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_STYLE_INVERTED
	var sheet := ChipSheet.new()
	var cw: float = VB.x * SC * 2.0 + 16.0 + 24.0
	var ch: float = VB.y * SC + 30.0
	sheet.custom_minimum_size = Vector2(cw * 2.0 + 24.0, ch * 4.0 + 24.0)
	var sv := SubViewport.new()
	sv.size = Vector2i(sheet.custom_minimum_size)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = sheet.custom_minimum_size
	sv.add_child(bg)
	sv.add_child(sheet)
	var mism: PackedStringArray = []
	for i in ROWS.size():
		var r: Array = ROWS[i]
		var kind: String = r[0]
		var n: Variant = null if int(r[1]) < 0 else int(r[1])
		var at := Vector2(12.0 + (i % 2) * cw, 12.0 + (i / 2) * ch + 18.0)
		var markup: String = FwWheelKitSticker.sticker(kind, n, "print", 1.0, 0.0)
		var svg: String = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"%d %d %d %d\" width=\"%d\" height=\"%d\">%s</svg>" % [-53, -39, 106, 78, int(VB.x), int(VB.y), markup]
		var img := Image.new()
		img.load_svg_from_string(svg, SC)
		var kimg: Image = Image.load_from_file("%s/png/%s.png" % [kit, r[2]])
		sheet.cells.append({
			"tex": ImageTexture.create_from_image(img), "items": FwSvgText.parse(svg), "at": at,
			"kit": ImageTexture.create_from_image(kimg) if kimg != null else null, "label": "",
		})
		var lb := Label.new()
		lb.text = "%s  Godot (left) / kit %s (right)" % [kind, r[2]]
		lb.position = at - Vector2(0, 18)
		lb.add_theme_font_size_override("font_size", 13)
		lb.add_theme_color_override("font_color", LABEL)
		sv.add_child(lb)
		mism.append_array(_compare(kind, n, String(r[2]), kit))
	for _i in 8:
		await get_tree().process_frame
	var out: Image = sv.get_texture().get_image()
	out.save_png(dir + "/parity.png")
	print("fw_chips_parity: wrote ", dir + "/parity.png")
	print("MISMATCHES: ", "; ".join(mism) if not mism.is_empty() else "none")
	get_tree().quit(0)


## Colors of one role: the distinct #rrggbb values of its markup (fill and stroke), as lowercase 6-digit strings.
static func hexes(markup: String) -> PackedStringArray:
	var rx := RegEx.new()
	rx.compile("#[0-9a-fA-F]{3,6}\\b")
	var out: PackedStringArray = []
	for m: RegExMatch in rx.search_all(markup):
		var h: String = m.get_string().to_lower()
		if h.length() == 4:
			h = "#%s%s%s%s%s%s" % [h[1], h[1], h[2], h[2], h[3], h[3]]
		if not out.has(h):
			out.append(h)
	IdSort.sort_ids(out)
	return out


## Largest per-channel difference (0..255) of two #rrggbb strings.
static func diff(a: String, b: String) -> int:
	var ca := Color(a)
	var cb := Color(b)
	return int(round(maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b))) * 255.0))


## Largest distance from each color in `a` to its nearest color in `b`, and the reverse (so a missing or extra color shows).
static func set_diff(a: PackedStringArray, b: PackedStringArray) -> int:
	var worst := 0
	for pair: Array in [[a, b], [b, a]]:
		for x: String in pair[0]:
			var best := 255
			for y: String in pair[1]:
				best = mini(best, diff(x, y))
			worst = maxi(worst, best if not (pair[1] as PackedStringArray).is_empty() else 255)
	return worst


func _compare(kind: String, n: Variant, kit_name: String, kit: String) -> PackedStringArray:
	var bad: PackedStringArray = []
	var e: Dictionary = FwWheelKitSticker._entry(kind, "print", n != null)
	var pal: Dictionary = FwWheelKitSticker._palette(e)
	var mine: Dictionary = {}
	for role: String in ["body", "icon"]:
		var part: String = FwWheelKitSticker._inner("%s%s/%s.svg" % [FwWheelKitSticker.DIR, String(e["name"]), role])
		mine[role] = hexes(FwWheelKitSticker._invert_part(part, role, String(pal["dark"]), String(pal["family"])))
	var body_part: String = FwWheelKitSticker._inner("%s%s/body.svg" % [FwWheelKitSticker.DIR, String(e["name"])])
	var inv_body: String = FwWheelKitSticker._invert_part(body_part, "body", String(pal["dark"]), String(pal["family"]))
	mine["count"] = PackedStringArray([String(pal["dark"])]) if n != null else PackedStringArray()
	var roles: Array = ["body", "icon"] + (["count"] if n != null else [])
	for role: String in roles:
		var kt: String = FileAccess.get_file_as_string("%s/%s/%s.svg" % [kit, kit_name, role])
		var kc: PackedStringArray = hexes(kt)
		var d: int = set_diff(mine[role], kc)
		var status: String = "ok" if d <= TOL else "MISMATCH"
		print("PARITY %s %s: godot %s kit %s maxdiff %d %s" % [kit_name, role, mine[role], kc, d, status])
		if d > TOL:
			bad.append("%s %s (godot %s kit %s)" % [kit_name, role, mine[role], kc])
	# Outline vs fill split of the body (the set above would hide a swap).
	var kb: String = FileAccess.get_file_as_string("%s/%s/body.svg" % [kit, kit_name])
	var rx := RegEx.new()
	rx.compile("fill=\"(#[0-9a-fA-F]{3,6})\" stroke=\"(#[0-9a-fA-F]{3,6})\"")
	var km: RegExMatch = rx.search(kb)
	var gm: RegExMatch = rx.search(inv_body)
	if km != null and gm != null:
		var df: int = diff(km.get_string(1), gm.get_string(1))
		var ds: int = diff(km.get_string(2), gm.get_string(2))
		print("PARITY %s body fill %s/%s outline %s/%s (godot/kit) %s" % [kit_name, gm.get_string(1), km.get_string(1), gm.get_string(2), km.get_string(2), "ok" if df <= TOL and ds <= TOL else "MISMATCH"])
		if df > TOL or ds > TOL:
			bad.append("%s body fill/outline" % kit_name)
	return bad
