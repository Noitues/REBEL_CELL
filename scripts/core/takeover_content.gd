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
## Lever id (page name) -> value.
var levers: Dictionary = {}

static var _shared: TakeoverContent = null


## SY12 (V57): the legacy goldens (golden_port, TakeoverFightConfig.proto_replay, tests only) were recorded at gap1129 0 (export README:
## replay env gap1129:0). Their v56 values of the levers the gap pass moved; the live game never reads this table.
const LEGACY_V56: Dictionary = {"gap1129": 0, "fireHardHp": 6, "fireSuppressN": 6, "b18Focus": 3, "b18Line": 6,
	"siteRaidHp25": 140, "siteRaidHp50": 90, "siteRaidHp75": 80, "siteRaidWavePct75": 60,
	"siteShield": 0, "siteRaidWavePct50": 74, "siteRaidHp100": 180, "siteRaidRounds100": 0,
	"junkGlitch": 1, "stickerFixed": 0, "aimRepair": 0, "hqRaidCapPct": 20, "mixRule": 0}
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
	var sr: Dictionary = _load_kind("street_rules")
	street_rules = sr.values()[0] if not sr.is_empty() else null
	classes = _load_kind("class")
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


## A lever value by its page id; fails loudly on an unknown id (the importer guarantees every op lever exists).
func lever(id: String) -> Variant:
	assert(levers.has(id), "unknown lever %s" % id)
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
