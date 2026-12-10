class_name BTalentWheelConfigData
extends Resource
## PTT2a (designer 2026-11-29, "Yes, build it"): the talent sticker wheel's numbers. An operative's talents sit on a wheel: a core (the
## SIGNATURE, the first pick) and rings of segments going outward; a level-up offers 3 signatures while the core is empty, else 3 sticker
## sheets (1 MAJOR + 2 MINOR) for the next empty ring. The generated talents (content/b/talent, import_b's) stay untouched: their tier
## and tag live in `pool` here (the PCW1 bench_talents pattern). Shipped values in `content/config/b_talent_wheel_config.tres`.
## Read-only at runtime. Only a city-mode campaign (the game) plays the wheel; the prototype goldens keep the page's talent list.

const CONFIG_PATH := "res://content/config/b_talent_wheel_config.tres"
## Where the game-owned wheel talents live (new signatures, the enhancers, the chain seam's effect): not import_b's tree.
const TALENT_DIR := "res://content/talent_wheel"

static var _shipped: BTalentWheelConfigData = null

## The wheel is on (city mode only).
@export var wheel_on: bool = true
## Signatures offered while the core is empty; sticker sheets offered for a ring.
@export var offer_n: int = 3
## MINOR stickers on one sheet (with its one MAJOR); a sheet fills one ring, so 1 + sheet_minors = segments of a ring.
@export var sheet_minors: int = 2
## Segments per ring, inner first (the art's wheel_geom COUNTS).
@export var ring_counts: PackedInt32Array = PackedInt32Array([3, 3, 3])
## Each ring's turn in compass degrees (wheel_geom OFFSETS): a half-step turn makes each segment straddle two inner ones.
@export var ring_offsets: PackedFloat32Array = PackedFloat32Array([0.0, 60.0, 0.0])
## The most talents one MINOR boosts (its effect counts once per boosted talent, up to this).
@export var minor_max: int = 2
## The most chain seams that add their effect on one operative.
@export var chain_max: int = 3
## The talent (proto id, in TALENT_DIR) whose ops one chain seam adds to the operative (the chain fires for it alone).
@export var chain_talent: String = "W_CHAIN"
## The enhancer tags a talent may carry.
@export var tags: PackedStringArray = PackedStringArray()
## PTT8: the sticker colour of each tag: tag -> a Palette constant name ("CELL_PINK", "NEON_VIOLET", "TALENT_TEAL", "TALENT_GREEN", "INK").
## Every tag has one; a talent with no tag is INK (black) too.
@export var tag_colors: Dictionary = {}
## SY28 (G1, lever wheel2 1): the kind of each ring, inner first ("MAJOR" = the thick ring, "MINOR" = the thin rings).
@export var ring_kinds: PackedStringArray = PackedStringArray()
## SY28: the wheel2 cells that take a MAJOR sticker (0-2) and a MINOR sticker (3-8); position has no effect.
@export var major_slots: PackedInt32Array = PackedInt32Array()
@export var minor_slots: PackedInt32Array = PackedInt32Array()
## SY28: MAJOR stickers on one wheel2 sheet (with `sheet_minors` MINORs).
@export var sheet_majors: int = 1
## SY28: the wheel2 stickers (talent_wheel2.json rows by id, without the id): kind SIGNATURE / MAJOR / MINOR, display_name,
## text_netrun, text_raid; a signature also class_id, sig_n / sig_reach {netrun, raid}, sig_reach_applies; a bench major bench_major.
## The CROSS-TRAINED flavors (CT_<signature>) are listed as MAJORs whose `cross_of` names the signature.
@export var w2_talents: Dictionary = {}
## SY28: old wheel talent id -> the wheel2 ids it became ([] = retired).
@export var w2_id_map: Dictionary = {}
## The generated talents on the wheel: proto id -> {tier: BTalentData.TIERS, tag: one of `tags`}. A generated talent not listed is
## never offered on the wheel.
@export var pool: Dictionary = {}
## FWB35 (art NF14): how a talent sticker on the wheel is filled with its perk art: "fit_b" = zoomed in and cropped to the segment
## (the designer's pick), "fit" = the whole picto inside the segment, "" = off (the icon square). A talent with no fill data keeps its icon.
@export var talent_fill_variant: String = "fit_b"


## The shipped config (loaded once).
static func shipped() -> BTalentWheelConfigData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as BTalentWheelConfigData
	return _shipped


## PTT8: the sticker colour of a talent tag (INK for a tag with none, and for "" / an unknown tag).
func color_of(tag: String) -> Color:
	return token_color(String(tag_colors.get(tag, "INK")))


## PTT8: the Palette constant named `token` as a Color; INK when it is not one.
static func token_color(token: String) -> Color:
	var map: Dictionary = (Palette as GDScript).get_script_constant_map()
	var v: Variant = map.get(token)
	return v as Color if v is Color else Palette.INK


## Segments in all rings.
func segments() -> int:
	var n: int = 0
	for c in ring_counts:
		n += c
	return n


## Problems with this config, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if offer_n < 1:
		errors.append("BTalentWheelConfigData: offer_n must be 1 or more")
	if ring_counts.is_empty() or ring_counts.size() != ring_offsets.size():
		errors.append("BTalentWheelConfigData: ring_counts and ring_offsets must be the same non-empty length")
	for c in ring_counts:
		if c != 1 + sheet_minors:
			errors.append("BTalentWheelConfigData: a ring of %d segments does not fit a sheet of 1 + %d stickers" % [c, sheet_minors])
	if minor_max < 0 or chain_max < 0:
		errors.append("BTalentWheelConfigData: minor_max and chain_max must be 0 or more")
	if chain_talent == "":
		errors.append("BTalentWheelConfigData: chain_talent is empty")
	var palette_map: Dictionary = (Palette as GDScript).get_script_constant_map()
	for t in tags:
		if not tag_colors.has(t):
			errors.append("BTalentWheelConfigData: tag %s has no entry in tag_colors" % t)
	for t in tag_colors:
		if not tags.has(String(t)):
			errors.append("BTalentWheelConfigData: tag_colors names %s, which is not in tags" % t)
		elif not palette_map.get(String(tag_colors[t])) is Color:
			errors.append("BTalentWheelConfigData: tag_colors[%s] = %s is not a Palette colour" % [t, tag_colors[t]])
	if not major_slots.is_empty() or not minor_slots.is_empty():
		var seen: Dictionary = {}
		for c in major_slots + minor_slots:
			if seen.has(c) or c < 0 or c >= segments():
				errors.append("BTalentWheelConfigData: wheel2 slot %d repeats or is off the wheel" % c)
			seen[c] = true
		if sheet_majors < 1 or minor_slots.size() < sheet_minors or major_slots.size() < sheet_majors:
			errors.append("BTalentWheelConfigData: a wheel2 sheet does not fit the MAJOR / MINOR slots")
	for id in w2_talents:
		var r: Dictionary = w2_talents[id]
		var kind: String = String(r.get("kind", ""))
		if not ["SIGNATURE", "MAJOR", "MINOR"].has(kind):
			errors.append("BTalentWheelConfigData: w2 talent %s kind %s" % [id, kind])
		if kind == "SIGNATURE" and (not r.get("sig_n") is Dictionary or String(r.get("class_id", "")) == ""):
			errors.append("BTalentWheelConfigData: w2 signature %s needs class_id and sig_n" % id)
		if r.has("cross_of") and kind != "SIGNATURE" and not w2_talents.has(String(r["cross_of"])):
			errors.append("BTalentWheelConfigData: w2 talent %s cross_of %s is not a signature" % [id, r["cross_of"]])
	for t in pool:
		var e: Variant = pool[t]
		if not e is Dictionary or not BTalentData.TIERS.has(String((e as Dictionary).get("tier", ""))) \
				or not tags.has(String((e as Dictionary).get("tag", ""))):
			errors.append("BTalentWheelConfigData: pool entry %s must be {tier: %s, tag: one of tags}" % [t, "/".join(BTalentData.TIERS)])
	return errors
