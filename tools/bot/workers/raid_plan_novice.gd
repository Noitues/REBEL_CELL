class_name RaidPlanNovice
extends RaidPlanWorker
## RB1 raid bots, profile `novice`: the PLAN target is a random legal placement (SolaceTideRules.placements), drawn from the bot
## stream (uniform over the listed placements, the ghost ones included).


func pick(_flow: TideRaidFlow, ctx: BotContext, placements: Array, _keys: Array, _shallow: Array) -> Array:
	return [ctx.rng.randi_range(0, placements.size() - 1), {"how": "random"}]
