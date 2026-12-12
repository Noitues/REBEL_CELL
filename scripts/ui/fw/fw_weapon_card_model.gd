class_name FwWeaponCardModel
extends RefCounted
## WS1 (art NF34 / NF35 / NF36): what one workshop weapon / device sticker card shows, resolved from the GAME's content and the kit's tables
## (assets/fw/kit/workshop/weapon_cards.json: id -> kind, family, numbers, diagram spec, glyph). Pure data, no Node: FwWeaponCard draws what this
## returns. The kit's numbers are art references: a weapon's DMG / SHOTS / REACH / WALL / BLAST / JAM / SPIKES are read from its BWeaponData, a
## device's from the raid config's levers (`DEVICE_NUMBERS`); content wins and `mismatches` lists where the kit differs. The price is never read here.

const KIT_REL := "workshop/"
const CARDS_REL := KIT_REL + "weapon_cards.json"
const KINDS_REL := KIT_REL + "kinds.json"
const FAMILIES_REL := KIT_REL + "families.json"
const COMPOSE_REL := KIT_REL + "card_compose.json"
## The kit's family of a weapon whose first type tag has no colour of its own (RAMP is a TECH weapon).
const TAG_FAMILY := {"RAMP": "TECH"}
const DEVICE_FAMILY := "DEVICE"
## Kit number `src` -> the BWeaponData field it copies.
const WEAPON_FIELD := {"damage": "damage", "shots": "shots", "reach": "reach", "wall": "wall", "blast": "blast", "jam": "jam", "spikes": "spikes"}
## Device id -> one lever (a BRaidConfigData field) per kit number, in the kit's order; "" = a number the rules text states as a literal
## (the kit's value stands: barricade holds 2 paths, decoy draws fire within 3, a mine is one use).
const DEVICE_NUMBERS := {
	"barricade": ["dev_bar_hp", "", "bar_armor"],
	"beacon": ["dev_beacon_dmg", "beacon_reach"],
	"decoy": [""],
	"drone": ["drone_mend", "drone_reach"],
	"gate": [],
	"lure": ["lure_turns", "lure_reach"],
	"mast": ["mast_rng", "mast_reach"],
	"mine": ["dev_mine_dmg", "dev_mine_splash", ""],
	"sentry": ["dev_sentry_dmg", "sentry_reach"],
	"shock": ["dev_shock_dmg"],
	"tar": ["tar_turns"],
}
## A number the kit shows but the game's content gives as this value or less is dropped from the face.
const HIDDEN_BELOW := 0


## The kit's table row of content id `id` ("TESLA", "tesla" or "b_weapon_tesla"), empty when the kit has no art for it.
static func entry(id: String) -> Dictionary:
	var rows: Dictionary = FwKit.json(CARDS_REL).get("cards", {})
	return rows.get(_bare(id), {})


## The kit's key of a content id: the raid content keys its weapons and devices by proto id ("TESLA"), the kit by the lower-case id ("tesla").
static func _bare(id: String) -> String:
	var low: String = id.to_lower()
	for p in ["b_weapon_", "b_device_"]:
		if low.begins_with(p):
			return low.substr(p.length())
	return low


## The kit's kind silhouette of `id` ("" when none).
static func kind_of(id: String) -> String:
	return String(entry(id).get("kind", ""))


## Whether the kit has the silhouette layers and the glyph of `id` (a card can be drawn).
static func has_art(id: String) -> bool:
	var e: Dictionary = entry(id)
	if e.is_empty():
		return false
	var kinds: Dictionary = FwKit.json(KINDS_REL).get("kinds", {})
	return kinds.has(String(e["kind"])) and FwKit.texture("%sglyphs/png2x/%s.png" % [KIT_REL, String(e["glyph"])]) != null


## Every card id of the kit, sorted.
static func kit_ids() -> Array[String]:
	var out: Array[String] = []
	for k in (FwKit.json(CARDS_REL).get("cards", {}) as Dictionary).keys():
		out.append(String(k))
	IdSort.sort_ids(out)
	return out


## The family word's colour table key of a weapon / device resource: a weapon's first type tag (RAMP counts as TECH), a device DEVICE; the kit's own
## family when the tag has no colour.
static func family_of(id: String, res: Resource) -> String:
	var colours: Dictionary = FwKit.json(FAMILIES_REL).get("colours", {})
	if res is BWeaponData and not (res as BWeaponData).type_tags.is_empty():
		var t: String = String((res as BWeaponData).type_tags[0]).to_upper()
		t = String(TAG_FAMILY.get(t, t))
		if colours.has(t):
			return t
	elif res is BDeviceData:
		return DEVICE_FAMILY
	return String(entry(id).get("family", DEVICE_FAMILY))


## The family's player word (strings.csv).
static func family_word(f: String) -> String:
	match f:
		"TECH": return TranslationServer.translate("TECH")
		"HEAVY": return TranslationServer.translate("HEAVY")
		"AUTO": return TranslationServer.translate("AUTO")
		"SILENT": return TranslationServer.translate("SILENT")
		"EXPLOSIVE": return TranslationServer.translate("EXPLOSIVE")
		"BUILD": return TranslationServer.translate("BUILD")
	return TranslationServer.translate("DEVICE")


## The rarity pips (1 COMMON, 2 UNCOMMON, 3 RARE) of a weapon's `rarity` word or a device's `rar` number.
static func pips_of(res: Resource) -> int:
	if res is BDeviceData:
		return clampi((res as BDeviceData).rar, 1, 3)
	var r: String = String(res.get("rarity")).to_upper() if res != null and res.get("rarity") != null else ""
	var pips: Dictionary = FwKit.json(COMPOSE_REL).get("chip", {}).get("rarity_pips", {})
	return int(pips.get(r, 0))


## The face's numbers `[{pic, v}]` in the kit's order (the first is the big number), the values read from the game: a weapon's BWeaponData fields, a
## device's raid-config levers (`cfg`; null = the kit's values). A value under HIDDEN_BELOW + 1 that the content gives as "not applicable" is dropped.
static func numbers(id: String, res: Resource, cfg: BRaidConfigData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var e: Dictionary = entry(id)
	var rows: Array = e.get("numbers", [])
	var levers: Array = DEVICE_NUMBERS.get(_bare(id), [])
	for i in rows.size():
		var n: Dictionary = rows[i]
		var v: int = int(n["v"])
		if res is BWeaponData and WEAPON_FIELD.has(String(n.get("src", ""))):
			v = int(res.get(String(WEAPON_FIELD[String(n["src"])])))
		elif res is BDeviceData and cfg != null and i < levers.size() and String(levers[i]) != "":
			v = int(cfg.get(String(levers[i])))
		if v > HIDDEN_BELOW:
			out.append({"pic": String(n["pic"]), "v": v})
	return out


## Where the game's content and the kit's numbers differ: `["tesla: shots kit 2, content 3", ...]`, over every id of `ids` that has a kit row.
static func mismatches(weapons: Dictionary, devices: Dictionary, cfg: BRaidConfigData) -> Array[String]:
	var out: Array[String] = []
	for id in kit_ids():
		var res: Resource = weapons.get(id.to_upper())
		if res == null:
			res = devices.get(id.to_upper())
		if res == null:
			continue
		var mine: Array[Dictionary] = numbers(id, res, cfg)
		var kit: Array = entry(id).get("numbers", [])
		var shown: Array[Dictionary] = []
		for n in kit:
			shown.append({"pic": String(n["pic"]), "v": int(n["v"])})
		if mine != shown:
			out.append("%s: kit %s, content %s" % [id, str(shown.map(func(n: Dictionary) -> String: return "%s %d" % [n["pic"], n["v"]])),
				str(mine.map(func(n: Dictionary) -> String: return "%s %d" % [n["pic"], n["v"]]))])
		if String(entry(id).get("family", "")) != family_of(id, res):
			out.append("%s: family kit %s, content %s" % [id, entry(id).get("family", ""), family_of(id, res)])
	return out
