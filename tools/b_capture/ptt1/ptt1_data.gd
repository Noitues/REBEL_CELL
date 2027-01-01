extends RefCounted
## PTT1 sketch data: the real talents of one operative's class plus the any-class ones (read from content, read-only), as leaves
## {id, name, tag, bench}. Tiers, links and combos are HYPOTHETICAL here (no such data in content): see the sketch's NEEDS.

const POOL_N := 12
const OWN_MAX := 6


## The talents the sketch shows for operative `o`: the class's own first, then any-class ones, BENCH ones guaranteed in.
static func pool(gs: BCampaignSession, o: BOperativeState) -> Array[Dictionary]:
	var ids: Array = gs.RK.talents.keys()
	IdSort.sort_ids(ids)
	var own: Array[Dictionary] = []
	var any: Array[Dictionary] = []
	var bench: Array[Dictionary] = []
	for id in ids:
		var t: BTalentData = gs.RK.talents[id]
		var b: bool = gs.cell != null and not gs.cell.bench_of(String(id)).is_empty()
		var leaf := {"id": String(id), "name": ContentText.t(t, "display_name").to_upper(), "bench": b,
			"tag": "WAR" if t.class_id == o.cls else "INFO", "own": t.class_id == o.cls}
		if t.class_id == o.cls:
			own.append(leaf)
		elif t.class_id == "":
			if b:
				bench.append(leaf)
			any.append(leaf)
	var out: Array[Dictionary] = []
	for l in own.slice(0, OWN_MAX):
		out.append(l)
	for l in bench.slice(0, 2):  # the BENCH ones are in
		out.append(l)
	for l in any:
		if out.size() >= POOL_N:
			break
		if not out.has(l):
			out.append(l)
	return out
