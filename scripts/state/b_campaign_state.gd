class_name BCampaignState
extends RefCounted
## The Campaign B campaign state the street reads and writes (slice S5; S7 adds the city, sites, raids, stations):
## the seed and the campaign stream (page `C.rng`), credits, Heat and its raid queue, the safety net, implants,
## hacks, banned cards, the crew, the lost operatives, the fight records, the unique search, the screen, the offer,
## the current street and fight. Every number is copied from the config at creation (rule 3).

const SCREEN_MAP := "map"
const SCREEN_NETRUN := "netrun"
const SCREEN_FIGHT := "fight"
const SCREEN_REWARD := "reward"
const SCREEN_SAFE := "safe"
const SCREEN_EVENT := "event"
const SCREEN_END := "end"
## A raid queued by Heat starts here (S6 takes over).
const SCREEN_BRIEF := "brief"

var seed: int = 1
var rng: ProtoRng = null
var uid: int = 1
var credits: int = 0
var heat: int = 0
var hq_hp: int = 0
var hq_max: int = 0
var safety_net: bool = true
var imps: PackedStringArray = PackedStringArray()
var imp_up: PackedStringArray = PackedStringArray()
var hacks: PackedStringArray = PackedStringArray()
var ban: PackedStringArray = PackedStringArray()
var crew: Array[BOperativeState] = []
## Operative classes still in the cell (page `C.ops`).
var ops: PackedStringArray = PackedStringArray()
var lost_ops: PackedStringArray = PackedStringArray()
## Fight records (page `C.fights`); the street keeps {node, type, outcome, turns, held, over, ...}.
var fights: Array[Dictionary] = []
## Heat thresholds already fired and the raids they queued (page `C.fired`, `C.raidQ`).
var fired: Array[int] = []
var raid_q: Array[int] = []
var uq_sites: PackedStringArray = PackedStringArray()
var uq_found: String = ""
var uq_skips: int = 0
var uq_force: bool = false
var power_picked: bool = false
var screen: String = SCREEN_MAP
var result: String = ""
var end_kind: String = ""
var offer: StreetOfferState = null
var street: StreetState = null
var fight: TakeoverState = null
## Turns of the fight that just ended (page `C.fturns`).
var fturns: int = 0
var fighter: int = 0
## The last fight record (page `C.last`).
var last: Dictionary = {}


## The operative with id `op_id`, or null.
func op(op_id: int) -> BOperativeState:
	for o in crew:
		if o.id == op_id:
			return o
	return null


## Page `findCard(C, id)`: {c, o} for the card with id `card_id` in any deck, or {}.
func find_card(card_id: int) -> Dictionary:
	for o in crew:
		var c: TakeoverCardState = o.card(card_id)
		if c != null:
			return {"c": c, "o": o}
	return {}


## Page `purse(C)`: the credits a street can spend (the run's unbanked pile first, then the cell's).
func purse() -> int:
	return credits + (street.unb_credits if street != null else 0)


## Page `spendCr(C, c)`.
func spend(c: int) -> void:
	if street != null:
		var t: int = mini(street.unb_credits, c)
		street.unb_credits -= t
		c -= t
	credits -= c


## The campaign state from a street fixture snapshot (tests/fixtures/b_street; S7 builds it from a new campaign).
static func from_snapshot(snap: Dictionary) -> BCampaignState:
	var C := BCampaignState.new()
	C.seed = int(snap["seed"])
	C.rng = ProtoRng.from_state(int(snap["rng"]))
	C.uid = int(snap["uid"])
	C.credits = int(snap["credits"])
	C.heat = int(snap["heat"])
	C.hq_hp = int(snap["hq"][0])
	C.hq_max = int(snap["hq"][1])
	C.safety_net = bool(snap["safety_net"])
	C.imps = PackedStringArray(snap["imps"])
	C.imp_up = PackedStringArray(snap["imp_up"])
	C.hacks = PackedStringArray(snap["hacks"])
	C.ban = PackedStringArray(snap["ban"])
	for o in snap["crew"]:
		C.crew.append(BOperativeState.from_digest(o))
	C.ops = PackedStringArray(snap.get("ops", []))
	C.lost_ops = PackedStringArray(snap["lost_ops"])
	for i in int(snap["fights_n"]):
		C.fights.append({})
	for t in snap.get("fired", []):
		C.fired.append(int(t))
	for t in snap.get("raid_q", []):
		C.raid_q.append(int(t))
	var uq: Dictionary = snap["uq"]
	C.uq_sites = PackedStringArray(uq["sites"])
	C.uq_found = String(uq["found"]) if uq["found"] != null else ""
	C.uq_skips = int(uq["skips"])
	C.power_picked = bool(snap["power_picked"])
	var L: Variant = snap.get("last")
	if L is Dictionary:
		C.last = {"outcome": L["outcome"], "over": L["over"], "credOver": L["cred_over"], "heat": L["heat"], "netUsed": L["net_used"],
			"runnerLost": L["runner_lost"], "turns": L["turns"]}
	C.screen = SCREEN_NETRUN
	return C
