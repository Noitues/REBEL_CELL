class_name BRefDeckData
extends BContentData
## A resolved reference deck (ref_decks.json `decks`): 12 builds x 3 bands x 5 cells. The corp is tuned to
## these decks, never to the player's build (ruling 2026-11-12). Entries are card ids or names; a trailing
## "+" / "++" marks an upgrade. Used as fight and tuning fixtures.

const BANDS: Array[String] = ["OK", "STRONG", "WEAK"]
const CELLS: Array[String] = ["boss", "t1", "t2", "t3a", "t3b"]

@export var build: String = ""
@export var band: String = "OK"
@export var cell: String = "t1"
@export var class_id: String = ""
## The strength row (BStrengthRowData proto id) the deck is tuned to.
@export var strength_row: int = 0
@export var boss: bool = false
@export var deck: PackedStringArray = PackedStringArray()
@export var deck_size: int = 0
@export var implants: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "ref_deck"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not BANDS.has(band):
		errors.append("Reference deck %s: unknown band '%s'." % [id, band])
	if not CELLS.has(cell):
		errors.append("Reference deck %s: unknown cell '%s'." % [id, cell])
	if deck.size() != deck_size:
		errors.append("Reference deck %s: deck_size %d, %d cards." % [id, deck_size, deck.size()])
	return errors
