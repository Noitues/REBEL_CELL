class_name RaidResponseNovice
extends RaidResponseWorker
## RB1 raid bots, profile `novice`: a random listed response row, drawn from the bot stream.


func pick(_flow: TideRaidFlow, ctx: BotContext, rows: Array, _keys: Array, _shallow: Array) -> Array:
	return [ctx.rng.randi_range(0, rows.size() - 1), {"how": "random"}]
