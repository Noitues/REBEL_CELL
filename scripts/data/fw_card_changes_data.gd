class_name FwCardChangesData
extends Resource
## What the campaign's netrun fights play differently from the four-wedge export (hand-made, content/config/fw_card_changes.tres). The export, its goldens
## and the campaigns begun before it stay as they are: `FwContent.changed` lays this over copies. Read-only at runtime (rule 3).

const CONFIG_PATH: String = "res://content/config/fw_card_changes.tres"

## The powers that cost `cost` and draw `draws` cards when played.
@export var quick_powers: PackedStringArray = PackedStringArray()
@export var cost: int = 0
@export var draws: int = 1
## CAPACITOR: this much more energy at the start of each turn. DEEP SCAN: this many more cards then. SIDE EFFECT: what each status deals.
@export var capacitor: int = 0
@export var deep_scan: int = 0
@export var side_effect: int = 0
## Card id -> the whole sentence on what it does now.
@export var words: Dictionary[String, String] = {}
## Card id -> {the number printed on its face: what it reads now}.
@export var face_numbers: Dictionary[String, Dictionary] = {}


static func shipped() -> FwCardChangesData:
	return load(CONFIG_PATH) as FwCardChangesData


## Errors against the export's `content` (empty = valid).
func check(content: FwContent) -> PackedStringArray:
	var out := PackedStringArray()
	if quick_powers.is_empty() or cost < 0 or draws < 0 or capacitor < 0 or deep_scan < 0 or side_effect < 1:
		out.append("fw_card_changes: no powers, or a number below its least")
	for k in quick_powers:
		var d := content.cards.get(k) as FwCardData
		if d == null or d.plays_as != "power" or d.cost_x:
			out.append("fw_card_changes: '%s' is not a power with a cost" % k)
		if String(words.get(k, "")) == "":
			out.append("fw_card_changes: '%s' has no words" % k)
	for k: String in words.keys() + face_numbers.keys():
		if not quick_powers.has(k):
			out.append("fw_card_changes: '%s' is not one of the powers" % k)
	return out
