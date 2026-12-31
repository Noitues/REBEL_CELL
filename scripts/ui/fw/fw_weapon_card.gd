class_name FwWeaponCard
extends Control
## WS1 (art NF34 / NF35 / NF36, designer 2026-12-11 "Send it now"): one workshop weapon / device as a die-cut sticker in the shape of its kind (no
## panel). Layers, bottom to top, as the kit's compositor (export_nf34.py, constants in workshop/card_compose.json): shadow (rest | lifted), rim, family fill (colour + halftone + highlight, clipped by the kind's mask), detail, glyph disc, big number with its picto, family
## chip with rarity pips and the "?" disc, the tilted name banner, the paper tag with the grid diagram and two tapes, two badge plates, the price tag.
## States: rest; hover = the kit peel (StickerFx); selected = the kit lift (StickerFx) (no glow, no outline: KVG4); can't afford = grey body and the hazard strip "NEED n CREDITS".
## View only (Call Down): the screen gives it what to show; a click emits `pressed` (Signal Up). The node is the kit's 202 x 252 layer (card 178 x 228
## in a 12 px margin) at 1 px per card px; the 2x pngs are drawn at half size.

signal pressed()

const KIT_REL := "workshop/"
## Offsets round a stroked glyph, and the radius (supersampled px) up to which one ring is enough.
const STROKE_DIRS: int = 16
const STROKE_ONE_RING: float = 5.0
const GRID_COLS: int = 7
const GRID_ROWS: int = 5

## What the card shows (the screen sets it through `setup`).
var card_id: String = ""
var kind: String = ""
var family: String = ""
var title: String = ""
var numbers: Array[Dictionary] = []
var price: int = 0
## Credits short of buying it: 0 = affordable. > 0 draws the grey body and the hazard strip "NEED n CREDITS".
var need: int = 0
var selected: bool = false:
	set(v):
		selected = v
		if fx != null:
			fx.set_lifted(v)
var hovered: bool = false
var rarity_pips: int = 0
var family_text: String = ""
var need_text: String = ""
var price_text: String = ""
var help_text: String = ""
## KVG6: false in the archive, where the card has no price (the price tag is not drawn).
var show_price: bool = true

static var _cp: Dictionary = {}
static var _fill_cache: Dictionary = {}
var _spec: Dictionary = {}


## Compose constants (card_compose.json).
static func cp() -> Dictionary:
	if _cp.is_empty():
		_cp = FwKit.json(FwWeaponCardModel.COMPOSE_REL)
	return _cp


static func _col(arr: Array) -> Color:
	var a: float = float(arr[3]) / 255.0 if arr.size() > 3 else 1.0
	return Color(float(arr[0]) / 255.0, float(arr[1]) / 255.0, float(arr[2]) / 255.0, a)


static func _c(name: String) -> Color:
	return _col((cp()["colours"] as Dictionary)[name])


static func _tex(rel: String) -> Texture2D:
	return FwKit.texture(KIT_REL + rel)


## Shows card `p_id` (a kit id) of content `res` with the already resolved words. `p_need` = the credits the player is short of (0 = can buy).
func setup(p_id: String, res: Resource, cfg: BRaidConfigData, p_title: String, p_price: int, p_need: int, p_selected: bool, p_help: String = "") -> void:
	card_id = p_id
	var e: Dictionary = FwWeaponCardModel.entry(p_id)
	kind = String(e.get("kind", ""))
	family = FwWeaponCardModel.family_of(p_id, res)
	family_text = FwWeaponCardModel.family_word(family).to_upper()
	title = p_title.to_upper()
	numbers = FwWeaponCardModel.numbers(p_id, res, cfg)
	price = p_price
	price_text = TranslationServer.translate("$%d") % p_price
	need = p_need
	need_text = (TranslationServer.translate("Need %d Credits") % p_need).to_upper() if p_need > 0 else ""
	selected = p_selected
	rarity_pips = FwWeaponCardModel.pips_of(res)
	help_text = p_help
	_spec = e.get("diagram", {})
	var lay: Array = cp()["layer"]
	custom_minimum_size = Vector2(float(lay[0]), float(lay[1]))
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not mouse_entered.is_connected(_on_enter):
		mouse_entered.connect(_on_enter)
		mouse_exited.connect(_on_exit)
		focus_entered.connect(_on_focus.bind(true))
		focus_exited.connect(_on_focus.bind(false))
	if help_text != "":
		UiTip.note(self, help_text)
	if fx == null:
		fx = StickerFx.attach(self)
		fx.visibility_changed.connect(queue_redraw)
	fx.set_painter(_paint, card_rect(), _mg_px())
	fx.set_disabled(false)
	fx.set_lifted(selected)
	fx.invalidate()
	queue_redraw()


## STFX2: the sticker's overlay (hover peels a corner, a selected card lifts, the kit's numbers).
var fx: StickerFx = null


func _mg_px() -> float:
	return float((FwKit.json(FwWeaponCardModel.KINDS_REL) as Dictionary)["margin"])


func _on_focus(on: bool) -> void:
	if fx != null:
		if on:
			fx.focus_enter()
		else:
			fx.focus_exit()
	queue_redraw()


## The card rect (178 x 228) in this node's coordinates.
func card_rect() -> Rect2:
	var m: float = float((FwKit.json(FwWeaponCardModel.KINDS_REL) as Dictionary)["margin"])
	var cd: Array = (FwKit.json(FwWeaponCardModel.KINDS_REL) as Dictionary)["card"]
	return Rect2(m, m, float(cd[0]), float(cd[1]))


## True while the card is drawn lifted (hovered, focused or selected).
func is_lifted() -> bool:
	return hovered or selected or has_focus()


## What is drawn, for the tests and the capture: id, kind, family, numbers, price, state and the strip's words.
func shown() -> Dictionary:
	return {"id": card_id, "kind": kind, "family": family, "title": title, "numbers": numbers, "price": price, "price_text": price_text,
		"poor": need > 0, "need": need, "need_text": need_text, "selected": selected, "lifted": is_lifted(), "chip": family_text, "pips": rarity_pips}


func _on_enter() -> void:
	hovered = true
	if fx != null:
		fx.hover_enter(get_local_mouse_position())
	queue_redraw()


func _on_exit() -> void:
	hovered = false
	if fx != null:
		fx.hover_exit()
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (ev as InputEventMouseButton).pressed:
		pressed.emit()
		accept_event()
	elif ev.is_action_pressed("ui_accept"):
		pressed.emit()
		accept_event()


func _has_point(p: Vector2) -> bool:
	return card_rect().has_point(p)


# --- drawing -------------------------------------------------------------------------------------------------------------------------------

var _lift := Vector2.ZERO   ## where this node's (0, 0) lands on the canvas being painted (STFX2: the lift itself is the StickerFx's)
var _cur := Transform2D.IDENTITY
var _ci: CanvasItem = null  ## the canvas being painted: this node, or the StickerFx's snapshot
var _mg: float = 12.0


func _draw() -> void:
	_paint(self, Vector2.ZERO)


## STFX2: paints the sticker at rest onto `ci` (this node, or the StickerFx's snapshot) with this node's (0, 0) at `origin`. Hover is the
## kit's peel, select the kit's lift (StickerFx); no 7 px lift of its own, no glow, no outline.
func _paint(ci: CanvasItem, origin: Vector2) -> void:
	_ci = ci
	if kind == "":
		return
	var P: Dictionary = cp()
	_mg = float((FwKit.json(FwWeaponCardModel.KINDS_REL) as Dictionary)["margin"])
	_lift = origin
	var K: Dictionary = (FwKit.json(FwWeaponCardModel.KINDS_REL)["kinds"] as Dictionary)[kind]
	var LO: Dictionary = FwKit.json(FwWeaponCardModel.KINDS_REL)["layout"]
	var lay := Rect2(Vector2.ZERO, custom_minimum_size)
	_xf(Transform2D.IDENTITY)
	_ci.draw_texture_rect(_tex("kinds/png2x/%s_%s.png" % [kind, "shadow"]), lay, false)
	_ci.draw_texture_rect(_tex("kinds/png2x/%s_rim.png" % kind), lay, false)
	var fill: Texture2D = _fill()
	if fill != null:
		_ci.draw_texture_rect(fill, lay, false)
	_ci.draw_texture_rect(_tex("kinds/png2x/%s_detail.png" % kind), lay, false)
	_glyph(K)
	_big_number(K)
	_chip_and_q(K)
	_banner(LO)
	_paper_tag(LO)
	_badges(LO)
	if show_price:
		_price_tag(LO)
	if need > 0:
		_poor_strip(K)
	_ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_ci = self


func _xf(t: Transform2D) -> void:
	_cur = Transform2D(0.0, _lift) * t
	_ci.draw_set_transform_matrix(_cur)


## The family fill clipped by the kind's mask: colour, halftone dots (30 % toward ink), highlight. Grey-violet when it can't be bought.
func _fill() -> Texture2D:
	var key: String = "%s|%s|%s" % [kind, family, need > 0]
	if _fill_cache.has(key):
		return _fill_cache[key]
	var P: Dictionary = cp()
	var base: Color = FwKit.col(String((FwKit.json(FwWeaponCardModel.FAMILIES_REL)["colours"] as Dictionary)[family]))
	if need > 0:
		var po: Dictionary = P["poor"]
		var lw: Array = po["luma"]
		var g: int = int(base.r8 * float(lw[0]) + base.g8 * float(lw[1]) + base.b8 * float(lw[2]))
		var k: float = float(po["keep"])
		var m: float = float(po["grey"])
		base = Color.from_rgba8(int(g * m + base.r8 * k), int(g * m + base.g8 * k), int(g * m + base.b8 * k))
	var mask: Image = FwKit.load_png("%s/%skinds/png2x/%s_mask.png" % [FwKit.KIT_DIR, KIT_REL, kind])
	var dots: Image = FwKit.load_png("%s/%sfill/png2x/halftone.png" % [FwKit.KIT_DIR, KIT_REL])
	var hl: Image = FwKit.load_png("%s/%sfill/png2x/highlight.png" % [FwKit.KIT_DIR, KIT_REL])
	if mask == null or dots == null or hl == null:
		_fill_cache[key] = null
		return null
	for im: Image in [mask, dots, hl]:
		im.convert(Image.FORMAT_RGBA8)
	var r := Rect2i(Vector2i.ZERO, mask.get_size())
	var body: Image = Image.create(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
	body.fill(base)
	var t: float = float(P["dots_tone"])
	var tone: Color = base.lerp(_c("ink"), absf(t))  # dots_tone is negative: toward ink
	var ink_img: Image = Image.create(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
	ink_img.fill(Color(tone, 1.0))
	body.blend_rect_mask(ink_img, dots, r, Vector2i.ZERO)
	body.blend_rect(hl, r, Vector2i.ZERO)
	var out: Image = Image.create(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8)
	out.blend_rect_mask(body, mask, r, Vector2i.ZERO)
	out.generate_mipmaps()
	var tex := ImageTexture.create_from_image(out)
	_fill_cache[key] = tex
	return tex


func _at(x: float, y: float) -> Vector2:
	return Vector2(_mg + x, _mg + y)


## A filled rounded box (a disc when the rect is square and `radius` is half of it), with an optional inside border.
func _box(r: Rect2, fill: Color, border: Variant = null, bw: float = 0.0, radius: float = 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(int(ceil(radius)))
	sb.anti_aliasing = true
	if bw > 0.0 and border != null:
		sb.border_color = border
		sb.set_border_width_all(maxi(1, int(round(bw))))
	_ci.draw_style_box(sb, r)


func _disc(c: Vector2, r: float, fill: Color, border: Variant = null, bw: float = 0.0) -> void:
	_box(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), fill, border, bw, r)


func _glyph(K: Dictionary) -> void:
	var P: Dictionary = cp()["glyph"]
	var g: Array = K["glyph"]
	var gr: float = float(g[2])
	_xf(Transform2D.IDENTITY)
	_disc(_at(float(g[0]), float(g[1])), gr + float(P["disc_extra"]), _c("paper"), _c("ink"), float(P["disc_w"]))
	var sz: float = 2.0 * gr * float(P["size_ratio"])
	var e: Dictionary = FwWeaponCardModel.entry(card_id)
	var t: Texture2D = _tex("glyphs/png2x/%s.png" % String(e.get("glyph", "")))
	if t != null:
		_ci.draw_texture_rect(t, Rect2(_at(float(g[0]), float(g[1])) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false)


## Text at card px (cx, cy) centred on the ink (`ink_mid`) or the font's middle, rim (paper) + ink outline + fill, rotated `deg` (kit sense: anticlockwise
## positive). Drawn SUPERSAMPLE times larger under a scaled transform so fractional sizes stay sharp.
func _text(font_name: String, px: float, txt: String, cx: float, cy: float, fill: Color, rim: float, ink: float, deg: float = 0.0,
		ink_mid: bool = false, rim_col: Variant = null, left: bool = false) -> float:
	var P: Dictionary = cp()
	var ss: int = int(P["text_supersample"])
	var f: Font = FwKit.font_for(font_name)
	var fs: int = maxi(1, int(round(px * ss)))
	var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var fm: Dictionary = (P["fonts"] as Dictionary)[font_name]
	var up: float = float(fm["ink_mid_em" if ink_mid else "mid_em"]) * fs
	_xf(Transform2D(deg_to_rad(-deg), Vector2(1.0 / ss, 1.0 / ss), 0.0, _at(cx, cy)))
	var pos := Vector2(0.0 if left else -w * 0.5, up)
	var pap: Color = rim_col if rim_col != null else _c("paper")
	if rim > 0.0:
		_stroke(f, pos, txt, fs, (rim + ink) * ss, pap)
	if ink > 0.0:
		_stroke(f, pos, txt, fs, ink * ss, _c("ink"))
	_ci.draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fill)
	_xf(Transform2D.IDENTITY)
	return w / ss


## A stroke of radius `r` (in the current, supersampled units) round the text, as the kit's PIL stroke: the glyphs drawn at offsets on a ring, and on a
## half ring for the wide ones (Godot's own outline size stops at about a pixel, so it cannot make the kit's 4 px rim).
func _stroke(f: Font, pos: Vector2, txt: String, fs: int, r: float, col: Color) -> void:
	var rings: Array = [r] if r <= STROKE_ONE_RING else [r, r * 0.5]
	for ring in rings:
		for i in STROKE_DIRS:
			var a: float = TAU * float(i) / float(STROKE_DIRS)
			_ci.draw_string(f, pos + Vector2(cos(a), sin(a)) * ring, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _big_number(K: Dictionary) -> void:
	if numbers.is_empty():
		return
	var B: Dictionary = cp()["bignum"]
	var n: Array = K["num"]
	var nx: float = float(n[0])
	var ny: float = float(n[1])
	var ns: float = float(n[2])
	_text("Anton", ns, str(int(numbers[0]["v"])), nx, ny, _c("white"), float(B["rim"]), float(B["ink"]), 0.0, true)
	var np: Array = K.get("npic", [null, null])
	var px: float = nx + ns * float(B["picto_dx_em"])
	var py: float = ny + ns * float(B["picto_dy_em"])
	if np[0] != null:
		px = nx + float(np[0])
		py = ny + float(np[1])
	var r: float = float(B["picto_r"])
	_xf(Transform2D.IDENTITY)
	_disc(_at(px, py), r, _c("paper"), _c("ink"), float(B["disc_w"]))
	var t: Texture2D = _tex("pictos/png2x/%s.png" % String(numbers[0]["pic"]))
	if t != null:
		var s: float = 2.0 * r * float(B["picto_ratio"])
		_ci.draw_texture_rect(t, Rect2(_at(px, py) - Vector2(s, s) * 0.5, Vector2(s, s)), false)


func _chip_and_q(K: Dictionary) -> void:
	var C: Dictionary = cp()["chip"]
	var ch: Array = K["chip"]
	var f: Font = FwKit.font_for("Anton")
	var ss: int = int(cp()["text_supersample"])
	var fw: float = f.get_string_size(family_text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(float(C["font_px"]) * ss))).x / ss
	var cw: float = fw + float(C["pad"]) + (rarity_pips * float(C["pip_w"]) + float(C["pip_extra"]) if rarity_pips > 0 else 0.0)
	var ch_h: float = float(C["h"])
	var x0: float = float(ch[0])
	var y0: float = float(ch[1])
	_xf(Transform2D.IDENTITY)
	_box(Rect2(_at(x0, y0), Vector2(cw, ch_h)), _c("paper"), _c("ink"), float(C["w"]), float(C["radius"]))
	_text("Anton", float(C["font_px"]), family_text, x0 + float(C["text_dx"]), y0 + float(C["text_dy"]), _c("ink"), 0.0, 0.0, 0.0, false,
		null, true)
	var fam: Color = FwKit.col(String((FwKit.json(FwWeaponCardModel.FAMILIES_REL)["colours"] as Dictionary)[family]))
	var pip: Color = fam.lerp(_c("ink"), -float(C["pip_tone"]))
	_xf(Transform2D.IDENTITY)
	for q in rarity_pips:
		_disc(_at(x0 + float(C["text_dx"]) + fw + 5.0 + q * float(C["pip_w"]), y0 + float(C["pip_dy"])), float(C["pip_r"]), pip, _c("ink"),
			float(C["pip_line"]))
	var Q: Dictionary = cp()["q"]
	var qq: Array = K["q"]
	_disc(_at(float(qq[0]), float(qq[1])), float(Q["r"]), _c("paper"), _c("ink"), float(Q["w"]))
	_text("Permanent Marker", float(Q["font_px"]), "?", float(qq[0]), float(qq[1]) + float(Q["dy"]), _c("ink"), 0.0, 0.0)


func _banner(LO: Dictionary) -> void:
	var B: Dictionary = cp()["banner"]
	var ss: int = int(cp()["text_supersample"])
	var f: Font = FwKit.font_for("Anton")
	var px: float = float(B["font_px"])
	var w: float = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(px * ss))).x / ss
	if w > float(B["max_w"]):
		px = px * float(B["max_w"]) / w
	var b: Array = LO["banner"]
	_text("Anton", px, title, float(b[0]), float(b[1]), _c("yellow"), float(B["rim"]), float(B["ink"]), float(b[2]), true)


func _paper_tag(LO: Dictionary) -> void:
	var T: Dictionary = cp()["tag"]
	var tg: Array = LO["tag"]
	var sz: Array = LO["tag_size"]
	var tw: float = float(sz[0])
	var th: float = float(sz[1])
	var ctr: Vector2 = _at(float(tg[0]) + tw * 0.5, float(tg[1]) + th * 0.5)
	var rot: float = deg_to_rad(-float(tg[2]))
	var half := Vector2(tw, th) * 0.5
	var paper: Texture2D = _tex("tag/png2x/paper.png")
	var sh: Dictionary = cp()["shadow"]
	_xf(Transform2D(rot, Vector2.ONE, 0.0, ctr + Vector2(float(sh["dx"]), float(sh["dy"]))))
	_ci.draw_texture_rect(paper, Rect2(-half, Vector2(tw, th)), false, Color(FwKit.BLACK, float(sh["alpha"])))
	_xf(Transform2D(rot, Vector2.ONE, 0.0, ctr))
	_ci.draw_texture_rect(paper, Rect2(-half, Vector2(tw, th)), false)
	_diagram(-half)
	var tape: Texture2D = _tex("tag/png2x/tape.png")
	for tp: Array in T["tape_at"]:
		var at := Vector2(float(tp[0]), float(tp[1])) - half
		var ts: Vector2 = tape.get_size() * 0.5
		_ci.draw_set_transform_matrix(Transform2D(0.0, _lift) * Transform2D(rot, Vector2.ONE, 0.0, ctr) * Transform2D(deg_to_rad(-float(T["tape_deg"])),
			Vector2.ONE, 0.0, at))
		_ci.draw_texture_rect(tape, Rect2(-ts * 0.5, ts), false)
	_xf(Transform2D.IDENTITY)


## The grid diagram of the kit's NF26 grammar, drawn on the tag from the spec (`o` = the tag's top-left in the tag's own rotated frame).
func _diagram(o: Vector2) -> void:
	var D: Dictionary = cp()["diagram"]
	var T: Dictionary = cp()["tag"]
	var gc: float = float(T["cell"])
	var org: Array = T["origin"]
	var X0: float = float(org[0])
	var Y0: float = float(org[1])
	var fc: Color = FwKit.col(String((FwKit.json(FwWeaponCardModel.FAMILIES_REL)["colours"] as Dictionary)[family]))
	var ink: Color = _c("ink")
	var amb: Color = _c("amber")
	var s: Dictionary = _spec
	if s.is_empty():
		return
	var ctr := func(k: float, r: float) -> Vector2: return o + Vector2(X0 + k * gc + gc * 0.5, Y0 + r * gc + gc * 0.5)
	var cell := func(k: float, r: float, col: Color, inset: float) -> void:
		_ci.draw_rect(Rect2(o + Vector2(X0 + k * gc + inset, Y0 + r * gc + inset), Vector2(gc - 2.0 * inset, gc - 2.0 * inset)), col)
	for r in GRID_ROWS:
		for k in GRID_COLS:
			_ci.draw_rect(Rect2(o + Vector2(X0 + k * gc, Y0 + r * gc), Vector2(gc, gc)), _c("grid_line"), false, float(D["grid_w"]))
	for c: Array in s.get("roads", []):
		cell.call(float(c[0]), float(c[1]), _c("road"), 0.5)
	var reach: Array = s.get("reach", [])
	for c: Array in reach:
		cell.call(float(c[0]), float(c[1]), Color(fc, float(D["reach_alpha"]) / 255.0), 0.0)
	for c: Array in s.get("blast", []):
		cell.call(float(c[0]), float(c[1]), Color(amb, float(D["blast_alpha"]) / 255.0), 0.0)
	if not reach.is_empty():
		var x0: float = 99.0
		var y0: float = 99.0
		var x1: float = -1.0
		var y1: float = -1.0
		for c: Array in reach:
			x0 = minf(x0, float(c[0]))
			y0 = minf(y0, float(c[1]))
			x1 = maxf(x1, float(c[0]))
			y1 = maxf(y1, float(c[1]))
		_ci.draw_rect(Rect2(o + Vector2(X0 + x0 * gc, Y0 + y0 * gc), Vector2((x1 - x0 + 1.0) * gc, (y1 - y0 + 1.0) * gc)), ink, false, float(D["box_w"]))
	var gun: Variant = s.get("gun")
	if int(s.get("aura", 0)) != 0:
		var g: Array = gun if gun != null else [3, 2]
		for rr in [1, 2]:
			_ci.draw_arc(ctr.call(float(g[0]), float(g[1])), rr * gc, 0.0, TAU, 48, Color(fc, float(D["aura_alpha"]) / 255.0), float(D["aura_w"]), true)
	for a: Array in s.get("arcs", []):
		var p0: Vector2 = ctr.call(float(a[0][0]), float(a[0][1]))
		var p1: Vector2 = ctr.call(float(a[1][0]), float(a[1][1]))
		var mid: Vector2 = (p0 + p1) * 0.5
		_ci.draw_polyline(PackedVector2Array([p0, mid + Vector2(-1.5, -3.0), mid + Vector2(1.5, 3.0), p1]), amb, float(D["arc_w"]), true)
	var walls: Array = s.get("walls", [])
	var wh: float = float(D["wall_half"])
	for w: Array in walls:
		var p: Vector2 = ctr.call(float(w[0]), float(w[1]))
		_box(Rect2(p - Vector2(wh, wh), Vector2(wh, wh) * 2.0), _c("wall"), ink, float(D["wall_line"]), 0.0)
		_ci.draw_line(p - Vector2(wh, 0), p + Vector2(wh, 0), ink, float(D["wall_cross"]))
		_ci.draw_line(p - Vector2(0, wh), p, ink, float(D["wall_cross"]))
	if gun != null:
		var p: Vector2 = ctr.call(float(gun[0]), float(gun[1]))
		var gh: float = float(D["gun_half"])
		_box(Rect2(p - Vector2(gh, gh), Vector2(gh, gh) * 2.0), _c("gun_box"), ink, float(D["gun_line"]), 0.0)
		_disc(p, float(D["gun_dot"]), fc, ink, float(D["gun_dot_w"]))
	for e: Array in s.get("enemies", []):
		var p: Vector2 = ctr.call(float(e[0]), float(e[1]))
		if not walls.is_empty() and gun == null:
			var d: float = float(D["enemy_cross"])
			_ci.draw_line(p + Vector2(-d, -d), p + Vector2(d, d), ink, float(D["enemy_cross_w"]), true)
			_ci.draw_line(p + Vector2(-d, d), p + Vector2(d, -d), ink, float(D["enemy_cross_w"]), true)
		else:
			_disc(p, float(D["enemy_r"]), _c("red"), ink, float(D["enemy_w"]))
	var shot: Variant = s.get("shot")
	if shot != null and gun != null:
		var g0: Vector2 = ctr.call(float(gun[0]), float(gun[1]))
		var to: Array = (shot as Dictionary)["to"]
		var t0: Vector2 = ctr.call(float(to[0]), float(to[1]))
		match String((shot as Dictionary)["t"]):
			"cone":
				_ci.draw_colored_polygon(PackedVector2Array([g0, t0 + Vector2(-3, -3), t0 + Vector2(3, 4)]), Color(amb, float(D["cone_alpha"]) / 255.0))
			"ticks":
				for q in 3:
					_disc(g0 + (t0 - g0) * (0.3 + q * 0.2), float(D["tick_r"]), amb)
			"pierce":
				_ci.draw_line(g0, t0 + Vector2(float(D["pierce_dx"]), 0.0), amb, float(D["pierce_w"]), true)
			"ramp":
				for q in 4:
					_ci.draw_rect(Rect2(g0 + Vector2(6.0 + q * 3.4, 4.0 - q * 1.6 - 1.5), Vector2(2.4, 1.5 + q * 1.6)), amb)
			"blast":
				_ci.draw_line(g0, t0, amb, float(D["blast_w"]), true)
	for m: Dictionary in s.get("marks", []):
		_mark(ctr.call(float((m["cell"] as Array)[0]), float((m["cell"] as Array)[1])), String(m["m"]), ink, amb)
	for tx: Dictionary in s.get("texts", []):
		var p: Vector2 = ctr.call(float((tx["cell"] as Array)[0]), float((tx["cell"] as Array)[1]))
		var hot: bool = bool(tx.get("hot", false))
		_diagram_text(p + Vector2(0.0, 0.6), String(tx["t"]), float(D["text_hot_px"]) if hot else float(D["text_px"]), hot, float(D["text_hot_rim"]))


## One mark glyph at the centre `p` of its cell.
func _mark(p: Vector2, t: String, ink: Color, amb: Color) -> void:
	var x: float = p.x
	var y: float = p.y
	match t:
		"snow":
			for a in 3:
				var d: float = a * PI / 3.0
				_ci.draw_line(p + Vector2(cos(d), sin(d)) * 4.0, p - Vector2(cos(d), sin(d)) * 4.0, _c("snow"), 1.0, true)
		"plug":
			_ci.draw_rect(Rect2(x - 3, y - 4.4, 6, 3.4), ink)
			_ci.draw_line(Vector2(x, y - 1), Vector2(x, y + 4), ink, 1.2)
		"chip":
			_ci.draw_rect(Rect2(x - 3.5, y - 3.5, 7, 7), ink, false, 1.1)
			_disc(p, 1.0, ink)
		"shield":
			_ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, y - 4), Vector2(x + 4, y - 4), Vector2(x + 4, y), Vector2(x, y + 5), Vector2(x - 4, y)]),
				_c("shield"))
		"cross", "x":
			var d2: float = 4.0 if t == "cross" else 3.5
			var w2: float = 1.2 if t == "cross" else 1.3
			_ci.draw_line(p + Vector2(-d2, -d2), p + Vector2(d2, d2), ink, w2, true)
			_ci.draw_line(p + Vector2(-d2, d2), p + Vector2(d2, -d2), ink, w2, true)
		"gate":
			_ci.draw_line(Vector2(x, y + 4), p, ink, 1.2)
			_ci.draw_line(p, Vector2(x - 4, y - 4), ink, 1.2)
			_ci.draw_line(p, Vector2(x + 4, y - 4), ink, 1.2)
		"big":
			_disc(p, 4.4, _c("red"), ink, 0.9)
		"coin":
			_disc(p + Vector2(3, -3), 2.4, _c("yellow"), ink, 0.7)
		"snail":
			_disc(p + Vector2(0, 1), 3.2, _c("snail"), ink, 0.8)
			_ci.draw_line(Vector2(x - 4, y + 4), Vector2(x + 4, y + 4), ink, 1.0)
		"worm":
			_ci.draw_polyline(PackedVector2Array([Vector2(x - 4, y + 2), Vector2(x - 1, y - 2), Vector2(x + 1, y + 2), Vector2(x + 4, y - 2)]), _c("worm"), 1.6, true)
		"flame":
			_ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 5), Vector2(x + 3.4, y), Vector2(x + 2.4, y + 4), Vector2(x - 2.4, y + 4), Vector2(x - 3.4, y)]),
				_c("flame"))
		"spikes":
			for q in [-3, 0, 3]:
				_ci.draw_colored_polygon(PackedVector2Array([Vector2(x + q - 1.4, y + 4), Vector2(x + q + 1.4, y + 4), Vector2(x + q, y - 4)]), ink)
		"wave":
			for rr in [3.0, 6.0]:
				_ci.draw_arc(p, rr, 0.0, TAU, 32, ink, 0.8, true)
		"bolt":
			_ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 1, y - 5), Vector2(x - 3, y + 1), Vector2(x, y + 1), Vector2(x - 1, y + 5), Vector2(x + 3, y - 1),
				Vector2(x, y - 1)]), amb)
		"tar":
			var pts := PackedVector2Array()
			for i in 20:
				pts.append(Vector2(x + 4.4 * cos(i * TAU / 20.0), y + 1.0 + 3.0 * sin(i * TAU / 20.0)))
			_ci.draw_colored_polygon(pts, ink)
		"drone":
			_disc(p, 2.4, ink)
			_ci.draw_line(Vector2(x - 4, y), Vector2(x + 4, y), ink, 0.9)


func _diagram_text(p: Vector2, txt: String, px: float, hot: bool, rim: float) -> void:
	var ss: int = int(cp()["text_supersample"])
	var f: Font = FwKit.font_for("Permanent Marker")
	var fs: int = int(round(px * ss))
	var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var up: float = float((cp()["fonts"] as Dictionary)["Permanent Marker"]["mid_em"]) * fs
	# the tag's frame is the current draw transform: this string is drawn under it, scaled down by the supersample
	_ci.draw_set_transform_matrix(_cur * Transform2D(0.0, Vector2(1.0 / ss, 1.0 / ss), 0.0, p))
	if hot:
		_stroke(f, Vector2(-w * 0.5, up), txt, fs, rim * ss, _c("ink"))
	_ci.draw_string(f, Vector2(-w * 0.5, up), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _c("white") if hot else _c("ink"))
	_ci.draw_set_transform_matrix(_cur)


func _badges(LO: Dictionary) -> void:
	var Bd: Dictionary = cp()["badge"]
	var bs: Array = LO["badge_size"]
	var fam: Color = FwKit.col(String((FwKit.json(FwWeaponCardModel.FAMILIES_REL)["colours"] as Dictionary)[family]))
	var dk: Color = fam.lerp(_c("ink"), -float(Bd["tone"]))
	var rest: Array[Dictionary] = []
	for i in range(1, mini(3, numbers.size())):
		rest.append(numbers[i])
	var slots: Array = LO["badges"]
	for i in rest.size():
		var s: Array = slots[i]
		var x: float = float(s[0])
		var y: float = float(s[1])
		var w: float = float(bs[0])
		var h: float = float(bs[1])
		var pad: float = float(Bd["outer_pad"])
		_xf(Transform2D.IDENTITY)
		_box(Rect2(_at(x - pad, y - pad), Vector2(w + 2.0 * pad, h + 2.0 * pad)), _c("paper"), _c("ink"), float(Bd["line"]), float(Bd["outer_r"]))
		_box(Rect2(_at(x, y), Vector2(w, h)), dk, _c("ink"), float(Bd["line"]), float(Bd["inner_r"]))
		var t: Texture2D = _tex("pictos/png2x/%s.png" % String(rest[i]["pic"]))
		var ps: float = float(Bd["picto_px"])
		if t != null:
			_ci.draw_texture_rect(t, Rect2(_at(x + float(Bd["picto_dx"]), y + (h - ps) * 0.5), Vector2(ps, ps)), false, _c("white"))
		_text("Anton", float(Bd["num_font_px"]), str(int(rest[i]["v"])), x + float(Bd["num_dx"]), y + h * 0.5 + float(Bd["num_dy"]), _c("white"), 0.0,
			float(Bd["num_rim"]))


func _price_tag(LO: Dictionary) -> void:
	var Pr: Dictionary = cp()["price"]
	var pp: Array = LO["price"]
	_xf(Transform2D.IDENTITY)
	var t: Texture2D = _tex("price/png2x/tag.png")
	if t != null:
		_ci.draw_texture_rect(t, Rect2(_at(float(pp[0]), float(pp[1])), t.get_size() * 0.5), false)
	_text("Permanent Marker", float(Pr["font_px"]), price_text, float(pp[0]) + float(Pr["dx"]), float(pp[1]) + float(Pr["dy"]), _c("red"), 0.0,
		float(Pr["rim"]))


## The hazard strip "NEED n CREDITS": the kit's tile tiled over a bar, a yellow window, the words in Anton ink, tilted. Its centre and angle
## are the kind's own anchor (`kinds.K.strip` = [x, y, angle_deg counter-clockwise], card px), clear of banner, number and glyph.
func _poor_strip(K: Dictionary) -> void:
	var Po: Dictionary = cp()["poor"]
	var ss: int = int(cp()["text_supersample"])
	var f: Font = FwKit.font_for("Anton")
	var fpx: float = float(Po["font_px"])
	var tw: float = f.get_string_size(need_text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(fpx * ss))).x / ss
	var sw: float = tw + float(Po["strip_pad"])
	var sh: float = float(Po["strip_h"])
	var at: Array = K["strip"]
	var ang: float = float(at[2])
	var tile: Texture2D = _tex("hazard/png2x/tile.png")
	_xf(Transform2D(deg_to_rad(-ang), Vector2.ONE, 0.0, _at(float(at[0]), float(at[1]))))
	var half := Vector2(sw, sh) * 0.5
	if tile != null:
		_ci.draw_set_transform_matrix(Transform2D(0.0, _lift) * Transform2D(deg_to_rad(-ang), Vector2.ONE, 0.0, _at(float(at[0]), float(at[1]))) * Transform2D(0.0, Vector2(0.5, 0.5), 0.0, -half))
		_ci.draw_texture_rect(tile, Rect2(Vector2.ZERO, Vector2(sw, sh) * 2.0), true)
	_xf(Transform2D(deg_to_rad(-ang), Vector2.ONE, 0.0, _at(float(at[0]), float(at[1]))))
	var ins: Array = Po["strip_inset"]
	_ci.draw_rect(Rect2(-half + Vector2(float(ins[0]), float(ins[1])), Vector2(sw - float(ins[0]) - float(ins[2]), float(ins[3]) - float(ins[1]))), _c("hazard"))
	_ci.draw_rect(Rect2(-half, Vector2(sw, sh)), _c("ink"), false, float(Po["strip_border"]))
	_xf(Transform2D.IDENTITY)
	_text("Anton", fpx, need_text, float(at[0]), float(at[1]) + 0.5, _c("ink"), 0.0, 0.0, ang)
