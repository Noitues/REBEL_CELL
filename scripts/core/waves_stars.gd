class_name WavesStars
extends RefCounted
## A fight's stars (GDD 2.11): the win is its own star; each fight draws challenges from the four (at most N slices
## broken, take at most N pips, N+ Trigger hits on units, N+ damage to the Adjuster or kill it; the last in Adjuster
## fights only), each worth +1 star and naming its reward type. Numbers and ids from WavesConfigData (Stars group);
## draws from a passed-in stream. Pure static functions.

## A challenge's live state.
enum Progress { OPEN, MET, FAILED }

## Challenge ids (the WavesState.challenges values; WavesConfigData.star_challenges lists them in display order).
const BROKEN_SLICES := &"broken_slices"
const TRIGGER_HITS := &"trigger_hits"
const ADJUSTER := &"adjuster"
const CLEAN := &"clean"


## Draws the fight's challenges from `stream` into state.challenges (config order) and returns the reward type each
## names, in the same order. Called right after WavesResolver.create_fight, on the same stream. The Adjuster challenge
## is eligible only in a fight with the Adjuster.
static func draw(state: WavesState, rules: WavesRules, stream: RandomNumberGenerator) -> Array[StringName]:
	var cfg := rules.config
	var pool: Array[StringName] = []
	for c in cfg.star_challenges:
		if c != cfg.star_adjuster_challenge or state.has_adjuster:
			pool.append(c)
	var picked := {}
	for _i in mini(cfg.star_draws, pool.size()):
		var left: Array[StringName] = []
		for c in pool:
			if not picked.has(c):
				left.append(c)
		picked[left[stream.randi_range(0, left.size() - 1)]] = true
	state.challenges = []
	for c in cfg.star_challenges:
		if picked.has(c):
			state.challenges.append(c)
	var rewards: Array[StringName] = []
	for _c in state.challenges:
		rewards.append(reward_type(rules, stream))
	return rewards


## One reward type drawn by WavesConfigData.star_reward_weights.
static func reward_type(rules: WavesRules, stream: RandomNumberGenerator) -> StringName:
	var w := rules.config.star_reward_weights
	var total := 0
	for x in w:
		total += x
	var r := stream.randi_range(0, total - 1)
	for i in w.size():
		if r < w[i]:
			return rules.config.star_reward_types[i]
		r -= w[i]
	return rules.config.star_reward_types[-1]


## The live state of challenge `id`; `final` reads it as if the fight were over now.
static func progress(state: WavesState, rules: WavesRules, id: StringName, final: bool = false) -> Progress:
	var cfg := rules.config
	var st := WavesResolver.status(state)
	var over := final or st != WavesResolver.Status.ONGOING
	var won := st == WavesResolver.Status.WIN
	match id:
		BROKEN_SLICES:
			if broken_slices(state) > cfg.star_max_broken:
				return Progress.FAILED
			return _at_end(over, won)
		CLEAN:
			if state.run_hp_start - state.run_hp > cfg.star_max_pips_lost:
				return Progress.FAILED
			return _at_end(over, won)
		TRIGGER_HITS:
			return _reached(state.trigger_hits >= cfg.star_trigger_hits, over, won)
		ADJUSTER:
			if WavesGeometry.adj_down(state):
				return Progress.MET
			var dmg := state.adjuster.max_hp - state.adjuster.hp
			return _reached(state.has_adjuster and dmg >= cfg.star_adjuster_damage, over, won)
	return Progress.FAILED


## Stars earned: 0 unless the fight is won; then 1 (the win) + each drawn challenge met.
static func stars(state: WavesState, rules: WavesRules) -> int:
	if WavesResolver.status(state) != WavesResolver.Status.WIN:
		return 0
	var n := 1
	for c in state.challenges:
		if progress(state, rules, c, true) == Progress.MET:
			n += 1
	return n


## Tower slices at 0 HP.
static func broken_slices(state: WavesState) -> int:
	var n := 0
	for sl in state.tower:
		if sl.hp <= 0:
			n += 1
	return n


## A "keep it under" challenge not yet failed: met on a win, failed on a loss, open while the fight runs.
static func _at_end(over: bool, won: bool) -> Progress:
	if not over:
		return Progress.OPEN
	return Progress.MET if won else Progress.FAILED


## A "reach it" challenge: met once reached (kept on a win), failed on a loss or at the end unreached.
static func _reached(reached: bool, over: bool, won: bool) -> Progress:
	if reached:
		return Progress.MET if (won or not over) else Progress.FAILED
	return Progress.FAILED if over else Progress.OPEN
