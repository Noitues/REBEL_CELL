class_name EndCampaign
extends RefCounted
## The campaign as it is played (`BCampaignSession`), told to the pictures round their HQ and at the end (`HqFacts`, `DossierFacts`). Asks the rules and
## works out nothing they do not say; changes nothing.

## Where the campaign stands once a move is through. THROWN_BACK is no end: we lost at their HQ and somebody is left. REPELLED ends it only under
## the old rule (lever boss1Camp at 0).
enum At { GOES_ON, THROWN_BACK, WON, NOBODY_LEFT, HQ_FELL, REPELLED }

const CLOSED_BY := {At.NOBODY_LEFT: "no operative left", At.HQ_FELL: "HQ LOST", At.REPELLED: "attack REPELLED"}
const ENDS := {"won": At.WON, "cell": At.NOBODY_LEFT, "hq": At.HQ_FELL, "boss": At.REPELLED}


static func at(gs: BCampaignSession) -> At:
	var c := gs.c
	if c.screen == BCampaignState.SCREEN_END:
		return ENDS[c.end_kind]
	if c.screen == BCampaignState.SCREEN_REWARD and c.offer != null and c.offer.kind == StreetOfferState.K_LOST and c.offer.boss:
		return At.THROWN_BACK
	return At.GOES_ON


## The boss's five powers in the order of its table (sites A3 to E3), which are the Core's lengths from the lowest up: {id, name, site, out}. One is
## out while its site is ours, and burns again when they take it back.
static func powers(gs: BCampaignSession) -> Array[Dictionary]:
	var rules := _boss()
	var held := TakeoverBoss1.held_ids(gs.c.sites, gs.K, BCampaignSession.TIERS)
	var out: Array[Dictionary] = []
	for id: String in rules["abilities"]:
		var site := String((rules["sites"] as Dictionary).find_key(id))
		out.append({"id": id, "name": String(rules["names"][id]), "site": site, "out": held.has(site)})
	return out


## What H1, H3 and H6 are told. `places`: the drawn city's (`TitleCity.places`), for the names and for what is ours.
static func hq(gs: BCampaignSession, places: Dictionary) -> HqFacts:
	var book := gs.crew_book
	var f := HqFacts.new()
	f.corp_name = gs.c.corp
	f.boss = _boss_name()
	f.tries = maxi(0, book.tries.size() - 1)
	for p in powers(gs):
		var site := String(p["site"])
		var by := print_of(book.person(book.won_by.get(site, 0)) if p["out"] else {})
		var before := book.tries.slice(0, -1).any(func(held: PackedStringArray) -> bool: return held.has(site))
		f.powers.append({"name": p["name"], "out": p["out"], "by": by["name"], "class_id": by["class_id"], "id": by["id"],
			"place": String(places[CityCampaign.place_of(site).x]["name"]), "seen": before})
	for p in book.people:
		if p["fate"] != BCrewBook.LEFT:
			f.crew.append(print_of(p))
		if p["fate"] == BCrewBook.LOST and p["at"] == BCampaignState.HQ:
			f.fallen.append(print_of(p))
	f.ours.assign(CityCampaign.of(gs, places).model.ours)
	f.who = print_of(book.runner())
	return f


## The prints of everybody we lost, in the order they went.
static func lost(gs: BCampaignSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cs: String in gs.c.lost_ops:
		for p in gs.crew_book.people:
			if p["cs"] == cs and p["fate"] == BCrewBook.LOST:
				out.append(print_of(p))
				break
	return out


## The prints of those who are left, for the end we choose ourselves.
static func living(gs: BCampaignSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o in gs.c.crew:
		out.append(print_of(gs.crew_book.person(o.id)))
	return out


## One of the crew as our photos take them; the face is the one the port's own pages show. {} gives an empty print.
static func print_of(p: Dictionary) -> Dictionary:
	return {"name": p.get("cs", ""), "class_id": BHqLook.CLASS_BUST.get(p.get("cls", ""), &""), "id": StringName(p.get("cs", "")),
		"lost": p.get("fate", &"") == BCrewBook.LOST}


## Their file on us. What the port does not keep stays at its default: schematics, ICE, earlier campaigns, story.
static func file(gs: BCampaignSession, places: Dictionary) -> DossierFacts:
	var c := gs.c
	var d := DossierFacts.new()
	var corp := load("res://content/corporations/%s.tres" % c.corp.to_lower()) as CorporationData
	d.won = c.result == "won"
	d.closed_by = CLOSED_BY.get(at(gs), "")
	d.corporation_id = corp.id
	d.corporation_name = corp.display_name
	d.corporation_letterhead = corp.letterhead_name
	d.boss_name = _boss_name()
	d.cell_number = c.seed
	d.exploits_held = c.hacks.size()
	d.exploits_total = gs.hacks_about().size()
	d.heat = c.heat
	d.heat_max = gs.K.lv("heatMax")
	d.heat_marks.assign(c.fired)
	d.heat_marks.sort()
	for lever in gs.cr.heat_mark_levers:
		d.heat_levels.append(gs.K.lv(lever))
	d.home_now = c.hq_hp
	d.home_max = c.hq_max
	for r in c.raids:
		if r["grade"] == BCampaignRaid.GRADE_HELD:
			d.raids_won += 1
		else:
			d.raids_lost += 1
		d.raid_log.append({"heat": int(r["heat"]), "words": _raid_words(r)})
	for s in c.sites:
		if String(s["id"]) != BCampaignState.HQ:
			d.held += 1 if s["state"] == "claimed" else 0
			d.taken += 1 if s["state"] == "taken" else 0
	d.runs_started = gs.streets_started
	for p in gs.crew_book.people:
		if p["fate"] == BCrewBook.LEFT:
			continue
		var lost: bool = p["fate"] == BCrewBook.LOST
		var taken: bool = lost and p["at"] == ""  # in a raid: they have them
		var post := "" if lost else c.station_of(p["id"])
		var row := print_of(p)
		row.merge({"class_name": String(p["cls"]).capitalize(), "rank": p["lv"], "alive": not lost or taken, "runs": p["runs"],
			"post": "" if post in ["", BCampaignState.HQ] else String(places[CityCampaign.place_of(post).x]["name"])})
		if taken or at(gs) == At.HQ_FELL and post == BCampaignState.HQ:
			row["caught"] = true
			row["lost"] = false
		elif not d.won and row["post"] != "":
			row["seen"] = row["post"]
		d.crew.append(row)
		d.deaths += 1 if lost else 0
		if d.most_troublesome.is_empty() or row["runs"] > d.most_troublesome["runs"]:
			d.most_troublesome = row
	return d


## How one raid went. On the city it is about our evidence (`RaidBCampaign.grade_of`); the older kind, which counts its rounds, about our HQ.
static func _raid_words(r: Dictionary) -> String:
	var words := ""
	if int(r["hqAfter"]) <= 0:
		words = "HQ LOST" if not r.has("rounds") else "OVERRUN, HQ LOST"
	elif not r.has("rounds"):
		words = "NOTHING FOUND" if r["grade"] == BCampaignRaid.GRADE_HELD else "EVIDENCE FOUND"
		if int(r["hqDmg"]) > 0:
			words += ", HQ -%d" % int(r["hqDmg"])
	elif r["grade"] == BCampaignRaid.GRADE_HELD:
		words = "HELD"
	else:
		words = "HQ HIT, HELD" if r["grade"] == BCampaignRaid.GRADE_REACHED else "OVERRUN, CELL SURVIVED"
	return ("PURGE: " if r["purge"] else "") + words


static func _boss() -> Dictionary:
	var content := FwContent.shared()
	return content.boss.bosses[(content.enemies[FwSeamConfigData.shipped().boss_enemy] as FwEnemyData).boss]


static func _boss_name() -> String:
	return FwSeamConfigData.shipped().boss_enemy.to_upper()
