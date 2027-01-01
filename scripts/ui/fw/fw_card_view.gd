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

## The cost in its corner, as the kit's svg places it, and how large it is drawn instead: it is what is looked for first.
const COST_PLACE := "translate(-158.0,-160.0) rotate("
const COST_SCALE := " scale(0.82)"
const COST_LARGE := " scale(1.2)"
## The cost groups of other faces, by what they cost: a card whose cost is not its face's any more wears theirs.
const COST_OF: Dictionary[int, String] = {0: "BATTERY", 1: "AMP", 2: "OVERCLOCK"}
## The cost and the arrow in the corners, and where a close face has them instead: nearer to the picture, for a hand in which the next card begins there.
## OVERDRIVE's name, the one that hangs out to the right, comes to the middle.
const CORNERS: Dictionary[String, String] = {"translate(-158.0,-160.0)": "translate(-110.0,-160.0)", "translate(166.0,-166.0)": "translate(124.0,-166.0)",
	"translate(34,108)": "translate(-4,108)"}
## So much further in, as a share of the face, a close face has its cost.
const COST_IN := 48.0 * 0.62 / 288.0
const CLOSE_MARK := "~close"
const NUMBER_TEXT := ">%s</text>"

static var _baked: Dictionary = {}   ## card id (`face_key`) -> ImageTexture (FW3: a card is drawn once, then shown as one texture)

## So much of a frame goes into new faces (µs), the last piece may run over.
const LAYERS_US := 5000
static var _made_in := -1
static var _made_us := 0
static var _baking: Dictionary[String, bool] = {}

var card_id: String = ""
var layout: Dictionary = {}
var _numbers := ""  ## the kit file its numbers are drawn from: its own, or a made one where the card is not as the kit has it
var _close := false
var _held := false  ## its layers are being made, a few in a frame: it draws nothing yet
var _elements: Array = []
var _layers: Dictionary = {}   ## card layers.json
var _spray: FwSprayStage = null
var _spray_roles: Dictionary = {}   ## role -> crisp rel (the role's SVG without its f14 groups) for the roles the stencil takes


## Reads the card from the kit. Returns false when the id is not in cards_layout.json or has no kit layers. `of`: what it is in the fight at hand, for a
## card the campaign changed: its cost and the numbers on its face follow. `close`: the face of a long hand (`CORNERS`).
func build(p_id: String, of: FwCardData = null, close: bool = false) -> bool:
	card_id = p_id
	_close = close
	_numbers = "vector/%s/numbers.svg" % p_id
	layout = FwKit.card(p_id)
	if layout.is_empty():
		return false
	_elements = layout.get("elements", [])
	_layers = FwKit.json("vector/%s/layers.json" % p_id)
	if _layers.is_empty():
		return false
	var cell: float = FwKit.f(["cards", "size", "card_cell_px_1x"], 288.0)
	size = Vector2(cell, cell)
	if is_changed(of):
		_change_numbers(of)
	_enlarge_cost()
	_setup_spray(cell)
	queue_redraw()
	return true


## True when card `of` differs from what the kit drew.
static func is_changed(of: FwCardData) -> bool:
	return of != null and of.face.has(FwCardData.FACE_CHANGES)


## Under which name its picture is kept: a campaign with the changes and one without can be opened in one sitting.
static func face_key(p_id: String, of: FwCardData) -> String:
	return p_id + "@" + str(of.cost) if is_changed(of) else p_id


func _change_numbers(of: FwCardData) -> void:
	var svg := FwKit.kit_text(_numbers)
	var now: Dictionary = of.face[FwCardData.FACE_CHANGES]
	for was: String in now:
		svg = svg.replace(NUMBER_TEXT % was, NUMBER_TEXT % now[was])
	var mine := _cost_group(svg)
	var theirs := _cost_group(FwKit.kit_text("vector/%s/numbers.svg" % COST_OF[of.cost]))
	_numbers = "vector/%s/numbers.svg" % face_key(card_id, of)
	FwKit.generated[_numbers] = svg.replace(mine, theirs)


## The group of `svg` that draws the cost, from its place to its end.
static func _cost_group(svg: String) -> String:
	var at := svg.find(COST_PLACE)
	if at < 0:
		return ""
	var from := svg.rfind("<g", at)
	var deep := 0
	var i := from
	while i >= 0 and i < svg.length():
		var end := svg.find(">", i)
		if svg.substr(i, 3) == "</g":
			deep -= 1
			if deep == 0:
				return svg.substr(from, end + 1 - from)
		elif svg[end - 1] != "/":
			deep += 1
		var open := svg.find("<g", end)
		var shut := svg.find("</g", end)
		i = shut if open < 0 or (shut >= 0 and shut < open) else open
	return ""


func _enlarge_cost() -> void:
	var rel := _numbers
	var svg := FwKit.kit_text(rel)
	var at := svg.find(COST_PLACE)
	var sc := svg.find(COST_SCALE, at) if at >= 0 else -1
	if sc >= 0:
		FwKit.generated[rel] = svg.left(sc) + COST_LARGE + svg.substr(sc + COST_SCALE.length())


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
		var rel: String = _kit_rel(role)
		var raw: String = FwKit.kit_text(rel)
		if not raw.contains(FwSpraySplit.FILTER_MARK) or raw.contains("<pattern"):
			continue
		var reg: Dictionary = FwSpraySplit.register(rel.trim_suffix(".svg"), raw)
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
	return _kit_rel(role)


func _kit_rel(role: String) -> String:
	var rel := _numbers if role == "numbers" else "vector/%s/%s.svg" % [card_id, role]
	return _closed(rel) if _close else rel


## The layer `rel` with what stands in the corners nearer to the picture.
static func _closed(rel: String) -> String:
	var near := rel.trim_suffix(".svg") + CLOSE_MARK + ".svg"
	if not FwKit.generated.has(near):
		var svg := FwKit.kit_text(rel)
		if not CORNERS.keys().any(func(from: String) -> bool: return svg.contains(from)):
			return rel
		for from: String in CORNERS:
			svg = svg.replace(from, CORNERS[from])
		FwKit.generated[near] = svg
	return near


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
	if _layers.is_empty() or _held:
		return
	# a role the stack revisits is drawn once, at its last visit (whole-layer stacking: the kit README's recompose note)
	var order: Array[String] = z_roles()
	for i in order.size():
		var role: String = order[i]
		if order.rfind(role) != i:
			continue
		var rel: String = _role_rel(role)
		var tex: Texture2D = layer_texture(role)
		if tex != null:
			draw_texture(tex, Vector2.ZERO)
		FwSvgText.draw_items(self, FwSvgText.items_at(rel))
	if _spray != null and _spray.is_ready():
		draw_texture(_spray.texture(), Vector2.ZERO)


## The picture of one role; made at its first use, then kept (FwKit).
func layer_texture(role: String) -> Texture2D:
	var rel: String = _role_rel(role)
	return FwKit.card_layer_at(rel, role) if rel == _kit_rel(role) else FwKit.svg_texture(rel)


## One more layer may be made in this frame: the faces of a hand or a reward share the time of a frame.
static func _has_time() -> bool:
	if Engine.get_process_frames() != _made_in:
		_made_in = Engine.get_process_frames()
		_made_us = 0
	return _made_us < LAYERS_US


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


## True when card `id` has a face of its own; without one the hand shows a plain plate.
static func has_art(id: String) -> bool:
	return not FwKit.card(id).is_empty() and not FwKit.json("vector/%s/layers.json" % id).is_empty()


## The card baked once to a texture (designer 2026-12-06: cards are baked per card, not redrawn per frame). Renders the view in a
## transparent SubViewport under `host`, reads it back and caches the ImageTexture by id. Null when the card is unknown.
static func baked_texture(host: Node, p_id: String, of: FwCardData = null, close: bool = false) -> Texture2D:
	var key := face_key(p_id, of) + (CLOSE_MARK if close else "")
	while _baking.has(key):  # somebody else is at it
		await host.get_tree().process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():
			return null
	if _baked.has(key):
		return _baked[key]
	_baking[key] = true
	var tex: Texture2D = await _bake(host, p_id, of, close)
	if tex != null:
		_baked[key] = tex
	_baking.erase(key)
	return tex


static func _bake(host: Node, p_id: String, of: FwCardData, close: bool) -> Texture2D:
	while not _has_time():
		await host.get_tree().process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():
			return null
	var begun := Time.get_ticks_usec()
	var view := FwCardView.new()
	if not view.build(p_id, of, close):
		view.free()
		return null
	var sv := SubViewport.new()
	sv.size = Vector2i(view.size)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(sv)
	view._held = DisplayServer.get_name() != "headless"
	sv.add_child(view)
	_made_us += Time.get_ticks_usec() - begun
	var tree: SceneTree = host.get_tree()
	for i in BAKE_SPRAY_WAIT:   # KVG3: the stencil layer renders first (a nested viewport), then the card samples it
		# CRASH1: the host (and with it the viewport and the view) can be freed during any await: look at them only while they are alive.
		if not _bake_alive(host, sv, view) or view.spray_ready() or DisplayServer.get_name() == "headless":
			break
		await tree.process_frame
	if not _bake_alive(host, sv, view):
		_bake_drop(sv)
		return null
	if DisplayServer.get_name() != "headless":
		for role: String in view.z_roles():  # one after the other, before the view draws them all at once
			while not _has_time():
				await tree.process_frame
				if not _bake_alive(host, sv, view):
					_bake_drop(sv)
					return null
			var from := Time.get_ticks_usec()
			view.layer_texture(role)
			_made_us += Time.get_ticks_usec() - from
		view._held = false
		view.queue_redraw()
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
	return ImageTexture.create_from_image(img)
