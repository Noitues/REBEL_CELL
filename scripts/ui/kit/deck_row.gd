class_name DeckRow
extends Control
## The faces of a deck side by side, each card once with how often it is in there: what somebody brings into a fight. A face is baked once for the
## whole game (FwCardView), so it may come a few frames later; a card without a face is a word in pen.

const COUNT_PX := 22

## Card id -> how often, in the order they are first met.
var cards: Dictionary[String, int] = {}
var face := Vector2.ZERO


func _init(deck: PackedStringArray, p_face: Vector2, wide: float) -> void:
	name = "DeckRow"
	mouse_filter = MOUSE_FILTER_IGNORE
	face = p_face
	for id in deck:
		cards[id] = int(cards.get(id, 0)) + 1
	var across := maxi(1, floori(wide / face.x))
	size = Vector2(wide, ceilf(cards.size() / float(across)) * face.y)


func _ready() -> void:
	var across := maxi(1, floori(size.x / face.x))
	var i := 0
	for id: String in cards:
		@warning_ignore("integer_division")
		_card(id, Vector2((i % across) * face.x, (i / across) * face.y))
		i += 1


func _card(id: String, at: Vector2) -> void:
	var of := FwContent.shared().cards.get(id) as FwCardData
	if cards[id] > 1:
		var n := NotebookPieces.pen("x%d" % cards[id], COUNT_PX)
		n.position = at + Vector2(face.x - n.size.x, face.y - n.size.y)
		n.z_index = 1
		add_child(n)
	if not FwCardView.has_art(id):
		var word := NotebookPieces.pen(of.display_name if of != null else id, NotebookLook.shared().note_px, face.x)
		word.position = at
		add_child(word)
		return
	var tex: Texture2D = await FwCardView.baked_texture(self, id)
	if tex == null or not is_inside_tree():
		return
	var pic := TextureRect.new()
	pic.name = "Card_" + id
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = at
	pic.size = face
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pic)
	move_child(pic, 0)
