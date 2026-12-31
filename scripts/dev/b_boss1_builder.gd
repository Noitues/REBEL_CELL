class_name BBoss1Builder
extends RefCounted
## BV1: starts a fight from a BBoss1Scenarios spec (deck, implants, class, heat, held sites -> a TakeoverFightRequest) inside a
## campaign session that stands at a boss fight (BJumpDriver's campaign_boss state), replacing that fight. Dev only: the campaign's
## own HQ fight stays the stub; the swapped fight is not part of the session's recorded moves (no restart / replay of it).

## The scenario's card names ("RICOCHET++" = card RICOCHET upgraded twice; a name is the card's display name, e.g. "DAISY CHAIN" =
## card DAISY) as the runner's deck, ids 1..n in order. A name no card has is kept as its own key (the setup then refuses it).
static func deck_of(names: Array, C: TakeoverContent) -> Array[TakeoverCardState]:
	var key_of: Dictionary = {}
	for k in C.cards:
		key_of[(C.cards[k] as BCardData).display_name] = String(k)
	var out: Array[TakeoverCardState] = []
	for i in names.size():
		var nm: String = String(names[i])
		var up: int = 0
		while nm.ends_with("+"):
			nm = nm.left(nm.length() - 1)
			up += 1
		out.append(TakeoverCardState.make(i + 1, String(key_of.get(nm, nm)), up))
	return out


## The listed scenario `id`'s row ({} when it is not listed).
static func scenario(id: String) -> Dictionary:
	for sc in BBoss1Scenarios.list_any():
		if sc["id"] == id:
			return sc
	return {}


## The fight request of scenario `sc` at boss node `n` of session `gs`: the node's own wheel and strength, the spec's deck, implants,
## class, heat and seed, and the held sites. Sets the campaign's Heat to the spec's (the request reads it).
static func request(gs: BCampaignSession, n: StreetNodeState, sc: Dictionary) -> TakeoverFightRequest:
	var spec: Dictionary = sc["spec"]
	gs.c.heat = int(spec.get("heat", 0))
	var q: TakeoverFightRequest = gs.ss.fight_request(n)
	q.deck = deck_of(spec.get("deck", []), gs.K)
	var imps: PackedStringArray = PackedStringArray()
	for k in spec.get("implants", []):
		imps.append(String(k))
	q.imps = imps
	q.imp_up = PackedStringArray()
	q.classes = PackedStringArray([String(spec.get("cls", ""))])
	q.crew_talents = [PackedStringArray()]
	q.seed = int(spec.get("seed", q.seed))
	q.b1 = TakeoverBoss1.spec_of((spec.get("boss1", {}) as Dictionary).get("held"), gs.K)
	return q


## Replaces the boss fight `gs` stands at with scenario `id`'s (bossProto must be 1). False when the scenario or the fight is missing.
static func swap(gs: BCampaignSession, id: String) -> bool:
	var sc: Dictionary = scenario(id)
	if sc.is_empty() or gs == null or gs.ss == null or gs.c.street == null or gs.c.fight == null:
		return false
	var n: StreetNodeState = gs.c.street.node(gs.c.street.cur)
	if n == null:
		return false
	var q: TakeoverFightRequest = request(gs, n, sc)
	var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, gs.K)
	gs.c.fight = TakeoverSetup.new_fight(cfg, q.seed, q.deck, gs.K)
	gs.ss.fs = TakeoverSession.make(gs.c.fight, gs.K)
	return true
