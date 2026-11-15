class_name BWeaponData
extends BContentData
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
	if star4_rider_id == "":
		errors.append("Weapon %s: no star 4 rider." % id)
	if star4_rider_text == "":
		errors.append("Weapon %s: star 4 rider has no text." % id)
	if star3_rider_id != "" and star3_rider_text == "":
		errors.append("Weapon %s: star 3 rider has no text." % id)
	errors.append_array(BOpData.check_row("Weapon %s" % id, ops, ["base", "star3", "star4"]))
	return errors
