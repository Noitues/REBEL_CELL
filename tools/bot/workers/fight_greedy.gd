class_name FightGreedy
extends FightWorker
## BOT2: the decent player. This turn's best line (WavesBot GREEDY).


func policy_for(_kind: String) -> WavesBot.Policy:
	return WavesBot.Policy.GREEDY
