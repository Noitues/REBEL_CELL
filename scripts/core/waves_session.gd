class_name WavesSession
extends RefCounted
## One Shifting Waves fight as the player plays it (GDD 2.2, 2.9, 2.11): the state, the turn's draw checkpoint, the
## legal actions (card plays, END TURN options of soak x SET), previews, rewind within the turn, win / loss and stars.
## The draw at each turn start is the only random event and the rewind checkpoint: rewind and undo restore it and
## replay the turn's plays, never crossing it. The `combat` stream is passed in and only read at fight start (the
## lineup, the schedules, the challenges) and at each draw; its state is the caller's (RngService) to save.
## RefCounted, no Node use (rule 1).

var rules: WavesRules
## The live fight.
var state: WavesState
## The state right after this turn's draw (the rewind point).
var checkpoint: WavesState
## The reward type each drawn challenge names (parallel to state.challenges).
var rewards: Array[StringName] = []
## The whole fight so far, for a seeded replay: per turn {turn, draws: [card id in draw order], actions: [action dict]}.
var record: Array[Dictionary] = []
## The log of the last action (a play's Trigger log or the END TURN log).
var last_events: Array[Dictionary] = []
var _turn_actions: Array[WavesAction] = []
var _stream: RandomNumberGenerator


## A new fight at `node` with `run_hp` coming in: the lineup and schedules (WavesResolver.create_fight), the
## challenges and their rewards (WavesStars.draw), then turn 1's draw, all from `stream`, in that order.
static func start(p_rules: WavesRules, node: StringName, has_adjuster: bool, run_hp: int,
		stream: RandomNumberGenerator, bugs: int = 0, mods: Dictionary = {}) -> WavesSession:
	var s := WavesSession.new()
	s.rules = p_rules
	s._stream = stream
	s.state = WavesResolver.create_fight(p_rules, node, has_adjuster, run_hp, stream, bugs, mods)
	s.rewards = WavesStars.draw(s.state, p_rules, stream)
	s._draw()
	return s


## Replays a fight from its `p_record` (see `record`): the fight is created from `stream` as in start(), then each
## turn draws the recorded cards (no RNG) and repeats the recorded actions. A seeded replay ends in the same state.
static func replay(p_rules: WavesRules, node: StringName, has_adjuster: bool, run_hp: int,
		stream: RandomNumberGenerator, p_record: Array[Dictionary], bugs: int = 0, mods: Dictionary = {}) -> WavesSession:
	var s := WavesSession.new()
	s.rules = p_rules
	s._stream = stream
	s.state = WavesResolver.create_fight(p_rules, node, has_adjuster, run_hp, stream, bugs, mods)
	s.rewards = WavesStars.draw(s.state, p_rules, stream)
	for t in p_record:
		var draws: Array[StringName] = []
		for c in t["draws"]:
			draws.append(StringName(c))
		WavesResolver.begin_turn_with_draws(s.state, p_rules, draws)
		s._checkpoint_after_draw(draws)
		for ad in t["actions"]:
			if not s._take(WavesAction.from_dict(ad)):
				push_warning("WavesSession.replay: a recorded action is not legal")
				return s
	return s


## The fight's status (WavesResolver.Status).
func status() -> WavesResolver.Status:
	return WavesResolver.status(state)


## True once the fight is won or lost.
func is_over() -> bool:
	return status() != WavesResolver.Status.ONGOING


## The legal card plays now (WavesResolver.legal_plays).
func legal_plays() -> Array[WavesAction]:
	return WavesResolver.legal_plays(state, rules)


## The END TURN options now (soak x SET, WavesResolver.end_options order); empty once the fight is over.
func end_options() -> Array[WavesAction]:
	var out: Array[WavesAction] = []
	if is_over() or state.done:
		return out
	for o in WavesResolver.end_options(state, rules):
		out.append(WavesAction.end(o["soak"], int(o["set"])))
	return out


## Every legal action now: the card plays, then the END TURN options.
func legal_actions() -> Array[WavesAction]:
	var out := legal_plays()
	out.append_array(end_options())
	return out


## True when `action` is legal now.
func is_legal(action: WavesAction) -> bool:
	if action == null:
		return false
	if not action.is_end():
		return WavesResolver.is_legal(state, rules, action)
	for o in end_options():
		if o.equals(action):
			return true
	return false


## Takes `action` (a card play or END TURN). False, and no change, when it is not legal. END TURN resolves, then the
## next turn's draw starts the next turn (a new checkpoint) unless the fight is over.
func act(action: WavesAction) -> bool:
	if not _take(action):
		return false
	if action.is_end() and not is_over():
		_draw()
	return true


## act() without the next turn's draw.
func _take(action: WavesAction) -> bool:
	if not is_legal(action):
		return false
	if action.is_end():
		last_events = WavesResolver.end_turn(state, rules, action.soak, action.set_step)
	else:
		last_events = WavesResolver.apply(state, rules, action)
	_turn_actions.append(action)
	record[-1]["actions"].append(action.to_dict())
	return true


## The exact preview of `action` from the live state (WavesForecast.preview); the live state is not changed.
func preview(action: WavesAction) -> Dictionary:
	return WavesForecast.preview(state, rules, action)


## Every END TURN option with its preview (WavesForecast.end_previews).
func end_previews() -> Array[Dictionary]:
	return WavesForecast.end_previews(state, rules)


## Each board unit's print (WavesForecast.unit_fates).
func unit_fates() -> Dictionary:
	return WavesForecast.unit_fates(state, rules)


## True when the turn has plays to rewind (never once the fight is over).
func can_rewind() -> bool:
	return not is_over() and not _turn_actions.is_empty()


## Back to this turn's draw (GDD 2.9). False when there is nothing to rewind.
func rewind() -> bool:
	if not can_rewind():
		return false
	_restore(0)
	return true


## Takes back the last play of this turn. False when there is nothing to take back.
func undo() -> bool:
	if not can_rewind():
		return false
	_restore(_turn_actions.size() - 1)
	return true


## The plays taken since this turn's draw.
func turn_actions() -> Array[WavesAction]:
	return _turn_actions.duplicate()


## The drawn challenges now: [{id, reward, progress: WavesStars.Progress}], in state.challenges order.
func challenges() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in state.challenges.size():
		var c := state.challenges[i]
		out.append({"id": c, "reward": rewards[i], "progress": WavesStars.progress(state, rules, c)})
	return out


## Stars earned (WavesStars.stars): 0 unless won.
func stars() -> int:
	return WavesStars.stars(state, rules)


## The saved session: the checkpoint state, this turn's actions, the rewards and the record. Reloading replays the
## actions on the checkpoint, so a reload never redraws the turn.
func to_dict() -> Dictionary:
	var acts: Array = []
	for a in _turn_actions:
		acts.append(a.to_dict())
	var names: Array = []
	for r in rewards:
		names.append(String(r))
	return {"checkpoint": checkpoint.to_dict(), "actions": acts, "rewards": names, "record": record.duplicate(true)}


## Reads a saved session; later draws come from `stream` (restored by the caller to its saved state).
static func from_dict(d: Dictionary, p_rules: WavesRules, stream: RandomNumberGenerator) -> WavesSession:
	var s := WavesSession.new()
	s.rules = p_rules
	s._stream = stream
	for r in d["rewards"]:
		s.rewards.append(StringName(r))
	for t in d["record"]:
		var acts: Array = []
		for ad in t["actions"]:
			acts.append(ad)
		var draws: Array = []
		for c in t["draws"]:
			draws.append(String(c))
		s.record.append({"turn": int(t["turn"]), "draws": draws, "actions": acts})
	s.checkpoint = WavesState.from_dict(d["checkpoint"])
	s.state = s.checkpoint.duplicate_state()
	for ad in d["actions"]:
		var a := WavesAction.from_dict(ad)
		s.last_events = WavesResolver.end_turn(s.state, p_rules, a.soak, a.set_step) if a.is_end() \
			else WavesResolver.apply(s.state, p_rules, a)
		s._turn_actions.append(a)
	return s


## A planning copy (bots, planners): the live state, this turn's checkpoint and plays, and `p_stream` for any later
## draw. The record is not copied (the copy's own plays are not a fight's record). The original is never changed.
func fork(p_stream: RandomNumberGenerator = null) -> WavesSession:
	var s := WavesSession.new()
	s.rules = rules
	s._stream = p_stream if p_stream != null else _stream
	s.state = state.duplicate_state()
	s.checkpoint = checkpoint
	s.rewards = rewards
	s.record = [{"turn": state.turn, "draws": [], "actions": []}]
	return s


## For planners: takes `action` without the legality check or the next draw. `action` must come from this very state's
## legal_actions() (END TURN included); the fight is not drawn on, so the copy rests at the end of the turn.
func apply_planned(action: WavesAction) -> void:
	if action.is_end():
		last_events = WavesResolver.end_turn(state, rules, action.soak, action.set_step)
	else:
		last_events = WavesResolver.apply(state, rules, action)


## For planners: the next turn's draw for a session rested by apply_planned(END TURN), from `p_stream`. False when the
## fight is over or the turn has not been ended.
func draw_next(p_stream: RandomNumberGenerator) -> bool:
	if is_over() or not state.done:
		return false
	_stream = p_stream
	_draw()
	return true


## The landings of the next END TURN if nothing more is played (WavesForecast.next_landings), from this state.
func next_landings() -> Array[Dictionary]:
	return WavesForecast.next_landings(state, rules)


## The turn's draw from the stream, then a new checkpoint.
func _draw() -> void:
	var drawn := WavesResolver.begin_turn_drawn(state, rules, _stream)
	_checkpoint_after_draw(drawn)


func _checkpoint_after_draw(drawn: Array[StringName]) -> void:
	checkpoint = state.duplicate_state()
	_turn_actions.clear()
	var names: Array = []
	for c in drawn:
		names.append(String(c))
	record.append({"turn": state.turn, "draws": names, "actions": []})


## Restores the checkpoint and replays the first `keep` actions of this turn.
func _restore(keep: int) -> void:
	var kept := _turn_actions.slice(0, keep)
	state = checkpoint.duplicate_state()
	_turn_actions.clear()
	record[-1]["actions"] = []
	last_events = []
	for a in kept:
		last_events = WavesResolver.apply(state, rules, a)
		_turn_actions.append(a)
		record[-1]["actions"].append(a.to_dict())
