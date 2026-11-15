class_name TakeoverFightRequest
extends RefCounted
## What the street hands the Takeover core to start one fight (page `startStreetFight`: the R subset and
## node passed to `fightCfg`, the street's own numbers added after it, the fight seed and the deck).
## Strength comes from the node only (tier row and node type): nothing of the player's build is read
## except the runner's own deck, implants and class (ruling 2026-11-12).

## "fight" | "elite" | "boss" (a rack node arrives as "elite").
var node_type: String = "fight"
## Strength row (the node's tier, page `node.f`).
var row: int = 3
## Wheel proto id.
var arch: String = ""
## Boss variant letters.
var pv: String = ""
## The campaign's implants in order (page `C.imps`), upgraded implants, the runner's class list.
var imps: PackedStringArray = PackedStringArray()
var imp_up: PackedStringArray = PackedStringArray()
var classes: PackedStringArray = PackedStringArray()
## Talents of every crew member in the request (COMBO counts per member).
var crew_talents: Array[PackedStringArray] = []
## True for the campaign's first fight (the wheel retake rule may be off then).
var first: bool = false
## The runner's deck in order (ids are deck-unique).
var deck: Array[TakeoverCardState] = []
## Street numbers (S5 / S7 compute them): run health, its max, health per lost segment, extra corp
## integrity (Heat, boss), escalation start shift (boss hack).
var rhp0: int = 0
var rhp_max: int = 0
var hp_per_loss: int = 1
var hp_bonus_add: int = 0
var esc_from_add: int = 0
## The fight seed (page `fightSeed(C, node)`, `S.iseed`).
var seed: int = 0


## A request from the golden-fight fixture row (tests/fixtures/b_golden_fights/inputs.json).
static func from_fixture(row_d: Dictionary) -> TakeoverFightRequest:
	var q := TakeoverFightRequest.new()
	var nd: Dictionary = row_d["node"]
	q.node_type = String(nd["type"])
	q.row = int(nd["f"])
	q.arch = String(nd["arch"])
	q.pv = String(nd["pv"])
	var r: Dictionary = row_d["R"]
	q.imps = PackedStringArray(r["imps"])
	q.imp_up = PackedStringArray(r["impUp"])
	q.classes = PackedStringArray(r["ops"])
	q.first = bool(r["first"])
	for o in r["crew"]:
		q.crew_talents.append(PackedStringArray(o["tal"]))
	for c in row_d["deck"]:
		q.deck.append(TakeoverCardState.from_dict(c))
	var p: Dictionary = row_d["post"]
	q.rhp0 = int(p["rhp0"])
	q.rhp_max = int(p["rhpMax"])
	q.hp_per_loss = int(p["hpPerLoss"])
	q.hp_bonus_add = int(p["hpBonusAdd"])
	q.esc_from_add = int(p["escFromAdd"])
	q.seed = int(row_d["seed"])
	return q
