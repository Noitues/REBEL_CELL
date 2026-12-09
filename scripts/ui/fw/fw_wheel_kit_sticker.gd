class_name FwWheelKitSticker
extends RefCounted
## FWB21: the NF8 / NF9 wheel status stickers (CORRODE, WEAKENED, TOXIN, EXPOSED = harms; THORNS, CHARGED = helps) drawn from the
## kit's role parts (kit/vector/wheel/stickers: shadow, body, icon; the count is `<text>`, drawn here from the part's attrs). Glyph and face
## colours are the kit's, never typed here. Placement is the chip rule of FwWheelSvg.chip_slot (FWB24): one chip at rSt; two or more in ONE column on the wedge's center line, the first near the rim, each next one chip height toward the hub, scale 1.0 for 2-3 chips and 0.8 above 3.

const DIR := "vector/wheel/stickers/"
const HARMS: Array[String] = ["CORRODE", "WEAKENED", "TOXIN", "EXPOSED"]   ## after VIRUS / JAM / MARK, kit order
const HELPS: Array[String] = ["THORNS"]                                    ## after block and immunities; CHARGED (a state, no count) follows
const STATE_KIND := "CHARGED"
const PARTS_SLAP: Array[String] = ["shadow", "body", "icon"]
const PARTS_PRINT: Array[String] = ["body", "icon"]

static var _index: Dictionary = {}


## True for a kind this class draws.
static func handles(kind: String) -> bool:
	return kind in HARMS or kind in HELPS or kind == STATE_KIND


## The inner markup (no <svg> wrapper) of a kit part file, empty when it is missing.
static func _inner(rel: String) -> String:
	var t: String = FwKit.kit_text(rel)
	var a: int = t.find("</defs>")
	var b: int = t.rfind("</svg>")
	if a < 0 or b < 0:
		return ""
	return t.substr(a + 7, b - a - 7)


## The kit entry of `kind` in `style` (slap / print) that carries a count (or none for the CHARGED state).
static func _entry(kind: String, style: String, counted: bool) -> Dictionary:
	if _index.is_empty():
		for e: Dictionary in (FwKit.json(DIR + "layers.json").get("stickers", []) as Array):
			var key: String = "%s|%s|%s" % [e["kind"], e["style"], e.get("count") != null]
			if not _index.has(key):
				_index[key] = e
	return _index.get("%s|%s|%s" % [kind, style, counted], {})


## One sticker at the origin (the caller translates; FwWheelSvg.status_sticker re-wraps this group with its translate, and FWB25 rotates a rim chip to the arc tangent). `n` is the stack count (null for the CHARGED state), `tilt` the slap tilt in degrees.
static func sticker(kind: String, n: Variant, style: String, sc: float, tilt: float) -> String:
	var counted: bool = n != null
	var e: Dictionary = _entry(kind, style, counted)
	if e.is_empty():
		return ""
	var s := ""
	var roles: Array[String] = PARTS_PRINT if style == "print" else PARTS_SLAP
	var part_dir: String = String(e["name"])
	for role: String in roles:
		s += _inner("%s%s/%s.svg" % [DIR, part_dir, role])
	if counted:
		for p: Dictionary in (e["parts_in_paint_order"] as Array):
			if String(p["role"]) == "count":
				var at: Dictionary = p["attrs"]
				s += FwWheelSvg.tx(float(at["x"]), float(at["y"]), str(int(n)), {"f": String(at["family"]), "w": float(at["weight"]), "fs": float(at["fs"]), "c": String(at["fill"])})
	return "<g transform=\"rotate(%s) scale(%s)\">%s</g>" % [FwWheelSvg.fx(tilt, 1), FwWheelSvg.fx(sc, 3), s]
