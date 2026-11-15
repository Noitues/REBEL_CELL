extends GutTest
## N1 (designer 2026-10-30, art-pass A-112): Solace is the only vertical slice. Nothing the slice can
## show names Meridian. This walks every resource a Solace campaign can reach (the Solace corporation
## and everything it holds, plus the content no other corporation owns) and fails on any player-facing
## string containing "meridian". Meridian's own content is kept, unreachable from the slice.

const SKIP_PROPS: Array[String] = ["resource_path", "resource_name", "resource_local_to_scene", "script"]
const CORP_OWNED: Array[String] = ["CorporationData", "EnemyData", "TerminalEventData", "RaidData", "StoryPathData",
	"StoryBeatData", "SiteData", "CityGridData", "ExploitData"]
## Imported campaign-B data no view reads yet (FX1, DECISIONS "FX1"): "script class:field" strings the slice cannot show.
## The row stays a faithful copy of the prototype export; a slice that shows the field must gate it by the focus corp.
const UNREAD_FIELDS: Array[String] = ["BCampaignRulesData:corps"]
const OTHER_CORPS: Array[StringName] = [&"meridian", &"halcyon", &"orbital", &"rebel_cell"]


## Every resource reachable from `root` through exported resource and resource-array properties.
func _walk(root: Resource, seen: Dictionary) -> void:
	if root == null or seen.has(root) or root is Texture or root is Script:
		return
	seen[root] = true
	for p in root.get_property_list():
		if (int(p["usage"]) & PROPERTY_USAGE_STORAGE) == 0 or String(p["name"]) in SKIP_PROPS:
			continue
		var v: Variant = root.get(p["name"])
		if v is Resource:
			_walk(v, seen)
		elif v is Array:
			for e in v:
				if e is Resource:
					_walk(e, seen)


## A per-corporation voice set (`dispatch_meridian`, `corpo_halcyon`, ...) of a corporation that is not Solace.
func _is_other_corp_voice(res: Resource) -> bool:
	var id := String(res.get("id")) if "id" in res else ""
	for c in OTHER_CORPS:
		if id.ends_with("_" + String(c)):
			return true
	return false


## Classes a corporation owns: one that no corporation lists is an orphan, not reachable from a campaign.
func _is_corp_owned_class(res: Resource) -> bool:
	var script: Script = res.get_script()
	return script != null and String(script.get_global_name()) in CORP_OWNED


func _reach() -> Array[Resource]:
	var mine := {}
	_walk(ContentRegistry.get_content(&"solace"), mine)
	var theirs := {}
	for c in OTHER_CORPS:
		_walk(ContentRegistry.get_content(c), theirs)
	var out: Array[Resource] = []
	var done := {}
	for r in mine:
		out.append(r)
		done[r] = true
	var ids: Array = ContentRegistry.all_ids()
	ids.sort()
	for id in ids:
		var res := ContentRegistry.get_content(id)
		if res != null and not done.has(res) and not theirs.has(res) and not _is_other_corp_voice(res) and not _is_corp_owned_class(res):
			var shared := {}
			_walk(res, shared)
			for r in shared:
				if not done.has(r) and not theirs.has(r):
					out.append(r)
					done[r] = true
	return out


## The text each string field of `res` shows (translated through TextDb), keyed by field.
func _strings(res: Resource) -> Dictionary:
	var out := {}
	for p in res.get_property_list():
		if (int(p["usage"]) & PROPERTY_USAGE_STORAGE) == 0 or String(p["name"]) in SKIP_PROPS:
			continue
		var name := String(p["name"])
		var script: Script = res.get_script()
		if script != null and ("%s:%s" % [script.get_global_name(), name]) in UNREAD_FIELDS:
			continue
		var v: Variant = res.get(name)
		if v is String and String(v) != "":
			out[name] = TextDb.t(res, name)
		elif v is PackedStringArray or (v is Array and v.size() > 0 and v[0] is String):
			for i in v.size():
				out["%s.%d" % [name, i]] = String(v[i])
	return out


## Every "Class.id.field: text" in the Solace slice that names Meridian.
func _hits() -> PackedStringArray:
	var hits := PackedStringArray()
	for res in _reach():
		var strs := _strings(res)
		for k in strs:
			if String(strs[k]).to_lower().contains("meridian"):
				hits.append("%s [%s]: %s" % [TextDb.key_for(res, String(k)), String(k), String(strs[k]).left(100)])
	hits.sort()
	return hits


func test_no_meridian_name_reaches_the_solace_slice() -> void:
	var hits := _hits()
	assert_eq(hits.size(), 0, "Meridian names in the Solace slice:\n" + "\n".join(hits))


func test_hibernation_follows_the_focus_corporation() -> void:
	var cfg := CombatFixture.config().duplicate() as CampaignConfigData   # never edit the loaded resource
	assert_false(CampaignRules.is_hibernated(&"meridian", cfg), "no focus: nothing hibernates")
	cfg.campaign_focus_corp = &"solace"
	assert_true(CampaignRules.is_hibernated(&"meridian", cfg))
	assert_false(CampaignRules.is_hibernated(&"solace", cfg))
	assert_false(CampaignRules.is_hibernated(&"meridian", cfg, &"meridian"), "the launch override wins")


func test_codex_of_the_solace_slice_names_no_meridian() -> void:
	var before := RunManager.focus_corp_override
	RunManager.focus_corp_override = &"solace"
	var all := Codex.entries(RunManager.lookup(), null)
	RunManager.focus_corp_override = before
	var hits := PackedStringArray()
	for section in all:
		for e in all[section]:
			var row: Dictionary = e
			var s := "%s %s" % [row.get("title", ""), row.get("text", "")]
			if s.to_lower().contains("meridian"):
				hits.append("%s / %s" % [section, row.get("title", "")])
	assert_eq(hits.size(), 0, "Codex rows naming Meridian under the Solace focus:\n" + "\n".join(hits))
