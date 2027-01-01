extends GutTest
## FWB28 (engine v24): the 29 coverage perks (8 majors, 7 minors, 6 new implants, DEAD MAN'S SWITCH, TRASH FILTER, PLATED CHASSIS, ETCHING ACID,
## SNAP NUDGE, RECLAIM, BALLAST, LAST LINE) are fight rules. The export's goldens prove each one (test_fwb1_golden replays them,
## test_fwb11_perks removes each from its fight); here: every one of them is held by a seeded street fight started through the adapter, the
## fight runs and replays the same, the forecast equals the real SEND IT, and the three integrity implants map onto the street fight's
## integrity (the free shield pips are not scaled by the seam's integrity scale, so BALLAST and RECLAIM give 1 pip each).

var seam: FwSeamConfigData = null
var content: FwContent = null
var shipped: FwCampaignMapData = null


func before_all() -> void:
	seam = FwSeamConfigData.shipped()
	content = FwContent.shared()
	shipped = FwCampaignMapData.shipped()


## The FIGHT rows the v24 export added (FWB34: the rows Campaign B carries as `fw_only` stickers / implants; derived from the content, no typed list).
func _new_rows() -> Array[FwPerkData]:
	var only: Dictionary = {}
	for id in BTalentWheelConfigData.shipped().w2_talents:
		if bool((BTalentWheelConfigData.shipped().w2_talents[id] as Dictionary).get("fw_only", false)):
			only[String(id)] = true
	var imp_only: Dictionary = {}
	for k in TakeoverContent.shared().implants:
		if (TakeoverContent.shared().implants[k] as BImplantData).fw_only:
			imp_only[String(k)] = true
	var out: Array[FwPerkData] = []
	var ids: Array = content.perks.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var p: FwPerkData = content.perks[id]
		if p.state != FwPerkData.STATE_FIGHT:
			continue
		if (p.kind == "IMPLANT" and imp_only.has(p.campaign_b_id)) or (["MAJOR", "MINOR"].has(p.kind) and only.has(p.proto_id)):
			out.append(p)
	return out


func _map_with(rows: Array[FwPerkData]) -> FwCampaignMapData:
	var m := FwCampaignMapData.new()
	m.talents = shipped.talents.duplicate()
	m.implants = shipped.implants.duplicate()
	for p in rows:
		if p.kind == "IMPLANT":
			m.implants[p.campaign_b_id] = p.proto_id
		else:
			m.talents[p.proto_id] = p.proto_id
	return m


func _node() -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = 3
	n.type = StreetNodeState.T_FIGHT
	n.arch = "intake"
	return n


func _op(p: FwPerkData) -> BOperativeState:
	var o := BOperativeState.new()
	o.id = 1
	o.cls = "HACKER"
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = "SWARMTAC"
	if p.kind == "MAJOR":
		(w["seg"] as Array)[0] = p.proto_id
	elif p.kind == "MINOR":
		(w["seg"] as Array)[3] = p.proto_id
	o.wheel = w
	return o


## A short seeded run: every turn the first two legal plays, then SEND IT; the forecast must equal the real result.
func _run(a: FwStreetAdapter, turns: int) -> Array:
	var ok: bool = true
	for t in range(turns):
		if a.is_over():
			break
		for q in range(2):
			var mv: Array = FwPlay.moves(a.state, a.content)
			if mv.is_empty():
				break
			FwPlay.play(a.state, a.content, int(mv[0]["h"]), int(mv[0]["i"]))
		var fc: Dictionary = FwResolver.forecast(a.state, a.content)
		var r: Dictionary = FwResolver.end_turn(a.state, a.content)
		if JSON.stringify(fc["board"]) != JSON.stringify(r["board"]) or JSON.stringify(fc["events"]) != JSON.stringify(r["events"]):
			ok = false
	return [JSON.stringify(FwFight.digest(a.state)), ok]


func test_the_export_adds_twenty_four_rules_campaign_carries_fw_only() -> void:
	assert_eq(_new_rows().size(), 24, "8 majors + 7 minors + 6 implants + I_RECLAIM, I_BALLAST, I_LASTLINE (the five waiting implants already have B ids)")
	var fight_rows: int = 0
	for p in content.perks.values():
		if (p as FwPerkData).state == FwPerkData.STATE_FIGHT:
			fight_rows += 1
	assert_eq(fight_rows, 105, "every perk the export marks FIGHT is a fight rule; only REGULATOR stays dropped")


func test_every_new_fight_perk_is_held_by_a_seeded_street_fight_and_replays_the_same() -> void:
	for p in _new_rows():
		var imps := PackedStringArray([p.campaign_b_id] if p.kind == "IMPLANT" else [])
		var m: FwCampaignMapData = _map_with([p])
		var a: FwStreetAdapter = FwStreetAdapter.start(_node(), _op(p), 30, 30, 4242, imps, seam, content, 0, m)
		var b: FwStreetAdapter = FwStreetAdapter.start(_node(), _op(p), 30, 30, 4242, imps, seam, content, 0, m)
		assert_true(a.state.pk.has(p.proto_id), "%s is held by the street fight" % p.proto_id)
		assert_true((FwFight.digest(a.state)[19] as Array).has(p.proto_id), "%s shows in the fight digest" % p.proto_id)
		assert_false(a.unhooked.has("WAIT") or a.unhooked.has("NOT_BUILT") or a.unhooked.has("DROP"), "%s is not left unhooked" % p.proto_id)
		var ra: Array = _run(a, 6)
		var rb: Array = _run(b, 6)
		assert_eq(ra[0], rb[0], "%s: the same seed gives the same fight" % p.proto_id)
		assert_true(ra[1], "%s: the forecast equals the real SEND IT" % p.proto_id)


func test_the_export_goldens_prove_each_new_perk() -> void:
	var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export_fourwedge/golden/index.json"))
	var proven: Dictionary = {}
	for f in idx["fights"]:
		for id in f.get("perks_proven", []):
			proven[String(id)] = true
	for p in _new_rows():
		assert_true(proven.has(p.proto_id), "%s has a golden fight that proves it" % p.proto_id)


func _street_fight(imp_ids: Array) -> FwStreetAdapter:
	var rows: Array[FwPerkData] = []
	var imps := PackedStringArray()
	for id in imp_ids:
		var p: FwPerkData = content.perks[id]
		rows.append(p)
		imps.append(p.campaign_b_id)
	return FwStreetAdapter.start(_node(), _op(rows[0]), 30, 30, 4242, imps, seam, content, 0, _map_with(rows))


func test_ballast_is_one_free_pip_and_the_integrity_scale_does_not_touch_it() -> void:
	var plain: FwStreetAdapter = FwStreetAdapter.start(_node(), _op(content.perks["I_BALLAST"]), 30, 30, 4242, PackedStringArray(), seam, content)
	var a: FwStreetAdapter = _street_fight(["I_BALLAST"])
	assert_eq(a.state.integrity_shields, plain.state.integrity_shields + 1, "BALLAST: +1 free pip (the free pips are not scaled by integrity_scale)")
	assert_eq(a.state.integrity_shields, content.cfg.int_block + 1)
	assert_eq(a.state.integrity, plain.state.integrity, "the mapped integrity does not move")
	assert_eq(a.state.integrity, seam.integrity_scale, "full run health = the seam's integrity scale")


func _take_one_of_mine(a: FwStreetAdapter) -> int:
	var j: int = -1
	for i in range(a.state.wedges.size()):
		if a.state.wedges[i].o == FwFight.OWNER_PLAYER and not a.state.wedges[i].core:
			j = i
			break
	a.state.wedges[j].hp = 0
	FwResolver.take(a.state, a.content, j)
	return j


func test_reclaim_restores_one_pip_once_a_fight_when_a_lost_wedge_is_retaken() -> void:
	var a: FwStreetAdapter = _street_fight(["I_RECLAIM"])
	var s: FwState = a.state
	var shields: int = s.integrity_shields
	var j: int = _take_one_of_mine(a)
	assert_eq(s.integrity_shields, shields - 1, "the lost wedge cost a pip")
	assert_true(s.fk.has("L%d" % j), "the slot the corp took is noted")
	s.wedges[j].hp = 0
	FwResolver.take(s, a.content, j)
	assert_eq(s.wedges[j].o, FwFight.OWNER_PLAYER, "retaken")
	assert_eq(s.integrity_shields, shields, "RECLAIM: +1 pip")
	# the second time the same slot is lost and retaken: no more (once a fight)
	s.wedges[j].hp = 0
	FwResolver.take(s, a.content, j)
	var low: int = s.integrity_shields
	s.wedges[j].hp = 0
	FwResolver.take(s, a.content, j)
	assert_eq(s.integrity_shields, low, "once a fight")


func test_last_line_gives_every_wedge_block_when_the_last_free_pip_goes() -> void:
	var a: FwStreetAdapter = _street_fight(["I_LASTLINE"])
	var s: FwState = a.state
	s.integrity_shields = 1
	for w in s.wedges:
		w.blk = 0
		w.kb = 0
	var j: int = _take_one_of_mine(a)
	assert_eq(s.integrity_shields, 0)
	for i in range(s.wedges.size()):
		var w: FwWedge = s.wedges[i]
		if w.o == FwFight.OWNER_PLAYER and i != j:
			assert_eq(w.blk, 2, "LAST LINE: 2 block on every wedge of yours")
			assert_eq(w.kb, 2, "kept through the corp's next turn")
		elif w.o == FwFight.OWNER_CORP:
			assert_eq(w.blk, 0)
	assert_eq(s.integrity, a.integ_start, "no integrity was lost: the pip came from the free shields")
