class_name FwCardView
extends Control
## FW2 lab: one four-wedge card face rebuilt from the PK2 kit at the reference size (the 288 px cell at 1x, transparent). The proof
## card is FORTIFY. The role layers of refs/vector/cards/<ID>/ (shadow, die_cut, sticker_body, halftone, art_items, icons, marks,
## numbers, title; cards_layers.json says which cards decompose) are rasterised through Godot's SVG importer (geometry and flat
## fills; text and filters are dropped) and stacked in the layers' z_runs order; the text the importer drops (number, cost, title)
## is drawn from the layers' own <text> elements by FwSvgText with repo fonts (substitutes in FONTS.md). cards_layout.json keeps
## the element list (ids, slots, bboxes) the test and the report read. Views never change state: this one only draws.

const BAKE_SETTLE_FRAMES := 3
## KVG3: the cell's spray stencil on the card's icons and big digits. The card's filter user space is about half a px (card root scale
## .62 x sticker scale); a number under SPRAY_MIN_PX at the hand's display size stays crisp (designer: nothing under 24 px is sprayed).
const SPRAY_ROLES: Array[String] = ["icons", "numbers"]
const SPRAY_UNIT_PX := 0.62
const SPRAY_MIN_PX := 24.0
const SPRAY_PATCH_GAIN := 0.35   ## the card digits are smaller than the wheel numbers: a gentler patchy opacity
const BAKE_SPRAY_WAIT := 30

static var _baked: Dictionary = {}   ## card id -> ImageTexture (FW3: a card is drawn once, then shown as one texture)

var card_id: String = ""
var layout: Dictionary = {}
var _elements: Array = []
var _layers: Dictionary = {}   ## card layers.json
var _spray: FwSprayStage = null
var _band_tex: ImageTexture = null
## RAR2: the NF50 rarity band printed on this face (tier "" = none) and the face-px per base-px scale it is baked at.
var band_tier: String = ""
var band_u: float = 0.0
var _spray_roles: Dictionary = {}   ## role -> crisp rel (the role's SVG without its f14 groups) for the roles the stencil takes


## Reads the card from the kit. Returns false when the id is not in cards_layout.json or has no kit layers.
func build(p_id: String) -> bool:
	card_id = p_id
	layout = FwKit.card(p_id)
	if layout.is_empty():
		return false
	_elements = layout.get("elements", [])
	_layers = FwKit.json("vector/%s/layers.json" % p_id)
	if _layers.is_empty():
		return false
	var cell: float = FwKit.f(["cards", "size", "card_cell_px_1x"], 288.0)
	size = Vector2(cell, cell)
	_setup_spray(cell)
	queue_redraw()
	return true


## RAR2: the role the band is drawn after: the face's paper (sticker_body, else zine, else the die-cut) and the halftone printed on it
## (the body's own print, so the band is not dulled by the dots); "" = a face with none (flat: the band goes on top of everything). A role the stack revisits counts at its last visit, as in _draw.
func band_after_role() -> String:
	var roles: Array[String] = z_roles()
	for r in ["sticker_body", "zine", "die_cut"]:
		if roles.has(r):
			return "halftone" if roles.has("halftone") and roles.find("halftone") > roles.find(r) else r
	return ""


## RAR2: the face's own die-cut silhouette as an alpha image: the die_cut layer (or the paper layer), else the union of every layer.
func silhouette_image() -> Image:
	var roles: Array[String] = z_roles()
	var pick: Array[String] = []
	for r in ["die_cut", "zine"]:
		if roles.has(r):
			pick.append(r)
	if pick.is_empty():
		pick = roles
	var out: Image = null
	for r in pick:
		var tex: Texture2D = FwKit.card_layer(card_id, r)
		var img: Image = tex.get_image() if tex != null else null
		if img == null or img.is_empty():
			continue
		img = img.duplicate()
		img.convert(Image.FORMAT_RGBA8)
		if out == null:
			out = img
		else:
			for y in mini(out.get_height(), img.get_height()):
				for x in mini(out.get_width(), img.get_width()):
					if img.get_pixel(x, y).a > out.get_pixel(x, y).a:
						out.set_pixel(x, y, img.get_pixel(x, y))
	return out


## RAR2: the baked band image for this face (null without a tier, a band, or a silhouette).
func band_image() -> Image:
	if band_tier == "" or band_u <= 0.0:
		return null
	var sil: Image = silhouette_image()
	if sil == null:
		return null
	return RarityBand.bake_alpha("fw:" + card_id, sil, band_u, band_tier)


func _draw_band() -> void:
	var img: Image = band_image()
	if img == null:
		return
	if _band_tex == null:
		_band_tex = ImageTexture.create_from_image(img)
	draw_texture_rect(_band_tex, Rect2(Vector2.ZERO, Vector2(img.get_size()) / float(RarityBand.SS)), false)


## True once the stencil layer is rendered (or the card has none): the baked texture is complete.
func spray_ready() -> bool:
	return _spray == null or _spray.is_ready()


func _setup_spray(cell: float) -> void:
	_spray_roles.clear()
	if not FwSprayStage.enabled:
		return
	var by_variant: Array = [[], [], []]
	var shown: float = FwHandCard.CARD_PX / cell
	for role: String in SPRAY_ROLES:
		var rel: String = "vector/%s/%s.svg" % [card_id, role]
		var raw: String = FwKit.kit_text(rel)
		if not raw.contains(FwSpraySplit.FILTER_MARK) or raw.contains("<pattern"):
			continue
		var reg: Dictionary = FwSpraySplit.register("vector/%s/%s" % [card_id, role], raw)
		var biggest: float = 0.0
		var texts: int = 0
		for r in reg["spray"] as Array:
			if String(r) == "":
				continue
			for it: Dictionary in FwSvgText.items_at(String(r)):
				texts += 1
				biggest = maxf(biggest, float(it["size"]) * (it["xf"] as Transform2D).get_scale().y * shown)
		if texts > 0 and biggest < SPRAY_MIN_PX:
			continue   # a small number: crisp
		_spray_roles[role] = String(reg["crisp"])
		for v in FwSpraySplit.VARIANTS:
			if String((reg["spray"] as Array)[v]) != "":
				(by_variant[v] as Array).append(String((reg["spray"] as Array)[v]))
	if _spray_roles.is_empty():
		return
	if _spray == null:
		_spray = FwSprayStage.new()
		add_child(_spray)
		_spray.setup(Vector2i(int(cell), int(cell)), Vector2.ZERO, SPRAY_UNIT_PX, FwSprayStage.CELL_OVERSPRAY, SPRAY_PATCH_GAIN)
		_spray.rendered.connect(queue_redraw)
	_spray.set_docs(by_variant)


func _ready() -> void:
	if _spray != null:
		_spray.refresh()


## The rel a role draws from: its crisp part once the stencil layer is rendered, else the whole role.
func _role_rel(role: String) -> String:
	if _spray_roles.has(role) and _spray != null and _spray.is_ready():
		return String(_spray_roles[role])
	return "vector/%s/%s.svg" % [card_id, role]


## The layout element of a kind (first match), empty when none.
func element(kind: String) -> Dictionary:
	for e: Dictionary in _elements:
		if String(e["kind"]) == kind:
			return e
	return {}


## The roles in paint order (one entry per z_run, so an interleaved role appears twice) (tests / reports).
func z_roles() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in _layers.get("z_runs", []):
		out.append(String(r["role"]))
	return out


func _draw() -> void:
	if _layers.is_empty():
		return
	# a role the stack revisits is drawn once, at its last visit (whole-layer stacking: the kit README's recompose note)
	var order: Array[String] = z_roles()
	var band_role: String = band_after_role() if band_tier != "" else ""
	if band_tier != "" and band_role == "":
		band_role = "@end"
	for i in order.size():
		var role: String = order[i]
		if order.rfind(role) != i:
			continue
		var rel: String = _role_rel(role)
		var tex: Texture2D = FwKit.svg_texture(rel) if _spray_roles.has(role) and rel != "vector/%s/%s.svg" % [card_id, role] else FwKit.card_layer(card_id, role)
		if tex != null:
			draw_texture(tex, Vector2.ZERO)
		FwSvgText.draw_items(self, FwSvgText.items_at(rel))
		if role == band_role:
			_draw_band()
	if band_role == "@end":
		_draw_band()
	if _spray != null and _spray.is_ready():
		draw_texture(_spray.texture(), Vector2.ZERO)


## CRASH1: true while the bake's host, viewport and view are all alive and in the tree (any of them can be freed during an await).
static func _bake_alive(host: Variant, sv: Variant, view: Variant) -> bool:
	return is_instance_valid(host) and host.is_inside_tree() and is_instance_valid(sv) and sv.is_inside_tree() \
			and not sv.is_queued_for_deletion() and is_instance_valid(view)


## CRASH1: frees an abandoned bake's viewport (a no-op once it is gone).
static func _bake_drop(sv: Variant) -> void:
	if is_instance_valid(sv):
		sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if not sv.is_queued_for_deletion():
			sv.queue_free()


## The card baked once to a texture (designer 2026-12-06: cards are baked per card, not redrawn per frame). Renders the view in a
## transparent SubViewport under `host`, reads it back and caches the ImageTexture by id. Null when the card is unknown.
## RAR2: `p_band_tier` (a RarityBand tier) prints the rarity band on the face at `p_band_u` face px per base px (cached per id, tier, scale).
static func baked_texture(host: Node, p_id: String, p_band_tier: String = "", p_band_u: float = 0.0) -> Texture2D:
	var ck: String = p_id
	if RarityBand.has_band(p_band_tier) and p_band_u > 0.0:
		ck = "%s|%s|%d" % [p_id, p_band_tier, int(round(p_band_u * 1000.0))]
	else:
		p_band_tier = ""
	if _baked.has(ck):
		return _baked[ck]
	var view := FwCardView.new()
	view.band_tier = p_band_tier
	view.band_u = p_band_u
	if not view.build(p_id):
		view.free()
		return null
	var sv := SubViewport.new()
	sv.size = Vector2i(view.size)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(sv)
	sv.add_child(view)
	var tree: SceneTree = host.get_tree()
	for i in BAKE_SPRAY_WAIT:   # KVG3: the stencil layer renders first (a nested viewport), then the card samples it
		# CRASH1: the host (and with it the viewport and the view) can be freed during any await: look at them only while they are alive.
		if not _bake_alive(host, sv, view) or view.spray_ready() or DisplayServer.get_name() == "headless":
			break
		await tree.process_frame
	if not _bake_alive(host, sv, view):
		_bake_drop(sv)
		return null
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in BAKE_SETTLE_FRAMES:
		await tree.process_frame
		if not _bake_alive(host, sv, view):  # FWB32: the fight scene left while the card baked (a fast capture / jack-out)
			_bake_drop(sv)
			return null
	if not _bake_alive(host, sv, view):
		_bake_drop(sv)
		return null
	if DisplayServer.get_name() == "headless":
		# FWERR1: the dummy renderer has no texture behind a viewport, so get_image() prints "Parameter t is null" every call;
		# nothing to read back, nothing cached (same end state as the empty-image path below).
		sv.queue_free()
		return null
	var img: Image = sv.get_texture().get_image()
	sv.queue_free()
	if img == null or img.is_empty():
		return null   # FWB7: no renderer (headless): nothing to read back, nothing cached; the hand shows the placeholder
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_baked[ck] = tex
	return tex
