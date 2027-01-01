class_name RaidBStop
extends RefCounted
## Something RUN stops for: what is new, and where.

enum What { PIECE, CUT, NEAR, MOVE, SWAP, VOICE, DOOR, FELL, COMBO, SPRUNG, BROKE }

const NONE := RaidBMap.NONE

var what: What = What.PIECE
## Where: the piece to click (PIECE, CUT, SWAP), else a corner or a street.
var use: RaidBUse = null
var corner: int = NONE
var street: int = NONE
## Which place has fallen; the combo, whose words come from the report.
var place: int = NONE
var combo: RaidBCombo = null
var text: String = ""
## MOVE: the roadblock to move, and the street where it would turn them round.
var block: int = NONE
var block_to: int = NONE
## DOOR: the pieces that would still win a step; a card may do so too.
var pieces: Array[RaidBUse] = []

## Whom it is about, by number: whom a piece reaches now; NEAR: those close to the site; MOVE: who would turn round; VOICE: who is freed; DOOR: who walks in. Empty for the rest.
var units: PackedInt32Array = []
## A piece: whom it reaches no longer after the next step; whether it reaches fewer then; a trap that sends them back: somebody is there or comes with the next step; the scout cuts it with the next step; it is at its best.
var leaves: PackedInt32Array = []
var less: bool = false
var near: bool = true
var cut: bool = false
var best: bool = false
## The raid a step later (null: the FREIGHT YARD).
var later: RaidBState = null


## Something to be told at a corner.
static func at_corner(kind: What, n: int, words: String) -> RaidBStop:
	var w := RaidBStop.new()
	w.what = kind
	w.corner = n
	w.text = words
	return w


## The same for a street.
static func at_street(kind: What, e: int, words: String) -> RaidBStop:
	var w := RaidBStop.new()
	w.what = kind
	w.street = e
	w.text = words
	return w


## The same for one of our pieces.
static func at_piece(kind: What, x: RaidBUse, words: String) -> RaidBStop:
	var w := RaidBStop.new()
	w.what = kind
	w.use = x
	w.text = words
	return w


## What its note is kept under; all streets of the FREIGHT YARD are one.
func key() -> String:
	return RaidBNotes.key_of(use.what, 0 if use.what == RaidBUse.What.YARD else use.number)
