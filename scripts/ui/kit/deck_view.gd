class_name DeckView
extends Control
## Deck viewer (modal): every card in the deck as its sticker. Right-click opens a card's
## detail popup. With an `action` ("REMOVE", "UPGRADE") left click selects / deselects
## one card, marked with a hand-drawn X (remove) or a drippy circle (upgrade), and the
## action appears in dripping marker next to Close; pressing it emits `card_picked`.
## Without an action, left click opens the detail. Emits `closed`. View only.

signal card_picked(index: int)
signal closed

var deck: Array[StringName] = []
var lookup: ContentLookup
## v2 port S7: the rules of a Waves run; the deck then holds Waves card kinds (set by `_init`).
var waves: WavesRules = null
## v1c: the list holds tower slice kinds (the Waves rig), not cards: the stickers are slices with no RAM circle.
var tower: bool = false
var action: String = ""
var selected: int = -1
var window: TerminalWindow
var tab_row: HBoxContainer
var _cards: Array[ZineCard] = []
var _action_button: DripButton = null
var _popup: Control = null
var close_button: Button
var hint_label: Label
## B5: the white liner sheet the deck's stickers sit on.
var liner: LinerPanel = null
## The card grid's width, gap, and the fewest cards a row keeps at big text (px).
const GRID_WIDTH := 860.0 - LinerPanel.PAD.x * 2.0
const GRID_GAP := 14.0
## ART-9 4A: the grid's edge inside the scroll (px): a focused sticker's outline stays in the glass.
const GRID_EDGE := 6
const CARDS_PER_ROW := 4
## The deck window's minimum size (px).
const WINDOW_MIN_SIZE := Vector2(900, 540)
## The deck window's x position and the top gap below the subtitles (px).
const WINDOW_POS_X: float = 190.0
const WINDOW_TOP_GAP: float = 70.0
## The scroll's width and height before the liner pad is taken off (px).
const SCROLL_BASE_W: float = 880.0
const SCROLL_BASE_H: float = 380.0
## The gap between the grid's cards, both ways (px).
const GRID_SEP: int = 14
## The gap between bottom row items (px).
const BOTTOM_SEP: int = 20
## The action button's font size.
const ACTION_BUTTON_SIZE: int = 34
## The width of the title label slack (px).
const TITLE_SLACK: float = 2.0
## The tolerance when comparing a row height to the glass (px).
const ROW_TOLERANCE: float = 0.5


func _init(p_deck: Array[StringName], p_lookup: ContentLookup, p_title: String = "DECK", p_action: String = "", p_waves: WavesRules = null, p_tower: bool = false) -> void:
	deck = p_deck
	tower = p_tower
	lookup = p_lookup
	waves = p_waves
	action = p_action
	name = "DeckView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# ART-9 4A: the deck lies over the glass scrim (the screen behind dimmed and blurred).
	var dim := GlassScrim.full_screen()
	add_child(dim)
	# H24 S4: the viewer shows its words as given: the title comes translated, the action
	# is a key ("REMOVE") translated where shown.
	TextDb.shown_as_given(self)
	var accent := Palette.CELL_ACID if p_action == "REMOVE" else Palette.CELL_PINK
	window = CrtWindow.new((tr("%s // %d SLICES") if p_tower else tr("%s // %d CARDS")) % [p_title, deck.size()], accent).with_kind(CrtWindow.kind_for(accent), accent)
	window.custom_minimum_size = WINDOW_MIN_SIZE
	window.position = Vector2(WINDOW_POS_X, SubtitleStrip.top_below(WINDOW_TOP_GAP))  # under the subtitles (H21)
	add_child(window)
	tab_row = HBoxContainer.new()
	window.body.add_child(tab_row)
	var hint := Label.new()
	hint.name = "Hint"
	hint_label = hint
	hint.add_theme_color_override("font_color", Palette.CELL_ACID)
	window.body.add_child(hint)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.custom_minimum_size = Vector2(SCROLL_BASE_W - LinerPanel.PAD.x * 2.0, SCROLL_BASE_H - LinerPanel.PAD.y * 2.0 - LinerPanel.CAPTION_ROOM)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	# B5 (review section c / f: "Put the cards on the white liner sheet"; round 44 `deck_viewer.png`): the deck's
	# stickers sit in kiss-cut slots on the white liner, its print naming the sheet.
	liner = LinerPanel.new((tr("TOWER SHEET  //  %d SLICES") if p_tower else tr("LOADOUT SHEET  //  %d STICKERS")) % deck.size(), tr("PEEL TO INSPECT"))
	liner.name = "DeckLiner"
	window.body.add_child(liner)
	liner.body.add_child(scroll)
	var grid := HFlowContainer.new()
	grid.name = "DeckGrid"
	grid.custom_minimum_size.x = GRID_WIDTH
	grid.add_theme_constant_override("h_separation", GRID_SEP)
	grid.add_theme_constant_override("v_separation", GRID_SEP)
	# room in the glass for a focused sticker's lift (`card_hover`) and its outline: the scroll
	# clips, and the first row's lifted card lost its top and left edge
	var room := MarginContainer.new()
	room.name = "DeckGridRoom"
	var lift := ceili(absf(Motion.amplitude(&"card_hover")))
	room.add_theme_constant_override(&"margin_top", lift + GRID_EDGE)
	room.add_theme_constant_override(&"margin_left", GRID_EDGE)
	room.add_theme_constant_override(&"margin_right", GRID_EDGE)
	room.add_theme_constant_override(&"margin_bottom", GRID_EDGE)
	scroll.add_child(room)
	room.add_child(grid)
	liner.slots_host = grid
	# Cards follow the text size (H21 #15) while a row still holds CARDS_PER_ROW of them, and
	# show what they do as pictograms. S-CARDFACE (DECK-01): the row is filled (as many cards as fit
	# at the text size, then grown to the grid's width) and centred: it left the right third empty.
	var ds := card_scale_at(Settings.text_scale)
	_card_scale = ds
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	for i in deck.size():
		var card := lookup.get_content(deck[i]) as CardData if waves == null else null
		var sticker := ZineCard.new(face_name(i), face_cost(i), face_text(i), i).scaled(ds)
		if card != null:
			sticker.with_card(card)
		sticker.fit_whole = true  # S-CARDFACE: the whole text on the face
		sticker.hotkey = ""
		var index := i
		sticker.pressed.connect(func() -> void: _on_left(index))
		sticker.inspected.connect(func() -> void: open_card(index))
		# The pad inspects with its inspect button (right click has no pad twin).
		sticker.gui_input.connect(func(ev: InputEvent) -> void:
			if ev.is_action_pressed(&"inspect"):
				open_card(index)
				sticker.accept_event())
		sticker.tooltip_text = UiTip.fold(Codex.describe(card)) if card != null else face_text(i)
		grid.add_child(sticker)
		_cards.append(sticker)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", BOTTOM_SEP)
	window.body.add_child(bottom)
	_bottom = bottom
	var close_btn := Button.new()
	close_btn.name = "Close"
	close_button = close_btn
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close)
	bottom.add_child(close_btn)
	InputPrompt.after(close_btn, &"ui_cancel")
	if action != "":
		_action_button = DripButton.new(tr(action), "", DripButton.DRIP_PINK, ACTION_BUTTON_SIZE, [[0, 26, 0.3]])
		_action_button.name = "ActionButton"
		_action_button.visible = false
		_action_button.pressed.connect(confirm)
		bottom.add_child(_action_button)


## ANIM-4b: drag and drop inside the viewer, on a layer the screen owns (it sits over the
## viewer and outlives it, so a shred still plays as the viewer closes); in REMOVE mode the
## cards drag onto the SHRED tile beside Close.
var drops: DropLayer = null
## The SHRED tile in REMOVE mode with drops on (null otherwise).
var shred_tile: ZineCard = null  # ART-9 4A: a ShopItem (the recycle bin)


## ANIM-4b (REMOVE mode): the deck's cards become drag sources of `layer` and a SHRED tile
## beside Close takes them; a drop there is the same as selecting the card and pressing
## REMOVE. Pressing the tile is REMOVE too (nothing happens with no card selected).
func enable_drops(layer: DropLayer) -> void:
	if drops != null or layer == null:
		return
	drops = layer
	if action != "REMOVE":
		return
	# ART-9 4A: the Mainframe's recycle bin takes the card (the removal's look, cards only).
	var bin := ShopItem.new(tr("RECYCLE BIN"), -1, "", 0).on_shelf(ShopItem.Shelf.BIN, clampf(Settings.text_scale, 1.0, SHRED_GROW_MAX))
	shred_tile = bin
	shred_tile.name = "ShredTarget"
	shred_tile.icon_kind = "shred"
	shred_tile.hotkey = ""
	shred_tile.focus_mode = Control.FOCUS_NONE
	shred_tile.custom_minimum_size = SHRED_TILE * clampf(Settings.text_scale, 1.0, SHRED_GROW_MAX)
	shred_tile.tooltip_text = UiTip.fold(UiTip.for_input(tr("Drag a card here to shred it (or select it and press REMOVE)."), tr("Pick a card up and move it here to shred it (or select it and press REMOVE).")))
	shred_tile.pressed.connect(confirm)
	_bottom.add_child(shred_tile)
	# The window keeps its height: the card grid gives the tile its room.
	_scroll.custom_minimum_size.y = maxf(SCROLL_MIN, _scroll.custom_minimum_size.y - maxf(0.0, shred_tile.custom_minimum_size.y - BOTTOM_ROOM))
	_fit_canvas.call_deferred()
	for i in _cards.size():
		drops.add_source(_cards[i], {"kind": "deck_card", "index": i, "card": deck[i], "land": "shred", "motion": &"loadout_swap"})
	drops.add_target("shred", ["deck_card"], "shred", null, DropLayer.rect_of(shred_tile))


## The SHRED tile's size at text scale 1.0, and the most it grows (px).
const SHRED_TILE := Vector2(84, 108)
const SHRED_GROW_MAX := 1.3
## The bottom row's height without the tile (the REMOVE lettering and its drips) and the
## least height the card grid keeps (px).
const BOTTOM_ROOM := 64.0
## B5: the liner sheet round the grid takes its pad and caption from this floor (at text 2.0 the window fits the canvas).
const SCROLL_MIN := 160.0
var _bottom: HBoxContainer = null
var _scroll: ScrollContainer = null
## M14 12Q-MAIN: the deck's sticker scale now (card_scale_at, less when a row has to fit the glass).
var _card_scale: float = 1.0
## M14 12Q-MAIN: the least gap kept between the window and the canvas's sides (px).
const CANVAS_SIDE := 20.0


## Deck card `i`'s sticker (null when there is none).
func card(i: int) -> ZineCard:
	return _cards[i] if i >= 0 and i < _cards.size() else null


## The deck's sticker scale at text scale `ts`: as many cards as fit a row at that size (at least
## CARDS_PER_ROW), grown to fill the grid's width (S-CARDFACE DECK-01).
static func card_scale_at(ts: float) -> float:
	var per_row := maxi(CARDS_PER_ROW, floori((GRID_WIDTH + GRID_GAP) / (ZineCard.STICKER_SIZE.x * ts + GRID_GAP)))
	return clampf(floorf((GRID_WIDTH - GRID_GAP * (per_row - 1)) / per_row) / ZineCard.STICKER_SIZE.x, 1.0, Settings.TEXT_SCALE_MAX)


## The height a row of stickers at scale `ds` takes in the glass: the card, the hover lift's room
## and the grid's edges (px).
static func row_height(ds: float) -> float:
	return ZineCard.STICKER_SIZE.y * ds + ceilf(absf(Motion.amplitude(&"card_hover"))) + GRID_EDGE * 2.0


## The window stays on the canvas: the card grid gives up what the v2 terminal's header and the
## words take at big text (never under SCROLL_MIN). M14 12Q-MAIN (audit L63: at 2.0 the REMOVE A CARD
## row was cut at the cards' middle): the title keeps to one line (the window widens, centred, as far as
## the canvas allows), and the glass always shows a whole row: the stickers shrink to fit it, never
## under their size at text 1.0 (the glass then takes a row's height and the window rises to keep on
## the canvas); the rest scrolls.
func _fit_canvas() -> void:
	if not is_inside_tree() or window == null or _scroll == null:
		return
	var view := get_viewport_rect().size
	var head := window.find_child("TerminalTitle", true, false) as Label
	if head != null:
		var need := ceilf(head.get_theme_font(&"font").get_string_size(head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, head.get_theme_font_size(&"font_size")).x) + TITLE_SLACK
		head.custom_minimum_size.x = need
		var wide := window.get_combined_minimum_size().x - (view.x - CANVAS_SIDE * 2.0)
		if wide > 0.0:
			head.custom_minimum_size.x = maxf(0.0, need - wide)  # past the canvas the title wraps
		window.size = window.get_combined_minimum_size()
		window.position.x = maxf(CANVAS_SIDE, (view.x - window.size.x) * 0.5)
	var over := window.position.y + window.get_combined_minimum_size().y - view.y
	if over > 0.0:
		_scroll.custom_minimum_size.y = maxf(SCROLL_MIN, _scroll.custom_minimum_size.y - over)
		# the window's own 540 floor gives up the overshoot too, or it keeps its height past the canvas
		window.custom_minimum_size.y = maxf(0.0, window.custom_minimum_size.y - over)
		window.size = window.get_combined_minimum_size()
	var glass := _scroll.custom_minimum_size.y
	if row_height(_card_scale) > glass + ROW_TOLERANCE:
		var floor_ds := card_scale_at(1.0)
		_card_scale = maxf(floor_ds, (glass - row_height(0.0)) / ZineCard.STICKER_SIZE.y)
		for c in _cards:
			c.scaled(_card_scale)
		if row_height(_card_scale) > glass:
			_scroll.custom_minimum_size.y = row_height(_card_scale)
			window.size = window.get_combined_minimum_size()
			window.position.y = maxf(0.0, minf(window.position.y, view.y - window.size.y))


func _ready() -> void:
	_fit_canvas.call_deferred()
	# Modal for keys and the pad (H20): nothing behind it takes focus; inside the loadout
	# view, the loadout view holds focus for both tabs.
	if not (get_parent() is LoadoutView):
		UiFocus.hold(self)
	Settings.hints_changed.connect(_relabel)
	_relabel()
	# Start on the first card (not the header tabs).
	if not _cards.is_empty():
		_cards[0].grab_focus.call_deferred()
	else:
		UiFocus.focus_first.call_deferred(self)


## Key hints follow the device in use and the binds (H20).
func _relabel() -> void:
	close_button.text = tr("Close")
	var pick := Settings.key_text(&"ui_accept") if Settings.pad_active else tr("Left click")
	var more := Settings.key_text(&"inspect") if Settings.pad_active else tr("Right click")
	hint_label.text = (tr("%s: select a card to %s. %s: details.") % [pick, tr(action).to_lower(), more]) if action != "" else tr("%s a card for details.") % (tr("Press") if Settings.pad_active else tr("Click"))


## A header tab (the loadout view's DECK / SPINNER switch).
func add_tab(text: String, on_pressed: Callable, active: bool = false) -> void:
	tab_row.add_child(tab_button(text, on_pressed, active, Palette.CELL_PINK))


## B5 (round 44 `deck_viewer.png`): a loadout tab as the round 31 tab plate (MenuChip `tab`: the open one filled in
## the window's accent), the same as the Codex's and Options' tabs. `text` is a key.
static func tab_button(text: String, on_pressed: Callable, active: bool, accent: Color) -> MenuChip:
	var b := MenuChip.new(TranslationServer.translate(text))
	b.pre_translated = true
	b.plate = &"tab"
	b.name = "Tab" + text
	b.accent = accent
	b.selected = active
	b.set_meta(UiFocus.META_NO_SCALE, true)
	if active:
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		b.pressed.connect(on_pressed)
	return b


func _on_left(index: int) -> void:
	if action == "":
		open_card(index)
		return
	select(-1 if selected == index else index)


## Selects deck index `index` (-1 clears) and shows / hides the action.
func select(index: int) -> void:
	selected = index
	for i in _cards.size():
		_cards[i].mark = (ZineCard.Mark.CROSS if action == "REMOVE" else ZineCard.Mark.CIRCLE) if i == selected else ZineCard.Mark.NONE
	if _action_button != null:
		_action_button.visible = selected >= 0


func confirm() -> void:
	if selected < 0:
		return
	# Out of the tree first: the screen behind takes focus again before the pick rebuilds it.
	var picked := selected
	close()
	card_picked.emit(picked)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _popup != null and is_instance_valid(_popup):
			_popup.queue_free()
			_popup = null
		else:
			close()
	elif UiFocus.is_device_input(event):
		get_viewport().set_input_as_handled()  # no hotkey reaches the screen behind


## v1c: the name, RAM cost (-1: none) and text a sticker of the list shows, for a v1 card, a Waves card or a tower slice.
func face_name(i: int) -> String:
	if waves != null:
		return WavesHand.slice_name(deck[i]) if tower else WavesHand.card_name(deck[i])
	var card := lookup.get_content(deck[i]) as CardData
	return TextDb.t(card, "display_name") if card != null else String(deck[i])


## The RAM cost a sticker shows (-1: no circle, a tower slice).
func face_cost(i: int) -> int:
	if waves != null:
		if tower:
			return -1
		var wc := waves.card(deck[i])
		return wc.ram if wc != null else 0
	var card := lookup.get_content(deck[i]) as CardData
	return card.ram_cost if card != null else 0


## The words on a sticker.
func face_text(i: int) -> String:
	if waves != null:
		return WavesHand.slice_text(waves.slice(deck[i])) if tower else WavesHand.effect_text(waves.card(deck[i]), deck[i])
	var card := lookup.get_content(deck[i]) as CardData
	return FaceText.card_text(card) if card != null else ""


func close() -> void:
	closed.emit()
	UiFocus.release(self)


## The card detail popup for deck index `index`: the card, its text, and Close.
func open_card(index: int) -> void:
	if _popup != null and is_instance_valid(_popup):
		_popup.queue_free()
	var card := lookup.get_content(deck[index]) as CardData if waves == null else null
	var pop := TerminalWindow.new(tr("CARD DETAIL"), Palette.CELL_ACID)
	pop.name = "CardDetail"
	# S-CARDFACE (DECK-02, the art pass build's detail): the card at twice the hand's size, its face
	# showing every word, beside its CARD NOTES (kind, rarity, the keywords it uses), which scroll
	# when they outgrow the screen.
	var s := Settings.text_scale
	var notes_h := ZineCard.STICKER_SIZE.y * InspectPopup.DETAIL_CARD
	pop.body.add_child(InspectPopup.card_detail(card, face_name(index), face_text(index), s, notes_h))
	var close_btn := Button.new()
	close_btn.name = "Close"
	close_btn.text = tr("Close")
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	close_btn.pressed.connect(func() -> void: pop.queue_free(); _popup = null)
	pop.body.add_child(close_btn)
	add_child(pop)
	pop.reset_size()
	var view := get_viewport_rect().size
	pop.position = Vector2(maxf(0.0, (view.x - pop.size.x) * 0.5), clampf(DETAIL_TOP, 0.0, maxf(0.0, view.y - pop.size.y)))
	_popup = pop
	UiFocus.focus_first.call_deferred(pop)


## The card detail's top (px; centred across).
const DETAIL_TOP := 100.0
