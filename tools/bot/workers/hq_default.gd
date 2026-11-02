class_name HqDefault
extends BotWorker
## BOT2: the HQ page, in order: resume a paused page, recover, repair / patch the defenses (MAINTAIN), claim a district whenever one
## is affordable (CLAIM), JACK IN, then runner, hire, recall. Which JACK IN: with GO_FOR_BREACH the final breach when it is listed, then
## the Exploit Sites not yet held (the breach needs the Exploits), then any other fresh Site, then patrols (BOT1 took the first listed
## and never won: 30 netruns, Heat 100, no breach). The netrun cap is the manager's, not the worker's. Tool knobs, not game tuning.

const CLAIM := true
const MAINTAIN := true
const GO_FOR_BREACH := true


func screens() -> PackedStringArray:
	return PackedStringArray(["hq"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	if ids.has("resume"):
		return {"id": "resume"}
	var rec := BotWorker.first_id(ids, "recover:")
	if rec != "":
		return {"id": rec}
	if MAINTAIN:
		for verb in ["repair:", "patch:"]:
			var v := BotWorker.first_id(ids, verb)
			if v != "":
				return {"id": v}
	if CLAIM:
		var cl := BotWorker.first_id(ids, "claim:")
		if cl != "":
			return {"id": cl}
	var jack := _jack_in(ids)
	if jack != "":
		return {"id": jack}
	for verb in ["runner:", "hire:", "recall:"]:
		var m := BotWorker.first_id(ids, verb)
		if m != "":
			return {"id": m}
	var c := RunManager.campaign
	ctx.note("hq_nothing_to_do", {"screen": "hq", "schematics": c.schematics if c != null else -1, "heat": c.heat if c != null else -1})
	return BotWorker.any_move(ids)


## The JACK IN to take: the best-ranked listed one (ties: the listing's order), or "" when none is listed.
func _jack_in(ids: Array[String]) -> String:
	var best := ""
	var best_rank := 1 << 30
	for id in ids:
		if not id.begins_with("jack_in:"):
			continue
		var rank := _rank(StringName(id.trim_prefix("jack_in:"))) if GO_FOR_BREACH else 0
		if rank < best_rank:
			best_rank = rank
			best = id
	return best


## 0 the final breach, 1 an Exploit Site whose Exploit the Cell does not hold, 2 another fresh Site, 3 a patrol.
func _rank(site_id: StringName) -> int:
	var c := RunManager.campaign
	var site := CampaignRules.site_data(RunManager.corporation, site_id)
	if c == null or site == null:
		return 2
	if site.objective == RC.SiteObjective.CENTRAL_SERVER:
		return 0
	if CampaignRules.is_patrol(c, site):
		return 3
	if site.objective == RC.SiteObjective.EXPLOIT and not c.has_exploit(site.exploit_type):
		return 1
	return 2
