class_name FightStrong
extends FightWorker
## BOT3: the strong fighter. Greedy on routers (a mistake there costs little and the plan is cheap); a budgeted lookahead-2 on the
## fights where a mistake costs the most: elites, server racks and the Genome Core. The budget is a count of next-turn outcome
## states (WavesBot.look_node_budget), never a clock, so the bot stays deterministic. Tool knobs, not game tuning.
##
## Assumes: a fight's kind is in the fight record's kind (router / elite / rack / rack_l4 / genome_core); the node budget caps the
## time of one turn's pick (BOT2 measured unbudgeted lookahead at minutes per turn on elites); the first candidates valued are the
## greedy-best ones, so a spent budget degrades to near-greedy rather than to random.

## Kinds played with the lookahead (everything else is greedy).
const LOOKAHEAD_KINDS: Array[String] = ["elite", "rack", "rack_l4", "genome_core"]
## Outcome states a pick may enumerate, by kind (the elite and the racks are the netrun's killers; the Core decides the campaign).
const NODE_BUDGET_DEFAULT := 400
const NODE_BUDGET_BY_KIND := {"genome_core": 2000, "rack_l4": 800}


func policy_for(kind: String) -> WavesBot.Policy:
	return WavesBot.Policy.LOOKAHEAD if LOOKAHEAD_KINDS.has(kind) else WavesBot.Policy.GREEDY


func configure(bot: WavesBot, kind: String) -> void:
	bot.look_node_budget = int(NODE_BUDGET_BY_KIND.get(kind, NODE_BUDGET_DEFAULT))
