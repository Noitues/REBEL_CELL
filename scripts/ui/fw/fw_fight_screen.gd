class_name FwFightScreen
extends Control
## FWB7 (B3b): the playable four-wedge fight (scenes/fw/fw_fight.tscn). Owns an FwFightController and an FwFightView: the view's
## signals become controller calls, and after every change the screen hands the view the new wheel model and numbers. SEND IT plays
## the turn (FWB8: FwSenditPlayer, the core's events in order, then the spin; one press lands it; input is locked while it plays)
## when motion is on, else it snaps to the result. Dev launcher: run the scene with user args
##   godot --path . res://scenes/fw/fw_fight.tscn -- --fw-seed=1 --fw-enemy=purge [--fw-family=virus] [--fw-mode=core]
##       [--fw-deck=AMP,AMP,RANGE,...]
## (defaults: golden fight 01). The FWB7 capture frames: tools/fw_lab/fw_fight_capture.tscn (through tools/run_windowed.py).

var controller: FwFightController = null
var view: FwFightView = null
var _args: Dictionary = {}
var _wheel_stamp: String = ""
## FWB8: true while a SEND IT hands the view its playback (the view shows the boards itself, so refresh leaves the wheel alone).
var _hold_wheel: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_args = parse_args(OS.get_cmdline_user_args())
	view = FwFightView.new()
	view.name = "FightView"
	add_child(view)
	view.card_picked.connect(_on_card_picked)
	view.wedge_clicked.connect(_on_wedge_clicked)
	view.number_key.connect(_on_number_key)
	view.send_it_pressed.connect(_on_send_it)
	view.new_fight_pressed.connect(new_fight)
	new_fight()


## Parses `--key=value` user args into a Dictionary (a bare `--key` reads "1").
static func parse_args(raw: PackedStringArray) -> Dictionary:
	var out: Dictionary = {}
	for a in raw:
		if a.begins_with("--"):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return out


## Starts a fight from the launcher args (golden fight 01's set-up by default).
func new_fight() -> void:
	var enemy: String = String(_args.get("fw-enemy", FwFightController.DEFAULT_ENEMY))
	if not FwFightController.has_enemy(enemy):
		push_warning("fw_fight: unknown enemy %s, using %s" % [enemy, FwFightController.DEFAULT_ENEMY])
		enemy = FwFightController.DEFAULT_ENEMY
	var deck := PackedStringArray()
	if _args.has("fw-deck"):
		deck = String(_args["fw-deck"]).split(",", false)
	start(FwFightController.start(enemy, int(_args.get("fw-seed", FwFightController.DEFAULT_SEED)),
			String(_args.get("fw-family", FwFightController.DEFAULT_FAMILY)), String(_args.get("fw-mode", FwFightController.DEFAULT_MODE)), deck))


## Shows a fight run by `ctl` (the flow test and the launcher come in here).
func start(ctl: FwFightController) -> void:
	controller = ctl
	controller.changed.connect(refresh)
	_wheel_stamp = ""
	refresh()


## Hands the view the fight as it is now: the wheel when the board changed, the numbers always.
func refresh() -> void:
	var s: FwState = controller.state
	var stamp: String = JSON.stringify(FwFight.digest(s))
	if stamp != _wheel_stamp:
		_wheel_stamp = stamp
		if not _hold_wheel:
			view.show_wheel(controller.model())
	view.show_hud(hud_data())


## The numbers the view shows (Call Down data).
func hud_data() -> Dictionary:
	var s: FwState = controller.state
	var c: FwContent = controller.content
	var e: FwEnemyData = c.enemies.get(s.enemy_id)
	var hand: Array = []
	for h in s.hand.size():
		var card: FwCardData = c.cards[s.hand[h]]
		hand.append({"id": s.hand[h], "name": TextDb.t(card, "display_name"), "cost": controller.cost_of(h), "kind": card.kind,
			"readings": Array(card.readings), "playable": controller.playable(h)})
	var legal: Array[int] = []
	for slot: int in controller.legal_slots(controller.picked):
		legal.append(s.pos(slot, c.cfg))
	var sig: String = e.signature_status if e != null else ""
	return {"enemy_name": TextDb.t(e, "display_name") if e != null else s.enemy_id,
		"enemy_sub": TextDb.mark("%s  ·  TURN %d  ·  CORP WEDGES %d") % [e.tier.to_upper() if e != null else "", s.turn, s.owned("C")],
		"enemy_sig": TextDb.mark("SIGNATURE %s") % sig if sig != "" else "",
		"integrity": s.integrity, "shields": s.integrity_shields, "energy": s.energy, "energy_max": c.cfg.energy, "hand": hand,
		"picked": controller.picked, "legal_pos": legal, "reason": controller.reason, "outcome": controller.outcome(),
		"end_sub": TextDb.mark("Turn %d  ·  wedges %d : %d") % [s.turn, s.owned("P"), s.owned("C")]}


func _on_card_picked(h: int) -> void:
	if view.is_playing():
		return
	if h >= 0 and h == controller.picked and not controller.needs_wedge(h):
		controller.play(h, FwFightController.NO_SLOT)   # a card that needs no wedge: picking it again plays it
		return
	controller.pick(h)


func _on_wedge_clicked(pos: int) -> void:
	if view.is_playing() or controller.picked < 0:
		return
	controller.play_picked(controller.slot_at_pos(pos) if pos >= 0 else FwFightController.NO_SLOT)


## A number key plays that hand card at the wedge under the mouse (a card that needs no wedge plays at once).
func _on_number_key(h: int, pos: int) -> void:
	if view.is_playing() or h >= controller.state.hand.size():
		return
	if not controller.needs_wedge(h):
		controller.play(h, FwFightController.NO_SLOT)
	elif pos >= 0:
		controller.play(h, controller.slot_at_pos(pos))
	else:
		controller.pick(h)


## SEND IT: with motion on, the view plays the turn from the core's boards (the wheel ends on controller.model()); else it snaps.
func _on_send_it() -> void:
	if view.is_playing() or controller.is_over():
		return
	var play: bool = Motion.animating()
	_hold_wheel = play
	controller.send_it(play)
	_hold_wheel = false
	if play and controller.playback != null:
		view.play_send_it(controller.playback)
