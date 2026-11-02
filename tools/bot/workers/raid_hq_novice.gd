class_name RaidHqNovice
extends RaidHqWorker
## RB1 raid bots, profile `novice`: a random listed HQ-step plan, drawn from the bot stream.


func pick(_flow: TideRaidFlow, ctx: BotContext, ids: Array, _values: Array) -> Array:
	return [ctx.rng.randi_range(0, ids.size() - 1), {"how": "random"}]
