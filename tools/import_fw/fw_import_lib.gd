extends RefCounted
## Four-wedge importer library (integration plan B1). Reads tools/proto_web/export_fourwedge/data/*.json, builds the content rows in
## memory (kind, id, schema script, typed fields), writes them as content/fourwedge/<kind>/fw_<kind>_<id>.tres (config:
## content/fourwedge/fw_config.tres) and, for the check, reads them back and compares counts and a content hash per kind.
## Rows are sorted by id; the same export gives the same bytes; any unknown field or id is an error (exit 1 in the callers).

const DEFAULT_EXPORT: String = "res://tools/proto_web/export_fourwedge/"
const DEFAULT_CONTENT: String = "res://content/fourwedge/"
## The generator constants live in the export's rng.json as source text; the importer checks the text still holds them.
const RNG_SEED_MUL: int = 2654435761
const RNG_STEP: int = 0x6D2B79F5
const SCRIPTS: Dictionary = {
	"card": "res://scripts/data/fw_card_data.gd",
	"status": "res://scripts/data/fw_status_data.gd",
	"state": "res://scripts/data/fw_state_data.gd",
	"family": "res://scripts/data/fw_family_data.gd",
	"target": "res://scripts/data/fw_target_data.gd",
	"enemy": "res://scripts/data/fw_enemy_data.gd",
	"config": "res://scripts/data/fw_config_data.gd",
	"perk": "res://scripts/data/fw_perk_data.gd",
	"map": "res://scripts/data/fw_campaign_map_data.gd",
	"guide": "res://scripts/data/fw_guide_data.gd",
	"boss": "res://scripts/data/fw_boss_data.gd",
}
## Kinds written as one file at the content root (not a folder of rows).
const SINGLE_FILES: Dictionary = {"config": "fw_config.tres", "map": "fw_campaign_map.tres", "guide": "fw_guide.tres", "boss": "fw_boss.tres"}
## FWB12: where the Campaign B ids the map covers live (the wheel2 stickers, the implants).
const B_TALENT_CONFIG: String = "res://content/config/b_talent_wheel_config.tres"
const B_IMPLANT_DIR: String = "res://content/b/implant/"
const TALENT_KINDS: Array = ["SIGNATURE", "MAJOR", "MINOR", "CROSS_TRAINED"]
const CFG_FIELDS: Dictionary = {
	"energy": "energy", "hand": "hand", "pHp": "p_hp", "flipHp": "flip_hp", "amp": "amp", "markBonus": "mark_bonus", "stMax": "st_max",
	"enrMax": "enr_max", "enrLift": "enr_lift", "fortify": "fortify", "followMax": "follow_max", "blastMax": "blast_max", "spike": "spike",
	"bulkhead": "bulkhead", "integrity": "integrity", "intHp": "int_hp", "intBlock": "int_block", "overdraw": "overdraw", "execHp": "exec_hp",
	"triage": "triage",
	"paint": "paint", "bootstrap": "bootstrap", "overdrive": "overdrive", "battery": "battery", "haywire": "haywire", "haywireNeedle": "haywire_needle", "firestorm": "firestorm", "blackout": "blackout", "counter": "counter", "shortCircuit": "short_circuit", "feedback": "feedback", "deadline": "deadline", "amplifier": "amplifier", "spoils": "spoils", "lifeline": "lifeline", "focus": "focus", "follow": "follow", "momentum": "momentum", "hot": "hot", "probe": "probe", "cascade": "cascade", "sterile": "sterile", "bootJam": "boot_jam", "bootJamNeedle": "boot_jam_needle",
	"exposed": "exposed", "weakened": "weakened", "exploit": "exploit", "sideEffect": "side_effect",
	"deadHand": "dead_hand", "deadAir": "dead_air", "suite": "suite", "uqPay": "uq_pay", "firstStrike": "first_strike", "firstStrikeCut": "first_strike_cut",
	"fragileHp": "fragile_hp", "fragileTurns": "fragile_turns", "wildfire": "wildfire", "corpHp": "corp_hp", "echoHp": "echo_hp", "strikeHp": "strike_hp",
	"harden": "harden", "doubleTapEnr": "double_tap_enr", "nexusCost": "nexus_cost", "brand": "brand", "brandWeak": "brand_weak", "twinHand": "twin_hand", "thorns": "thorns",
	"asGun": "as_gun", "asCharge": "as_charge", "asJam": "as_jam", "asBlock": "as_block",
}
const OWNER_LETTER: Dictionary = {"PLAYER": "P", "CORP": "C"}

var export_dir: String = DEFAULT_EXPORT
## Row = {"kind": String, "id": String, "fields": Dictionary}, sorted by (kind, id).
var rows: Array = []
var errors: PackedStringArray = PackedStringArray()
var _data: Dictionary = {}


## Reads the export json files. False (with errors) when one is missing or unparsable.
func load_export(dir: String) -> bool:
	export_dir = dir if dir.ends_with("/") else dir + "/"
	for name in ["cards", "statuses", "families", "targets", "enemies", "config", "rng", "export_info", "talents", "implants", "uniques", "guide", "boss", "rack"]:
		var path: String = export_dir + "data/%s.json" % name
		if not FileAccess.file_exists(path):
			errors.append("missing %s" % path)
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (parsed is Dictionary):
			errors.append("%s does not parse as an object" % path)
			continue
		_data[name] = parsed
	return errors.is_empty()


## Builds every row from the loaded export. False (with errors) on any unknown field or inconsistency.
func build() -> bool:
	rows.clear()
	_cards()
	_statuses()
	_families()
	_targets()
	_enemies()
	_config()
	_perks()
	_campaign_map()
	_guide()
	_boss()
	var info: Dictionary = _data["export_info"]
	for pair in [["card", "cards"], ["status", "statuses"], ["enemy", "enemies"], ["family", "families"]]:
		var n: int = 0
		for r in rows:
			if r["kind"] == pair[0]:
				n += 1
		if n != int(info[pair[1]]):
			errors.append("%s: %d rows, export_info says %d" % [pair[0], n, int(info[pair[1]])])
	var fight_perks: int = 0
	for r in rows:
		if r["kind"] == "perk" and r["fields"]["state"] == "FIGHT":
			fight_perks += 1
	if fight_perks != int(info["perks_fight"]):
		errors.append("perk: %d FIGHT rows, export_info says %d" % [fight_perks, int(info["perks_fight"])])
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["kind"]) + String(a["id"]) < String(b["kind"]) + String(b["id"]))
	return errors.is_empty()


func _row(kind: String, proto_id: String, fields: Dictionary) -> void:
	var id: String = "fw_%s_%s" % [kind, _slug(proto_id)]
	fields["id"] = StringName(id)
	fields["proto_id"] = proto_id
	rows.append({"kind": kind, "id": id, "fields": fields})


static func _slug(s: String) -> String:
	var out: String = ""
	for ch in s.to_lower():
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	return out


static func _ps(a: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for v in a:
		out.append(String(v))
	return out


static func _pi(a: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for v in a:
		out.append(int(v))
	return out


## Fails on a key in `d` that is not in `known`.
func _only(d: Dictionary, known: Array, what: String) -> void:
	for k in d.keys():
		if not known.has(k):
			errors.append("%s: unknown field '%s'" % [what, k])


func _cards() -> void:
	var known: Array = ["id", "name", "cost", "rarity", "plays_as", "kind", "target", "family", "tags", "only_on", "exhaust", "converts_to",
		"is_status", "rule_text", "readings", "face"]
	var cards: Dictionary = (_data["cards"] as Dictionary).get("cards", {})
	for cid in cards.keys():
		var c: Dictionary = cards[cid]
		_only(c, known, "card " + String(cid))
		_row("card", String(cid), {
			"display_name": String(c["name"]), "cost": 0 if c["cost"] is String else int(c["cost"]), "cost_x": c["cost"] is String,
			"rarity": String(c["rarity"]), "plays_as": String(c["plays_as"]),
			"kind": String(c["kind"]), "target": String(c["target"]), "family": String(c["family"]), "tags": _ps(c["tags"]),
			"only_on": String(c["only_on"]), "exhaust": bool(c["exhaust"]), "converts_to": String(c["converts_to"]),
			"is_status": bool(c["is_status"]), "rule_text": String(c["rule_text"]), "readings": _ps(c.get("readings", []) if c.get("readings") != null else []), "face": c["face"],
		})


func _statuses() -> void:
	var d: Dictionary = _data["statuses"]
	var sts: Dictionary = d["statuses"]
	for sid in sts.keys():
		var s: Dictionary = sts[sid]
		_only(s, ["reading", "helps", "family", "leaves", "hook", "sides"], "status " + String(sid))
		_row("status", String(sid), {"reading": int(s["reading"]), "helps": int(s.get("helps", 0)), "family": String(s["family"]), "leaves": String(s["leaves"]),
			"hook": String(s["hook"]), "sides": String(s["sides"])})
	var order: int = 0
	for st in d["wedge_states"]:
		_only(st, ["id", "when", "means"], "state " + String(st.get("id", "?")))
		_row("state", String(st["id"]), {"order": order, "when": String(st["when"]), "means": String(st["means"])})
		order += 1


func _families() -> void:
	var fams: Dictionary = (_data["families"] as Dictionary)["families"]
	for fid in fams.keys():
		var f: Dictionary = fams[fid]
		_only(f, ["id", "name", "cls", "signature", "grow", "idea", "counter_enemy"], "family " + String(fid))
		_row("family", String(fid), {"display_name": String(f["name"]), "cls": String(f["cls"]), "signature": String(f["signature"]),
			"grow": _ps(f["grow"]), "idea": String(f["idea"]), "counter_enemy": String(f["counter_enemy"])})


## Talents (signatures, majors, minors, the cross-trained rows), implants and uniques: one FwPerkData row each, ids unique across all.
func _perks() -> void:
	var t: Dictionary = _data["talents"]
	var seen: Dictionary = {}
	for r in t["signatures"]:
		_only(r, ["id", "kind", "state", "family", "family_name", "cls", "card", "sig_number", "sig_reach"], "signature " + String(r.get("id", "?")))
		_perk_row(seen, r, {"kind": "SIGNATURE", "state": String(r["state"]), "display_name": String(r["family_name"]), "family": String(r["family"]),
			"cls": String(r["cls"]), "card": String(r["card"]), "sig_number": String(r["sig_number"]), "sig_reach": String(r["sig_reach"])})
	for part in [t["majors"], t["minors"], (_data["implants"] as Dictionary)["implants"]]:
		for r in part:
			_only(r, ["id", "campaign_b_id", "name", "kind", "state", "n", "n2", "line", "hook"], "perk " + String(r.get("id", "?")))
			var f: Dictionary = {"campaign_b_id": String(r["campaign_b_id"]), "display_name": String(r["name"]), "kind": String(r["kind"]),
				"state": String(r["state"]), "n": int(r["n"]), "n2": int(r["n2"]), "line": String(r["line"])}
			f.merge(_hook(r["hook"]))
			_perk_row(seen, r, f)
	for r in (t["cross_trained"] as Dictionary)["rows"]:
		_only(r, ["id", "adds_card", "of_signature"], "cross-trained " + String(r.get("id", "?")))
		_perk_row(seen, r, {"kind": "CROSS_TRAINED", "state": "INPUT", "adds_card": String(r["adds_card"]), "of_signature": String(r["of_signature"])})
	for r in (_data["uniques"] as Dictionary)["uniques"]:
		_only(r, ["id", "card", "name", "cls", "family", "state", "plays_as", "line", "cost", "cost_when", "adds_card"], "unique " + String(r.get("id", "?")))
		_perk_row(seen, r, {"display_name": String(r["name"]), "cls": String(r["cls"]), "kind": "UNIQUE", "state": String(r["state"]), "line": String(r["line"]),
			"card": String(r["card"]), "family": String(r["family"]), "cost_line": String(r["cost"]), "cost_when": String(r["cost_when"]),
			"adds_card": String(r["adds_card"])})


## FWB12: the Campaign B id -> perk row table (FwCampaignMapData). A wheel2 sticker maps to the talent row of the same export id; an
## implant to the IMPLANT row whose campaign_b_id is its id. A Campaign B id with no row is an import error (never a silent drop).
func _campaign_map() -> void:
	var by_talent: Dictionary = {}
	var by_implant: Dictionary = {}
	for r in rows:
		if r["kind"] != "perk":
			continue
		var f: Dictionary = r["fields"]
		if TALENT_KINDS.has(f["kind"]):
			by_talent[String(f["proto_id"])] = String(f["proto_id"])
		elif f["kind"] == "IMPLANT":
			by_implant[String(f["campaign_b_id"])] = String(f["proto_id"])
	var talents: Dictionary = {}
	var wc: Resource = ResourceLoader.load(B_TALENT_CONFIG, "", ResourceLoader.CACHE_MODE_IGNORE)
	if wc == null:
		errors.append("map: cannot load %s" % B_TALENT_CONFIG)
		return
	var tids: Array = (wc.get("w2_talents") as Dictionary).keys()
	IdSort.sort_ids(tids)
	for t in tids:
		if not by_talent.has(String(t)):
			errors.append("map: Campaign B talent %s has no four-wedge row" % t)
			continue
		talents[String(t)] = by_talent[String(t)]
	var implants: Dictionary = {}
	var d: DirAccess = DirAccess.open(B_IMPLANT_DIR)
	if d == null:
		errors.append("map: cannot open %s" % B_IMPLANT_DIR)
		return
	var names: Array = Array(d.get_files())
	IdSort.sort_ids(names)
	for fn in names:
		if not String(fn).ends_with(".tres"):
			continue
		var res: Resource = ResourceLoader.load(B_IMPLANT_DIR + fn, "", ResourceLoader.CACHE_MODE_IGNORE)
		var k: String = String(res.get("proto_id")) if res != null else ""
		if not by_implant.has(k):
			errors.append("map: Campaign B implant %s has no four-wedge row" % (k if k != "" else fn))
			continue
		implants[k] = by_implant[k]
	_row("map", "main", {"talents": talents, "implants": implants})


func _hook(h: Dictionary) -> Dictionary:
	_only(h, ["trigger", "filters", "verb", "scaler"], "hook")
	return {"hook_trigger": String(h["trigger"]), "hook_filters": _ps(h["filters"]), "hook_verb": String(h["verb"]), "hook_scaler": String(h["scaler"])}


func _perk_row(seen: Dictionary, r: Dictionary, fields: Dictionary) -> void:
	var pid: String = String(r["id"])
	if seen.has(pid):
		errors.append("perk: duplicate id %s" % pid)
	seen[pid] = true
	var full: Dictionary = {"campaign_b_id": "", "display_name": "", "kind": "", "state": "", "n": 0, "n2": 0, "line": "", "hook_trigger": "",
		"hook_filters": PackedStringArray(), "hook_verb": "", "hook_scaler": "", "family": "", "cls": "", "card": "", "sig_number": "",
		"sig_reach": "", "adds_card": "", "of_signature": "", "cost_line": "", "cost_when": ""}
	full.merge(fields, true)
	_row("perk", pid, full)


func _targets() -> void:
	var t: Dictionary = (_data["targets"] as Dictionary)["targets"]
	for tid in t.keys():
		_row("target", String(tid), {"text": String(t[tid])})


func _enemies() -> void:
	var known: Array = ["id", "name", "tier", "wedge_hp", "walls", "signature_status", "power", "power_text", "layout", "spins", "opening",
		"loop", "enrage_from", "guide", "boss"]
	var es: Dictionary = (_data["enemies"] as Dictionary)["enemies"]
	for eid in es.keys():
		var e: Dictionary = es[eid]
		_only(e, known, "enemy " + String(eid))
		var owners := PackedStringArray()
		var types := PackedStringArray()
		for i in range((e["layout"] as Array).size()):
			var cell: Dictionary = e["layout"][i]
			if int(cell["slot"]) != i or not OWNER_LETTER.has(cell["owner"]):
				errors.append("enemy %s: layout cell %d malformed" % [eid, i])
				continue
			owners.append(OWNER_LETTER[cell["owner"]])
			types.append(String(cell["type"]))
		_row("enemy", String(eid), {
			"display_name": String(e["name"]), "tier": String(e["tier"]), "wedge_hp": int(e["wedge_hp"]), "walls": _pi(e.get("walls", [])),
			"signature_status": String(e["signature_status"]), "power": String(e["power"]), "power_text": String(e["power_text"]),
			"layout_owner": owners, "layout_type": types, "spins": _pi(e["spins"]), "opening": _script(e["opening"]), "loop": _script(e["loop"]),
			"enrage_from": int(e["enrage_from"]), "guide": bool(e.get("guide", false)), "boss": String(e.get("boss", "")),
		})


## v25: the guided first fight (guide.json) as one row: the enemy must exist and be a `guide` enemy, the deck and the forced cards are cards.
func _guide() -> void:
	var g: Dictionary = _data["guide"]
	_only(g, ["note", "enemy", "deck", "steps", "after"], "guide")
	var es: Dictionary = (_data["enemies"] as Dictionary)["enemies"]
	var eid: String = String(g["enemy"])
	if not es.has(eid) or not bool(es[eid].get("guide", false)):
		errors.append("guide: '%s' is not a guide enemy" % eid)
	var cards: Dictionary = (_data["cards"] as Dictionary).get("cards", {})
	for k in g["deck"]:
		if not cards.has(String(k)):
			errors.append("guide: deck card '%s' is unknown" % k)
	var steps: Array = []
	for st in g["steps"]:
		_only(st, ["t", "do", "k", "i", "at", "line", "pre"], "guide step")
		var row: Dictionary = {"t": int(st["t"]), "do": String(st["do"]), "at": String(st["at"]), "line": String(st["line"]), "pre": []}
		if st.has("k"):
			row["k"] = String(st["k"])
			row["i"] = int(st["i"])
			if not cards.has(row["k"]):
				errors.append("guide: step card '%s' is unknown" % row["k"])
		for p in st.get("pre", []):
			row["pre"].append({"at": String(p["at"]), "line": String(p["line"])})
		steps.append(row)
	var after: Array = []
	for a in g["after"]:
		var arow: Dictionary = {"at": String(a["at"]), "line": String(a["line"])}
		if a.has("t"):
			arow["t"] = int(a["t"])
		after.append(arow)
	_row("guide", "main", {"enemy": eid, "deck": _ps(g["deck"]), "steps": steps, "after": after})


## v26: the HQ boss rules and the bench assists (boss.json) as one row; every boss enemy must name a boss that exists.
func _boss() -> void:
	var b: Dictionary = _data["boss"]
	_only(b, ["note", "boss", "order", "assists", "assist_numbers"], "boss")
	var bosses: Dictionary = {}
	for bid in (b["boss"] as Dictionary).keys():
		var r: Dictionary = b["boss"][bid]
		_only(r, ["bars", "ph2", "ph3", "quar", "quar3b", "late", "life", "mend", "abilities", "sites", "names", "lines"], "boss " + String(bid))
		bosses[String(bid)] = {"bars": _pi(r["bars"]), "ph2": int(r["ph2"]), "ph3": int(r["ph3"]), "quar": _pi(r["quar"]), "quar3b": int(r["quar3b"]),
			"late": int(r["late"]), "life": _pi(r["life"]), "mend": int(r["mend"]), "abilities": _ps(r["abilities"]), "sites": _sd(r["sites"]),
			"names": _sd(r["names"]), "lines": _sd(r["lines"])}
	var es: Dictionary = (_data["enemies"] as Dictionary)["enemies"]
	for eid in es.keys():
		var bn: String = String(es[eid].get("boss", ""))
		if bn != "" and not bosses.has(bn):
			errors.append("enemy %s: boss '%s' is not in boss.json" % [eid, bn])
	var assists: Dictionary = {}
	for cls in (b["assists"] as Dictionary).keys():
		var a: Dictionary = b["assists"][cls]
		_only(a, ["tg", "line"], "assist " + String(cls))
		assists[String(cls)] = {"tg": String(a["tg"]), "line": String(a["line"])}
	var cfg: Dictionary = (_data["config"] as Dictionary)["cfg"]
	var nums: Dictionary = b["assist_numbers"]
	for pair in [["GUNNER", "asGun"], ["SAPPER", "asCharge"], ["HACKER", "asJam"], ["FIXER", "asBlock"]]:
		if int(nums.get(pair[0], -1)) != int(cfg.get(pair[1], -2)):
			errors.append("boss.json assist_numbers %s differs from config %s" % [pair[0], pair[1]])
	_row("boss", "main", {"bosses": bosses, "order": _pi(b["order"]), "assists": assists})


static func _sd(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in d.keys():
		out[String(k)] = String(d[k])
	return out


## The export's `elites` list (enemies.json), checked against the enemy rows: each one an enemy of tier ELITE, no duplicates.
func _elites() -> PackedStringArray:
	var ed: Dictionary = _data["enemies"]
	var out := PackedStringArray()
	if not ed.has("elites") or (ed["elites"] as Array).is_empty():
		errors.append("enemies.json has no `elites` list")
		return out
	for e in ed["elites"]:
		var eid: String = String(e)
		if not (ed["enemies"] as Dictionary).has(eid) or String(ed["enemies"][eid]["tier"]) != "ELITE":
			errors.append("elites: '%s' is not an enemy of tier ELITE" % eid)
		elif out.has(eid):
			errors.append("elites: '%s' twice" % eid)
		else:
			out.append(eid)
	return out


## v27: the street-end racks (rack.json `racks`, in engine order): each an enemy of tier RACK, no duplicates; the rack order's multiplier.
func _racks() -> PackedStringArray:
	var rk: Dictionary = _data["rack"]
	var es: Dictionary = (_data["enemies"] as Dictionary)["enemies"]
	var out := PackedStringArray()
	if not rk.has("racks") or (rk["racks"] as Array).is_empty() or not rk.has("multiplier"):
		errors.append("rack.json has no `racks` list or `multiplier`")
		return out
	for e in rk["racks"]:
		var eid: String = String(e)
		if not es.has(eid) or String(es[eid]["tier"]) != "RACK":
			errors.append("racks: '%s' is not an enemy of tier RACK" % eid)
		elif out.has(eid):
			errors.append("racks: '%s' twice" % eid)
		else:
			out.append(eid)
	for eid in es.keys():
		if String(es[eid]["tier"]) == "RACK" and not out.has(String(eid)):
			errors.append("enemy %s is of tier RACK and not in rack.json" % eid)
	return out


## [[ [target, card], ... ], ...] -> same shape with "N" as FwEnemyData.NEEDLE_SLOT and slots as ints.
static func _script(turns: Array) -> Array:
	var out: Array = []
	for turn in turns:
		var row: Array = []
		for pair in turn:
			row.append([-1 if (pair[0] is String and pair[0] == "N") else int(pair[0]), String(pair[1])])
		out.append(row)
	return out


func _config() -> void:
	var c: Dictionary = _data["config"]
	var cfg: Dictionary = c["cfg"]
	var f: Dictionary = {"elites": _elites(), "racks": _racks(), "rack_mul": int((_data["rack"] as Dictionary).get("multiplier", 0)), "wedges": int(c["wedges"]), "needles": _pi(c["needles"]), "type_order": _ps(c["type_order"])}
	for k in cfg.keys():
		if k == "rar":
			f["rar_c"] = int(cfg["rar"]["C"])
			f["rar_u"] = int(cfg["rar"]["U"])
			f["rar_r"] = int(cfg["rar"]["R"])
		elif CFG_FIELDS.has(k):
			f[CFG_FIELDS[k]] = int(cfg[k])
		else:
			errors.append("config: unknown lever '%s'" % k)
	for k in CFG_FIELDS:
		if not cfg.has(k):
			errors.append("config: lever '%s' missing" % k)
	if int((_data["statuses"] as Dictionary)["status_cap"]) != int(cfg.get("stMax", -1)):
		errors.append("config: statuses.json status_cap differs from stMax")
	var rng_src: String = String((_data["rng"] as Dictionary)["source"])
	var rng_note: String = String((_data["rng"] as Dictionary)["note"])
	if not rng_src.contains("0x6D2B79F5") or not rng_note.contains(str(RNG_SEED_MUL)):
		errors.append("rng.json no longer holds the generator constants the importer knows")
	f["rng_seed_mul"] = RNG_SEED_MUL
	f["rng_step"] = RNG_STEP
	_row("config", "main", f)


## Writes every row. Config goes to <content>/fw_config.tres, the rest to <content>/<kind>/<id>.tres; stale files of the same
## folders are removed first so a dropped id leaves no file behind.
func write_all(content_dir: String) -> void:
	var dir: String = content_dir if content_dir.ends_with("/") else content_dir + "/"
	for kind in SCRIPTS.keys():
		if not SINGLE_FILES.has(kind):
			_clear_dir(dir + kind)
	for r in rows:
		var kind: String = r["kind"]
		var path: String = dir + String(SINGLE_FILES[kind]) if SINGLE_FILES.has(kind) else dir + "%s/%s.tres" % [kind, r["id"]]
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			errors.append("cannot write %s" % path)
			continue
		f.store_string(_tres_text(kind, r["fields"]))
		f.close()


static func _clear_dir(path: String) -> void:
	var d: DirAccess = DirAccess.open(path)
	if d == null:
		return
	for fn in d.get_files():
		if fn.ends_with(".tres"):
			d.remove(fn)


static func _tres_text(kind: String, fields: Dictionary) -> String:
	var script: String = SCRIPTS[kind]
	var cls: String = script.get_file().get_basename().to_pascal_case().replace("Fw", "Fw").replace("Data", "Data")
	var text: String = "[gd_resource type=\"Resource\" script_class=\"%s\" load_steps=2 format=3]\n\n" % cls
	text += "[ext_resource type=\"Script\" path=\"%s\" id=\"1_fw\"]\n\n[resource]\nscript = ExtResource(\"1_fw\")\n" % script
	var keys: Array = fields.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		text += "%s = %s\n" % [k, var_to_str(fields[k])]
	return text


## Every exported var of a loaded resource as plain JSON-able data (Packed arrays and StringName become Arrays / Strings).
static func canonical(res: Resource) -> Dictionary:
	var out: Dictionary = {}
	for prop in res.get_property_list():
		if (int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or String(prop["name"]).ends_with(".gd"):
			continue
		out[String(prop["name"])] = _plain(res.get(prop["name"]))
	return out


static func _plain(v: Variant) -> Variant:
	if v is StringName:
		return String(v)
	if v is PackedStringArray or v is PackedInt32Array or v is Array:
		var a: Array = []
		for x in v:
			a.append(_plain(x))
		return a
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v.keys():
			d[String(k)] = _plain(v[k])
		return d
	return v


## {kind: {"count": n, "hash": sha256 over the sorted ids and canonical fields}} of the rows in memory.
func summary() -> Dictionary:
	var per: Dictionary = {}
	for r in rows:
		var c: Dictionary = {}
		for k in (r["fields"] as Dictionary).keys():
			c[String(k)] = _plain(r["fields"][k])
		_add(per, String(r["kind"]), String(r["id"]), c)
	return _finish(per)


## The same summary read back from the written files (empty kinds are absent).
static func summary_of_written(content_dir: String) -> Dictionary:
	var dir: String = content_dir if content_dir.ends_with("/") else content_dir + "/"
	var per: Dictionary = {}
	for kind in SCRIPTS.keys():
		var paths: Array = []
		if SINGLE_FILES.has(kind):
			if FileAccess.file_exists(dir + String(SINGLE_FILES[kind])):
				paths.append(dir + String(SINGLE_FILES[kind]))
		else:
			var d: DirAccess = DirAccess.open(dir + kind)
			if d != null:
				for fn in d.get_files():
					if fn.ends_with(".tres"):
						paths.append(dir + kind + "/" + fn)
		for p in paths:
			var res: Resource = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
			if res == null:
				_add(per, kind, p.get_file() + "!unloadable", {})
			else:
				_add(per, kind, String(res.get("id")), canonical(res))
	return _finish(per)


static func _add(per: Dictionary, kind: String, id: String, fields: Dictionary) -> void:
	if not per.has(kind):
		per[kind] = []
	(per[kind] as Array).append([id, fields])


static func _finish(per: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for kind in per.keys():
		var items: Array = per[kind]
		items.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		for it in items:
			h.update(JSON.stringify(it, "", true).to_utf8_buffer())
		out[kind] = {"count": items.size(), "hash": h.finish().hex_encode()}
	return out
