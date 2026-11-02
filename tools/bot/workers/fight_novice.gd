class_name FightNovice
extends FightWorker
## BOT2: the weak human. Plays any card whose immediate effect beats not playing it, no planning (WavesBot NOVICE).


func policy_for(_kind: String) -> WavesBot.Policy:
	return WavesBot.Policy.NOVICE
