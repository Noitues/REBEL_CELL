class_name TakeoverContent
extends RefCounted
## Read-only access to the Campaign B content a Takeover fight reads, indexed by proto id (the ids the
## export, the goldens and the ops use), and the levers as one id -> value table (page `LV`). Loaded once;
## nothing here is ever written (CLAUDE.md rule 3).

const ROOT := "res://content/b"
## Lever domains in lookup order (an id present in two domains reads the fight one first).
const CONFIG_PATHS: Array[String] = [
	"res://content/config/b_fight_config.tres",
	"res://content/config/b_street_config.tres",
	"res://content/config/b_campaign_config.tres",
	"res://content/config/b_raid_config.tres",
]

var cards: Dictionary = {}
var wheels: Dictionary = {}
var rows: Dictionary = {}
var protocols: Dictionary = {}
var statuses: Dictionary = {}
var plans: Dictionary = {}
var plan_steps: Dictionary = {}
## v45 fight plans by proto id "wheel:row" (SY5; read with the fight lever planRule 1).
var fight_plans: Dictionary = {}
var uniques: Dictionary = {}
var implants: Dictionary = {}
var junk: Dictionary = {}
var talents: Dictionary = {}
## The 12 builds by proto id (the upgraded-implant riders are BBuildData.implant_up_ops).
var builds: Dictionary = {}
var rules: BTakeoverRulesData = null
var fight_config: BFightConfigData = null
## Street rules (labels, pools, asset keys; slice S5) and the class definitions by proto id.
var street_rules: BStreetRulesData = null
var classes: Dictionary = {}
## SY32 (C8): the reward offer table rows by proto id "<type>_<tier>" (BOfferRowData) and the event rows by proto id (BEventData).
var offer_rows: Dictionary = {}
var events: Dictionary = {}
## Lever id (page name) -> value.
var levers: Dictionary = {}
## SY26 (ENGINE_ORDER W): the AUTOCLAVE abilities in the page's B1ABIL order, {id, site} (tag vocabulary boss_ability_rows,
## `switched_off_by` = the tier 3 site that switches it off), and its fight plan (page B1PLAN: the BLOCK SERVER's plan with the
## WALL / SEAL steps replaced; a copy, the loaded plan is never changed).
var boss1_abilities: Array[Dictionary] = []
var boss1_plan: BFightPlanData = null
## SY34: the HQ boss pool (campaign_rules boss_pool, data/boss_pool.json), boss ids; one entry = no draw.
var boss_pool: PackedStringArray = PackedStringArray()

static var _shared: TakeoverContent = null


## SY12 (V57): the legacy goldens (golden_port, TakeoverFightConfig.proto_replay, tests only) were recorded at gap1129 0 (export README:
## replay env gap1129:0). Their v56 values of the levers the gap pass moved; the live game never reads this table.
const LEGACY_V56: Dictionary = {"gap1129": 0, "gap1130": 0, "gapC1": 0, "fireHardHp": 6, "fireSuppressN": 6, "b18Focus": 3, "b18Line": 6,
	"siteRaidHp25": 140, "siteRaidHp50": 90, "siteRaidHp75": 80, "siteRaidWavePct75": 60,
	"siteShield": 0, "siteRaidWavePct50": 74, "siteRaidHp100": 180, "siteRaidRounds100": 0,
	"junkGlitch": 1, "stickerFixed": 0, "aimRepair": 0, "hqRaidCapPct": 20, "mixRule": 0, "sheetFull": 0, "talentBoth": 0, "implantRaid": 0,
	"dmgTypeRule": 0, "shieldRule": 0, "behaviorRule": 0, "weaponC6": 0, "weaponC6b": 0, "boss1Ruled": 0, "tagReads2": 0, "bossProto": 0, "wheel2": 0, "scope2": 0, "implPrice2": 0, "assist2": 0, "implFree2": 0, "assistRaid": 0,
	"rarity5Rule": 0, "eventData": 0, "boss1Camp": 0}
static var _legacy_kept: Dictionary = {}


## Test-only: pins (on) or restores (off) the v56 values of LEGACY_V56 on the shared content's levers.
static func pin_legacy_levers(on: bool) -> void:
	if _shared == null and not on:
		return
	shared()
	if on and _legacy_kept.is_empty():
		for k in LEGACY_V56:
			_legacy_kept[k] = _shared.levers.get(k)
			_shared.levers[k] = LEGACY_V56[k]
	elif not on and not _legacy_kept.is_empty():
		for k in _legacy_kept:
			_shared.levers[k] = _legacy_kept[k]
		_legacy_kept = {}


## The shipped content, loaded on first use.
static func shared() -> TakeoverContent:
	if _shared == null:
		_shared = TakeoverContent.new()
		_shared.load_all()
	return _shared


## Loads every kind from content/b and the lever tables.
func load_all() -> void:
	cards = _load_kind("card")
	wheels = _load_kind("wheel")
	rows = _load_kind("strength_row")
	protocols = _load_kind("protocol")
	statuses = _load_kind("status")
	plans = _load_kind("plan")
	plan_steps = _load_kind("plan_step")
	fight_plans = _load_kind("fight_plan")
	uniques = _load_kind("unique")
	implants = _load_kind("implant")
	junk = _load_kind("junk")
	talents = _load_kind("talent")
	builds = _load_kind("build")
	var r: Dictionary = _load_kind("takeover_rules")
	rules = r.values()[0] if not r.is_empty() else null
	var cr: Dictionary = _load_kind("campaign_rules")
	boss_pool = (cr.values()[0] as BCampaignRulesData).boss_pool if not cr.is_empty() else PackedStringArray()
	var sr: Dictionary = _load_kind("street_rules")
	street_rules = sr.values()[0] if not sr.is_empty() else null
	classes = _load_kind("class")
	offer_rows = _load_kind("offer_row")
	events = _load_kind("event")
	boss1_abilities = TakeoverBoss1.abilities_of(load(TagVocab.VOCAB_PATH) as BTagVocabData)
	boss1_plan = TakeoverBoss1.plan_from(fight_plans.get(TakeoverBoss1.BASE_PLAN_KEY, null))
	for path in CONFIG_PATHS:
		var res: Resource = load(path)
		var ids: Dictionary = res.get_script().get_script_constant_map().get("PROTO_IDS", {})
		var fields: Array = ids.keys()
		IdSort.sort_ids(fields)
		for f in fields:
			var lid: String = ids[f]
			if not levers.has(lid):
				levers[lid] = res.get(f)
		if res is BFightConfigData:
			fight_config = res


## SY16 (page GAPLV / GAP30): the levers the V59a pass moved or added read their old value while the master lever is off.
## v56 values (gap1129 0): the new levers 0, powerConvMax 3, disWindowPer / Max 4 (t3aHp / t3bHp are not read at gap1129 0).
const GAP1129_OFF: Dictionary = {"t2Hp": 0, "t2Pro": 0, "t2Ctr": 0, "bossHpAdd": 0, "fwHp": 0, "gyHp": 0, "bkHp": 0, "nzHp": 0, "cnt3Pct": 0,
	"powerConvMax": 3, "disWindowPer": 4, "disWindowMax": 4, "t3aHp": 0, "t3bHp": 0}
## v58-3 values (gap1130 0, gap1129 1): the same, with the tier 3a / 3b integrity of V57 (5 / 6).
const GAP1130_OFF: Dictionary = {"t2Hp": 0, "t2Pro": 0, "t2Ctr": 0, "bossHpAdd": 0, "fwHp": 0, "gyHp": 0, "bkHp": 0, "nzHp": 0, "cnt3Pct": 0,
	"powerConvMax": 3, "disWindowPer": 4, "disWindowMax": 4, "t3aHp": 5, "t3bHp": 6}


## SY16: a copy of this content with some lever values replaced (the tables are shared, the lever table is its own). A session whose
## header levers set the master levers gap1129 / gap1130 plays its fights, street and rewards on this copy (page CL.gap1130).
func with_levers(over: Dictionary) -> TakeoverContent:
	var k := TakeoverContent.new()
	for p in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			k.set(String(p["name"]), get(String(p["name"])))
	k.levers = levers.duplicate()
	for id in over.keys():
		if k.levers.has(id):
			k.levers[id] = over[id]
	return k


## A lever value by its page id; fails loudly on an unknown id (the importer guarantees every op lever exists).
func lever(id: String) -> Variant:
	assert(levers.has(id), "unknown lever %s" % id)
	if GAP1130_OFF.has(id):
		if int(levers.get("gap1129", 1)) == 0:
			return GAP1129_OFF[id]
		if int(levers.get("gap1130", 1)) == 0:
			return GAP1130_OFF[id]
	return levers.get(id, 0)


## A lever as an int.
func lv(id: String) -> int:
	return int(lever(id))


## The card definition of a card proto id (cards and junk share the page's CARDS table).
func card(k: String) -> BCardData:
	return cards.get(k, null)


func _load_kind(kind: String) -> Dictionary:
	var out: Dictionary = {}
	var dir: String = ROOT.path_join(kind)
	var files: PackedStringArray = DirAccess.get_files_at(dir)
	var names: Array = Array(files)
	IdSort.sort_ids(names)
	for f in names:
		var fn: String = String(f).trim_suffix(".remap")
		if fn.get_extension() != "tres":
			continue
		var res: Resource = load(dir.path_join(fn))
		if res is BContentData:
			out[(res as BContentData).proto_id] = res
	return out
