class_name FwWheelKitSticker
extends RefCounted
## FWB21: the NF8 / NF9 wheel status stickers (CORRODE, WEAKENED, TOXIN, EXPOSED = harms; THORNS, CHARGED = helps) drawn from the
## kit's role parts (kit/vector/wheel/stickers: shadow, body, icon; the count is `<text>`, drawn here from the part's attrs). Glyph and face
## colours are the kit's, never typed here. Placement is the chip rule of FwWheelSvg.chip_slot (FWB24): one chip at rSt; two or more in ONE column on the wedge's center line, the first near the rim, each next one chip height toward the hub, scale 1.0 for 2-3 chips and 0.8 above 3.

const DIR := "vector/wheel/stickers/"
const HARMS: Array[String] = ["CORRODE", "WEAKENED", "TOXIN", "EXPOSED"]   ## after VIRUS / JAM / MARK, kit order
const HELPS: Array[String] = ["THORNS"]                                    ## after block and immunities; CHARGED (a state, no count) follows
const STATE_KIND := "CHARGED"
const REFIT_KIND := "FIELD_REFIT"                                        ## FWB31 (art NF12): a corp wedge whose mode card is kept (`sr` > 0); a status chip placed after the helps, count = sr
const PARTS_SLAP: Array[String] = ["shadow", "body", "icon"]
const PARTS_PRINT: Array[String] = ["body", "icon"]

## FWB27 (designer trial): the corp-side chip style. "print" = dark fill, family-colored outline / icon / count (the kit's print sticker);
## "inverted" = the family color as the fill, outline / icon / count in the dark fill color (roles swapped, colors read from the kit part files).
const CORP_STYLE_PRINT := "print"
const CORP_STYLE_INVERTED := "inverted"
const CORP_CHIP_STYLE := CORP_STYLE_INVERTED

static var corp_style: String = CORP_CHIP_STYLE   ## the live switch (a lab / test may set it; reset to CORP_CHIP_STYLE)
static var _index: Dictionary = {}


## True for a kind this class draws.
static func handles(kind: String) -> bool:
	return kind in HARMS or kind in HELPS or kind == STATE_KIND or kind == REFIT_KIND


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
	var invert: bool = style == "print" and corp_style == CORP_STYLE_INVERTED
	var dark := ""
	var fam := ""
	if invert:
		var pal: Dictionary = _palette(e)
		dark = String(pal["dark"])
		fam = String(pal["family"])
	var s := ""
	var roles: Array[String] = PARTS_PRINT if style == "print" else PARTS_SLAP
	var part_dir: String = String(e["name"])
	for role: String in roles:
		var part: String = _inner("%s%s/%s.svg" % [DIR, part_dir, role])
		s += _invert_part(part, role, dark, fam) if invert else part
	if counted:
		for p: Dictionary in (e["parts_in_paint_order"] as Array):
			if String(p["role"]) == "count":
				var at: Dictionary = p["attrs"]
				s += FwWheelSvg.tx(float(at["x"]), float(at["y"]), str(int(n)), {"f": String(at["family"]), "w": float(at["weight"]), "fs": float(at["fs"]), "c": dark if invert else String(at["fill"])})
	return "<g transform=\"rotate(%s) scale(%s)\">%s</g>" % [FwWheelSvg.fx(tilt, 1), FwWheelSvg.fx(sc, 3), s]


## FWB27: the print sticker's own colors from its kit part files: `dark` = the body fill, `family` = the icon's family color (layers.json glyph_colour, else the body outline color).
static func _palette(e: Dictionary) -> Dictionary:
	var body: String = _inner("%s%s/body.svg" % [DIR, String(e["name"])])
	var rx := RegEx.new()
	rx.compile("fill=\"(#[0-9a-fA-F]{3,6})\" stroke=\"(#[0-9a-fA-F]{3,6})\"")
	var m: RegExMatch = rx.search(body)
	var fam: String = String(e.get("glyph_colour", ""))
	if fam == "" and m != null:
		fam = m.get_string(2)
	return {"dark": m.get_string(1) if m != null else "#000000", "family": fam}


## FWB27: one part with its colors swapped. Body: fill = family, outline = dark. Icon: family shapes -> dark, black details -> family, white details -> dark.
static func _invert_part(markup: String, role: String, dark: String, fam: String) -> String:
	if role == "body":
		var rx := RegEx.new()
		rx.compile("fill=\"#[0-9a-fA-F]{3,6}\" stroke=\"#[0-9a-fA-F]{3,6}\"")
		return rx.sub(markup, "fill=\"%s\" stroke=\"%s\"" % [fam, dark], true)
	if role != "icon":
		return markup
	var out: String = markup.replace(fam, "@D@")
	out = out.replace("\"#000\"", "\"@F@\"").replace("\"#fff\"", "\"@D@\"")
	return out.replace("@D@", dark).replace("@F@", fam)
