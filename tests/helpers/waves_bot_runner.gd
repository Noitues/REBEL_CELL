class_name WavesBotRunner
extends RefCounted
## Test and tool helper: plays seeded Waves fights with a bot (one session, bot and pair of streams per fight). The bot
## search is slow (about 4 s per greedy fight), and worker threads do not speed it up (object creation serializes),
## so large samples are split across processes by seed range (tools/waves_bot_measure.gd).

var rules: WavesRules
var policy: WavesBot.Policy
var node: StringName
## The Adjuster is in every `adjuster_every`-th fight (seed % adjuster_every == 0; 1: every fight, 0: none; a Router: 3).
var adjuster_every: int = 3
## Run HP coming in (large: the fight is played out and the loss measured).
var run_hp: int = 9999
## Bug cards in the draw pile.
var bugs: int = 0
## The bot's stream seed for fight seed s is s * bot_mul + bot_add (the sim's seed * 31 + 7).
var bot_mul: int = 31
var bot_add: int = 7


## A runner over `p_rules` for `p_policy` at `p_node`.
static func make(p_rules: WavesRules, p_policy: WavesBot.Policy, p_node: StringName) -> WavesBotRunner:
	var r := WavesBotRunner.new()
	r.rules = p_rules
	r.policy = p_policy
	r.node = p_node
	return r


## Whether fight `fight_seed` has the Adjuster.
func has_adjuster(fight_seed: int) -> bool:
	return adjuster_every > 0 and fight_seed % adjuster_every == 0


## Plays one seeded fight; returns {seed, adj, lost (run HP), win, turns, hash (the end state's), record}.
func play_one(fight_seed: int) -> Dictionary:
	var fs := RandomNumberGenerator.new()
	fs.seed = fight_seed
	var bs := RandomNumberGenerator.new()
	bs.seed = fight_seed * bot_mul + bot_add
	var sess := WavesSession.start(rules, node, has_adjuster(fight_seed), run_hp, fs, bugs)
	var bot := WavesBot.make(rules, policy, bs)
	var turns := bot.play_fight(sess)
	return {"seed": fight_seed, "adj": has_adjuster(fight_seed), "lost": run_hp - sess.state.run_hp,
		"win": sess.status() == WavesResolver.Status.WIN, "turns": turns, "hash": sess.state.state_hash(),
		"record": sess.record}


## Plays the fights of `p_seeds`; result i belongs to seeds[i].
func run(p_seeds: PackedInt32Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sd in p_seeds:
		out.append(play_one(sd))
	return out


## Seeds first .. first + n - 1.
static func seed_range(first: int, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in n:
		out.append(first + i)
	return out


## Mean run HP lost over `rs`.
static func mean_lost(rs: Array[Dictionary]) -> float:
	var t := 0.0
	for r in rs:
		t += float(r["lost"])
	return t / rs.size()
