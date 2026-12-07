class_name FwCardView
extends Control
## FW2 lab: one four-wedge card face rebuilt from the PK2 kit at the reference size (the 288 px cell at 1x, transparent). The proof
## card is FORTIFY. The role layers of refs/vector/cards/<ID>/ (shadow, die_cut, sticker_body, halftone, art_items, icons, marks,
## numbers, title; cards_layers.json says which cards decompose) are rasterised through Godot's SVG importer (geometry and flat
## fills; text and filters are dropped) and stacked in the layers' z_runs order; the text the importer drops (number, cost, title)
## is drawn from the layers' own <text> elements by FwSvgText with repo fonts (substitutes in FONTS.md). cards_layout.json keeps
## the element list (ids, slots, bboxes) the test and the report read. Views never change state: this one only draws.

var card_id: String = ""
var layout: Dictionary = {}
var _elements: Array = []
var _layers: Dictionary = {}   ## card layers.json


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
	queue_redraw()
	return true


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
	for i in order.size():
		var role: String = order[i]
		if order.rfind(role) != i:
			continue
		var tex: Texture2D = FwKit.card_layer(card_id, role)
		if tex != null:
			draw_texture(tex, Vector2.ZERO)
		FwSvgText.draw_items(self, FwSvgText.items_at("vector/%s/%s.svg" % [card_id, role]))
