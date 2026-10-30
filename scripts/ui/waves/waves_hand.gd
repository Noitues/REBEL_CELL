class_name WavesHand
extends HBoxContainer
## The hand (GDD 2.2): one button per card, numbered for the number keys, with its RAM cost and a one-line effect. A view:
## it emits which card was pressed or hovered and never plays anything.

## A card button was pressed (hand index).
signal card_pressed(index: int)
## The mouse entered (index) or left (-1) a card.
signal card_hovered(index: int)

var look: WavesLookData
var rules: WavesRules


## Gives the view its look and rules.
func setup(p_look: WavesLookData, p_rules: WavesRules) -> void:
	look = p_look
	rules = p_rules
	add_theme_constant_override("separation", 6)


## The one-line effect of a card (placeholder wording).
func card_text(kind: StringName) -> String:
	var d := rules.card(kind)
	if d == null:
		return String(kind)
	match d.effect:
		WavesCardData.Effect.TURN:
			return tr("Turn the tower %d") % d.amount
		WavesCardData.Effect.STRIKE:
			return tr("2 damage to a unit")
		WavesCardData.Effect.SHOVE:
			return tr("Move a unit 1 sector")
		WavesCardData.Effect.PULL:
			return tr("Pull a unit one ring in")
		WavesCardData.Effect.TWIST:
			return tr("Turn a ring +1 / -1 extra")
		WavesCardData.Effect.SCORCH:
			return tr("Mark a sector to burn")
		WavesCardData.Effect.TRIGGER:
			return tr("Fire a unit now")
		WavesCardData.Effect.BRACE:
			return tr("Block one slice's landing")
	return ""


## Rebuilds the buttons: `playable` holds the card kinds with a legal play, `armed` is the armed hand index (-1 none).
func show_hand(hand: Array[StringName], playable: Dictionary, armed: int) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for i in hand.size():
		var kind := hand[i]
		var d := rules.card(kind)
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 84)
		b.toggle_mode = true
		b.button_pressed = i == armed
		b.disabled = not playable.has(kind)
		b.text = "%d  %s  (%d RAM)\n%s" % [i + 1, tr(String(kind).capitalize()), d.ram if d != null else 0, card_text(kind)]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD
		b.add_theme_font_size_override("font_size", look.font_small + 1)
		b.pressed.connect(func() -> void: card_pressed.emit(i))
		b.mouse_entered.connect(func() -> void: card_hovered.emit(i))
		b.mouse_exited.connect(func() -> void: card_hovered.emit(-1))
		add_child(b)
