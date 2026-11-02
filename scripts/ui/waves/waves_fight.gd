class_name WavesFight
extends Control
## The Shifting Waves fight controller (GDD 2, 9.5). It owns one WavesSession and calls only the session (Call Down);
## the views (spinner, strips, hand, HUD) emit signals up to it and never change the fight (Signal Up). It computes
## the exact previews through the session, rewinds within the turn, offers the END TURN options (soak x SET) with their
## previews, and maps the keyboard and mouse onto actions.
##
## Input (GDD 9.5): number keys pick a card, Tab cycles its targets (or the units when no card is picked), Enter plays the
## focused target, Space ends the turn with the chosen soak / SET, Z undoes the last play (Shift+Z or Backspace rewinds to
## the draw), Escape puts the card back, hover previews, right-click inspects, a click on a tower slice marks it to soak.
## Text 1.0, mouse / keyboard only.

## The fight ended (won, stars).
signal fight_over(won: bool, stars: int)
## v2 port S5: the session changed (a play, END TURN, undo or rewind); a host that owns the fight (the netrun) syncs it.
signal acted

const LIST_CAP := 40
## V1j: the right column's lower slot (target list or soak rows).
## F3 (PB-V2-004 C7): the soak rows end above the END TURN row, and the lethal banner has three lines under it (it ran off the screen).
const END_SLOT := Rect2(836, 388, 436, 172)
const END_ROW_Y := 566.0
const LETHAL_BANNER := Rect2(836, 610, 436, 74)
const SIZE_PX := Vector2(1280, 688)

var look: WavesLookData
var rules: WavesRules
var session: WavesSession
var spinner: WavesSpinner
var step_strip: WavesStepStrip
var lineup_strip: WavesLineupStrip
var hand: WavesHand
var hud: WavesHud
## MO1: the fight's motion (card plays, the END TURN replay, the result stamp); view only.
var motion: WavesMotion
## Plays and END TURNs whose preview was compared with the result, and the ones that differed (must stay 0).
var previews_checked: int = 0
var preview_mismatches: int = 0
## The armed hand index (-1 none), its legal actions and the focused one.
var armed: int = -1
var armed_actions: Array[WavesAction] = []
var focus: int = -1
## The chosen END TURN soak and SET (-1 = printed).
var end_soak: PackedInt32Array = PackedInt32Array()
## S7: the keys that pick SET value 0 / 1 / 2 of config set_steps.
const SET_KEYS: Array[int] = [KEY_Q, KEY_W, KEY_E]
## F5 (PB-V2-005 B8): with a card armed, its target rows (a Twist's directions) take these keys, in row order; they play it.
const CHIP_KEYS: Array[int] = [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L]
var end_set: int = -1
## V1k: the SET value under the pointer (-1 = printed, WavesStepStrip.NO_HOVER = none) and the landing line it shows.
var _hover_set: int = WavesStepStrip.NO_HOVER
var landing_text: String = ""
## V1k: landings named in the line before "and n more" (keeps it one line in the strip).
const LANDING_SHOWN := 3
## V1h B6: the run's HP once the fight is settled by the run (-1 while it is live); the HUD shows it instead of the session's.
var settled_hp: int = -1

var _targets_box: HFlowContainer
var _end_list: VBoxContainer
var _end_btn: Button
## V1j (R11 S2): the target list and the soak rows share one slot (the list shows while a card is armed), and the lethal-END TURN banner.
var _targets_scroll: ScrollContainer
var _end_scroll: ScrollContainer
var _lethal_label: Label
var _lethal_confirm_sig: String = ""
var _undo_btn: Button
var _rewind_btn: Button
var _hover_action: WavesAction
## The target chip the mouse is on (-1 none): Enter plays the chip shown, so this wins over the highlight.
var _chip_hover: int = -1
var _hover_card_text: String = ""
var _targets_sig: String = ""
## The readout text the HUD shows now (tests and captures read it).
var info_text: String = ""
var _hover_hit: Dictionary = {}
var _inspect_text: String = ""
var _unit_focus: int = -1
var _hand_sig: String = ""
var _list_sig: String = ""
var _over_sent: bool = false


func _ready() -> void:
	if look == null:
		look = load(WavesLookData.CONFIG_PATH)
	custom_minimum_size = SIZE_PX
	size = SIZE_PX
	focus_mode = Control.FOCUS_ALL


## Starts a fight: `seed_value` seeds the combat stream; the views are built once.
func start_fight(node: StringName, has_adjuster: bool, run_hp: int, seed_value: int, p_rules: WavesRules = null) -> void:
	rules = p_rules if p_rules != null else WavesRules.load_default()
	if look == null:
		look = load(WavesLookData.CONFIG_PATH)
	var stream := RandomNumberGenerator.new()
	stream.seed = seed_value
	attach_session(WavesSession.start(rules, node, has_adjuster, run_hp, stream), rules)


## v2 port S5: shows a fight someone else owns (the netrun's live WavesSession, on `p_rules`); the views are built once.
func attach_session(p_session: WavesSession, p_rules: WavesRules) -> void:
	rules = p_rules
	if look == null:
		look = load(WavesLookData.CONFIG_PATH)
	session = p_session
	armed = -1
	armed_actions = []
	focus = -1
	end_soak = PackedInt32Array()
	end_set = -1
	previews_checked = 0
	preview_mismatches = 0
	_inspect_text = ""
	_unit_focus = -1
	_hand_sig = ""
	_list_sig = ""
	_over_sent = false
	_hover_action = null
	settled_hp = -1
	if spinner == null:
		_build()
	spinner.setup(look, rules)
	motion.reset(rules)
	step_strip.setup(look, rules)
	lineup_strip.setup(look, rules)
	hand.setup(look, rules)
	refresh()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = look.bg
	bg.size = SIZE_PX
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	hud = WavesHud.new()
	hud.size = SIZE_PX
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.setup(look)
	hud.layout_parts(Rect2(8, 3, 820, 22), Rect2(840, 250, 430, 70), Rect2(840, 100, 430, 148))
	lineup_strip = WavesLineupStrip.new()
	lineup_strip.position = Vector2(0, 28)
	lineup_strip.size = Vector2(820, 40)
	add_child(lineup_strip)
	spinner = WavesSpinner.new()
	spinner.position = Vector2(0, 70)
	spinner.size = Vector2(820, 520)
	add_child(spinner)
	spinner.hovered.connect(_on_spinner_hovered)
	spinner.clicked.connect(_on_spinner_clicked)
	spinner.inspected.connect(_on_spinner_inspected)
	hand = WavesHand.new()
	hand.position = Vector2(0, 596)
	hand.size = Vector2(820, 90)
	add_child(hand)
	hand.card_pressed.connect(click_slot)
	hand.card_hovered.connect(_on_card_hovered)
	step_strip = WavesStepStrip.new()
	step_strip.position = Vector2(836, 4)
	step_strip.size = Vector2(436, 88)
	add_child(step_strip)
	step_strip.set_picked.connect(_on_set_picked)
	step_strip.set_hovered.connect(_on_set_hovered)
	# V1j (R11 S2): the armed card's target list takes the soak rows' slot below the CHALLENGES block (it drew over both); the
	# rows come back when the card is played or put down.
	_targets_scroll = ScrollContainer.new()
	_targets_scroll.name = "TargetsScroll"
	_targets_scroll.position = END_SLOT.position
	_targets_scroll.size = END_SLOT.size
	_targets_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_targets_scroll.visible = false
	add_child(_targets_scroll)
	_targets_box = HFlowContainer.new()
	_targets_box.custom_minimum_size = Vector2(END_SLOT.size.x - 16.0, 0)
	_targets_scroll.add_child(_targets_box)
	_end_scroll = ScrollContainer.new()
	_end_scroll.name = "EndScroll"
	_end_scroll.position = END_SLOT.position
	_end_scroll.size = END_SLOT.size
	_end_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED  # F3 C7: rows wrap, they never scroll sideways
	add_child(_end_scroll)
	_end_list = VBoxContainer.new()
	_end_list.custom_minimum_size = Vector2(420, 0)
	_end_scroll.add_child(_end_list)
	_lethal_label = Label.new()
	_lethal_label.name = "LethalBanner"
	_lethal_label.position = LETHAL_BANNER.position
	_lethal_label.size = LETHAL_BANNER.size
	UiWrap.whole_words(_lethal_label)
	_lethal_label.add_theme_color_override("font_color", look.bad)
	_lethal_label.visible = false
	add_child(_lethal_label)
	var row := HBoxContainer.new()
	row.position = Vector2(END_SLOT.position.x, END_ROW_Y)
	row.size = Vector2(436, 40)
	add_child(row)
	_end_btn = _button(row, tr("END TURN [Space]"), end_turn)
	_undo_btn = _button(row, tr("UNDO [Z]"), undo)
	_rewind_btn = _button(row, tr("REWIND [Shift+Z]"), rewind)
	_end_btn.mouse_entered.connect(func() -> void: _set_hover_action(_chosen_end()))
	_end_btn.mouse_exited.connect(func() -> void: _set_hover_action(null))
	motion = WavesMotion.new()
	motion.name = "WavesMotion"
	motion.size = SIZE_PX
	add_child(motion)
	motion.setup(spinner, hud, hand, look, self)
	motion.shown_changed.connect(refresh)


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(140, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# ---- actions (every one goes through the session) -------------------------------------------------------------------

## The turn's hand in fixed slots (V1b, R9 B2): the cards in the order they were drawn, a played card leaving an empty
## slot (&"") until the next draw; an undo puts it back in its own slot. Slot numbers are the number keys.
func slot_kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	var left: Array[StringName] = session.state.hand.duplicate()
	for k in session.checkpoint.hand:
		var at := left.find(k)
		if at >= 0:
			out.append(k)
			left.remove_at(at)
		else:
			out.append(&"")
	out.append_array(left)  # a card that joined the hand mid-turn
	return out


## A number key (slot `index`, 0-based): PLAYS that card at the mouse (F5, designer ruling 2026-11-01): one press, no arm step.
## The target is what the cursor is over on the wheel (the same target a click on it picks). A card with no target plays at
## once. With the cursor off every legal target nothing is played (the card flies to the cursor and back). An empty slot says so.
func press_slot(index: int) -> void:
	if session == null or session.is_over():
		return
	var slots := slot_kinds()
	if index < 0 or index >= slots.size() or slots[index] == &"":
		_say(tr("No card in slot %d.") % (index + 1))  # F5 (PB-V2-005 B9): a dead key says why
		return
	var acts := _plays_of(slots[index])
	if acts.is_empty():
		_say(tr("Not playable now."))
		return
	var a := _key_play_target(acts)
	if a == null:
		_key_miss(slots[index])  # designer 2026-11-01: no message; the card flies to the cursor and back
		return
	play(a)


## F5: a number key with the cursor off every legal target: nothing is played; the card's picture flies from its slot to the
## cursor and back (FlightFx; reduce effects and headless: no flight, the card stays in its slot).
func _key_miss(kind: StringName) -> void:
	var card := _card_button(kind)
	if card == null or not card.is_inside_tree() or not Motion.live(&"waves_key_miss_out"):
		return
	var home := card.get_global_rect()
	var cursor := get_global_mouse_position()
	var back := func() -> void:
		if is_instance_valid(card) and card.is_inside_tree():
			FlightFx.fly_node(self, FlightFx.picture_of(card), Rect2(cursor - home.size * 0.5, home.size), home.get_center(), &"waves_key_miss_back")
	FlightFx.fly(self, card, cursor, &"waves_key_miss_out", "", 0.0, Rect2(), back)


## The play a number key would make now (null: none), for the hover preview and the tests.
func key_play_preview(index: int) -> WavesAction:
	var slots := slot_kinds()
	if session == null or index < 0 or index >= slots.size() or slots[index] == &"":
		return null
	return _key_play_target(_plays_of(slots[index]))


func _key_play_target(acts: Array[WavesAction]) -> WavesAction:
	if acts.is_empty():
		return null
	var d := rules.card(acts[0].card)
	if d.effect == WavesCardData.Effect.TURN or d.effect == WavesCardData.Effect.BUG:
		return acts[0]
	if spinner == null or not Rect2(Vector2.ZERO, spinner.size).has_point(spinner.get_local_mouse_position()):
		return null
	return _action_in(acts, spinner.hit_test(spinner.get_local_mouse_position()))


## A mouse click on a hand card: arms it, or puts it back when it is armed already.
func click_slot(index: int) -> void:
	if index == armed:
		disarm()
	else:
		arm_card(index)


## Arms the card in slot `index` and highlights its first target; nothing is played.
func arm_card(index: int) -> void:
	var slots := slot_kinds() if session != null else []
	if session == null or session.is_over():
		return
	if index < 0 or index >= slots.size() or slots[index] == &"":
		_say(tr("No card in slot %d.") % (index + 1))  # F5 (PB-V2-005 B9): a dead key says why
		return
	var kind: StringName = slots[index]
	var acts: Array[WavesAction] = []
	for a in session.legal_plays():
		if a.card == kind:
			acts.append(a)
	if acts.is_empty():
		_inspect_text = tr("Not playable now.")
		refresh()
		return
	armed = index
	armed_actions = acts
	focus = 0
	_unit_focus = -1
	_inspect_text = ""
	refresh()


## Puts the armed card back.
func disarm() -> void:
	armed = -1
	armed_actions = []
	focus = -1
	refresh()


## Plays `a` (a legal card play) after comparing its preview with the result (rule 6).
func play(a: WavesAction) -> bool:
	if session == null or session.is_over() or not session.is_legal(a):
		return false
	var pv := session.preview(a)
	var before := session.state.duplicate_state()  # MO1: the motion runs from here to the result
	var card := _card_button(a.card)
	var from := card.get_global_rect() if card != null else Rect2(hand.get_global_rect().get_center(), Vector2.ZERO)
	var copy: Control = card.duplicate(0) as Control if card != null else null
	var ok := session.act(a)
	if ok:
		previews_checked += 1
		var after := session.state.state_hash()
		var shown: WavesState = pv["state"]
		if shown.state_hash() != after:
			preview_mismatches += 1
			push_warning("waves_fight: play preview differs from the result (%s)" % a.key())
	armed = -1
	armed_actions = []
	focus = -1
	_chip_hover = -1
	_hover_action = null
	_inspect_text = ""
	_sanitize_end()
	refresh()
	if ok:
		motion.card_play(before, session.state, a, session.last_events, from, copy, _result())
	elif copy != null:
		copy.free()
	if ok:
		acted.emit()
	return ok


## Ends the turn with the chosen soak and SET (Space).
func end_turn() -> bool:
	if session == null or session.is_over():
		return false
	var a := _chosen_end()
	var pv := session.preview(a)
	# V1j (R11 S2): an END TURN that loses the fight asks twice (the banner says so); any change to the board, soak or SET asks again.
	if _end_loses(pv):
		var sig := _end_sig()
		if _lethal_confirm_sig != sig:
			_lethal_confirm_sig = sig
			refresh()
			return false
	_lethal_confirm_sig = ""
	var before := session.state.duplicate_state()  # MO1: the replay runs from here to the result
	var ok := session.act(a)
	if ok:
		previews_checked += 1
		var ps: WavesState = pv["state"]
		var s := session.state
		# The next draw only touches the hand, piles and RAM: the board, the tower and run HP are the preview's.
		var same := ps.run_hp == s.run_hp and str(ps.to_dict()["rings"]) == str(s.to_dict()["rings"]) \
			and str(ps.to_dict()["tower"]) == str(s.to_dict()["tower"])
		if not same:
			preview_mismatches += 1
			push_warning("waves_fight: END TURN preview differs from the result")
	armed = -1
	armed_actions = []
	focus = -1
	end_soak = PackedInt32Array()
	end_set = -1
	_inspect_text = ""
	_hover_action = null
	refresh()
	if ok:
		motion.end_turn(before, session.state, session.last_events, _result())
		acted.emit()
	return ok


## MO1: {won, stars} once the fight is over (the motion stamps it), else {}.
func _result() -> Dictionary:
	if session == null or not session.is_over():
		return {}
	return {"won": session.status() == WavesResolver.Status.WIN, "stars": session.stars()}


## MO1: the hand button of a card of `kind` (the armed slot first), or null.
func _card_button(kind: StringName) -> Control:
	var slots := slot_kinds()
	var at := armed if armed >= 0 and armed < slots.size() and slots[armed] == kind else slots.find(kind)
	return hand.get_child(at) as Control if at >= 0 and at < hand.get_child_count() else null


## True when the previewed END TURN leaves the run at 0 HP or less (it loses the fight).
func _end_loses(pv: Dictionary) -> bool:
	return (pv["state"] as WavesState).run_hp <= 0


## Names the END TURN as chosen now (the board, the soak and SET): a lethal END TURN is confirmed against it.
func _end_sig() -> String:
	return "%s|%s|%d" % [session.state.state_hash(), ",".join(PackedStringArray(Array(end_soak))), end_set]


## RF1 (RQ1 end_hp 37-43 %): the HP the chosen END TURN costs right now, on the button itself ("lose 6 HP" / "no HP lost"), from
## the same preview the rows and the result use. The rows' "next turn" line is the turn after, not this one.
func _end_btn_hp() -> String:
	var lost := session.state.run_hp - hp_after(session.state.run_hp, int(session.preview(_chosen_end())["run_hp_lost"]))
	return tr("no HP lost") if lost <= 0 else tr("lose %d HP") % lost


## The lethal-END TURN banner's words ("" when the chosen END TURN does not lose the fight).
func lethal_banner_text() -> String:
	if session == null or session.is_over():
		return ""
	if not _end_loses(session.preview(_chosen_end())):
		return ""
	# PB-V2-004a: when no soak x SET survives, the banner says so (a tester toggled ~70 times for a line that did not exist).
	if every_end_loses():
		if _lethal_confirm_sig == _end_sig():
			return tr("Every soak and SET loses this fight. Press END TURN again to confirm.")
		return tr("Every soak and SET loses this fight. Press END TURN again to take the loss.")
	if _lethal_confirm_sig == _end_sig():
		return tr("This END TURN loses the fight. Press END TURN again to confirm, or change the soak or SET.")
	return tr("This END TURN loses the fight. END TURN asks twice; change the soak or SET to survive.")


## True when every END TURN option now (each soak x SET, previewed through the session) loses the fight.
func every_end_loses() -> bool:
	if session == null or session.is_over():
		return false
	for o in session.end_options():
		if not _end_loses(session.preview(o)):
			return false
	return true


## Shows `text` in the readout (a key that did nothing says why; F5, PB-V2-005 B9).
func _say(text: String) -> void:
	_inspect_text = text
	refresh()


## Why UNDO / REWIND is greyed ("" when it is not).
func rewind_blocked_reason() -> String:
	if session == null:
		return ""
	if session.is_over():
		return tr("The fight is over.")
	if not session.can_rewind() or session.turn_actions().is_empty():
		return tr("Nothing to take back: you have played no card this turn.")
	return ""


## Undoes the last play this turn (Z).
func undo() -> void:
	if session != null and session.can_rewind() and not session.turn_actions().is_empty():
		session.undo()
		_after_rewind()
	elif session != null:
		_say(rewind_blocked_reason())


## Rewinds to the turn's draw (Shift+Z, Backspace); never past it.
func rewind() -> void:
	if session != null and session.can_rewind() and not session.turn_actions().is_empty():
		session.rewind()
		_after_rewind()
	elif session != null:
		_say(rewind_blocked_reason())


func _after_rewind() -> void:
	motion.complete_motion()
	armed = -1
	armed_actions = []
	focus = -1
	_inspect_text = ""
	_sanitize_end()
	refresh()
	acted.emit()


func _find_end(soak: PackedInt32Array, set_step: int) -> WavesAction:
	var want := soak.duplicate()
	want.sort()
	for o in session.end_options():
		if o.set_step == set_step and o.soak == want:
			return o
	return null


func _chosen_end() -> WavesAction:
	var a := _find_end(end_soak, end_set)
	return a if a != null else WavesAction.end()


func _sanitize_end() -> void:
	if session == null or session.is_over():
		return
	if _find_end(end_soak, end_set) == null:
		if _find_end(PackedInt32Array(), end_set) != null:
			end_soak = PackedInt32Array()
		else:
			end_soak = PackedInt32Array()
			end_set = -1


# ---- input ----------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _handle_key(event):
		get_viewport().set_input_as_handled()


## V1h B1: the fight keeps keyboard focus (WavesScene), and a focused Control's keys go through the GUI first: Tab moved the
## focus to the scene's other buttons and Enter / Space pressed them (the MENU button opened the pause menu). The fight now
## takes its own keys from the GUI stage too.
func _gui_input(event: InputEvent) -> void:
	if _handle_key(event):
		accept_event()


## One key press: true when the fight used it.
func _handle_key(event: InputEvent) -> bool:
	if session == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	var k: int = event.keycode
	var set_index := SET_KEYS.find(k)
	if event.shift_pressed and k >= KEY_1 and k < KEY_1 + session.state.tower.size():
		_toggle_soak(k - KEY_1)  # S7 (coordinator call): Shift+1..6 toggles soak on tower slice 1..6
	elif armed >= 0 and not event.shift_pressed and CHIP_KEYS.find(k) >= 0 and CHIP_KEYS.find(k) < armed_actions.size():
		click_chip(CHIP_KEYS.find(k))  # F5: the row's printed key plays that target
	elif set_index >= 0:
		key_set(set_index)  # S7: Q / W / E set next turn's step
	elif k >= KEY_1 and k <= KEY_9:
		press_slot(k - KEY_1)
	elif k == KEY_SPACE:
		end_turn()
	elif k == KEY_Z:
		if event.shift_pressed:
			rewind()
		else:
			undo()
	elif k == KEY_BACKSPACE:
		rewind()
	elif k == KEY_TAB:
		cycle_focus(-1 if event.shift_pressed else 1)
	elif k == KEY_ENTER or k == KEY_KP_ENTER:
		play_focused()
	elif k == KEY_ESCAPE and armed >= 0:
		disarm()  # V1d B9: Esc with nothing armed goes on up to the scene's pause menu
	else:
		return false
	return true


## Tab: the next target of the armed card, or the next unit to inspect when no card is armed.
func cycle_focus(dir: int) -> void:
	if armed >= 0:
		focus = posmod(focus + dir, armed_actions.size())
	else:
		var ids: Array[int] = []
		for p in WavesGeometry.board_units(session.state):
			ids.append(p[1].id)
		if WavesGeometry.adj_alive(session.state) and session.state.has_adjuster:
			ids.append(session.state.adjuster.id)
		if ids.is_empty():
			return
		_unit_focus = posmod(_unit_focus + dir, ids.size())
		_inspect_text = _unit_info(ids[_unit_focus])
	refresh()


## Enter: plays the target of the armed card that the readout shows: the chip under the mouse, else the highlighted one.
func play_focused() -> void:
	var at := _chip_hover if _chip_hover >= 0 and _chip_hover < armed_actions.size() else focus
	if armed >= 0 and at >= 0 and at < armed_actions.size():
		play(armed_actions[at])


## A click on target chip `i` plays it (V1f, GDD 9.2: hover previews, click plays; the keys are unchanged).
func click_chip(i: int) -> void:
	if i < 0 or i >= armed_actions.size():
		return
	focus = i
	play(armed_actions[i])


func _on_card_hovered(index: int) -> void:
	var slots := slot_kinds()
	_hover_card_text = ""
	if index < 0 or index >= slots.size() or slots[index] == &"" or session.is_over():
		_set_hover_action(null)
		return
	var acts := _plays_of(slots[index])
	if acts.size() > 1:
		_hover_card_text = _range_text(slots[index], acts)
	_set_hover_action(acts[0] if acts.size() == 1 else null)


## RF1 (RQ1 after_play 56-59 %): the hand card's face prints the run HP after playing it and then END TURN (the hover readout's
## number, over the card's targets): "END TURN: HP 24" or "END TURN: HP 24 .. 25". Kind -> line; cards with no legal play have none.
func _card_forecasts(slots: Array[StringName]) -> Dictionary:
	var out := {}
	if session == null or session.is_over():
		return out
	var hp: int = session.state.run_hp
	for kind in slots:
		if kind == &"" or out.has(kind):
			continue
		var acts := _plays_of(kind)
		if acts.is_empty():
			continue
		var lo := 1 << 30
		var hi := -(1 << 30)
		for a in acts:
			var left := hp_after(hp, int(end_after(a)["end"]["run_hp_lost"]))
			lo = mini(lo, left)
			hi = maxi(hi, left)
		out[kind] = tr("END TURN: HP %s") % ("%d" % lo if lo == hi else "%d .. %d" % [lo, hi])
	return out


func _plays_of(kind: StringName) -> Array[WavesAction]:
	var acts: Array[WavesAction] = []
	for a in session.legal_plays():
		if a.card == kind:
			acts.append(a)
	return acts


## S7 (coordinator call, GDD 9.5 keyboard path): Q / W / E pick SET value `index` of config set_steps (+0 / +1 / +2) for
## next turn's step; pressing the current one again, or the printed value, returns to printed.
func key_set(index: int) -> void:
	var vals := rules.config.set_steps
	if index < 0 or index >= vals.size():
		return
	var v := vals[index]
	var legal := WavesResolver.set_choices(session.state, rules).has(v)
	_on_set_picked(-1 if end_set == v or not legal else v)


func _on_set_picked(value: int) -> void:
	end_set = value
	_sanitize_end()
	refresh()


## V1k: the pointer is over a SET value (-1 = printed) or left the dial; the landing line previews it without choosing it.
func _on_set_hovered(value: int) -> void:
	_hover_set = value
	refresh()


## V1k: "SET +1: lands in 2 turns: s3 Burst, s5 Gun" (at most LANDING_SHOWN landings, then "and n more"); the sectors are the
## ones on the board. `sv` is the SET value shown (-1 = printed).
func _landing_line(lands: Array[Dictionary], sv: int) -> String:
	var head := tr("printed") if sv < 0 else "%s %+d" % [tr("SET"), sv]
	if lands.is_empty():
		return "%s: %s" % [head, tr("nothing lands in 2 turns")]
	var parts := PackedStringArray()
	for i in mini(lands.size(), LANDING_SHOWN):
		parts.append("s%d %s" % [int(lands[i]["sector"]) + 1, WavesHand.slice_name(StringName(lands[i]["slice"]))])
	var line := "%s: %s: %s" % [head, tr("lands in 2 turns"), ", ".join(parts)]
	if lands.size() > LANDING_SHOWN:
		line += ", " + tr("and %d more") % (lands.size() - LANDING_SHOWN)
	return line


func _on_spinner_hovered(hit: Dictionary) -> void:
	_hover_hit = hit
	var a := _action_for_hit(hit)
	if a != null:
		_set_hover_action(a)
	else:
		_set_hover_action(null)


func _on_spinner_clicked(hit: Dictionary) -> void:
	if session == null or session.is_over():
		return
	var a := _action_for_hit(hit)
	if a != null:
		play(a)
		return
	if hit["kind"] == WavesSpinner.KIND_SLICE and armed < 0:
		_toggle_soak(int(hit["id"]))


func _on_spinner_inspected(hit: Dictionary) -> void:
	if hit["kind"] == WavesSpinner.KIND_UNIT:
		_inspect_text = _unit_info(int(hit["id"]))
	elif hit["kind"] == WavesSpinner.KIND_SLICE:
		_inspect_text = _slice_info(int(hit["id"]))
	else:
		_inspect_text = ""
	refresh()


func _toggle_soak(slice_index: int) -> void:
	var next := PackedInt32Array()
	var found := false
	for s in end_soak:
		if s == slice_index:
			found = true
		else:
			next.append(s)
	if not found:
		next.append(slice_index)
	if _find_end(next, end_set) != null:
		end_soak = next
	elif _find_end(PackedInt32Array([slice_index]), end_set) != null and not found:
		end_soak = PackedInt32Array([slice_index])
	else:
		end_soak = PackedInt32Array()
	refresh()


## The armed card's action a spinner hit stands for (null when none).
func _action_for_hit(hit: Dictionary) -> WavesAction:
	if armed < 0:
		return null
	return _action_in(armed_actions, hit)


## The play of `acts` that the wheel hit `hit` aims at (null when none).
func _action_in(acts: Array[WavesAction], hit: Dictionary) -> WavesAction:
	for a in acts:
		var d := rules.card(a.card)
		match d.effect:
			WavesCardData.Effect.STRIKE, WavesCardData.Effect.TRIGGER, WavesCardData.Effect.PULL, \
					WavesCardData.Effect.SHOVE:
				if hit["kind"] == WavesSpinner.KIND_UNIT and int(hit["id"]) == a.target:
					return a
			WavesCardData.Effect.TWIST:
				if int(hit["ring"]) == a.target:
					return a
			WavesCardData.Effect.SCORCH:
				if int(hit["ring"]) >= 0 and int(hit["sector"]) == a.target:
					return a
			WavesCardData.Effect.BRACE:
				if hit["kind"] == WavesSpinner.KIND_SLICE and int(hit["id"]) == a.target:
					return a
	return null


func _set_hover_action(a: WavesAction) -> void:
	_hover_action = a
	refresh()


# ---- view refresh ---------------------------------------------------------------------------------------------------

## V1h B6: the run settled the fight (HP after the star MEND): the HUD shows the run's number, as the bar and the map do.
func settle_hp(run_hp: int) -> void:
	settled_hp = run_hp
	refresh()


## Redraws every view from the session (and the current preview).
func refresh() -> void:
	if session == null or spinner == null:
		return
	var s := session.state
	var shown := s
	var fates := session.unit_fates()
	spinner.clear_overlays()
	var info := _inspect_text
	var ghost := PackedInt32Array()
	var pa: WavesAction = _hover_action
	# MO1: while a motion replays a play or END TURN, the board shows that, not a preview.
	var moving := motion != null and motion.playing()
	if moving:
		pa = null
	if pa == null and armed >= 0 and focus >= 0 and focus < armed_actions.size():
		pa = armed_actions[focus]
	# V1h B4: with nothing else to read, the readout shows the END TURN the player has set up (a SET value, a soak): a SET
	# changes next turn's landings, so it never moved the card readouts' "END TURN now" line (PB-V2-002 B4).
	if pa == null and not moving and (end_set >= 0 or not end_soak.is_empty()) and _inspect_text == "" and _hover_card_text == "" 			and _hover_hit.get("kind", &"none") != WavesSpinner.KIND_UNIT:
		pa = _chosen_end()
	if pa != null and not session.is_over():
		var pv := session.preview(pa)
		if pa.is_end():
			var land: Array[Dictionary] = []
			for e in pv["events"]:
				if e["type"] == "land":
					land.append(e)
			spinner.landing_events = land
			info = _end_text(pa, pv)
			ghost = PackedInt32Array(WavesForecast.broken_slices(s, pv["state"]))
		else:
			shown = pv["state"]
			fates = WavesForecast.unit_fates(shown, rules)
			spinner.preview_mode = true
			var d := rules.card(pa.card)
			if d.effect == WavesCardData.Effect.TRIGGER:
				var f := WavesResolver.find_unit(s, pa.target, rules)
				if not f.is_empty():
					spinner.trigger_events = pv["events"]
					spinner.trigger_source = {"ring": f[0], "sector": f[1].sector}
			var chain := end_after(pa)
			info = _play_text(pa, pv, chain)
			ghost = PackedInt32Array(chain["broken"])
	elif _inspect_text == "" and _hover_card_text != "":
		info = _hover_card_text
	elif _inspect_text == "" and _hover_hit.get("kind", &"none") == WavesSpinner.KIND_UNIT:
		info = _unit_info(int(_hover_hit["id"]))
	spinner.ghost_slices = ghost
	spinner.show_state(shown, fates, s)
	spinner.soak = end_soak
	spinner.targets = _target_specs()
	spinner.focus_target = focus
	landing_text = ""
	if not session.is_over() and not s.done:
		var sv := _hover_set if _hover_set != WavesStepStrip.NO_HOVER else end_set
		var lands := WavesForecast.set_landings(s, rules, end_soak, sv)
		spinner.set_landing_events = lands
		landing_text = _landing_line(lands, sv)
	var strip_s := motion.strip_state() if moving else null
	if strip_s != null:
		step_strip.show_state(strip_s, -1, "")
		lineup_strip.show_state(strip_s)
	else:
		step_strip.show_state(s, end_set, landing_text)
		lineup_strip.show_state(s)
	var playable := {}
	for a in session.legal_plays():
		playable[a.card] = true
	var slots := slot_kinds()
	var forecasts := _card_forecasts(slots)
	var fc_keys := PackedStringArray()
	for k in forecasts:
		fc_keys.append("%s=%s" % [k, forecasts[k]])
	var sig := "%s|%s|%d|%s" % [",".join(PackedStringArray(slots)), ",".join(PackedStringArray(playable.keys())), armed, ",".join(fc_keys)]
	if sig != _hand_sig:
		_hand_sig = sig
		hand.show_hand(slots, playable, armed, forecasts)
	_rebuild_targets()
	_rebuild_end_list()
	var listing := armed >= 0 and not armed_actions.is_empty() and not session.is_over()
	_targets_scroll.visible = listing
	_end_scroll.visible = not listing
	var lethal := lethal_banner_text()
	_lethal_label.text = lethal
	_lethal_label.visible = lethal != ""
	_undo_btn.disabled = not session.can_rewind() or session.turn_actions().is_empty()
	_rewind_btn.disabled = _undo_btn.disabled
	_end_btn.disabled = session.is_over()
	# F3 (PB-V2-004 C5): a greyed UNDO / REWIND says why.
	var why := rewind_blocked_reason()
	_undo_btn.tooltip_text = why
	_rewind_btn.tooltip_text = why
	# F3 (PB-V2-004 C4): the first END TURN on a losing turn asks; the button itself says it is waiting for the second press.
	var asking := lethal != "" and _lethal_confirm_sig == _end_sig()
	_end_btn.text = tr("CONFIRM: LOSE THE FIGHT [Space]") if asking else tr("END TURN [Space]") + "\n" + _end_btn_hp()
	_end_btn.add_theme_color_override("font_color", look.bad if asking else look.text)
	_end_btn.add_theme_color_override("font_hover_color", look.bad if asking else look.text)
	if session.is_over():
		info = "%s\n%s" % [tr("WON") if session.status() == WavesResolver.Status.WIN else tr("LOST"), info]
		# F3 (PB-V2-004 B8): the fight ended at one HP and the run settles at another (the star MEND): say so, so the bar's number
		# and the fight's last turn agree.
		if settled_hp >= 0 and settled_hp != session.state.run_hp:
			info += "
" + tr("Run HP %d -> %d after the fight's rewards.") % [maxi(session.state.run_hp, 0), settled_hp]
	info_text = info
	hud.show_session(session, info, settled_hp)
	if session.is_over() and not _over_sent:
		_over_sent = true
		fight_over.emit(session.status() == WavesResolver.Status.WIN, session.stars())


func _target_specs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a in armed_actions:
		var d := rules.card(a.card)
		match d.effect:
			WavesCardData.Effect.STRIKE, WavesCardData.Effect.TRIGGER, WavesCardData.Effect.PULL, \
					WavesCardData.Effect.SHOVE:
				out.append({"kind": WavesSpinner.KIND_UNIT, "id": a.target, "ring": -1})
			WavesCardData.Effect.TWIST:
				out.append({"kind": &"ring", "id": a.target, "ring": a.target})
			WavesCardData.Effect.SCORCH:
				out.append({"kind": WavesSpinner.KIND_CELL, "id": a.target, "ring": -1})
			WavesCardData.Effect.BRACE:
				out.append({"kind": WavesSpinner.KIND_SLICE, "id": a.target, "ring": -1})
			_:
				out.append({"kind": &"none", "id": -1, "ring": -1})
	return out


## The target chips of the armed card. Rebuilt only when the armed targets change (a rebuild under the mouse lost the
## click, R9 B4); the highlight is updated in place.
func _rebuild_targets() -> void:
	var names := chip_names()
	var sig := "%d|%s" % [armed, "|".join(names)]
	if sig != _targets_sig:
		_targets_sig = sig
		_chip_hover = -1
		for c in _targets_box.get_children():
			_targets_box.remove_child(c)
			c.queue_free()
		for i in armed_actions.size():
			var a := armed_actions[i]
			var b := Button.new()
			b.text = "%s  %s" % [chip_key_label(i), names[i]] # F5 (B8): the printed key works (the numbers are the cards')
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(func() -> void: click_chip(i))
			b.mouse_entered.connect(func() -> void:
				_chip_hover = i
				_set_hover_action(a))
			b.mouse_exited.connect(func() -> void:
				_chip_hover = -1
				_set_hover_action(null))
			_targets_box.add_child(b)
	for i in _targets_box.get_child_count():
		(_targets_box.get_child(i) as Button).set_pressed_no_signal(i == focus)


## Row `i`'s key as printed on it: "[A]" (rows past the ninth have none).
static func chip_key_label(i: int) -> String:
	return "[%s]" % OS.get_keycode_string(CHIP_KEYS[i]) if i < CHIP_KEYS.size() else ""


## The armed card's target chips, named by position and kind and never by raw id; twins are told apart (R9 B2).
func chip_names() -> Array[String]:
	var out: Array[String] = []
	for a in armed_actions:
		out.append(describe(a))
	for i in out.size():
		var twins: Array[int] = []
		for j in out.size():
			if out[j] == out[i]:
				twins.append(j)
		if twins.size() > 1:
			out[i] = "%s (#%d)" % [out[i], twins.find(i) + 1]
	return out


func _rebuild_end_list() -> void:
	var s := session.state
	var sig := "%s|%s|%d|%s" % [s.state_hash(), ",".join(PackedStringArray(Array(end_soak))), end_set, str(session.is_over())]
	if sig == _list_sig:
		return
	_list_sig = sig
	for c in _end_list.get_children():
		_end_list.remove_child(c)
		c.queue_free()
	if session.is_over():
		return
	var cur := _chosen_end()
	var n := 0
	for e in session.end_previews():
		if n >= LIST_CAP:
			break
		n += 1
		var a: WavesAction = e["action"]
		var pv: Dictionary = e["preview"]
		var b := Button.new()
		var mark := "> " if a.equals(cur) else "   "
		b.text = mark + _end_label(a, pv)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD
		b.custom_minimum_size = Vector2(END_SLOT.size.x - 16.0, 0)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", look.font_small + 1)
		b.pressed.connect(func() -> void:
			end_soak = a.soak.duplicate()
			end_set = a.set_step
			refresh())
		b.mouse_entered.connect(func() -> void: _set_hover_action(a))
		b.mouse_exited.connect(func() -> void: _set_hover_action(null))
		_end_list.add_child(b)


# ---- text -----------------------------------------------------------------------------------------------------------

## A one-line name of an action, "Card: target" by position and kind, never a raw id (R9 B2): "Strike: Payload, sector
## 5", "Brace: slice 2 BURST", "Twist: ring +2, +1".
func describe(a: WavesAction) -> String:
	var d := rules.card(a.card)
	var title := tr(String(a.card).capitalize())
	match d.effect:
		WavesCardData.Effect.TURN:
			return "%s %+d" % [title, a.target]
		WavesCardData.Effect.TWIST:
			return "%s: %s +%d, %+d" % [title, tr("ring"), a.target, a.direction]
		WavesCardData.Effect.SCORCH:
			return "%s: %s %d" % [title, tr("sector"), a.target + 1]
		WavesCardData.Effect.BRACE:
			return "%s: %s" % [title, slice_name(a.target)]
		WavesCardData.Effect.SHOVE:
			return "%s: %s, %+d" % [title, _unit_name(a.target), a.direction]
	return "%s: %s" % [title, _unit_name(a.target)]


## "slice 2 BURST": the tower slice `i` by position and kind.
func slice_name(i: int) -> String:
	return "%s %d %s" % [tr("slice"), i + 1, String(session.state.tower[i].kind).to_upper()]


## "Payload, sector 5": a board unit by kind and position.
func _unit_name(uid: int) -> String:
	var f := WavesResolver.find_unit(session.state, uid, rules)
	if f.is_empty():
		return "?"
	var u: WavesUnitState = f[1]
	return "%s, %s %d" % [WavesHand.card_name(u.kind), tr("sector"), u.sector + 1]


func _end_label(a: WavesAction, pv: Dictionary) -> String:
	return "%s\n%s" % [_end_head(a, pv), _price_line(a)]


func _end_head(a: WavesAction, pv: Dictionary) -> String:
	var soak_txt := tr("no soak")
	if not a.soak.is_empty():
		var names := PackedStringArray()
		for i in a.soak:
			names.append(WavesHand.slice_name(session.state.tower[i].kind))
		soak_txt = tr("soak") + " " + ",".join(names)
	var set_txt := tr("printed") if a.set_step < 0 else "%s %+d" % [tr("SET"), a.set_step]
	return "%s | %s | %s  %s %d  %s %d  %s %s" % [soak_txt, set_txt, hp_step(session.state.run_hp, int(pv["run_hp_lost"])), tr("dealt"),
		pv["dealt"], tr("kills"), pv["kills"], tr("slices"), lost_text(pv["slice_pips_lost"])]


## V1f: a loss as a signed number ("-3"; "+1" when it is a gain; "0"), never the double minus of "-%d" on a negative.
static func lost_text(n: int) -> String:
	return "0" if n == 0 else "%+d" % -n


## F4 (PB-V2-005 B1): the run HP left after losing `lost` from `hp`, never below 0 (the HUD never shows less either).
static func hp_after(hp: int, lost: int) -> int:
	return maxi(0, hp - lost)


## F4 (PB-V2-005 B1): one turn's HP in the HUD's own numbers: "HP 11 -> 10 (-1)"; the loss is capped at the HP there was, so
## an overkill reads "HP 1 -> 0 (-1)", never "-13".
static func hp_step(hp: int, lost: int) -> String:
	var after := hp_after(hp, lost)
	var line := "%s %d -> %d" % [TranslationServer.translate("HP"), hp, after]
	return line if after == hp else "%s (%s)" % [line, lost_text(hp - after)]


## F3 (PB-V2-004 B1): the run HP an END TURN leads to, in the numbers the HUD shows: "run HP 30 -> 26 -> 23" from `start`
## through each turn's loss in `losses`.
static func hp_path(start: int, losses: Array) -> String:
	var parts := PackedStringArray([str(start)])
	var hp := start
	for l in losses:
		hp -= int(l)
		parts.append(str(hp))
	return "%s %s" % [TranslationServer.translate("run HP"), " -> ".join(parts)]


## R9 change 1 / F4: one turn out. "next turn: HP 11 -> 10 (-1), breaks slice 2 BURST" from WavesForecast.next_price; the
## row's first line ends on the HP this END TURN leaves, so the two lines read as one path with no second "current" HP.
func _price_line(a: WavesAction) -> String:
	var p := WavesForecast.next_price(session.state, rules, a)
	if p["over"]:
		return "   %s" % tr("ends the fight")
	var here := hp_after(session.state.run_hp, int(p["this_hp"]))
	var line := "   %s: %s" % [tr("next turn"), hp_step(here, int(p["next_hp"]))]
	if not p["broken"].is_empty():
		var names := PackedStringArray()
		for i in p["broken"]:
			names.append(slice_name(i))
		line += ", %s %s" % [tr("breaks"), ", ".join(names)]
	return line


## The END TURN result after playing `a` with the current soak / SET choice (WavesForecast.end_after_play): what the
## hover / armed readout shows next to the play's own effect.
func end_after(a: WavesAction) -> Dictionary:
	return WavesForecast.end_after_play(session.state, rules, a, end_soak, end_set)


## The hover line of a card with several targets: the END TURN HP over its targets.
func _range_text(kind: StringName, acts: Array[WavesAction]) -> String:
	var lo := 1 << 30
	var hi := -(1 << 30)
	var hp: int = session.state.run_hp
	for a in acts:
		var left := hp_after(hp, int(end_after(a)["end"]["run_hp_lost"]))
		lo = mini(lo, left)
		hi = maxi(hi, left)
	var span := "%d" % lo if lo == hi else "%d .. %d" % [lo, hi]
	return "%s
%s
%s %s" % [WavesHand.card_name(kind), tr("Pick a target (%d).") % acts.size(), tr("END TURN after this: HP"), span]


func _end_text(a: WavesAction, pv: Dictionary) -> String:
	var status := ""
	match int(pv["status"]):
		WavesResolver.Status.WIN:
			status = "\n" + tr("This END TURN wins the fight.")
		WavesResolver.Status.LOSE:
			status = "\n" + tr("This END TURN loses the fight.")
	return "%s\n%s%s" % [tr("END TURN preview"), _end_label(a, pv), status]


## The readout of a card play (R9 B3): its own effect, then the END TURN result after it (HP, slices, kills; against
## the END TURN now), then the slices that END TURN would break (also ghosted on the wheel).
func _play_text(a: WavesAction, pv: Dictionary, chain: Dictionary) -> String:
	var refund := "  " + tr("kill refund +1 RAM") if pv["refund"] else ""
	var e: Dictionary = chain["end"]
	var n: Dictionary = chain["now"]
	var hp: int = session.state.run_hp
	var own_lost := int(pv["run_hp_lost"])
	# F4 (PB-V2-005 B1): every HP is a number the HUD shows. The play's own cost (when it has one), then this END TURN's HP
	# path from where the play leaves the fight, then the turn after; "END TURN without it" only when the play changes it.
	var cost := "   %s %s" % [tr("this play"), hp_step(hp, own_lost)] if own_lost != 0 else ""
	var here := hp_after(hp, own_lost)
	var line := "%s
%s %d%s   %s %d%s
%s %s  %s %s  %s %d  %s %d" % [describe(a), tr("RAM left"), pv["ram"], cost,
		tr("dealt"), pv["dealt"], refund, tr("END TURN after this:"), hp_step(here, int(e["run_hp_lost"])), tr("slices"),
		lost_text(e["slice_pips_lost"]), tr("dealt"), e["dealt"], tr("kills"), e["kills"]]
	if hp_after(here, int(e["run_hp_lost"])) != hp_after(hp, int(n["run_hp_lost"])):
		line += "
%s %s" % [tr("END TURN without it:"), hp_step(hp, int(n["run_hp_lost"]))]
	# V1h B4: and the turn after it (next_price): what a SET or a Pull changes, when this turn's HP does not move.
	var np := WavesForecast.next_price(pv["state"], rules, chain["end_action"])
	if not np["over"]:
		line += "
%s: %s" % [tr("next turn"), hp_step(hp_after(here, int(e["run_hp_lost"])), int(np["next_hp"]))]
	if not chain["broken"].is_empty():
		var names := PackedStringArray()
		for i in chain["broken"]:
			names.append(slice_name(i))
		line += "
%s %s" % [tr("Breaks:"), ", ".join(names)]
	return line


func _unit_info(uid: int) -> String:
	var f := WavesResolver.find_unit(session.state, uid, rules)
	if f.is_empty():
		return ""
	var u: WavesUnitState = f[1]
	var fates := session.unit_fates()
	# V1j (R11 S2): the unit by name and by the lineup strip's code ("Payload (PAY)"), not the raw id.
	var line := "%s (%s)  w%d  %s %d/%d" % [WavesHand.card_name(u.kind), String(u.kind).left(3).to_upper(), u.width, tr("HP"), u.hp, u.max_hp]
	if u.barrier_max > 0:
		line += "  %s %d/%d" % [tr("barrier"), u.barrier, u.barrier_max]
	if uid != session.state.adjuster.id:
		line += "  %s %d  %s +%d" % [tr("hit"), WavesDamage.unit_hit(u, rules), tr("growth"), u.growth]
	else:
		line += "  %s %d" % [tr("lash"), WavesDamage.hit_value(session.state, u, rules)]
	if WavesGeometry.warded(session.state, u, rules):
		line += "  " + tr("warded")
	return line + "\n" + WavesSpinner.fate_text(fates.get(uid, {}))


func _slice_info(i: int) -> String:
	var sl := session.state.tower[i]
	var line := "%s  %s %d/%d  [%s]" % [String(sl.kind), tr("HP"), sl.hp, sl.max_hp, tr("Shift+%d: soak") % (i + 1)]
	if sl.glitched:
		line += "  " + tr("glitched")
	return line
