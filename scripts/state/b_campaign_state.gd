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
## Slice S7: the new-campaign class pick, the raid, its aftermath, the recruit offer.
const SCREEN_OPS := "ops"
const SCREEN_RAID := "raid"
const SCREEN_AFTER := "after"
const SCREEN_RECRUIT := "recruit"
## PRS1 (HQ9): the netrun-complete reward page (a seeded offer after a claimed netrun; city mode only).
const SCREEN_NRWARD := "nreward"
## The station of an operative at our HQ (page "HQ"; also the Corp HQ site id).
const HQ := "HQ"

var seed: int = 1
var rng: ProtoRng = null
var uid: int = 1
var credits: int = 0
var heat: int = 0
## V58c: the session's campaign lever junkGlitch handed to its fights (-1 = the content lever; set by BCampaignSession, a runtime copy of its config).
var junk_glitch: int = -1
## SY28 (prototype G1, page `C.w2`): 1 = the campaign plays the wheel2 talent wheel (wheel on AND lever wheel2, set at creation by
## BCampaignSession; a format 7 save loads at 0). Level-ups adopt wheel2 wheels, street fights build `cfg.g1`, HAGGLER prices, bench majors pay after a raid.
var w2: int = 0
## FWB34: the street fight is four-wedge (set by BCampaignSession.netrun_fight); the `fw_only` implants are rolled only then. Not saved.
var fw_perks: bool = false
## The street's shop sells for the four-wedge deck (set by BCampaignSession.sell_four_wedge; a replay says from which input on).
var fw_goods: bool = false
## The netrun's fights are played with FwCardChangesData over the export (a campaign begun since there are any; `FwSeamConfigData.card_changes`).
var fw_changes: bool = false
## Raids are made as today: signatures count in them and the second one has our own evidence. Off while a save replays what was played before that
## (`BCampaignSession.raids_from`).
var raids_now: bool = true
var hq_hp: int = 0
var hq_max: int = 0
var safety_net: bool = true
var imps: PackedStringArray = PackedStringArray()
var imp_up: PackedStringArray = PackedStringArray()
var hacks: PackedStringArray = PackedStringArray()
var ban: PackedStringArray = PackedStringArray()
var crew: Array[BOperativeState] = []
## PRS2: ids of the crew on the bench (they do not fight in a raid); the rest of the crew is active.
var bench: Array[int] = []
## Operative classes still in the cell (page `C.ops`).
var ops: PackedStringArray = PackedStringArray()
var lost_ops: PackedStringArray = PackedStringArray()
## Fight records (page `C.fights`); the street keeps {node, type, outcome, turns, held, over, ...}.
var fights: Array[Dictionary] = []
## Heat thresholds already fired and the raids they queued (page `C.fired`, `C.raidQ`).
var fired: Array[int] = []
var raid_q: Array[int] = []
## SY34 (page `C.bossRetry`, lever boss1Camp): {} until the first lost boss fight, then {n (boss fights lost so far), pend (a retry raid
## waits), heat0 (the Heat to go back to, -1 = none), held (retry raids survived), go (the retry raid is being started)}.
var boss_retry: Dictionary = {}
var uq_sites: PackedStringArray = PackedStringArray()
var uq_found: String = ""
var uq_skips: int = 0
var uq_force: bool = false
## SY32 (C8, page `C.evSeen`): the event ids picked this campaign (the `once` / `requires.seen` conditions). Not in the digest; a save replays its moves.
var ev_seen: PackedStringArray = PackedStringArray()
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

# ---- slice S7: the campaign around the street (page newCampaign fields; numbers copied at creation, rule 3)
## The operatives stream (page `C.orng`): crew rolls, recruit pools, relic order.
var orng: ProtoRng = null
## Moves applied (page `C.moves`, counted before a move is checked) and the HQ step counter (page `C.step`).
var moves: int = 0
var step: int = 0
## The next operative id (page `C.oidN`).
var oid_n: int = 1
## The new-campaign class pick and its candidates (page `C.pick`, `C.cand`); the recruit pool (page `C.rcand`, null = none).
var pick: PackedStringArray = PackedStringArray()
var cand: Array[BOperativeState] = []
var rcand: Array[BOperativeState] = []
var rcand_on: bool = false
## PRS1 (CY3): the implant paired with each start candidate (same order as `cand`; empty outside the paired start).
var cand_imp: PackedStringArray = PackedStringArray()
## PRS1 (HQ9): the netrun-complete reward offer, entries {kind, id, price, name, roll?}; [] = none.
var nr: Array[Dictionary] = []
## Relics held (page `C.kit`: relic id -> true).
var kit: Dictionary = {}
## Raid records (page `C.raids`).
var raids: Array[Dictionary] = []
## The city (page genCity2): corp, chain count, our row, the sites. A site is a Dictionary with the page's own keys
## (id, chain, tier, col, row, name, kind, seed, state, tries, cleared, assets, lostAssets, hack, heatObj, takenCount,
## claimedAt, retook), so the raid side reads the same snapshot the page hands it.
var corp: String = ""
## RC1 city mode (the game: Solace, raids and rooms on the real city; false = golden mode, the prototype's layouts) and
## the campaign's own city seed (RngStreams.city_seed_for(seed); 0 in golden mode). Saved (BCampaignSave 4).
var city_mode: bool = false
var city_seed: int = 0
var n_ch: int = 0
var our_row: int = 0
var sites: Array[Dictionary] = []
## The avenue (one per chain) and cross street (one per tier) names of the city (page genCity2 `ave`, `xs`).
var ave: PackedStringArray = PackedStringArray()
var xs: PackedStringArray = PackedStringArray()
## Claim counter (page `C.claimSeq`) and the Heat when the Corp HQ street was first entered (page `C.hqHeat`, -1 = never).
var claim_seq: int = 0
var hq_heat: int = -1
## The current district visit (page `C.D`): {site (id), st, name, seed, streetNo, boss, reclaim}; {} = none.
var district: Dictionary = {}
## Stations (page `C.stn`): operative id -> station ("HQ" or a site id), the pinned last runner (-1 = none), paid moves
## since the last raid, launches per station since the last raid, the free regroup list, the move counters.
var stn_at: Dictionary = {}
var stn_last: int = -1
var stn_paid: int = 0
var stn_launches: Dictionary = {}
var stn_regroup: Array[int] = []
var stn_n: Dictionary = {}
## The HQ workshop (page `C.up`): extra weapon slots per operative id, slots bought, inventory, raid-shop depot
## slots, the Vault, device kinds at star 2, the pending weapon order {k, st} ({} = none), buys per item.
var up: Dictionary = {"slots": {}, "slotsBought": 0, "inv": 0, "depot": 0, "vault": 0, "dev": {}, "order": {},
	"buys": {"slot": 0, "inv": 0, "dev": 0, "repair": 0, "order": 0, "depot": 0, "vault": 0}}
## The pending advance choice after a won street (page `C.adv` {op, site}; {} = none).
var adv: Dictionary = {}
# ---- slice S7 part 2: a raid in the campaign (ENGINE_ORDER C; raids PROVISIONAL)
## The raid context (page `C.rctx`, the page's own keys: thr, idx, purge, st, interlude, awayCs, seed, name, lanes,
## route, sr, gspec, slots, supply, turretSites, fwNodes, evacs, evacd); {} = no raid.
var rctx: Dictionary = {}
## The raid in play (page `C.rs`), its option record (`C.rcfg`), the last round's event record (`C.rev`), the raid's
## running tallies (`C.rstat` {kills, syn, procs}) and the credits brought (`C.bring`).
var rs: BRaidState = null
var rcfg: Dictionary = {}
var rev: Variant = null
var rstat: Dictionary = {}
var bring: int = 0
## The raid's undo stack (page `C.rundo`): the raid state before each planning move since the round started.
var rundo: Array[BRaidState] = []
## The last aftermath record (page `C.after`), the drafted weapons the carry relic keeps (`C.carry` [{k, st}]; v43
## lockerRule 1: the shared inventory, also filled by a lost operative's locker; it arrives tagged cy) and
## the raids done (`C.done` [{st, name, grade}]).
var after: Dictionary = {}
var carry: Array = []
var done: Array = []
## v44 (armoryRule 1): the device stock bought at a station armory (page `C.siteStock` {site id or "HQ": [device key]})
## and the armory offers sold since the last raid resolved (page `C.armSold` {n: raids so far, STATION: {w: [i], d: [i]}}).
var site_stock: Dictionary = {}
var arm_sold: Dictionary = {}
# ---- PCW1 (designer 2026-11-28): /root wedge damage, the doctrine stickers, the milestones (BCellDoctrine owns the rules)
## The /root wedges cracked (indices 0..hq_max-1, ascending); always hq_max - hq_hp of them (BCellDoctrine.sync).
var root_dmg: Array[int] = []
## Cracks ever made (the seed of the next crack's pick).
var root_hits: int = 0
## SY28d (page K.mq, wheel2): MENDER repairs waiting for the move mend:W (capped at the cracked wedges).
var mend_q: int = 0
## Doctrine stickers on /root: wedge index -> doctrine content id.
var doc: Dictionary = {}
## Milestones reached (BCellConfigData.milestones entries, in the order they were reached).
var doc_ms: PackedStringArray = PackedStringArray()
## The open milestone pick (doctrine content ids; empty = none) and the picks still waiting behind it.
var doc_offer: PackedStringArray = PackedStringArray()
var doc_q: int = 0
## Netruns completed (claimed), raids on a claimed site held, corp HQ integrity taken by SCORCHED EARTH.
var doc_runs: int = 0
## Levels won and not given yet (BLevels).
var levels: int = 0
var doc_held: int = 0
var scorch: int = 0
## Derived (BCellDoctrine.refresh, never saved): the active effect totals {effect or "lever:NAME": n} and the active combos
## [{id, wedges: [a, b]}].
var doc_fx: Dictionary = {}
var doc_combos: Array[Dictionary] = []
## SY29 (prototype G2, scope2; page `K.ghostArm` / `K.ghostLive`): GHOST PROTOCOL. A raid has resolved and no netrun has started since
## (armed); the first netrun launched then is the live one until the city is reached again. Not in the page digest.
var ghost_arm: int = 0
var ghost_live: int = 0
## SY29 (page `C.impOwn`): implant id -> the operative id that carries it (scope2; empty = none recorded).
var imp_own: Dictionary = {}
## What the last raid left (`RaidBCampaign.take`) and what is bought for the next (`RaidBBag`); null before the first of either. Never saved: a save is replayed.
var raid_b: RaidBStand = null
## Raid upgrades won and not chosen yet (`RaidBGains`); null before the first. Never saved either.
var raid_wins: RaidBWins = null


## Page `siteOf(C, id)`: the site dictionary or {}.
func site(id: String) -> Dictionary:
	for s in sites:
		if String(s["id"]) == id:
			return s
	return {}


## Page `stOf(C, o)`: where an operative is stationed.
func station_of(op_id: int) -> String:
	return String(stn_at.get(op_id, HQ))


## SY29 (page `docOn(C, pid)`): the G2 sticker with proto id `pid` is on. `doc_fx` holds the `d:` keys at scope2 1 only (BCellDoctrine
## refresh; empty outside city mode and under a cracked wedge), so this needs no lever of its own.
func doc_on(pid: String) -> bool:
	return int(doc_fx.get("d:" + pid, 0)) > 0


## SY29 (page `ghostGo`): a netrun launched now is GHOST PROTOCOL's (armed, or live already), the sticker on.
func ghost_go() -> bool:
	return (ghost_live != 0 or ghost_arm != 0) and doc_on(BCellDoctrine.PID_GHOST)


## SY29 (page `ghostOn`): inside GHOST PROTOCOL's netrun with the sticker on (its Heat numbers are 0).
func ghost_on() -> bool:
	return ghost_live != 0 and doc_on(BCellDoctrine.PID_GHOST)


## SY29 (page `ghostStart`, scope2 and the layer on): a launch uses up the armed netrun (live until the city is reached again).
func ghost_start(scope2_on: bool) -> void:
	if scope2_on and ghost_arm != 0:
		ghost_arm = 0
		ghost_live = 1


## SY29 (page `c4Pick`): who carries an implant earned now: the street's runner, else the operative with the fewest (lowest id on a tie).
func pick_carrier() -> int:
	if street != null and op(street.op) != null:
		return street.op
	var best: BOperativeState = null
	var best_n: int = 0
	for o in crew:
		var n: int = 0
		for k in imps:
			if int(imp_own.get(String(k), -1)) == o.id:
				n += 1
		if best == null or n < best_n or (n == best_n and o.id < best.id):
			best = o
			best_n = n
	return best.id if best != null else -1


## SY29 (page `c4Carrier`): the operative that carries implant `k`; a lost carrier's implants pass to the lowest id.
func carrier_of(k: String) -> int:
	var w: int = int(imp_own.get(k, -1))
	if w >= 0 and op(w) != null:
		return w
	var low: int = -1
	for o in crew:
		if low < 0 or o.id < low:
			low = o.id
	return low


## SY29 (page `giveImp(C, k)`): the implant joins the cell; `record` (scope2) also notes who carries it.
func give_imp(k: String, record: bool) -> void:
	imps.append(k)
	if record and not crew.is_empty():
		imp_own[k] = pick_carrier()


## SY29 (page `runImps(C, op)`): the implants a street fight brings: at scope2 the ones the runner carries (when carriers are
## recorded), else all of them.
func run_imps(op_id: int, scope2_on: bool) -> PackedStringArray:
	if not scope2_on or imp_own.is_empty():
		return imps.duplicate()
	var out := PackedStringArray()
	for k in imps:
		if carrier_of(String(k)) == op_id:
			out.append(k)
	return out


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
