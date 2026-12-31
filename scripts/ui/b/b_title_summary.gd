class_name BTitleSummary
extends RefCounted
## TITLE1: what the Campaign B title says about the saved campaign, read from the save file's own text (the seed, the
## digest taken at the save point). Pure: no session is replayed to show a chip. {} when there is no save this build reads.

const SITE_CLAIMED := "claimed"


## The summary of save text `text`: {seed, heat, hq, hq_max, credits, moves, fights, raids, claimed, crew, result ("" while it
## runs), in_run}, or {} when the text
## is not a save of this format (a foreign, older, newer or broken file).
static func of_text(text: String) -> Dictionary:
	var d: Variant = BCampaignSave.from_text(text)
	if not BCampaignSave.why_not(d).is_empty():
		return {}
	var dg: Variant = (d as Dictionary).get("digest")
	if not dg is Dictionary:
		return {}
	var g: Dictionary = dg
	var hq: Variant = g.get("hq")
	if not hq is Array or (hq as Array).size() < 2 or not g.get("crew") is Array:
		return {}
	return {"seed": int(d["seed"]), "heat": int(g.get("heat", 0)), "hq": int(hq[0]), "hq_max": int(hq[1]),
		"credits": int(g.get("credits", 0)), "moves": int(g.get("moves", 0)), "fights": int(g.get("fights_n", 0)),
		"raids": int(g.get("raids_n", 0)), "claimed": claimed_in(String(g.get("sites", ""))), "crew": (g["crew"] as Array).size(),
		"result": String(g["result"]) if g.get("result") is String else "", "in_run": String(g.get("screen", "")) in BCampaignSession.STREET_SCREENS}


## The summary of the save file at `path` ({} when there is none, or it is not readable by this build).
static func of_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return of_text(FileAccess.get_file_as_string(path))


## How many sites the digest's site list ("id:state:taken,...") has claimed.
static func claimed_in(sites: String) -> int:
	var n := 0
	for s in sites.split(",", false):
		var parts := s.split(":")
		if parts.size() >= 2 and parts[parts.size() - 2] == SITE_CLAIMED:
			n += 1
	return n
