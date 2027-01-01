class_name BWeaponData
extends BTaggedData
## A raid weapon (weapons.json `weapons`): shooting, jamming, building or support gear an operative holds.
## Stars: 1 = base, 2 = merged numbers (code, not data), 3 = star3 rider, 4 = star4 rider. Numeric columns
## the export leaves null (shots, damage, reach of a building weapon) are -1 = none. A flag the row does not
## carry is false, a number it does not carry 0. Rider texts: `*_text` is the plain text. Behavior is `ops` ({base, star3, star4}).

const RARITIES: Array[String] = ["common", "uncommon", "rare"]

@export var display_name: String = ""
@export var abbr: String = ""
@export var type_tags: PackedStringArray = PackedStringArray()
@export var rarity: String = "common"
@export var cost: int = 0
## -1 = the weapon does not shoot.
@export var shots: int = -1
@export var damage: int = -1
@export var reach: int = -1
@export var roles: PackedStringArray = PackedStringArray()
## Classes whose starter weapon this can be.
@export var starter_bias_classes: PackedStringArray = PackedStringArray()
@export_multiline var text: String = ""
## Barricade hit points of a building weapon (0 = none).
@export var wall: int = 0
@export var pay: int = 0
@export var blast: int = 0
@export var vs_jam: bool = false
@export var xb: bool = false
@export var splash: bool = false
@export var jam: int = 0
@export var ap: bool = false
@export var shape: String = ""
@export var big: bool = false
@export var rare: bool = false
@export var slick: int = 0
@export var spikes: int = 0
## "" = the weapon has no star 3 rider.
@export var star3_rider_id: String = ""
@export var star3_rider_text: String = ""
@export var star4_rider_id: String = ""
@export var star4_rider_text: String = ""

## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template rarity: STARTER, COMMON, UNCOMMON, RARE, EPIC or UNIQUE ("" = none).
@export var rarity5: String = ""
## The template class gate: one class, else NEUTRAL (export key `class`).
@export var tag_class: String = ""
## Template fire patterns: AUTO, HEAVY, RAMP, ALPHA, BUILD, TECH.
@export var fire_pattern: PackedStringArray = PackedStringArray()
## Template damage type ("" = the row deals no damage).
@export var damage_type: String = ""
## Template damage tags (PIERCE, AP, EXPLOSIVE, LINE ...).
@export var damage_tags: PackedStringArray = PackedStringArray()
## DIRECT, PLACED or AURA.
@export var delivery: String = ""
## NEAR, MID or FAR.
@export var range_band: String = ""
## Enemy words this is strong against.
@export var strong_vs: PackedStringArray = PackedStringArray()
## States this applies (template state words).
@export var applies: PackedStringArray = PackedStringArray()


## SY24 (prototype C6, raid lever rWeapon6): offered only with the lever (export key `n6`).
@export var n6: bool = false
## The one effect flag a C6 weapon carries (export keys): EMP disrupt, WORMP corrupt, GAUSS pline, SONIC aura,
## CRYO cryo, THERM trap (+ tdmg), TESLA jump, PRISM ramp.
@export var disrupt: bool = false
@export var corrupt: bool = false
@export var pline: bool = false
@export var aura: bool = false
@export var cryo: bool = false
@export var trap: bool = false
@export var jump: bool = false
@export var ramp: bool = false
## SY33 (prototype C6b, raid lever rWeapon6b): offered only with the lever (export key `n6b`); POD split, ORBIT orbit.
@export var n6b: bool = false
@export var split: bool = false
@export var orbit: bool = false
## THERM: the trap's burn damage per use (0 = none).
@export var tdmg: int = 0


func kind_name() -> String:
	return "weapon"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or abbr == "" or text == "":
		errors.append("Weapon %s: name, abbreviation or text missing." % id)
	if not RARITIES.has(rarity):
		errors.append("Weapon %s: unknown rarity '%s'." % [id, rarity])
	if cost < 0:
		errors.append("Weapon %s: negative cost." % id)
	if (shots >= 0) != (damage >= 0):
		errors.append("Weapon %s: shots and damage go together." % id)
	# SY24 (C6): the eight n6 weapons carry no star 3 / star 4 rider (the prototype row has none)
	if not n6 and not n6b and star4_rider_id == "":
		errors.append("Weapon %s: no star 4 rider." % id)
	if not n6 and not n6b and star4_rider_text == "":
		errors.append("Weapon %s: star 4 rider has no text." % id)
	if star3_rider_id != "" and star3_rider_text == "":
		errors.append("Weapon %s: star 3 rider has no text." % id)
	errors.append_array(BOpData.check_row("Weapon %s" % id, ops, ["base", "star3", "star4"]))
	return errors
