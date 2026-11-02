class_name BotContext
extends RefCounted
## Bot playtesters (BOT_CONTRACT.md): what a worker gets besides the listing. The seed's own RandomNumberGenerator stream (derived
## from the seed and the profile through RngStreams, never global rand), the profile name, read-only handles (the root node the
## screens hang under, the RunManager autoload) and `note` for findings. Workers may READ through the handles and fork core state;
## they never write it. Tool code, not game code.

## The stream name prefix the bot stream is derived under (RngStreams.make_stream(seed, "bot_<profile>")).
const STREAM_PREFIX := "bot_"

var seed_n: int = 0
var profile: String = ""
var rng: RandomNumberGenerator = null
## Read-only handles.
var root: Node = null
var run_manager: Node = null
## The per-seed log (moves, findings, records).
var bot_log: BotLog = null
## The index of the move the manager is about to take (findings carry it, for replay).
var move_index: int = 0
## BOT2: the fight in play (RunManager.netrun.waves on a netrun screen; the fight layer's own session), else null.
var fight: WavesSession = null
## BOT2: per-seed memory of workers and managers (plans, dead choices). New with each context.
var scratch: Dictionary = {}


## A context for `seed_n` and `profile`: its own bot stream and an empty log.
static func make(p_seed: int, p_profile: String, p_root: Node, p_run_manager: Node) -> BotContext:
	var c := BotContext.new()
	c.seed_n = p_seed
	c.profile = p_profile
	c.rng = RngStreams.make_stream(p_seed, StringName(STREAM_PREFIX + p_profile))
	c.root = p_root
	c.run_manager = p_run_manager
	c.bot_log = BotLog.new()
	c.bot_log.seed_n = p_seed
	c.bot_log.profile = p_profile
	return c


## A finding (`kind`: dead_end, refused, no_change, preview_mismatch, loop, script_error, cap_hit, or a layer's own) with the
## seed and move index to replay it.
func note(kind: String, data: Dictionary = {}) -> void:
	bot_log.finding(kind, data, move_index)


## A record that is not a finding (a decision with its options, an outcome), for the layer's metrics.
func record(kind: String, data: Dictionary = {}) -> void:
	bot_log.record(kind, data, move_index)
