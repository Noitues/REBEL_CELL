class_name TagReads
extends RefCounted
## SY19 (prototype TS-B, lever tagHooks): the 13 payoff reads that go through the tag tables instead of object names
## (docs/design/v2/TAG_READS.md rows SAME: W1, R1, R1b, 8 chain groups, U1, K1). Every function takes `on` (the lever
## value): 1 = read the tag, 0 = the old name read (v59-2). By construction (TAG_READS.md; tests/unit/test_sy19_tag_reads.gd
## proves it over every object) both select the same objects, so no replay changes. The ten DIFF rows are NOT here: they
## stay on names at both values.
## The tables are the vocabulary's legacy_map (tags.json: fight_tag_to_family, raid_role_to_family, weapon_type_to_axis).

const COLORLESS := "COLORLESS"
const AXIS_PATTERN := "fire_pattern"
const AXIS_DAMAGE_TAG := "damage_tags"
## The three fight tags that name a family of their own in the three card-kind reads (K1).
const FAM_MARK := "MARK"
const FAM_FOLLOW_UP := "FOLLOW-UP"
const FAM_REWIRE := "REWIRE"
## The raid role families of R1.
const FAM_VIRUS := "VIRUS"
const FAM_ENERGY := "ENERGY"
## SY25 (FX1): the family BLOCK and MEND share, and the fight family the JAM payoffs read.
const FAM_REFLECT := "REFLECT"
const FAM_JAM := "JAM"

static var _legacy: Dictionary = {}


static func _map(name: String) -> Dictionary:
	if _legacy.is_empty():
		var v: BTagVocabData = TagVocab.vocab()
		_legacy = v.legacy_map if v != null else {}
	return _legacy.get(name, {})


## Forgets the cached tables (tests that load another vocabulary).
static func reset() -> void:
	_legacy = {}


## The family of a fight card tag (kind): "" when it names none.
static func fight_family(kind: String) -> String:
	return String(_map("fight_tag_to_family").get(kind, ""))


## The family of a raid role: "" for DAMAGE (colorless) and for an unknown role.
static func role_family(role: String) -> String:
	var f: String = String(_map("raid_role_to_family").get(role, ""))
	return "" if f == COLORLESS else f


## W1: does this weapon's type tag row hold type `t`: as a fire pattern or damage tag of the row (on 1), or the name (0).
static func weapon_has(type_tags: PackedStringArray, t: String, on: int) -> bool:
	if on == 0:
		return type_tags.has(t)
	var axis: Dictionary = _map("weapon_type_to_axis")
	var want: String = String(axis.get(t, ""))
	if want == "":
		return false
	for x in type_tags:
		if x == t and String(axis.get(x, "")) == want:
			return true
	return false


## K1: the card kinds the three payoffs read (MARK -> MARK, CHAIN -> FOLLOW-UP, POWER -> REWIRE); any other kind is read by name.
const K1_KINDS: Array[String] = ["MARK", "CHAIN", "POWER"]


## K1: is a card of kind `def_kind` the kind `named` (a data row or a rule names it): by family for a K1 kind (on 1), else the names.
static func kind_named(def_kind: String, named: String, on: int) -> bool:
	if on != 0 and K1_KINDS.has(named):
		return fight_family(def_kind) == fight_family(named)
	return def_kind == named


## K1: how many cards of kind `named` were played (`kinds`: kind -> count): the family's count for a K1 kind (on 1), else the name's.
static func kind_played(kinds: Dictionary, named: String, on: int) -> int:
	if on != 0 and K1_KINDS.has(named):
		return kind_count(kinds, fight_family(named), named, on)
	return int(kinds.get(named, 0))


## K1: is this card kind (fight tag) of family `fam` (on 1), or equal to the old kind name `old` (0).
static func kind_is(kind: String, fam: String, old: String, on: int) -> bool:
	return fight_family(kind) == fam if on != 0 else kind == old


## K1: the cards of a family played this fight / turn: `kinds` is {kind: count}; on 1 the counts of every tag of the family.
static func kind_count(kinds: Dictionary, fam: String, old: String, on: int) -> int:
	if on == 0:
		return int(kinds.get(old, 0))
	var n: int = 0
	var keys: Array = kinds.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		if fight_family(String(k)) == fam:
			n += int(kinds[k])
	return n


## R1 / R1b: do these raid roles include one of family `fam` (on 1), or the role named `old` (0).
static func roles_have(roles: Array, fam: String, old: String, on: int) -> bool:
	if on == 0:
		return roles.has(old)
	for r in roles:
		if role_family(String(r)) == fam:
			return true
	return false


## C (8 chain groups): a role group is read by family only when it is family-exact (every role of a family it names is in
## the group); REFLECT holds BLOCK and MEND, DAMAGE has no family, so a group naming one alone is not.
static func group_exact(group: Array, reads2: int = 0) -> bool:
	var rf: Dictionary = _map("raid_role_to_family")
	for r in group:
		var f: String = role_family(String(r))
		if f == "":
			return false
		if reads2 != 0 and f == FAM_REFLECT:  # SY25 (FX1, tagReads2): REFLECT is exempt, BLOCK and MEND are one group
			continue
		for q in rf.keys():
			if role_family(String(q)) == f and not group.has(q):
				return false
	return true


## C: does the crew's role set `have` (role -> true) meet the chain group `group`: by family for an exact group (on 1),
## by role name for the others and at 0.
static func group_met(have: Dictionary, group: Array, on: int, reads2: int = 0) -> bool:
	if on == 0 or not group_exact(group, reads2):
		for r in group:
			if have.has(String(r)):
				return true
		return false
	var fams: Dictionary = {}
	for r in have.keys():
		fams[role_family(String(r))] = true
	for r in group:
		if fams.has(role_family(String(r))):
			return true
	return false


## U1 (TANK talent): an enemy is a tank when its armor is above 0 (on 1), or its unit letter is in the tank list (0).
static func is_tank(armor: int, unit_letter: String, tank_letters: Array, on: int) -> bool:
	return armor > 0 if on != 0 else tank_letters.has(unit_letter)


## SY25 / SY27 / U2 (SKEET talent, ANTIAIR mod "Flak Rounds"; FX1 / FX2 tagReads2): an enemy is hit when it carries one of the
## `skeet_tags` (FLYING = `air`, FAST = `fast`) at 1, or its unit letter is in the skeet list (the Bike and the Drone) at 0.
static func is_skeet_target(air: bool, fast: bool, unit_letter: String, skeet_letters: Array, skeet_tags: Array, reads2: int) -> bool:
	if reads2 == 0:
		return skeet_letters.has(unit_letter)
	return (air and skeet_tags.has("FLYING")) or (fast and skeet_tags.has("FAST"))


## SY25 / K2 (ROOT ACCESS draw, SNARE weak; FX1 tagReads2): a card is a disabler when its fight tag is in family JAM (1), or
## its row carries the name tag `named` (0). Any tag other than `disabler` is read by name at both values.
static func is_disabler(kind: String, tags: PackedStringArray, named: String, reads2: int) -> bool:
	if reads2 != 0 and named == "disabler":
		return fight_family(kind) == FAM_JAM
	return tags.has(named)


## SY35 (prototype PGA2, Q5): the engine reads a card's TAGS, never its name, for TWIN (breach), U_KEY (splice), BACKDOOR (backdoor_ok), GYROSTAB (nudge),
## LONGNUDGE / SNAPNUDGE (spin), ROOTACCESS / SNARE (disabler) and SHAPED / CLUSTERPACK (aoe, the keyword AREA). Each tag selects exactly the cards the
## name read selected. `tags` is BCardData.tags (the export's `cards.json` tags); the `answer` marker is the ops row's own (`ops_tags`).
static func card_has(d: BCardData, tag: String) -> bool:
	return d.ops_tags.has(tag) if tag == "answer" else d.tags.has(tag)
