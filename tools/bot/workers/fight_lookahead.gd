class_name FightLookahead
extends FightWorker
## BOT2: the planner. Lookahead-2 (WavesBot LOOKAHEAD) costs minutes per turn in GDScript, so it plays only the fights where a
## mistake costs the most (the kinds in LOOKAHEAD_KINDS); every other fight is greedy. Tool knob, not game tuning.

const LOOKAHEAD_KINDS: Array[String] = ["elite", "rack", "rack_l4"]


func policy_for(kind: String) -> WavesBot.Policy:
	return WavesBot.Policy.LOOKAHEAD if LOOKAHEAD_KINDS.has(kind) else WavesBot.Policy.GREEDY
