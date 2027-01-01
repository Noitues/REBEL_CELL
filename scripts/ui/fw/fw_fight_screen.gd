class_name FwFightScreen
extends Control
## FWB7 (B3b): the playable four-wedge fight (scenes/fw/fw_fight.tscn). Owns an FwFightController and an FwFightView: the view's
## signals become controller calls, and after every change the screen hands the view the new wheel model and numbers. SEND IT plays
## the turn (FWB8: FwSenditPlayer, the core's events in order, then the spin; one press lands it; input is locked while it plays)
## when motion is on, else it snaps to the result. Dev launcher: run the scene with user args
##   godot --path . res://scenes/fw/fw_fight.tscn -- --fw-seed=1 --fw-enemy=purge [--fw-family=virus] [--fw-mode=core]
##       [--fw-deck=AMP,AMP,RANGE,...]
## (defaults: golden fight 01). The FWB7 capture frames: tools/fw_lab/fw_fight_capture.tscn (through tools/run_windowed.py).
## FWB9 (B4): in a street run (`bound`, set before the screen enters the tree) the campaign owns the fight: `bind` shows the
## session's FwState, and every play / SEND IT / NEXT goes up as `intent` (a campaign move, FwStreetAdapter's vocabulary);
## the screen changes no state (rule 4). SEND IT's playback is made on a copy of the state (preview == result).

## FWB9: a campaign move (BGame applies it, then binds the screen again).
signal intent(move: String)

## FWB9: true when a street run drives the fight (no launcher fight is made; plays go up as `intent`).
var bound: bool = false

## It is made before its time (`FightPageAhead`): the guide, which begins to speak when it is shown, waits for `come_on`.
var ahead: bool = false

var controller: FwFightController = null
var view: FwFightView = null
## FWB36: the guided first fight's coach (sticker + arrow + SKIP), above the fight; shown only while the fight is a guided one.
var guide: FwGuideOverlay = null
## FWB37: the benched class whose wedge pick is pending ("" = none).
var picked_assist: String = ""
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
	view.assist_picked.connect(_on_assist_picked)
	view.new_fight_pressed.connect(_on_end_pressed)
	guide = FwGuideOverlay.new()
	guide.name = "Guide"
	guide.size = FwFightView.FRAME
	view.frame.add_child(guide)
	guide.skip_pressed.connect(_on_skip)
	if bound:
		view.end_button.text = "NEXT"
		view.end_button.refit()
	else:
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


## FWB9: shows the campaign's fight `state` (the same object again = a refresh after a move).
func bind(state: FwState, content: FwContent) -> void:
	if controller != null and controller.state == state:
		refresh()
		return
	var ctl := FwFightController.new()
	ctl.content = content
	ctl.state = state
	start(ctl)


## The first half of `bind`, for a page that is made ahead: only the ring. `refresh` brings the rest.
func bind_ring(state: FwState, content: FwContent) -> void:
	controller = FwFightController.new()
	controller.content = content
	controller.state = state
	controller.changed.connect(refresh)
	_wheel_stamp = JSON.stringify(FwFight.digest(state))
	view.show_first_wheel(controller.model())


## The page that was made ahead is shown now.
func come_on() -> void:
	ahead = false
	if _wheel_stamp != JSON.stringify(FwFight.digest(controller.state)):
		refresh()
	else:
		_show_guide()
	for card in view.hand_cards():
		card.sync_hover()


## Shows a fight run by `ctl` (the flow test and the launcher come in here).
func start(ctl: FwFightController) -> void:
	if controller != null and controller.changed.is_connected(refresh):
		controller.changed.disconnect(refresh)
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
	if not ahead:
		_show_guide()


## FWB36: the guided fight's sticker and arrow for the fight as it is now (hidden in any other fight).
func _show_guide() -> void:
	var s: FwState = controller.state
	var c: FwContent = controller.content
	var seq: Array[Dictionary] = FwGuideModel.lines(s, c)
	if seq.is_empty():
		guide.hide_all()
		return
	var ov: FwFightOverlay = view.overlay
	var fresh := FwGuideModel.new_card(s, c)
	guide.teaches = FwGuideModel.card_point(fresh) if fresh >= 0 else Vector2.INF
	guide.show_moment(seq, FwGuideModel.key(s, c), func(at: String) -> Vector2:
		return FwGuideModel.anchor(at, s, c, ov.centre, ov.r0, ov.r1),
	func(at: String) -> Vector2:
		var h := FwGuideModel.card_of(at, s, c)
		return FwGuideModel.card_point(h) if h >= 0 else Vector2.INF)
	guide.tell_sides(ov.centre if FwGuideModel.tells_sides(s, c) else Vector2.INF)
	if controller.picked >= 0 and FwGuide.step(s, c).is_empty():
		guide.hush()


## SKIP on the guided fight: goes up as a campaign move (the street leaves the fight for its first room).
func _on_skip() -> void:
	if bound:
		intent.emit(StreetSession.MOVE_SKIP)


## The numbers the view shows (Call Down data).
func hud_data() -> Dictionary:
	var s: FwState = controller.state
	var c: FwContent = controller.content
	var e: FwEnemyData = c.enemies.get(s.enemy_id)
	var hand: Array = []
	for h in s.hand.size():
		var card: FwCardData = c.cards[s.hand[h]]
		hand.append({"id": s.hand[h], "card": card, "name": ContentText.t(card, "display_name"), "cost": controller.cost_of(h), "kind": card.kind,
			"readings": Array(card.readings), "playable": controller.playable(h)})
	var legal: Array[int] = []
	for slot: int in controller.legal_slots(controller.picked):
		legal.append(s.pos(slot, c.cfg))
	if picked_assist != "":
		legal.assign(FwBossModel.legal_positions(s, c, picked_assist))
	var sig: String = e.signature_status if e != null else ""
	return {"enemy_name": ContentText.t(e, "display_name") if e != null else s.enemy_id,
		"turn": s.turn, "corp_wedges": s.owned("C"), "enemy_sig": sig,
		"integrity": maxi(s.integrity, 0), "shields": s.integrity_shields, "hold": _hold_wheel, "energy": s.energy, "energy_max": c.cfg.energy, "hand": hand,
		"picked": controller.picked, "legal_pos": legal, "idle_pos": controller.idle_slots(controller.picked).map(func(slot: int) -> int: return s.pos(slot, c.cfg)), "reason": controller.reason, "outcome": controller.outcome(), "send_ok": FwGuide.allows_send(s, c),
		"assists": FwBossModel.assist_rows(s, c), "assist_picked": picked_assist, "boss": FwBossModel.boss_panel(s, c), "marks": FwBossModel.marks(s, c)}


func _on_card_picked(h: int) -> void:
	if view.is_playing():
		return
	if h >= 0 and controller.short_of(h):
		view.shake_energy()
		return
	if h >= 0:
		AudioEvents.play(&"card_pick")  # M1AUDIO
	if h < 0 and picked_assist != "":
		picked_assist = ""   # ESC / right click drops a pending assist too
		controller.changed.emit()
		return
	picked_assist = ""
	if h >= 0 and h == controller.picked and not controller.needs_wedge(h):
		_play(h, FwFightController.NO_SLOT)   # a card that needs no wedge: picking it again plays it
		return
	controller.pick(h)


## FWB37: a bench assist button: picks the class (again = drops it); the wedge it goes on is the next click.
func _on_assist_picked(cls: String) -> void:
	if view.is_playing() or controller.is_over():
		return
	picked_assist = "" if picked_assist == cls else cls
	controller.picked = FwFightController.NO_SLOT
	controller.reason = "" if picked_assist == "" else FwBossModel.refusal_words("pick")
	controller.changed.emit()


## FWB37: the wedge click of a pending assist: a refusal is worded, a legal one goes up as a campaign move (lab screen: the core directly).
func _assist_at(slot: int) -> void:
	var cls: String = picked_assist
	var why: String = controller.assist_refusal(cls, slot)
	if why != "":
		controller.reason = why
		controller.changed.emit()
		return
	picked_assist = ""
	if bound:
		controller.reason = ""
		intent.emit(FwStreetAdapter.assist_move(cls, slot))
	else:
		controller.assist(cls, slot)


func _on_wedge_clicked(pos: int) -> void:
	if view.is_playing():
		return
	if picked_assist != "":
		var as_slot: int = controller.slot_at_pos(pos) if pos >= 0 else FwFightController.NO_SLOT
		if as_slot >= 0:
			_assist_at(as_slot)
		return
	if controller.picked < 0:
		return
	var slot: int = controller.slot_at_pos(pos) if pos >= 0 else FwFightController.NO_SLOT
	if bound:
		_play(controller.picked, slot)
	else:
		controller.play_picked(slot)


## Plays hand card `h` on `slot`: the controller's play on the lab screen; FWB9 in a street run a refused play is worded here and a
## legal one goes up as a campaign move.
func _play(h: int, slot: int) -> void:
	if not bound:
		controller.play(h, slot)
		return
	var why: String = controller.refusal(h, slot)
	if why != "":
		if FwGuide.forced(controller.state, controller.content):
			guide.pulse()   # FWB36: a forced step: a refused move only pulses the arrow
			return
		controller.reason = why
		controller.changed.emit()
		return
	controller.picked = FwFightController.NO_SLOT
	controller.reason = ""
	intent.emit(FwStreetAdapter.play_move(h, slot))


## The end panel's button: a new launcher fight, or (FWB9, street run) NEXT: back to the street.
func _on_end_pressed() -> void:
	if bound:
		intent.emit(FwStreetAdapter.MOVE_CONTINUE)
	else:
		new_fight()


## A number key plays that hand card at the wedge under the mouse (a card that needs no wedge plays at once).
func _on_number_key(h: int, pos: int) -> void:
	if view.is_playing() or h >= controller.state.hand.size():
		return
	if controller.short_of(h):
		view.shake_energy()
		return
	picked_assist = ""
	if not controller.needs_wedge(h):
		_play(h, FwFightController.NO_SLOT)
	elif pos >= 0:
		_play(h, controller.slot_at_pos(pos))
	else:
		controller.pick(h)


## SEND IT: with motion on, the view plays the turn from the core's boards (the wheel ends on controller.model()); else it snaps.
func _on_send_it() -> void:
	if view.is_playing() or controller.is_over():
		return
	if not FwGuide.allows_send(controller.state, controller.content):
		guide.pulse()   # FWB36: a forced card step: SEND IT only pulses the arrow
		return
	var play: bool = Motion.animating()
	if bound:
		_send_bound(play)
		return
	_hold_wheel = play
	controller.send_it(play)
	_hold_wheel = false
	if play and controller.playback != null:
		view.play_send_it(controller.playback)


## FWB9: SEND IT in a street run. The playback is made on a copy of the state (the core's own end_turn, traced), then the move
## goes up; the session's state lands where the copy did (preview == result).
func _send_bound(play: bool) -> void:
	controller.picked = FwFightController.NO_SLOT
	controller.reason = ""
	var pb: FwSenditPlayback = null
	if play:
		var s0: FwState = controller.state.copy()
		var tmp: FwState = controller.state.copy()
		tmp.tracing = true
		var turn: Dictionary = FwResolver.end_turn(tmp, controller.content)
		tmp.tracing = false
		pb = FwSenditPlayback.of_turn(s0, turn["events"], tmp.trace, tmp, controller.content)
	_hold_wheel = play
	intent.emit(FwStreetAdapter.MOVE_SEND)
	_hold_wheel = false
	if pb != null:
		view.play_send_it(pb)
