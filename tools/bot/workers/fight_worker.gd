class_name FightWorker
extends BotWorker
## BOT2: the shared body of the fight workers. One fight turn through `WavesBot`: the plan is made once per turn from a fork of the
## live session (so the bot's choice is its policy's and its stream is consumed once) and followed move by move; a planned move that
## is not listed re-plans. A subclass says which WavesBot policy plays a fight of a given kind (`policy_for`).

const SCREEN := "fight"


func screens() -> PackedStringArray:
	return PackedStringArray([SCREEN])


## The WavesBot policy for a fight of `kind` (router, elite, rack, rack_l4, ...). Subclasses override.
func policy_for(_kind: String) -> WavesBot.Policy:
	return WavesBot.Policy.GREEDY


## BOT3: a subclass sets the bot's knobs (the lookahead's node budget) for a fight of `kind`. Default: none.
func configure(_bot: WavesBot, _kind: String) -> void:
	pass


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	var s := ctx.fight
	if s == null or ids.has("continue"):
		return {"id": "continue" if ids.has("continue") else ids[0]}
	if ctx.scratch.get("plan_session") != s:
		ctx.scratch["plan_session"] = s
		ctx.scratch["plan"] = []
		ctx.scratch["plan_turn"] = -1
	var kind := String(ctx.scratch.get("fight_kind", ""))
	var pol := policy_for(kind)
	# One WavesBot per fight (its rules are this fight's deck, tower and tier), over the seed's one stream.
	var bot: WavesBot = ctx.scratch.get("bot")
	if bot == null or ctx.scratch.get("bot_session") != s or bot.policy != pol:
		bot = WavesBot.make(s.rules, pol, ctx.rng)
		configure(bot, kind)
		ctx.scratch["bot"] = bot
		ctx.scratch["bot_session"] = s
	var plan: Array = ctx.scratch["plan"]
	if plan.is_empty() or int(ctx.scratch["plan_turn"]) != s.state.turn or not ids.has((plan[0] as WavesAction).key()):
		var probe := s.fork()
		var done := bot.play_turn(probe)
		plan = Array(done)
		ctx.scratch["plan_turn"] = s.state.turn
		if plan.is_empty() or not ids.has((plan[0] as WavesAction).key()):
			ctx.scratch["plan"] = []
			var fallback := BotWorker.first_id(ids, "end:")
			return {"id": fallback if fallback != "" else ids[0]}
	var a: WavesAction = plan[0]
	# Dropped from the plan once the state moved (an END TURN that only arms the lose-confirm stays and is pressed again).
	plan.pop_front()
	if a.is_end():
		plan.push_front(a)
	ctx.scratch["plan"] = plan
	return {"id": a.key()}
