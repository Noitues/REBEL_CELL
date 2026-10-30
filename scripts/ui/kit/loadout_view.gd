class_name LoadoutView
extends Control
## VIEW LOADOUT (top bar, a dossier's Loadout button): an operative's Shifting Waves deck and tower in
## one modal, switched by DECK / TOWER tabs (v2 port S10: the wheel's SPINNER tab is gone). With more than one
## operative (`crew`) a NEXT OPERATIVE tab cycles
## through them and `operative_changed` tells the scene. Look-only; details on click.
## Modal for keys and the pad. Emits `closed`.

signal closed
signal operative_changed(operative_id: StringName)

var op: OperativeState
var lookup: ContentLookup
var upgrades: Array[SliceData] = []
## Operatives the NEXT OPERATIVE tab cycles through (empty = just `op`).
var crew: Array[OperativeState] = []
var tab: String = "DECK"
## v1c: the Waves rules the DECK tab (its 13+ Waves cards) and the TOWER tab (its slices) draw with.
var waves: WavesRules = null
var _view: Control = null
## ANIM-4: drag and drop inside the view (the screen wires its check and its drops).
var drops: DropLayer = null


func _init(p_op: OperativeState, p_lookup: ContentLookup, p_upgrades: Array[SliceData] = [], p_crew: Array[OperativeState] = []) -> void:
	op = p_op
	lookup = p_lookup
	upgrades = p_upgrades
	crew = p_crew
	waves = waves_rules_for(p_op)
	name = "LoadoutView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _init_drops() -> void:
	if drops == null:
		drops = DropLayer.new()
		add_child(drops)


func _ready() -> void:
	UiFocus.hold(self)
	_init_drops()
	show_deck()
	# ART-0 F (ported from art-pass W8a, §10): a modal: it opens with the modal motion and a
	# page change waits for it (PageTransition.after_modals). It closes at once (main's
	# UiFocus.release, so focus goes back the same frame).
	PageTransition.open_modal(self)


func show_deck() -> void:
	tab = "DECK"
	waves = waves_rules_for(op)
	_swap(DeckView.new(waves_build(op).waves_deck, lookup, tr("LOADOUT // %s // DECK") % op.name.to_upper(), "", waves))
	_add_tabs()


## v1c (critic r9 B7): how many cards the operative's Waves deck holds (the class's starting deck before its first run).
static func deck_size_of(p_op: OperativeState) -> int:
	return waves_build(p_op).waves_deck.size()


## v2 port S10: the operative's Waves build as shown: its own once it has run, else a display copy holding the class's
## starting deck and tower (the operative itself is never changed).
static func waves_build(p_op: OperativeState) -> OperativeState:
	if p_op == null or not p_op.waves_deck.is_empty():
		return p_op
	var shown := p_op.duplicate_state()
	NetrunWaves.init_operative(shown, NetrunWaves.load_class(RunManager.config()))
	return shown


## v1c: the Waves rules the loadout's cards and slices draw with (content only).
static func waves_rules_for(_p_op: OperativeState) -> WavesRules:
	var cfg := RunManager.config()
	return WavesRules.make(load(WavesRules.CONFIG_PATH) as WavesConfigData, NetrunWaves.load_class(cfg))


## v1c: the Waves tower tab: the operative's six slices (refits included, as the rig holds them) as stickers.
func show_tower() -> void:
	tab = "TOWER"
	waves = waves_rules_for(op)
	_swap(DeckView.new(waves_build(op).waves_tower, lookup, tr("LOADOUT // %s // TOWER") % op.name.to_upper(), "", waves, true))
	_add_tabs()


## Shows the next operative of `crew` on the same tab.
func next_operative() -> void:
	if crew.size() < 2:
		return
	var i := 0
	for k in crew.size():
		if crew[k].id == op.id:
			i = k
	op = crew[(i + 1) % crew.size()]
	operative_changed.emit(op.id)
	if tab == "TOWER":
		show_tower()
	else:
		show_deck()


func _add_tabs() -> void:
	_view.add_tab("DECK", show_deck, tab == "DECK") # TR
	_view.add_tab("TOWER", show_tower, tab == "TOWER") # TR
	if crew.size() > 1:
		_view.add_tab("NEXT OPERATIVE >", next_operative) # TR


func _swap(view: Control) -> void:
	if _view != null and is_instance_valid(_view):
		_view.closed.disconnect(_on_closed)
		_view.queue_free()
	_view = view
	_view.closed.connect(_on_closed)
	add_child(_view)
	# ANIM-4: the drop layer stays over the view; the old view's targets go with it.
	if drops != null:
		drops.reset()
		move_child(drops, -1)


func _on_closed() -> void:
	closed.emit()
	UiFocus.release(self)
