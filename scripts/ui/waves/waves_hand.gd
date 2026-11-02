class_name WavesHand
extends HBoxContainer
## The hand (GDD 2.2): one button per card, numbered for the number keys, with its RAM cost and a one-line effect. A view:
## it emits which card was pressed or hovered and never plays anything.

## A card button was pressed (hand index).
signal card_pressed(index: int)
## The mouse entered (index) or left (-1) a card.
signal card_hovered(index: int)

## The size of a card button (a played card's gap keeps its width).
const CARD_SIZE := Vector2(150, 84)

var look: WavesLookData
var rules: WavesRules


## Gives the view its look and rules.
func setup(p_look: WavesLookData, p_rules: WavesRules) -> void:
	look = p_look
	rules = p_rules
	add_theme_constant_override("separation", 6)


## The one-line effect of a card (placeholder wording).
func card_text(kind: StringName) -> String:
	return effect_text(rules.card(kind), kind)


## v2 port S7: the one-line effect of a Waves card, with no instance (the reward page, the Mainframe shelf and the
## card-removal list show Waves cards by kind). `d` null (unknown kind) gives the kind itself.
static func effect_text(d: WavesCardData, kind: StringName = &"") -> String:
	if d == null:
		return String(kind)
	match d.effect:
		WavesCardData.Effect.TURN:
			return TranslationServer.translate("Turn the tower %d") % d.amount
		WavesCardData.Effect.STRIKE:
			return TranslationServer.translate("2 damage to a unit")
		WavesCardData.Effect.SHOVE:
			return TranslationServer.translate("Move a unit 1 sector")
		WavesCardData.Effect.PULL:
			return TranslationServer.translate("Pull a unit one ring in")
		WavesCardData.Effect.TWIST:
			return TranslationServer.translate("Turn a ring +1 / -1 extra")
		WavesCardData.Effect.SCORCH:
			return TranslationServer.translate("Mark a sector to burn")
		WavesCardData.Effect.TRIGGER:
			return TranslationServer.translate("Fire a unit now")
		WavesCardData.Effect.BRACE:
			return TranslationServer.translate("Block one slice's landing")
	return ""


## The name of a Waves card kind as the hand shows it.
static func card_name(kind: StringName) -> String:
	return TranslationServer.translate(String(kind).capitalize())


## The name of a tower slice kind (BULWARK, THORN, RAILGUN ...).
static func slice_name(kind: StringName) -> String:
	return TranslationServer.translate(String(kind).capitalize())


## One line on what a tower slice does (role, shots / block / thorn, HP), by data and no instance.
static func slice_text(d: WavesSliceData) -> String:
	if d == null:
		return ""
	var line := ""
	match d.role:
		WavesSliceData.Role.GUN:
			line = TranslationServer.translate("GUN: %d shot(s) per END TURN") % d.shots
		WavesSliceData.Role.SHIELD:
			line = TranslationServer.translate("SHIELD: blocks %d of a landing") % d.block
		WavesSliceData.Role.REPAIR:
			line = TranslationServer.translate("REPAIR: mends the tower")
	if d.thorn > 0:
		line = TranslationServer.translate("%s, %d damage back") % [line, d.thorn]
	return TranslationServer.translate("%s (%d HP)") % [line, d.hp]


## Rebuilds the buttons: `hand` is the turn's fixed slots (V1b: a played card leaves an empty slot, &""), `playable`
## holds the card kinds with a legal play, `armed` is the armed slot (-1 none), `forecasts` (kind -> line) is printed on the card face (RF1).
func show_hand(hand: Array[StringName], playable: Dictionary, armed: int, forecasts: Dictionary = {}) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for i in hand.size():
		var kind := hand[i]
		var d := rules.card(kind)
		if kind == &"":
			# F1 (R12 F5): a played card leaves the row. Only an unseen spacer keeps the others on their number keys.
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(CARD_SIZE.x, 0)
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gap.focus_mode = Control.FOCUS_NONE
			add_child(gap)
			continue
		var b := Button.new()
		b.custom_minimum_size = CARD_SIZE
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE  # a focused button would press again on Enter / Space (unintended plays)
		b.button_pressed = i == armed
		b.disabled = not playable.has(kind)
		b.text = "%d  %s  (%d RAM)\n%s" % [i + 1, card_name(kind), d.ram if d != null else 0, card_text(kind)]
		if forecasts.has(kind):
			b.text += "\n" + String(forecasts[kind])
		b.autowrap_mode = TextServer.AUTOWRAP_WORD
		b.add_theme_font_size_override("font_size", look.font_small + 1)
		b.pressed.connect(func() -> void: card_pressed.emit(i))
		b.mouse_entered.connect(func() -> void: card_hovered.emit(i))
		b.mouse_exited.connect(func() -> void: card_hovered.emit(-1))
		add_child(b)
