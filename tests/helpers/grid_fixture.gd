class_name GridFixture
extends RefCounted
## Builders for campaign and raid tests: tiny in-memory City Grids, campaigns with
## over the real content.


static func site(id: StringName, tier: int, links: Array, objective: int = RC.SiteObjective.NONE, exploit: int = RC.ExploitType.NONE) -> SiteData:
	var s := SiteData.new()
	s.id = id
	s.display_name = String(id)
	s.tier = tier
	var l: Array[StringName] = []
	for x in links:
		l.append(x)
	s.links = l
	s.objective = objective
	s.exploit_type = exploit
	return s


## A chain: home - c1 - c2 - ... - entry (corporate). `extra` adds more sites/links.
static func chain_grid(middle: Array[StringName], entry: StringName = &"entry") -> CityGridData:
	var g := CityGridData.new()
	var ids: Array[StringName] = [&"home"]
	ids.append_array(middle)
	ids.append(entry)
	var sites: Array[SiteData] = []
	for i in ids.size():
		var links := []
		if i + 1 < ids.size():
			links.append(ids[i + 1])
		sites.append(site(ids[i], 1, links))
	g.sites = sites
	g.home_site_id = &"home"
	g.boss_site_id = entry
	return g


static func lookup(extra: Array = []) -> ContentLookup:
	var l := ContentLookup.new().add_registry(ContentRegistry)
	for r in extra:
		l.add(r)
	return l
