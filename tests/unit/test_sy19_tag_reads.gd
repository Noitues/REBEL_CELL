extends GutTest
## SY19 (prototype TS-B, levers tagHooks and chargeState): each of the 13 SAME reads (docs/design/v2/TAG_READS.md) selects exactly the
## objects at tagHooks 1 (tag tables) that the name read selects at 0; the DIFF reads stay on names. And one CHARGED state record
## projects to the same `s.charges` entry as the inline push. The golden replays at both values are in test_raid_golden and
## test_takeover_golden_fights; this file is one proof per read group.

const ALL_ROLES: Array[String] = ["BLOCK", "MEND", "SLOW", "SHRED", "BOMBARD", "SNIPE", "REDIRECT", "ECON", "SUPPORT", "KIT", "DAMAGE", "TRAP", "RATE"]
const WEAPON_TYPES: Array[String] = ["AUTO", "HEAVY", "BUILD", "TECH", "EXPLOSIVE", "SILENT"]

var K: RaidContent = null
var C: TakeoverContent = null


func before_all() -> void:
	K = RaidContent.shared()
	C = TakeoverContent.shared()
	TagReads.reset()


func _roleset(mask: int) -> Dictionary:
	var have: Dictionary = {}
	for i in ALL_ROLES.size():
		if mask & (1 << i) != 0:
			have[ALL_ROLES[i]] = true
	return have


## W1: every weapon x every type tag.
func test_w1_weapon_type_tags_read_the_same_both_ways() -> void:
	var n: int = 0
	for wid in K.weapons.keys():
		var tags: PackedStringArray = (K.weapons[wid] as BWeaponData).type_tags
		for t in WEAPON_TYPES + ["SHORT", "NOSUCH"]:
			assert_eq(TagReads.weapon_has(tags, t, 1), TagReads.weapon_has(tags, t, 0), "%s %s" % [wid, t])
			n += 1
	assert_gt(n, 150, "25 weapons x the tags")
	# the weapon rows' own tag fields carry the same words (the importer's fire_pattern / damage_tags)
	for wid in K.weapons.keys():
		var w: BWeaponData = K.weapons[wid]
		for t in w.type_tags:
			# SY24 (C6): PRISM's type word RAMP is in no legacy map entry (the page map has the six old words); its row carries it as the fire pattern
			var axis: String = String((TagVocab.vocab().legacy_map["weapon_type_to_axis"] as Dictionary).get(t, "fire_pattern"))
			assert_true((w.get(axis) as Array).has(t), "%s: %s sits in its %s" % [wid, t, axis])


## R1 / R1b: every subset of the 13 raid roles.
func test_r1_role_families_read_the_same_both_ways() -> void:
	for mask in (1 << ALL_ROLES.size()):
		var roles: Array = _roleset(mask).keys()
		for p in [[TagReads.FAM_MARK, "SNIPE"], [TagReads.FAM_VIRUS, "SHRED"], [TagReads.FAM_ENERGY, "ECON"]]:
			assert_eq(TagReads.roles_have(roles, p[0], p[1], 1), TagReads.roles_have(roles, p[0], p[1], 0), "%s %d" % [p[1], mask])
	# the three roles are the only roles of their family (the premise of the read)
	for fam in [TagReads.FAM_MARK, TagReads.FAM_VIRUS, TagReads.FAM_ENERGY]:
		var n: int = 0
		for r in ALL_ROLES:
			if TagReads.role_family(r) == fam:
				n += 1
		assert_eq(n, 1, "%s holds one role" % fam)


## C: the 8 family-exact chain groups read by family give the name read's answer for every crew role set; the others stay on names.
func test_chain_groups_read_the_same_both_ways_and_the_diff_groups_stay_on_names() -> void:
	var groups: Dictionary = {}
	for cid in K.chains.keys():
		for grp in (K.chains[cid] as BChainData).need:
			var key: String = ",".join((grp as Array).map(func(r: Variant) -> String: return String(r)))
			groups[key] = grp
	var exact: int = 0
	for key in groups.keys():
		var grp: Array = groups[key]
		if TagReads.group_exact(grp):
			exact += 1
		for mask in (1 << ALL_ROLES.size()):
			var have: Dictionary = _roleset(mask)
			assert_eq(TagReads.group_met(have, grp, 1), TagReads.group_met(have, grp, 0), "group %s role set %d" % [key, mask])
	assert_eq(exact, 8, "8 of the chain role groups are family-exact (TAG_READS: C 8 groups SAME)")
	assert_eq(groups.size() - exact, 5, "5 distinct groups stay on names (the DIFF rows; TAG_READS counts one of them per chain)")
	assert_false(TagReads.group_exact(["BLOCK"]), "REFLECT holds BLOCK and MEND: a group naming one is a DIFF group")
	assert_false(TagReads.group_exact(["DAMAGE", "SNIPE"]), "DAMAGE has no family")


## U1: TANK reads armor above 0 (Heavy 1, Riot 2) = the old unit letters H, R.
func test_u1_tank_by_armor_is_the_old_letter_list() -> void:
	# SY23: the C5 units (A, Z, K, N) postdate the old letter list. Crawler K has armor 1, so it is a TANK by armor
	# (tagHooks 1, as the page) and not by the old letters (tagHooks 0). The equality holds for the pre-C5 units only.
	var tank: Array = K.raid_rules().unit_tags["tank"]
	var c5: Array = ["A", "Z", "K", "N"]
	for uid in K.units.keys():
		var u: BUnitData = K.units[uid]
		if c5.has(u.proto_id):
			continue
		assert_eq(TagReads.is_tank(u.armor, u.proto_id, tank, 1), TagReads.is_tank(u.armor, u.proto_id, tank, 0), "unit %s" % u.proto_id)
	var k: BUnitData = K.units["K"]
	assert_true(TagReads.is_tank(k.armor, k.proto_id, tank, 1), "Crawler is a tank by armor")


## K1: every card kind of the content against the three read kinds, and the played-count of a family.
func test_k1_card_kinds_read_the_same_both_ways() -> void:
	var kinds: Dictionary = {}
	for cid in C.cards.keys():
		kinds[(C.cards[cid] as BCardData).kind] = true
	for kd in kinds.keys():
		for named in TagReads.K1_KINDS + ["DRAW", "BLOCK", "ATTACK"]:
			assert_eq(TagReads.kind_named(String(kd), named, 1), TagReads.kind_named(String(kd), named, 0), "%s is %s" % [kd, named])
	var played: Dictionary = {"MARK": 2, "CHAIN": 1, "DRAW": 4, "POWER": 3}
	for named in TagReads.K1_KINDS + ["DRAW"]:
		assert_eq(TagReads.kind_played(played, named, 1), TagReads.kind_played(played, named, 0), "played %s" % named)
	assert_eq(TagReads.fight_family("MARK"), "MARK")
	assert_eq(TagReads.fight_family("CHAIN"), "FOLLOW-UP")
	assert_eq(TagReads.fight_family("POWER"), "REWIRE")


## chargeState: one CHARGED record projects to the entry the inline push makes (key order included), for every kind of charge.
func test_charged_record_projects_to_the_inline_entry() -> void:
	for kind in ["bomb", "lock"]:
		for turns in [1, 2, 3]:
			for value in [3, 5, 8]:
				for sp in ([0, 2] if kind == "bomb" else [0]):
					var rec: Dictionary = TakeoverCharge.record(4, turns, value, sp, kind)
					assert_eq(rec["state_id"], "CHARGED")
					assert_eq(rec["owner"], "us", "owner exists for corp-side charges later")
					var inline: Dictionary = {"i": 4, "left": turns, "dmg": value, "sp": sp, "k": kind} if kind == "bomb" else {"i": 4, "left": turns, "hp": value, "k": kind}
					var proj: Dictionary = TakeoverCharge.project(rec)
					assert_eq(JSON.stringify(proj), JSON.stringify(inline), "same entry, same key order")
					assert_eq(TakeoverCharge.of_entry(inline)["value"], value)


## chargeState 1 and 0 push the same entries through set_charge; the two named hook points exist in the vocabulary.
func test_set_charge_matches_at_both_lever_values() -> void:
	var by_value: Array = []
	for on in [0, 1]:
		var s := TakeoverState.new()
		s.cfg = TakeoverFightConfig.new()
		s.cfg.charge_state = on
		var x: TakeoverOpContext = TakeoverOpContext.make(s, C)
		TakeoverCharge.set_charge(s, x, 3, 2, 8, 2, "bomb")
		TakeoverCharge.set_charge(s, x, 5, 1, 4, 0, "lock")
		TakeoverCharge.detonate(s, x, s.charges[0])
		by_value.append(JSON.stringify(s.charges))
	assert_eq(by_value[0], by_value[1], "s.charges is the same projection")
	var hooks: PackedStringArray = (load("res://content/b/op_vocabulary/b_op_vocabulary.tres") as BOpVocabularyData).hooks
	assert_true(hooks.has(TakeoverCharge.HOOK_SET) and hooks.has(TakeoverCharge.HOOK_DETONATE), "charge.set and charge.detonate are named hook points")
