class_name BCampaignSave
extends RefCounted
## Campaign B save / load (slice S7 part 2; TECH_SPEC 8, PORT_SPEC 6 S7): a save is the campaign's seed and every input
## since the new campaign (moves, and the bot injections of a golden), plus the campaign digest at the save point. Load
## replays the inputs on a new campaign from the seed (the deterministic core: same seed + inputs = same state) and
## refuses the save when the replay does not reach the saved digest (the content or the rules changed since).
## A save of another game, another kind, an older or a newer format is refused with the reason, never half loaded.

const KIND := "rebel_cell.campaign_b"
## The save format. 1 = slice S7 part 2 (seed + inputs + digest); 2 = SY4c (prototype v43: an operative's keep entries
## are its weapon locker {k, st, mod, lk, eq}, raid weapons carry lk / cy, lost operatives fill the shared carry: a
## format 1 save replays under other rules). A format change bumps it; older saves are refused (save compatibility is
## not required: ruling 2026-10-05). 3 = SY4d (prototype v44: the city armory, the site stock C.siteStock, the sold
## offers C.armSold, the Armory / Resupply raid shop: a format 2 save replays under other rules). 4 = RC1 (city mode: the
## save says `city_mode` and `city_seed`; a city-mode save replays on its own city, rebuilt by the caller's city maker).
## 5 = SY5 (prototype v45: fights take their corp side from the authored fight plans; the save says `plan_rule`, the
## fight lever it was played under; a format 4 save replays its fights under other rules, and a save of the other
## planRule is refused the same way). 6 = SY6b (prototype v47: raids route through the claimed sites to our HQ; the
## raid context keeps the route's stops, stop index, fallen sites, used supporters, the carried units and waves and a
## record per fallen stop; the save says `route_rule` and, inside a raid, `route` = {stops, stopIdx, fell}, checked
## after the replay; a format 5 save replays its raids under other rules). 7 = PTT2a (the talent sticker wheel: level-ups offer
## signatures and sticker sheets, `talent:O@I@P` places a sheet, `tal:O@A@B` moves a sticker; a format 6 save replays its level-ups
## under other rules). 8 = SY28 (wheel2: the save says `wheel2`, the campaign's C.w2; MIGRATION: a format 7 save is read and replays at
## wheel2 0, the v54 wheel it was played on). 9 = SY29 (G2: the save says `scope2` and `implPrice2`; the doctrines are campaign rules, an
## implant is carried by one operative, implants cost 32 to 45, SUPPLY LINES opens a payload page at a netrun start; MIGRATION: a
## format 7 or 8 save is read and replays at scope2 0 / implPrice2 0, the v68-3 rules it was played on).
## 10 = SY30 (G3: the save says `assist2`; the class bench assists are free moves in a fight (`assist:OID@WEDGE`) and in raid planning
## (`assist:OID@TARGET`); MIGRATION: a format 7, 8 or 9 save is read and replays at assist2 0, the v69-1 rules it was played on).
## 11 = SY31 (G4: the save says `assistRaid` and `implFree2`; the bench assists are netrun-only, a netrun pays at most two free implants;
## MIGRATION: a format 7 to 10 save is read and replays at assistRaid 1 / implFree2 0, the v70-1 rules it was played on).
## 12 = HQB1 (the save says `bossHq`; MIGRATION: a format 7 to 11 save replays at bossHq 0, the stub HQ fight it was played on).
## 13 = SY32 (C8: the save says `rarity5Rule`, `eventData` and `eventNew`; payload offers roll through the offer table, an event node draws a
## data row and plays ev: moves; MIGRATION: a format 7 to 12 save replays at rarity5Rule 0 / eventData 0 / eventNew 0, the v71-2 rules it was played on).
## 14 = SY34 (BOSS1b: the save says `boss1Camp` and no longer `bossHq`; a lost boss fight is a lost runner and a Heat 100 retry raid;
## MIGRATION: a format 12 or 13 save maps its `bossHq` (1 -> boss1Camp 1, else 0); a format 7 to 11 save replays at boss1Camp 0, the stub HQ fight).
## 15 = raid upgrades (the save says `raidUpgrades`: they are won, and what only served the old raid is out, `BCampaignSession.old_raid_out`; MIGRATION: a
## format 7 to 14 save replays without them, with its weapons, its Armory and its offers as they were).
const VERSION: int = 15
## SY28: the oldest format this build still reads (format 7 migrates to wheel2 0).
const MIGRATE_FROM: int = 7
const WHY_PLAN := "plan_rule_differs"
const WHY_ROUTE := "route_rule_differs"
const WHY_DEV := "dev_save"
const WHY_FOREIGN := "foreign_save"
const WHY_OLD := "old_save"
const WHY_NEW := "newer_save"
const WHY_BROKEN := "broken_save"
const WHY_DRIFT := "save_does_not_replay"


## The save of `gs` at its current input (a plain JSON-able Dictionary).
static func save(gs: BCampaignSession) -> Dictionary:
	var d: Dictionary = _save0(gs)
	if not gs.raid_left.is_empty():
		d["raid_left"] = gs.raid_left.duplicate()  # an added key: a save without it begins the waiting raid at its beginning
	if not gs.raid_seen.is_empty():
		d["raid_seen"] = gs.raid_seen.duplicate()  # an added key: a save without it has seen nothing
	if has_dev_input(gs.inputs):
		d["dev"] = true  # JS1: a jump start's save; only a build with the dev gate on loads it
	return d


## True when an input is a dev-only move (JS1).
static func has_dev_input(inputs: Array) -> bool:
	for inp in inputs:
		if inp is String and (inp as String).begins_with(BCampaignSession.DEV_MOVE + ":"):
			return true
	return false


static func _save0(gs: BCampaignSession) -> Dictionary:
	return {"kind": KIND, "version": VERSION, "seed": gs.c.seed, "inputs": gs.inputs.duplicate(true), "moves": gs.c.moves,
		"digest": gs.digest(), "log": gs.log.duplicate(true), "city_mode": gs.c.city_mode, "city_seed": str(gs.c.city_seed),
		"plan_rule": gs.K.lv("planRule"), "route_rule": gs.K.lv("routeRule"), "route": route_of(gs),
		"wheel2": gs.c.w2, "scope2": gs.cc.scope2, "implPrice2": gs.cc.impl_price2, "assist2": gs.cc.assist2,
		"assistRaid": gs.cc.assist_raid, "implFree2": gs.cc.impl_free2, "boss1Camp": gs.K.lv("boss1Camp"),
		"rarity5Rule": gs.K.lv("rarity5Rule"), "eventData": gs.K.lv("eventData"), "eventNew": gs.K.lv("eventNew"), "archive": gs.archive.to_dict(),
		"netrunFight": gs.netrun_fight, "raidUpgrades": 1 if gs.old_raid_out else 0, "plainStart": 1 if gs.plain_start else 0, "signatureDraft": 1 if gs.draft_signature else 0, "guidedFirst": 1 if gs.guided_first else 0,
		"shopGoods": gs.fw_goods_from, "raidsFrom": gs.raids_from, "powerHack": 1 if gs.power_hack else 0,
		"firstEliteHp": gs.first_elite_hp, "cardChanges": 1 if gs.c.fw_changes else 0}


## The route stop fields of the raid context (v47), or null outside a routed raid.
static func route_of(gs: BCampaignSession) -> Variant:
	var R: Dictionary = gs.c.rctx
	if R.is_empty() or not R.get("stops") is Array:
		return null
	return {"stops": (R["stops"] as Array).duplicate(), "stopIdx": int(R["stopIdx"]), "fell": (R["fell"] as Array).duplicate()}


## {} when `d` is a save this build can load, else {ok: false, why, ...} in words for the player.
static func why_not(d: Variant) -> Dictionary:
	if not d is Dictionary or String((d as Dictionary).get("kind", "")) != KIND:
		return {"ok": false, "why": WHY_FOREIGN, "text": "This is not a REBEL_CELL campaign save."}
	var v: Variant = d.get("version")
	if not (v is int or v is float):
		return {"ok": false, "why": WHY_BROKEN, "text": "The save has no format version."}
	if int(v) < MIGRATE_FROM:
		return {"ok": false, "why": WHY_OLD, "version": int(v), "want": VERSION, "text": "The save is from an older version of the game (format %d, this build reads %d)." % [int(v), VERSION]}
	if int(v) > VERSION:
		return {"ok": false, "why": WHY_NEW, "version": int(v), "want": VERSION, "text": "The save is from a newer version of the game (format %d, this build reads %d)." % [int(v), VERSION]}
	if not (d.get("seed") is int or d.get("seed") is float) or not d.get("inputs") is Array:
		return {"ok": false, "why": WHY_BROKEN, "text": "The save is incomplete (no seed or no inputs)."}
	return {}


## The session the save holds, or {ok: false, why, ...} when it is refused.
## RC1: a city-mode save needs `city_maker` (Callable(BCampaignState) -> BCityMap, BCitySource.map_for) to rebuild its
## city; the replay must land on the saved city seed.
## `seen` (Callable(BCampaignSession, int)) is called after each input that is made again, with its place among them.
static func load_save(d: Variant, K: TakeoverContent = null, RK: RaidContent = null, city_maker: Callable = Callable(), seen: Callable = Callable()) -> Variant:
	if not d is Dictionary or (d as Dictionary).has("raidsFrom"):
		return _load(d, K, RK, city_maker, seen)
	# up to batch 31 raids were made another way than in batch 32, and neither says so in its saves: the way that leads to where the save stood is the right one
	var out: Variant = _load((d as Dictionary).merged({"raidsFrom": BCampaignSession.NEVER}), K, RK, city_maker, seen)
	if out is BCampaignSession or (out as Dictionary)["why"] != WHY_DRIFT:
		return out
	return _load((d as Dictionary).merged({"raidsFrom": 0}), K, RK, city_maker, seen)


## `load_save` of a save that says from which input on its raids were made as today.
static func _load(d: Variant, K: TakeoverContent, RK: RaidContent, city_maker: Callable, seen: Callable) -> Variant:
	var why: Dictionary = why_not(d)
	if not why.is_empty():
		return why
	if bool(d.get("dev", false)) and not BCampaignSession.dev_allowed:
		return {"ok": false, "why": WHY_DEV, "text": "This save was made by a jump start (developer moves); start the game with --jump to load it."}
	var KK: TakeoverContent = K if K != null else TakeoverContent.shared()
	if not (d.get("plan_rule") is int or d.get("plan_rule") is float) or int(d["plan_rule"]) != KK.lv("planRule"):
		return {"ok": false, "why": WHY_PLAN, "text": "The save was played with other fight rules (fixed fight plans %s) than this build." % ("off" if int(d.get("plan_rule", 0)) == 0 else "on")}
	if not (d.get("route_rule") is int or d.get("route_rule") is float) or int(d["route_rule"]) != KK.lv("routeRule"):
		return {"ok": false, "why": WHY_ROUTE, "text": "The save was played with other raid rules (raid routes %s) than this build." % ("off" if int(d.get("route_rule", 0)) == 0 else "on")}
	var city: bool = bool(d.get("city_mode", false))
	if city and not city_maker.is_valid():
		return {"ok": false, "why": WHY_BROKEN, "text": "The save is a city campaign and this build was given no city to replay it on."}
	# FWB9: the netrun fight switch the save was played on (a save without it was played on Takeover); an unknown value is refused.
	# RED1: it goes in at creation: the candidate rolls made inside new_campaign depend on it (FWB34 perk pools)
	var nf: String = String(d.get("netrunFight", FwSeamConfigData.FIGHT_TAKEOVER))
	if not FwSeamConfigData.FIGHTS.has(nf):
		return {"ok": false, "why": WHY_BROKEN, "text": "The save was played on a fight this build does not have."}
	var goods_from := int(d.get("shopGoods", BCampaignSession.NEVER))  # a save without the key was played with the goods of the old deck
	var gs: BCampaignSession = BCampaignSession.new_campaign(int(d["seed"]), K, RK, city_maker if city else Callable(),
			int(d.get("signatureDraft", 0)) == 1, nf, goods_from == 0)  # FWB14: a save without the key was played before drafting
	gs.guided_first = int(d.get("guidedFirst", 0)) == 1  # FWB36: a save without the key had no guided fight
	gs.old_raid_out = int(d["version"]) >= 15 and int(d.get("raidUpgrades", 0)) == 1
	gs.plain_start = int(d.get("plainStart", 0)) == 1  # a save without the key began with any three upgrades, dear goods and 5 health in the guided fight
	gs.fw_goods_from = goods_from
	gs.deal_power_hack(int(d.get("powerHack", 1)) == 1)  # a save without the key had it
	gs.first_elite_hp = int(d.get("firstEliteHp", 0))  # a save without these was played with the elites and the cards as exported
	gs.c.fw_changes = int(d.get("cardChanges", 0)) == 1
	gs.c.fw_goods = false
	gs.goods_step()
	gs.raids_from = int(d["raidsFrom"]) if d.has("raidsFrom") else BCampaignSession.NEVER  # NEVER: without signatures and with the browser's evidence
	gs.raids_step()
	if city and str(gs.c.city_seed) != str(d.get("city_seed", "")):
		return {"ok": false, "why": WHY_DRIFT, "text": "The save no longer replays to the same campaign (the game changed since it was saved)."}
	var w2: int = int(d.get("wheel2", 0)) if int(d["version"]) >= 8 else 0  # SY28 migration: format 7 = wheel2 0
	if w2 < gs.c.w2:
		gs.c.w2 = w2
		gs.sync_w2()
	# SY29 migration: a format 8 save (and 7) was played at scope2 0 / implPrice2 0; a format 9 save says its own values
	var s2: int = int(d.get("scope2", 0)) if int(d["version"]) >= 9 else 0
	var p2: int = int(d.get("implPrice2", 0)) if int(d["version"]) >= 9 else 0
	# SY30 migration: a format 9 save (and 8, 7) was played at assist2 0; a format 10 save says its own value
	var a2: int = int(d.get("assist2", 0)) if int(d["version"]) >= 11 else 0
	# SY31 migration: a format 10 save (and below) was played at assistRaid 1 / implFree2 0; a format 11 save says its own values
	var ar: int = int(d.get("assistRaid", 1)) if int(d["version"]) >= 11 else 1
	var f2: int = int(d.get("implFree2", 0)) if int(d["version"]) >= 11 else 0
	if s2 != gs.cc.scope2 or p2 != gs.cc.impl_price2 or a2 != gs.cc.assist2 or ar != gs.cc.assist_raid or f2 != gs.cc.impl_free2:
		gs.apply_levers({"scope2": s2, "implPrice2": p2, "assist2": a2, "assistRaid": ar, "implFree2": f2})
	# SY34 migration: a format 11 save (and below) was played at boss1Camp 0; a format 12 / 13 save says `bossHq` (1 -> 1, else 0); a format 14 save says boss1Camp
	var ver: int = int(d["version"])
	var bh: int = 0
	if ver >= 14:
		bh = int(d.get("boss1Camp", 0))
	elif ver >= 12:
		bh = 1 if int(d.get("bossHq", 0)) == 1 else 0
	if bh != int(gs.K.lv("boss1Camp")):
		gs.apply_levers({"boss1Camp": bh})
	# SY32 migration: a format 12 save (and below) was played at rarity5Rule 0 / eventData 0 / eventNew 0; a format 13 save says its own values
	var c8: Dictionary = {}
	for lk in ["rarity5Rule", "eventData", "eventNew"]:
		var want_v: int = int(d.get(lk, 0)) if int(d["version"]) >= 13 else 0
		if want_v != int(gs.K.lv(lk)):
			c8[lk] = want_v
	if not c8.is_empty():
		gs.apply_levers(c8)
	var inputs: Array = d["inputs"]
	for at in inputs.size():
		var inp: Variant = inputs[at]
		if not gs.apply_input(BRaidState.normalize(inp) if inp is Dictionary else inp):
			return {"ok": false, "why": WHY_BROKEN, "text": "The save holds an input this build does not know."}
		if seen.is_valid():
			seen.call(gs, at)
	var want: Variant = d.get("digest")
	if want is Dictionary and RaidDigest.canon(BRaidState.normalize(gs.digest())) != RaidDigest.canon(BRaidState.normalize((want as Dictionary).duplicate(true))):
		return {"ok": false, "why": WHY_DRIFT, "text": "The save no longer replays to the same campaign (the game changed since it was saved)."}
	if (want is Dictionary or d.has("route")) and RaidDigest.canon(BRaidState.normalize(route_of(gs))) != RaidDigest.canon(BRaidState.normalize(d.get("route"))):
		return {"ok": false, "why": WHY_DRIFT, "text": "The save no longer replays to the same campaign (the game changed since it was saved)."}
	gs.sell_four_wedge()
	gs.raids_as_today()
	if d.get("log") is Array:
		var L: Array[Dictionary] = []
		for x in d["log"]:
			L.append(x)
		gs.log = L
	if not gs.draft_signature:  # FWB14 (G2) migration: the crew of an older save gets its signature now, by the same seeded rule
		gs.ensure_signatures()
	if d.get("raid_left") is Dictionary and gs.c.screen == BCampaignState.SCREEN_BRIEF:
		gs.raid_left = d["raid_left"]
	if d.get("raid_seen") is Array:
		gs.raid_seen.assign((d["raid_seen"] as Array).filter(func(x: Variant) -> bool: return x is String))
	gs.archive.merge_dict(d.get("archive"))  # PHB1: an older save has none (the replay's own marks stand)
	return gs


## The save `d` with its first `count` inputs only, and without what it says of the point it was made at.
static func shortened(d: Dictionary, count: int) -> Dictionary:
	var out := d.duplicate()
	out["inputs"] = (d["inputs"] as Array).slice(0, count)
	for of_the_end: String in ["digest", "route", "log", "archive", "moves", "raid_left"]:
		out.erase(of_the_end)
	return out


## The save as JSON text, and back (a file round trip).
static func to_text(d: Dictionary) -> String:
	return JSON.stringify(d)


static func from_text(s: String) -> Variant:
	var j: Variant = JSON.parse_string(s)
	return BRaidState.normalize(j) if j != null else null
