class_name SolaceTideRules
extends RefCounted
## The Solace raid, the Infected Tide (GDD v2 section 7): the pure rules, ported from the Python reference model
## docs/design/v2/campaign_m9/raid.py with the adopted M9 levers (home gate by type, guaranteed defense-card draw, SPREAD
## spends DOSEs only, node raid effects). It descends from the H7C port of the oracle tools/raid_concepts/sweep_g1.py. No
## Node, no global randomness: the draws take an RNG stream (the campaign's `raids` stream), every number comes from
## CampaignConfigData (`solace_tide_*` and the existing Heat, economy and Bloom keys). Static functions over a
## `SolaceTideBoard` (the graph) and a `SolaceTideState`.
##
## A raid, in order (SolaceTideRules.begin_raid ... finish_raid):
##   START (fall rule, SPREAD) -> DRAW (lines) -> HAND -> PLAN (placements, ghost) -> launch (known beams shown) ->
##   RESPONSE (HOLD / SHIFT / JAM) -> known beams fire -> sealed A -> sealed B (the corp picks B) -> hunter -> close -> HQ step.
## `play` resolves one outcome; `forecast` returns every outcome of a setup (A x B slot x hunter) and equals `play`
## row for row (preview == result).
##
## Data forms (plain, JSON-compatible; the goldens use the same):
##   line     {"kind": "ROUTE"|"STREET", "cells": Array[StringName] (scan order), "type": "D"|"N"|"E", "home": bool}
##   place    {"sentries": {site: card_id}, "ghost": &"" (none) | &"HOME", "names": {wild card_id: type} (optional; P2)}
##   response ["HOLD"] | ["SHIFT", from, to] (move a sentry) | ["SHIFT", known_index, cells] (bend a known beam) | ["JAM"]
##   trace    [[beam, site_or_"HOME", "block"|"hit"|"home"|"gate"], ...]

const TYPES: Array[String] = ["D", "N", "E"]
## The ghost value and the trace word for HOME.
const HOME_WORD: StringName = &"HOME"
const PLACEABLE: Array[String] = ["GUARD", "SHIFT", "JAM"]
## Responses that cost the card-response Heat (GDD 7.2: each +2 except HOLD).
const CARD_RESPONSES: Array[String] = ["SHIFT", "JAM"]
const BUILD_CLEAN := "CLEAN"
const BUILD_COOL := "COOL"

## Raid tier words, worst first (GDD 7.3).
const TIER_BREACHED := "BREACHED"
const TIER_DAMAGED := "DAMAGED"
const TIER_SITES_LOST := "SITES LOST"
const TIER_HOLDS := "HOLDS"


## One raid's working board during a sweep.
class Sweep extends RefCounted:
	## site -> card id of the sentry the player placed there.
	var sent: Dictionary = {}
	## P2 (M11): wild card id -> the type its player named when placing it as a sentry (place["names"]).
	var names: Dictionary = {}
	## site -> type of a Firewall Relay's fixed sentry (OK Relays at the raid's start; GDD 3.3).
	var fixed: Dictionary = {}
	## The OK Proxy Relay Sites at the raid's start (a ROUTE through one takes 1 off the home hit).
	var proxies: Array[StringName] = []
	## The sentry types that guard home (the home gate, GDD 7.2).
	var gates: Array[String] = []
	var ghost: StringName = &""
	## site -> SolaceTideState.Cond, as the raid changes it.
	var owned: Dictionary = {}
	var home: int = 0
	var home_hit: bool = false
	## site -> hits this raid (at most `solace_tide_site_hits_per_raid`, 1 by default: a Site is hit once per raid).
	var seen: Dictionary = {}
	## Sites whose sentry has blocked a line this raid (a sentry blocks once, then shields).
	var used: Dictionary = {}
	## site -> beams its sentry's shield still stops.
	var shl: Dictionary = {}
	var taken: int = 0
	var bpick: int = -1
	var lean: int = -1
	var home_dmg: int = 0
	var trace: Array = []
	var beam: String = ""
	## Known beams that fire after the RESPONSE.
	var n_known: int = 0
	## [known index, cells] after a SHIFT bend, else empty.
	var bend: Array = []
	## The raid's Heat before close: the state's Heat plus the ghost's.
	var heat: int = 0
	## The response hand: [id, type, verb] of the hand cards not placed.
	var rhand: Array = []
	## Set by `close`: the raid was a clean defense (GDD 7.3).
	var clean: bool = false

	func duplicate_sweep() -> Sweep:
		var o := Sweep.new()
		o.sent = sent.duplicate()
		o.names = names.duplicate()
		o.fixed = fixed.duplicate()
		o.proxies = proxies.duplicate()
		o.gates = gates.duplicate()
		o.ghost = ghost
		o.owned = owned.duplicate()
		o.home = home
		o.home_hit = home_hit
		o.seen = seen.duplicate()
		o.used = used.duplicate()
		o.shl = shl.duplicate()
		o.taken = taken
		o.bpick = bpick
		o.lean = lean
		o.home_dmg = home_dmg
		o.trace = trace.duplicate(true)
		o.beam = beam
		o.n_known = n_known
		o.bend = bend.duplicate(true)
		o.heat = heat
		o.rhand = rhand
		o.clean = clean
		return o


## One raid's fixed inputs: the board, the config, the drawn lines, the hand and what follows from them.
class Ctx extends RefCounted:
	var board: SolaceTideBoard
	var cfg: CampaignConfigData
	var draw: Dictionary = {}
	## Hand card ids in drawn order.
	var hand: Array = []
	## card id -> [type, verb].
	var cards: Dictionary = {}
	## The live Sites on this raid's lines, sorted: the only Sites a sentry can matter on.
	var rel: Array[StringName] = []
	## Known beams that fire this raid (by the Heat band, GDD 4.4).
	var n_known: int = 0
	## Per known beam, its SHIFT bend targets.
	var nbrs: Array = []
	## v2 port S7: card id -> shield beams after a block (SolaceTideState.shield_beams; the upgraded station card).
	var shield_beams: Dictionary = {}
	## P1 (M10 Q5w_B): card id -> true for a card whose player names its sentry type at placement (SolaceTideState.wild_cards; P2).
	var wild: Dictionary = {}


# ------------------------------------------------------------------------------------------------ small rules
## The Heat band: COOL 0, NOTICED 1, FLAGGED 2, HUNTED 3, PURGE 4 (the one band table, GDD 4.4).
static func band(heat: int, cfg: CampaignConfigData) -> int:
	var n := 0
	for lv in cfg.heat_band_levels():
		if heat >= lv:
			n += 1
	return n


## Cards in the raid hand at `heat`.
static func hand_size(heat: int, cfg: CampaignConfigData) -> int:
	var n := cfg.solace_tide_hand_base
	for lv in cfg.solace_tide_hand_heat:
		if heat >= lv:
			n += 1
	return n


## Known beams that fire at the Heat the raid starts with (GDD 4.4: 1 / 1 / 1 / 2 / 3 by band).
static func known_count(heat: int, cfg: CampaignConfigData) -> int:
	var n := 1
	for lv in cfg.solace_tide_beam_heat:
		if heat >= lv:
			n += 1
	return n


## HOME integrity one hit removes. `purge` = the raid the first crossing of the PURGE level queued.
static func home_damage(heat: int, purge: bool, cfg: CampaignConfigData, min_band: int = 0) -> int:
	var t := cfg.solace_tide_home_hit_damage_by_band
	if purge:
		return t[4]
	return t[mini(3, maxi(min_band, band(heat, cfg)))]


## The raid Heat levels that Heat moving from `old` to `new` crosses or frees (GDD 4.4): a level crossed upward while armed is
## used up (`st.disarmed`) and returned when `flag` is true (the netrun or HQ flags a raid); with `flag` false (Heat gained inside a
## raid) it is used up and nothing is returned. A level re-arms once Heat is `cfg.major_rearm_drop` below it. `levels` are the
## Heats the levels fire at, ascending (the last one is the PURGE level; reaching it queues the PURGE raid's home hit).
static func move_levels(st: SolaceTideState, old: int, new: int, levels: Array[int], cfg: CampaignConfigData, flag: bool) -> Array[int]:
	var out: Array[int] = []
	for i in levels.size():
		var lv: int = levels[i]
		if old < lv and lv <= new and not st.disarmed.has(lv):
			st.disarmed.append(lv)
			if i == levels.size() - 1:
				st.purge_queued = true
			if flag:
				out.append(lv)
	var kept: Array[int] = []
	for lv in st.disarmed:
		if new > lv - cfg.major_rearm_drop:
			kept.append(lv)
	IdSort.sort_ids(kept)
	st.disarmed = kept
	return out


## Adds `delta` Heat (clamped 0..heat_max) outside a raid. Gains count toward the raid cadence (`heat_gained`). Returns true when a
## raid Heat level was crossed while armed (it flags a raid at the netrun's close).
static func add_heat(st: SolaceTideState, delta: int, cfg: CampaignConfigData) -> bool:
	var old := st.heat
	st.heat = clampi(st.heat + delta, 0, cfg.heat_max)
	if delta > 0:
		st.heat_gained += delta  # gains count in full, even where the meter is capped
	return not move_levels(st, old, st.heat, cfg.heat_band_levels(), cfg, true).is_empty()


## CITY LOST / BREACHED check (R-E): HOME at 0, or INFECTED cards outnumber healthy cards (DOSE counts as healthy); a v2 state
## (`city_lost_at` > 0, GDD 7.3) is lost at that many INFECTED cards, DOSEs not counted.
static func check_loss(st: SolaceTideState) -> void:
	if st.lost != SolaceTideState.LOST_NONE:
		return
	if st.home <= 0:
		st.lost = SolaceTideState.LOST_BREACHED
		return
	var w := st.wound_count()
	if st.city_lost_at > 0:  # v2 (GDD 7.3): a fixed count of INFECTED cards; DOSEs do not count as healthy
		if w >= st.city_lost_at:
			st.lost = SolaceTideState.LOST_CITY
		return
	if w > st.deck.size() - w:
		st.lost = SolaceTideState.LOST_CITY


## How many more INFECTED cards end the city (for the PLAN banner "1 more = CITY LOST"): the smallest k with
## INFECTED + k > healthy (DOSE counts as healthy); a v2 state: `city_lost_at` less the INFECTED cards held. 0 when INFECTED already outnumber healthy cards: the raid's close
## will end the campaign unless HOME falls first (BREACHED is checked first).
static func loss_margin(st: SolaceTideState) -> int:
	var w := st.wound_count()
	if st.city_lost_at > 0:  # v2: the INFECTED cards still missing from the fixed count
		return maxi(0, st.city_lost_at - w)
	return maxi(0, st.deck.size() - 2 * w + 1)


## The HQ step's CITY LOST warning (GDD 7.3, v2): true while the INFECTED cards held are at or past `city_lost_warn_at` but short of the
## loss count, where CLEAN is the answer. Always false under the older rule (`city_lost_at` 0).
static func city_lost_warning(st: SolaceTideState, cfg: CampaignConfigData) -> bool:
	var w := st.wound_count()
	return st.city_lost_at > 0 and w >= cfg.city_lost_warn_at and w < st.city_lost_at


## Adds one INFECTED card per Site (id "w%03d"; `type` = the Site).
static func add_infected(st: SolaceTideState, sites: Array) -> void:
	for s in sites:
		st.deck.append(["w%03d" % st.inf_n, String(s), SolaceTideState.VERB_WOUND])
		st.inf_n += 1
	st.sort_deck()
	st.infected_total += sites.size()


## A DOSE card arrives.
static func add_dose(st: SolaceTideState) -> void:
	st.deck.append(["x%d" % st.dose_n, "-", SolaceTideState.VERB_DOSE])
	st.dose_n += 1
	st.sort_deck()


## An Armory card drops (type D, N or E; verb GUARD unless the R-C mapping gives another). `guaranteed`: a defense card won at an
## Elite or the layer-4 Rack is dealt first into the next raid hand (GDD 7.2).
static func add_asset(st: SolaceTideState, card_type: String, verb: String = SolaceTideState.VERB_GUARD, guaranteed: bool = false) -> void:
	var id := "a%02d" % st.asset_n
	st.deck.append([id, card_type, verb])
	if guaranteed:
		st.next_hand.append(id)
	st.asset_n += 1
	st.sort_deck()


## The GUARD types an Elite win may add, in the sim's order (D, N, E).
const GUARD_TYPES: Array[String] = ["D", "N", "E"]


## R3 (GDD 7.2, M12 payoff 3): the type the next Elite GUARD card takes, drawn at random from the GUARD cards already in the deck,
## weighted by how many of each type it holds (the sim's `x = rand * sum(w)` walk over D, N, E). "" when the deck holds no GUARD
## card. The draw comes from its own stream of the campaign seed and the cards added so far, so it is a pure function of both.
static func elite_guard_type(st: SolaceTideState, campaign_seed: int) -> String:
	var w: Array[int] = [0, 0, 0]
	var total := 0
	for c in st.deck:
		if String(c[2]) == SolaceTideState.VERB_GUARD:
			var i := GUARD_TYPES.find(String(c[1]))
			if i >= 0:
				w[i] += 1
				total += 1
	if total == 0:
		return ""
	var rng := RngStreams.make_stream(campaign_seed, StringName("%s%d" % [RngStreams.ELITE_GUARD_STREAM_PREFIX, st.guard_cards_gained]))
	var x := rng.randf() * float(total)
	var k := 0
	while k < 2 and x >= float(w[k]):
		x -= float(w[k])
		k += 1
	return GUARD_TYPES[k]


## R3: one Elite fight won adds one GUARD card to the deck (not dealt first: the normal draw), at most `cfg.elite_guard_cap` per
## campaign. Returns the new card [id, type, verb], or [] when the cap is reached or the deck has no GUARD type to copy.
static func add_elite_guard(st: SolaceTideState, cfg: CampaignConfigData, campaign_seed: int) -> Array:
	if st.guard_cards_gained >= cfg.elite_guard_cap:
		return []
	var t := elite_guard_type(st, campaign_seed)
	if t == "":
		return []
	add_asset(st, t, SolaceTideState.VERB_GUARD, false)
	st.guard_cards_gained += 1
	var id := "a%02d" % (st.asset_n - 1)
	for c in st.deck:
		if c[0] == id:
			return c
	return []


static func _live(owned: Dictionary, site: StringName) -> bool:
	return owned.has(site) and int(owned[site]) != SolaceTideState.Cond.TAKEN


# ------------------------------------------------------------------------------------------------ START of a raid
## The start of a raid (every raid after the first): the one fall rule (GDD 3.3: a Site still DOWN falls to TAKEN, one INFECTED
## card each), then SPREAD (GDD 7.4): up to `solace_tide_doses_per_decay` DOSE cards are spent, each removing an INFECTED card.
## SPREAD adds no INFECTED of its own. START never ends the campaign: CITY LOST is checked when the raid closes.
static func decay(st: SolaceTideState, cfg: CampaignConfigData) -> void:
	var downs: Array = []
	for s in st.owned.keys():
		if int(st.owned[s]) == SolaceTideState.Cond.DOWN:
			downs.append(s)
	IdSort.sort_ids(downs)
	for s in downs:
		st.owned[s] = SolaceTideState.Cond.TAKEN
	st.sites_lost += downs.size()
	add_infected(st, downs)
	st.dose_spent = 0
	for _i in cfg.solace_tide_doses_per_decay:
		var dc := st.dose_cards()
		if dc.is_empty() or st.wound_count() == 0:
			break
		st.remove_card(dc[0][0])
		st.dose_spent += 1
		var worst := ""
		for c in st.deck:
			if c[2] == SolaceTideState.VERB_WOUND and String(c[0]) > worst:
				worst = c[0]
		st.remove_card(worst)


# ------------------------------------------------------------------------------------------------ DRAW and HAND
static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


static func _line(kind: String, cells: Array, line_type: String, home: bool) -> Dictionary:
	return {"kind": kind, "cells": cells, "type": line_type, "home": home}


## R-J: the paths of a pool through the most live owned Sites, in pool order (the known beams' candidates, as the sealed
## beams' P-target rule); the whole pool when no path crosses a live owned Site.
static func most_owned(paths: Array, st: SolaceTideState) -> Array:
	var best := 0
	var counts: Array[int] = []
	for p in paths:
		var n := 0
		for s in p:
			if st.is_live(s):
				n += 1
		counts.append(n)
		best = maxi(best, n)
	if best == 0:
		return paths
	var out: Array = []
	for i in paths.size():
		if counts[i] == best:
			out.append(paths[i])
	return out


## The raid's lines, from the `raids` stream (the order of draws: candidate sort keys, the type permutation, real A, the known
## beams, the hunter type, its two streets and the real one). Known beams: as many as the Heat band fires (`known_count` of the
## state's Heat); in the first `solace_tide_early_raids` raids ROUTEs, after that STREETs aimed at the most-owned paths. Returns
## {"known", "cands", "real_a", "hunter_type", "hunters", "hunter_real", "n_paths"}. `st.raid_n` is this raid's index.
static func draw_lines(board: SolaceTideBoard, st: SolaceTideState, cfg: CampaignConfigData,
		rng: RandomNumberGenerator) -> Dictionary:
	var pool := board.route_pool
	var keys: Array = []
	for i in pool.size():
		var n := 0
		for s in pool[i]:
			if st.is_live(s):
				n += 1
		keys.append([i, -n, rng.randf()])
	keys.sort_custom(func(a: Array, b: Array) -> bool:
		if a[1] != b[1]:
			return a[1] < b[1]
		if a[2] != b[2]:
			return a[2] < b[2]
		return a[0] < b[0])
	var ncand := mini(mini(cfg.solace_tide_candidates, keys.size()), TYPES.size())
	var perm: Array = TYPES.duplicate()
	_shuffle(perm, rng)
	var cands: Array = []
	var cand_cells: Array = []
	for k in ncand:
		var cells: Array = pool[keys[k][0]]
		cand_cells.append(cells)
		cands.append(_line("ROUTE", cells.duplicate(), perm[k], true))
	var real := rng.randi_range(0, ncand - 1)
	var spool := board.street_pool(cand_cells, st.owned)
	var kpool: Array = pool
	var kspool: Array = spool
	if cfg.solace_tide_known_target:
		kpool = most_owned(pool, st)
		kspool = most_owned(spool, st)
	var known: Array = []
	for _i in known_count(st.heat, cfg):
		var pct := cfg.solace_tide_early_route_pct if st.raid_n < cfg.solace_tide_early_raids else cfg.solace_tide_known_route_pct
		if rng.randf() * 100.0 < float(pct):
			var r: Array = kpool[rng.randi_range(0, kpool.size() - 1)]
			known.append(_line("ROUTE", r.duplicate(), TYPES[rng.randi_range(0, TYPES.size() - 1)], true))
		else:
			var c: Array = kspool[rng.randi_range(0, kspool.size() - 1)]
			known.append(_line("STREET", c.duplicate(), TYPES[rng.randi_range(0, TYPES.size() - 1)], false))
	var htype: String = TYPES[rng.randi_range(0, TYPES.size() - 1)]
	var hc: Array = []
	if spool.size() >= 2:
		var i1 := rng.randi_range(0, spool.size() - 1)
		var i2 := rng.randi_range(0, spool.size() - 2)
		if i2 >= i1:
			i2 += 1
		hc = [spool[i1], spool[i2]]
	else:
		hc = [spool[0], spool[0]]
	var hunters: Array = []
	for c in hc:
		hunters.append(_line("STREET", (c as Array).duplicate(), htype, false))
	var hreal := rng.randi_range(0, 1)
	return {"known": known, "cands": cands, "real_a": real, "hunter_type": htype,
		"hunters": hunters, "hunter_real": hreal, "n_paths": pool.size()}


## The raid hand (GDD 7.2): `hand_size(heat)` cards. The cards in `st.next_hand` (a defense card won since the last raid) and the
## stationed operatives' class cards (`st.station_cards`) are dealt first, in that order; the rest is the deck's ids, sorted,
## with at most `raid_hand_infected_cap` INFECTED cards (the lowest ids; the others stay in the deck), shuffled from the same
## `raids` stream (after the lines).
static func draw_hand(st: SolaceTideState, cfg: CampaignConfigData, rng: RandomNumberGenerator) -> Array:
	var size := hand_size(st.heat, cfg)
	var in_deck := {}
	for c in st.deck:
		in_deck[String(c[0])] = c
	var sure: Array = []
	for id in st.next_hand + st.station_cards:
		if in_deck.has(id) and not sure.has(id):
			sure.append(id)
	sure = sure.slice(0, size)
	var ids: Array = []
	var wounds := 0
	for c in st.deck:
		ids.append(String(c[0]))
	IdSort.sort_ids(ids)
	var rest: Array = []
	for id in ids:
		if sure.has(id):
			continue
		if in_deck[id][2] == SolaceTideState.VERB_WOUND:
			wounds += 1
			if wounds > cfg.raid_hand_infected_cap:
				continue
		rest.append(id)
	_shuffle(rest, rng)
	return sure + rest.slice(0, mini(size - sure.size(), rest.size()))


## The paths a SHIFT can bend each fired known beam onto: the other paths of its own pool that start or end at the same Site, in
## pool order, per known beam. A route bends within the route pool, a street within this raid's street pool.
static func bend_neighbors(board: SolaceTideBoard, draw: Dictionary, st: SolaceTideState, n_known: int) -> Array:
	var cand_cells: Array = []
	for ln in draw["cands"]:
		cand_cells.append(ln["cells"])
	var spool := board.street_pool(cand_cells, st.owned)
	var out: Array = []
	for i in n_known:
		var ln: Dictionary = draw["known"][i]
		var pool: Array = board.route_pool if ln["kind"] == "ROUTE" else spool
		var cells: Array = ln["cells"]
		var near: Array = []
		for p in pool:
			if not SolaceTideBoard._same(p, cells) and (p[0] == cells[0] or p[p.size() - 1] == cells[cells.size() - 1]):
				near.append(p)
		out.append(near)
	return out


## Builds a raid's context from its lines and hand.
static func make_ctx(board: SolaceTideBoard, st: SolaceTideState, cfg: CampaignConfigData, draw: Dictionary,
		hand: Array, _raid_idx: int) -> Ctx:
	var ctx := Ctx.new()
	ctx.board = board
	ctx.cfg = cfg
	ctx.draw = draw
	ctx.hand = hand
	ctx.n_known = mini(known_count(st.heat, cfg), (draw["known"] as Array).size())
	for c in st.deck:
		ctx.cards[String(c[0])] = [String(c[1]), String(c[2])]
	ctx.shield_beams = st.shield_beams.duplicate()
	for w in st.wild_cards:
		ctx.wild[w] = true
	var on_lines := {}
	var lines: Array = []
	lines.append_array((draw["known"] as Array).slice(0, ctx.n_known))
	lines.append_array(draw["cands"])
	lines.append_array(draw["hunters"])
	for ln in lines:
		for s in ln["cells"]:
			on_lines[s] = true
	for s in board.sites:
		if on_lines.has(s) and st.is_live(s):
			ctx.rel.append(s)
	ctx.nbrs = bend_neighbors(board, draw, st, ctx.n_known)
	return ctx


## Starts raid `raid_idx`: resets the cadence counters, runs the start (the fall rule and SPREAD, every raid after the first),
## then draws the lines and the hand from `rng` (the `raids` stream).
static func begin_raid(board: SolaceTideBoard, st: SolaceTideState, cfg: CampaignConfigData,
		rng: RandomNumberGenerator, raid_idx: int) -> Ctx:
	st.netruns_since_raid = 0
	st.heat_gained = 0
	if raid_idx > 0:
		decay(st, cfg)
	st.raid_n = raid_idx
	var draw := draw_lines(board, st, cfg, rng)
	var hand := draw_hand(st, cfg, rng)
	return make_ctx(board, st, cfg, draw, hand, raid_idx)


# ------------------------------------------------------------------------------------------------ PLAN
## Every legal placement, in the oracle's order: at most `max_placed` hand cards (verb GUARD, SHIFT or JAM) on the raid's
## live Sites, one per Site, distinct by the (type, verb) signature per Site (a signature uses its lowest free id); then
## the same with the ghost on HOME while the kit has one. Returns Array of place dictionaries.
static func placements(ctx: Ctx, st: SolaceTideState) -> Array:
	var hids: Array = []
	for i in ctx.hand:
		if PLACEABLE.has(ctx.cards[i][1]):
			hids.append(i)
	var sigs: Array = []
	for i in hids:
		var sig: Array = [ctx.cards[i][0], ctx.cards[i][1], ctx.wild.has(i)]  # a wild card is its own signature (P2)
		var known := false
		for s in sigs:
			if s[0] == sig[0] and s[1] == sig[1] and s[2] == sig[2]:
				known = true
				break
		if not known:
			sigs.append(sig)
	var maps: Array = [{}]
	var cells := ctx.rel
	for a in cells.size():
		for s1 in sigs:
			var j1 := _pick(ctx, hids, s1, [])
			maps.append({cells[a]: j1})
			for b in range(a + 1, cells.size()):
				for s2 in sigs:
					var j2 := _pick(ctx, hids, s2, [j1])
					if j2 != "":
						maps.append({cells[a]: j1, cells[b]: j2})
	if ctx.cfg.solace_tide_max_placed < 2:
		var cut: Array = []
		for m in maps:
			if m.size() <= ctx.cfg.solace_tide_max_placed:
				cut.append(m)
		maps = cut
	var ghosts: Array[StringName] = [&""]
	if st.ghost > 0:
		ghosts.append(HOME_WORD)
	var out: Array = []
	for g in ghosts:
		var slots := sentry_slots(ctx.cfg, g != &"")
		for m in maps:
			if (m as Dictionary).size() > slots:
				continue
			for nm in _name_options(ctx, m):
				var p := {"sentries": m, "ghost": g}
				if not nm.is_empty():
					p["names"] = nm
				out.append(p)
	return out


## The sentries a placement may stand: `solace_tide_max_placed`, one fewer while the ghost is on HOME when the RD1 lever
## `solace_tide_ghost_takes_slot` is on (the ghost uses a sentry slot). PLAN, the placements and the auto defense all read this.
static func sentry_slots(cfg: CampaignConfigData, ghost_on: bool) -> int:
	return maxi(0, cfg.solace_tide_max_placed - (1 if ghost_on and cfg.solace_tide_ghost_takes_slot else 0))


## P2 (M11): the namings of the wild cards in the sentry map `m`: every placed wild card takes, in turn, each of the three types
## (the sim's rule: the wild sentry stands as the type it is needed for). [{}] when no wild card is placed.
static func _name_options(ctx: Ctx, m: Dictionary) -> Array:
	var opts: Array = [{}]
	var sites: Array = m.keys()
	IdSort.sort_ids(sites)
	for site in sites:
		var cid: String = m[site]
		if not ctx.wild.has(cid):
			continue
		var next: Array = []
		for o in opts:
			for t in TYPES:
				var o2: Dictionary = (o as Dictionary).duplicate()
				o2[cid] = t
				next.append(o2)
		opts = next
	return opts


## The type a placed card stands as: a wild card's named type (place["names"]); a card without a name, or any other card, its own type.
static func placed_type(ctx: Ctx, names: Dictionary, card_id: String) -> String:
	if ctx.wild.has(card_id) and names.has(card_id) and TYPES.has(String(names[card_id])):
		return String(names[card_id])
	return String(ctx.cards[card_id][0])


static func _pick(ctx: Ctx, hids: Array, sig: Array, used: Array) -> String:
	var best := ""
	for i in hids:
		if used.has(i):
			continue
		var c: Array = ctx.cards[i]
		if c[0] == sig[0] and c[1] == sig[1] and ctx.wild.has(i) == bool(sig[2]) and (best == "" or String(i) < best):
			best = i
	return best


# ------------------------------------------------------------------------------------------------ launch, RESPONSE
## The sentry types that guard home (the home gate, GDD 7.2): a sentry on the last live Site before home on any ROUTE of this
## raid (the printed beams and the 3 candidates, as shown at PLAN) guards home against every ROUTE of its type.
static func gates_of(ctx: Ctx, sw: Sweep) -> Array[String]:
	var out: Array[String] = []
	if sw.sent.is_empty():
		return out
	var lines: Array = (ctx.draw["known"] as Array).slice(0, ctx.n_known)
	lines.append_array(ctx.draw["cands"])
	for ln in lines:
		if not ln["home"]:
			continue
		var last: StringName = &""
		for c in ln["cells"]:
			if _live(sw.owned, c):
				last = c
		if last == &"" or not sw.sent.has(last):
			continue
		var t: String = placed_type(ctx, sw.names, sw.sent[last])  # a named wild sentry guards its named type's gate (P2, the sim's rule)
		if not out.has(t):
			out.append(t)
	IdSort.sort_ids(out)
	return out


## Starts the sweep of a placement: the Heat with the ghost's, HOME's damage, the known beams that will fire, the node effects
## (Firewall Relay sentries, Proxy Relays), the home gates and the response hand. The known beams are shown here and fire after
## the RESPONSE.
static func launch(ctx: Ctx, st: SolaceTideState, place: Dictionary) -> Sweep:
	var cfg := ctx.cfg
	var sw := Sweep.new()
	sw.ghost = place["ghost"]
	sw.heat = st.heat + (cfg.solace_tide_ghost_heat if sw.ghost != &"" else 0)
	sw.sent = (place["sentries"] as Dictionary).duplicate()
	sw.names = (place.get("names", {}) as Dictionary).duplicate()
	sw.owned = st.owned.duplicate()
	sw.home = st.home
	sw.home_dmg = st.forced_home if st.forced_home > 0 else home_damage(st.heat, st.purge_queued, cfg, st.min_band)
	sw.n_known = ctx.n_known
	for s in st.relays.keys():
		if int(st.owned.get(s, -1)) == SolaceTideState.Cond.OK:
			sw.fixed[s] = st.relays[s]
	for s in st.proxies:
		if int(st.owned.get(s, -1)) == SolaceTideState.Cond.OK:
			sw.proxies.append(s)
	var used := {}
	for j in sw.sent.values():
		used[j] = true
	for j in ctx.hand:
		if not used.has(j):
			sw.rhand.append([j, ctx.cards[j][0], ctx.cards[j][1]])
	sw.gates = gates_of(ctx, sw)
	return sw


static func _has_verb(rhand: Array, verb: String) -> bool:
	for c in rhand:
		if c[2] == verb:
			return true
	return false


## The RESPONSE options (GDD 7.2): HOLD; SHIFT with a SHIFT card in the response hand (move a sentry to a free Site on a
## line, or bend a fired known beam); JAM with a JAM card (cancels the hunter).
static func response_options(ctx: Ctx, sw: Sweep) -> Array:
	var board := ctx.board
	var out: Array = [["HOLD"]]
	var targets: Array[StringName] = []
	for s in ctx.rel:
		if _live(sw.owned, s) and not sw.sent.has(s):
			targets.append(s)
	var can_shift := _has_verb(sw.rhand, SolaceTideState.VERB_SHIFT)
	if can_shift:
		for s in board.sites:
			if sw.sent.has(s):
				for t in targets:
					out.append(["SHIFT", s, t])
	if _has_verb(sw.rhand, SolaceTideState.VERB_JAM):
		out.append(["JAM"])
	if can_shift and not ctx.nbrs.is_empty():
		for i in sw.n_known:
			for p in ctx.nbrs[i]:
				out.append(["SHIFT", i, p])
	return out


## True when a SHIFT response bends a known beam (["SHIFT", known_index, cells]); false when it moves a sentry (["SHIFT", from, to]).
static func is_bend(r: Array) -> bool:
	return String(r[0]) == "SHIFT" and (r[1] is int or r[1] is float)


## The name the raid screen groups and draws response `r` under: "HOLD", "JAM", "SHIFT_MOVE" (a SHIFT that moves a sentry) or "SHIFT_BEND".
static func ui_head(r: Array) -> String:
	if String(r[0]) == "SHIFT":
		return "SHIFT_BEND" if is_bend(r) else "SHIFT_MOVE"
	return String(r[0])


## Applies a response to the sweep (before any beam fires). It does not charge the Heat (`close` does).
static func respond(ctx: Ctx, sw: Sweep, r: Array) -> void:
	if String(r[0]) != "SHIFT":
		return
	if is_bend(r):
		sw.bend = [int(r[1]), (r[2] as Array).duplicate()]
	else:
		var card = sw.sent[r[1]]
		sw.sent.erase(r[1])
		sw.sent[r[2]] = card
		sw.gates = gates_of(ctx, sw)


# ------------------------------------------------------------------------------------------------ the corp's B
static func _others(ctx: Ctx, a: int) -> Array:
	var out: Array = []
	for k in (ctx.draw["cands"] as Array).size():
		if k != a:
			out.append(k)
	return out


## The corp's B (an index into the two candidates other than A): the one through more live owned Sites at the raid's start; a tie
## takes the first (GDD 7.2: "the corporation's pick of the remaining two").
static func b_rule(ctx: Ctx, owned: Dictionary, a: int) -> int:
	var best := 0
	var best_n := -1
	var others := _others(ctx, a)
	for k in others.size():
		var n := 0
		for c in ctx.draw["cands"][others[k]]["cells"]:
			if _live(owned, c):
				n += 1
		if n > best_n:
			best_n = n
			best = k
	return best


# ------------------------------------------------------------------------------------------------ SCAN, play
## The type of the sentry standing on `cell` ("" when none): a placed card over a Firewall Relay's fixed sentry.
static func sentry_type(ctx: Ctx, sw: Sweep, cell: StringName) -> String:
	if sw.sent.has(cell):
		return placed_type(ctx, sw.names, sw.sent[cell])
	return String(sw.fixed.get(cell, ""))


## Does the sentry on `cell` answer a line of `line_type`? The sentry's type (a placed wild card, the Safehouse station card on v2, stands as
## the type its player named) must equal the line's. Scan, forecast and the PLAN's sentry check all read this one test.
static func sentry_answers(ctx: Ctx, sw: Sweep, cell: StringName, line_type: String) -> bool:
	return sentry_type(ctx, sw, cell) == line_type


## SCAN one line: walk the cells in order. A live Site's sentry of the line's type blocks and stops the line (once per raid) and
## shields its Site from the next `solace_tide_sentry_shield_beams` beams (the beam goes on past a shielded Site); otherwise a live
## Site hit fewer than `solace_tide_site_hits_per_raid` times this raid (1 by default; RD1 lever) is hit (OK -> DOWN, DOWN -> TAKEN)
## and the beam goes on. A ROUTE that reaches home hits it once per raid unless the ghost stands there or a home gate of the line's
## type guards it; a Proxy Relay on the ROUTE takes 1 off.
static func scan(ctx: Ctx, sw: Sweep, ln: Dictionary) -> void:
	for cell in ln["cells"]:
		if not _live(sw.owned, cell):
			continue
		if sentry_answers(ctx, sw, cell, String(ln["type"])) and not sw.used.has(cell):
			sw.used[cell] = true
			if ctx.cfg.solace_tide_sentry_shields:
				sw.shl[cell] = int(ctx.shield_beams.get(String(sw.sent.get(cell, "")), ctx.cfg.solace_tide_sentry_shield_beams))
			sw.trace.append([sw.beam, String(cell), "block"])
			return
		if int(sw.shl.get(cell, 0)) > 0:
			sw.shl[cell] = int(sw.shl[cell]) - 1
			continue
		if int(sw.seen.get(cell, 0)) >= ctx.cfg.solace_tide_site_hits_per_raid:
			continue
		if int(sw.owned[cell]) == SolaceTideState.Cond.OK:
			sw.owned[cell] = SolaceTideState.Cond.DOWN
		else:
			sw.owned[cell] = SolaceTideState.Cond.TAKEN
			sw.taken += 1
		sw.seen[cell] = int(sw.seen.get(cell, 0)) + 1
		sw.trace.append([sw.beam, String(cell), "hit"])
	if ln["home"] and sw.ghost != HOME_WORD and not sw.home_hit:
		if sw.gates.has(String(ln["type"])):
			sw.trace.append([sw.beam, "HOME", "gate"])
			return
		var dmg := sw.home_dmg
		for cell in ln["cells"]:
			if sw.proxies.has(cell):
				dmg -= 1
				break
		sw.home = maxi(0, sw.home - maxi(0, dmg))
		sw.trace.append([sw.beam, "HOME", "home"])
		sw.home_hit = true


## The known beams fire after the RESPONSE; a SHIFT bend moves one onto its new cells.
static func fire_known(ctx: Ctx, sw: Sweep) -> void:
	for i in sw.n_known:
		var ln: Dictionary = ctx.draw["known"][i]
		if not sw.bend.is_empty() and sw.bend[0] == i:
			ln = _line(ln["kind"], sw.bend[1], ln["type"], ln["home"])
		sw.beam = "known%d" % i
		scan(ctx, sw, ln)


## The corp's pick of sealed B for A, on the board as the raid started (it does not see the response). `lean` equals the pick.
static func pick_b(ctx: Ctx, pre: Sweep, post: Sweep, a: int) -> int:
	var bi := b_rule(ctx, pre.owned, a)
	post.lean = bi
	post.bpick = bi
	return bi


## One full raid on one outcome: sealed A = candidate `a`, hunter street `h` (the real ones are in the draw). Returns
## {"state", "tier", "sweep", "trace", "lean", "b_pick", "home_dmg", "clean"}. The state is the end of the raid before
## `finish_raid`.
static func play(ctx: Ctx, st: SolaceTideState, place: Dictionary, resp: Array, a: int, h: int) -> Dictionary:
	var sw := launch(ctx, st, place)
	var pre := sw.duplicate_sweep()
	respond(ctx, sw, resp)
	var bi := pick_b(ctx, pre, sw, a)
	fire_known(ctx, sw)
	sw.beam = "sealed_a"
	scan(ctx, sw, ctx.draw["cands"][a])
	sw.beam = "sealed_b"
	scan(ctx, sw, ctx.draw["cands"][_others(ctx, a)[bi]])
	if resp[0] != "JAM":
		sw.beam = "hunter"
		scan(ctx, sw, ctx.draw["hunters"][h])
	var ns := close(ctx, st, place, sw, resp)
	return _result(ns, tier_of(st, ns), sw)


static func _result(ns: SolaceTideState, tier_word: String, sw: Sweep) -> Dictionary:
	return {"state": ns, "tier": tier_word, "sweep": sw, "trace": sw.trace, "lean": sw.lean, "b_pick": sw.bpick,
		"home_dmg": sw.home_dmg, "clean": sw.clean}


## The preview of a setup: every outcome of the raid, 12 rows for A 0..2 x B slot 0..1 x hunter 0..1, each
## {"a", "b_slot", "hunter", "tier", "result"} where result is what `play` returns. Shares the work before the
## outcome splits (launch, response, known beams), so it is a separate path from `play` and must equal it (the B slot is
## the corp's pick, so both slots of a row are the same outcome).
static func forecast(ctx: Ctx, st: SolaceTideState, place: Dictionary, resp: Array) -> Array:
	var sw0 := launch(ctx, st, place)
	var sw1 := sw0.duplicate_sweep()
	respond(ctx, sw1, resp)
	var swk := sw1.duplicate_sweep()
	fire_known(ctx, swk)
	var rows: Array = []
	var n := (ctx.draw["cands"] as Array).size()
	var by_ah := {}
	for a in n:
		var post := sw1.duplicate_sweep()
		var bi := pick_b(ctx, sw0, post, a)
		var sw2 := swk.duplicate_sweep()
		sw2.lean = post.lean
		sw2.bpick = post.bpick
		sw2.beam = "sealed_a"
		scan(ctx, sw2, ctx.draw["cands"][a])
		sw2.beam = "sealed_b"
		scan(ctx, sw2, ctx.draw["cands"][_others(ctx, a)[bi]])
		for h in 2:
			var sw3 := sw2.duplicate_sweep()
			if resp[0] != "JAM":
				sw3.beam = "hunter"
				scan(ctx, sw3, ctx.draw["hunters"][h])
			var ns := close(ctx, st, place, sw3, resp)
			by_ah[a * 2 + h] = _result(ns, tier_of(st, ns), sw3)
	for a in n:
		for slot in 2:
			for h in 2:
				var res: Dictionary = by_ah[a * 2 + h]
				rows.append({"a": a, "b_slot": slot, "hunter": h, "tier": res["tier"], "result": res})
	return rows


# ------------------------------------------------------------------------------------------------ close, tiers
## Closes a raid: the new state. Nothing falls at the close (the fall rule runs at the next raid's start, `decay`). INFECTED
## cards for the Sites newly TAKEN (id order; a home hit adds none); the Heat (ghost, card response, clean defense); a clean
## defense (no Site newly TAKEN and at most `solace_tide_clean_max_down` newly DOWN; a home hit still counts, GDD 7.3) pays
## the Schematics of the raid's Heat band and cools the Heat; the ghost used; CITY LOST / BREACHED. Does not reset
## `purge_queued` or the cadence counters (`finish_raid`).
static func close(ctx: Ctx, st: SolaceTideState, place: Dictionary, sw: Sweep, resp: Array) -> SolaceTideState:
	var cfg := ctx.cfg
	var ns := st.duplicate_state()
	ns.owned = sw.owned.duplicate()
	ns.home = sw.home
	var fresh: Array = []
	var new_down := 0
	for s in sw.owned.keys():
		var was := int(st.owned.get(s, -1))
		var now := int(sw.owned[s])
		if now == SolaceTideState.Cond.TAKEN and was != SolaceTideState.Cond.TAKEN:
			fresh.append(s)
		elif now == SolaceTideState.Cond.DOWN and was == SolaceTideState.Cond.OK:
			new_down += 1
	IdSort.sort_ids(fresh)
	sw.clean = fresh.is_empty() and new_down <= cfg.solace_tide_clean_max_down
	var heat := sw.heat
	if sw.clean:
		heat += cfg.solace_tide_clean_heat
		ns.schematics += cfg.raid_schematics_by_tier[clampi(band(st.heat, cfg), 0, cfg.raid_schematics_by_tier.size() - 1)]
	if CARD_RESPONSES.has(String(resp[0])):
		heat += cfg.solace_tide_card_response_heat
	ns.heat = clampi(heat, 0, cfg.heat_max)
	if place["ghost"] != &"":
		ns.ghost -= 1
	ns.sites_lost += fresh.size()
	add_infected(ns, fresh)
	check_loss(ns)
	return ns


## The raid tier (GDD 7.3): BREACHED (HOME 0), DAMAGED (HOME lower), SITES LOST (two or more Sites newly DOWN or one newly
## TAKEN), else HOLDS.
static func tier_of(before: SolaceTideState, after: SolaceTideState) -> String:
	if after.home <= 0:
		return TIER_BREACHED
	if after.home < before.home:
		return TIER_DAMAGED
	var new_down := 0
	var new_taken := 0
	for s in after.owned.keys():
		var was := int(before.owned.get(s, -1))
		var now := int(after.owned[s])
		if now == SolaceTideState.Cond.DOWN and was == SolaceTideState.Cond.OK:
			new_down += 1
		if now == SolaceTideState.Cond.TAKEN and was != SolaceTideState.Cond.TAKEN:
			new_taken += 1
	return TIER_SITES_LOST if new_down >= 2 or new_taken >= 1 else TIER_HOLDS


## After the raid is read: the PURGE raid has fired, the cards dealt first are spent and the cadence restarts (Heat gained and
## netruns since the last raid).
static func finish_raid(ns: SolaceTideState, _resp: Array = [], _raid_idx: int = 0) -> void:
	ns.purge_queued = false
	ns.next_hand = []
	ns.heat_gained = 0
	ns.netruns_since_raid = 0


# ------------------------------------------------------------------------------------------------ the HQ step
## The Schematics to patch HOME: [points, cost] for every point the Schematics buy (1.0 each by default).
static func patch_cost(st: SolaceTideState, cfg: CampaignConfigData) -> Array:
	var missing := st.home_max - st.home
	var per := cfg.home_repair_cost_per_point
	var n := mini(missing, floori(float(st.schematics) / maxf(0.0001, per)))
	if n > 0:
		return [n, ceili(n * per)]
	return [0, 0]


## The Schematics to repair one DOWN Site.
static func repair_cost(cfg: CampaignConfigData) -> int:
	return int(cfg.node_base_cost * cfg.node_repair_ratio)


## The HQ Heat purchase's price: the base plus the increment for each one already made.
static func cool_price(st: SolaceTideState, cfg: CampaignConfigData) -> int:
	return cfg.heat_purchase_cost + cfg.heat_purchase_increment * st.cools


## The HQ step options after a raid, in order: [repair (a DOWN Site id or &""), build ("", "CLEAN", "COOL"), patch].
static func between_options(st: SolaceTideState, cfg: CampaignConfigData) -> Array:
	var downs: Array = []
	for s in st.owned.keys():
		if int(st.owned[s]) == SolaceTideState.Cond.DOWN:
			downs.append(s)
	IdSort.sort_ids(downs)
	var builds: Array = [""]
	if st.wound_count() > 0:
		builds.append(BUILD_CLEAN)
	if st.heat > 0 and not st.cool_cut:  # v2 (GDD 7.5): COOL is cut from the HQ step
		builds.append(BUILD_COOL)
	var patches: Array = [false]
	if st.home < st.home_max:
		patches.append(true)
	var repairs: Array = [&""]
	repairs.append_array(downs)
	var out: Array = []
	for r in repairs:
		var rc := repair_cost(cfg) if r != &"" else 0
		for b in builds:
			var bc := 0
			if b == BUILD_CLEAN:
				bc = cfg.solace_tide_clean_price
			elif b == BUILD_COOL:
				bc = cool_price(st, cfg)
			for pt in patches:
				if rc + bc + (1 if pt else 0) <= st.schematics:
					out.append([r, b, pt])
	return out


## The HQ step, in order: PATCH (every HOME point the Schematics buy), REPAIR one DOWN Site, CLEAN or COOL, then install
## the CLEARED Sites while node_base_cost is affordable. Returns the new state.
static func between(st: SolaceTideState, opt: Array, cfg: CampaignConfigData) -> SolaceTideState:
	var ns := st.duplicate_state()
	var rep: StringName = opt[0]
	var build: String = opt[1]
	if opt[2]:
		var pc := patch_cost(ns, cfg)
		if pc[0] > 0:
			ns.schematics -= pc[1]
			ns.home += pc[0]
	if rep != &"" and ns.owned.get(rep, -1) == SolaceTideState.Cond.DOWN and ns.schematics >= repair_cost(cfg):
		ns.schematics -= repair_cost(cfg)
		ns.owned[rep] = SolaceTideState.Cond.OK
	if build == BUILD_COOL and not ns.cool_cut and ns.schematics >= cool_price(ns, cfg):
		ns.schematics -= cool_price(ns, cfg)
		ns.cools += 1
		add_heat(ns, -cfg.heat_purchase_amount, cfg)
	if build == BUILD_CLEAN and ns.schematics >= cfg.solace_tide_clean_price and ns.wound_count() > 0:
		ns.schematics -= cfg.solace_tide_clean_price
		var worst := ""
		for c in ns.deck:
			if c[2] == SolaceTideState.VERB_WOUND and String(c[0]) > worst:
				worst = c[0]
		ns.remove_card(worst)
	install_pending(ns, cfg)
	return ns


## CLEARED Sites wait for Schematics: in id order, each is installed (node_base_cost) while the Schematics allow.
static func install_pending(st: SolaceTideState, cfg: CampaignConfigData) -> void:
	var left: Array[StringName] = []
	for s in st.pending:
		if st.schematics >= cfg.node_base_cost and st.owned.get(s, -1) != SolaceTideState.Cond.OK:
			st.schematics -= cfg.node_base_cost
			st.owned[s] = SolaceTideState.Cond.OK
		else:
			left.append(s)
	st.pending = left


# ------------------------------------------------------------------------------------------------ netrun effects
## A completed netrun on `site` (&"" = a patrol run): rack Heat and Schematics of its tier (plus the elites' Heat and the
## unspent Cycles the caller passes), the Exploit (Heat again when it is re-taken), the objective's Heat change, and the
## Site becomes CLEARED (pending). R-K (`solace_tide_retake_taken`): a TAKEN Site is retaken instead: back OK at once for
## `solace_tide_retake_heat` more Heat and `solace_tide_retake_schematics` (pending like a claim when the Schematics are
## short); its INFECTED card stays. Returns true when a raid Heat level was crossed.
static func netrun_complete(st: SolaceTideState, board: SolaceTideBoard, cfg: CampaignConfigData, site: StringName,
		extra_heat: int, extra_schematics: int) -> bool:
	var t := 1 if site == &"" else int(board.tier[site])
	var d := cfg.rack_heat_by_tier[t - 1] + extra_heat
	st.schematics += cfg.rack_schematics_by_tier[t - 1] + extra_schematics
	if site != &"":
		if board.exploit.get(site, false) and not st.held.has(site):
			st.held.append(site)
			IdSort.sort_ids(st.held)
			d += cfg.exploit_heat
		if board.objective_heat.has(site) and not st.obj_done.has(site):
			st.obj_done.append(site)
			IdSort.sort_ids(st.obj_done)
			d += int(board.objective_heat[site])
		if cfg.solace_tide_retake_taken and int(st.owned.get(site, -1)) == SolaceTideState.Cond.TAKEN:
			d += cfg.solace_tide_retake_heat
			if st.schematics >= cfg.solace_tide_retake_schematics:
				st.schematics -= cfg.solace_tide_retake_schematics
				st.owned[site] = SolaceTideState.Cond.OK
			elif not st.pending.has(site):
				st.pending.append(site)
				IdSort.sort_ids(st.pending)
		elif not st.is_live(site) and not st.pending.has(site):
			st.pending.append(site)
			IdSort.sort_ids(st.pending)
	return add_heat(st, d, cfg)


## A netrun death at `tier`: no Site is cleared, death Heat (base + tier). Returns true when a raid Heat level crossed.
static func netrun_death(st: SolaceTideState, cfg: CampaignConfigData, tier: int) -> bool:
	st.deaths += 1
	return add_heat(st, cfg.death_heat_base + tier, cfg)


## The close of every netrun, deaths included (netrun number `n`, from 1): a DOSE card every `dose_every`, then the
## CITY LOST check (H5 only: with `solace_tide_city_lost_at_raid_end`, R-I, only a raid's close checks it).
static func end_netrun(st: SolaceTideState, cfg: CampaignConfigData, n: int) -> void:
	if n % cfg.solace_tide_dose_every == 0:
		add_dose(st)
	if not cfg.solace_tide_city_lost_at_raid_end:
		check_loss(st)


## Why a raid is due now ("" when none), in the order of GDD 7.1: "MAJOR" (a raid Heat level was crossed while armed), "HEAT" (`tide_raid_heat_step`
## Heat gained since the last raid; gains only), "BACKSTOP" (`tide_raid_backstop_netruns` netruns since the last one).
static func raid_reason(st: SolaceTideState, cfg: CampaignConfigData, crossed: bool) -> String:
	if crossed:
		return "MAJOR"
	if st.heat_gained >= cfg.tide_raid_heat_step:
		return "HEAT"
	if st.netruns_since_raid >= cfg.tide_raid_backstop_netruns:
		return "BACKSTOP"
	return ""


## Counts a netrun toward the raid cadence. True when a raid fires after it (`raid_reason`). `crossed` = the netrun crossed an
## armed raid Heat level. `begin_raid` / `finish_raid` restart the counters.
static func note_netrun(st: SolaceTideState, cfg: CampaignConfigData, crossed: bool) -> bool:
	st.netruns_since_raid += 1
	return raid_reason(st, cfg, crossed) != ""


## The Genome Core breach failed (netrun number `n`): the breach operative dies (death Heat at tier 4); after more than
## `breach_retries` failures the held Exploits are spent (the corp patches them). Returns true when a Heat level crossed.
static func breach_failed(st: SolaceTideState, cfg: CampaignConfigData, n: int) -> bool:
	st.deaths += 1
	var crossed := add_heat(st, cfg.death_heat_base + 4, cfg)
	breach_retry(st, cfg)
	if n % cfg.solace_tide_dose_every == 0:
		add_dose(st)
	return crossed


## The retry rule of a failed breach, without the death Heat (a campaign has paid it already): one more failure; after more
## than `breach_retries` the held Exploits are spent and the count starts again. Returns true when the Exploits were spent.
static func breach_retry(st: SolaceTideState, cfg: CampaignConfigData) -> bool:
	st.breach_fails += 1
	if st.breach_fails > cfg.solace_tide_breach_retries:
		st.held = []
		st.breach_fails = 0
		return true
	return false


## The Exploit Sites whose Exploit can be re-taken: still the Cell's and live, Exploit not held. Sorted.
static func retake_sites(st: SolaceTideState, board: SolaceTideBoard) -> Array[StringName]:
	var out: Array[StringName] = []
	for s in board.sites:
		if board.exploit.get(s, false) and st.is_live(s) and not st.held.has(s):
			out.append(s)
	return out


## R-D: the Bloom start front gap (milli) with `infected` INFECTED cards: `start_gap` less each card's share of an
## `entry_pace` step (solace_tide_infected_front_step_pct). Zero or less = CAUGHT at the first entry.
@warning_ignore("integer_division")
static func bloom_start_gap(start_gap: int, entry_pace: int, infected: int, cfg: CampaignConfigData) -> int:
	return start_gap - infected * entry_pace * cfg.solace_tide_infected_front_step_pct / 100


# ------------------------------------------------------------------------------------------------ JSON forms
## A line from its JSON form (cells to StringName).
static func line_from_json(d: Dictionary) -> Dictionary:
	var cells: Array = []
	for c in d["cells"]:
		cells.append(StringName(String(c)))
	return _line(String(d["kind"]), cells, String(d["type"]), bool(d["home"]))


## A draw from the golden's `draw` form.
static func draw_from_json(d: Dictionary) -> Dictionary:
	var out := {"known": [], "cands": [], "hunters": [], "real_a": int(d["real_a"]),
		"hunter_type": String(d.get("hunter_type", "")), "hunter_real": int(d["hunter_real"]), "n_paths": int(d.get("n_paths", 0))}
	for k in ["known", "cands", "hunters"]:
		for ln in d[k]:
			out[k].append(line_from_json(ln))
	return out


## A place from the golden's form {"sentries": [[site, card]] | {site: card}, "ghost": null | "HOME"}.
static func place_from_json(d: Dictionary) -> Dictionary:
	var m := {}
	var raw: Variant = d["sentries"]
	if raw is Array:
		for pair in raw:
			m[StringName(String(pair[0]))] = String(pair[1])
	else:
		for k in (raw as Dictionary).keys():
			m[StringName(String(k))] = String((raw as Dictionary)[k])
	var g: Variant = d.get("ghost")
	return {"sentries": m, "ghost": &"" if g == null else StringName(String(g))}


## A response from its JSON form (site ids to StringName).
static func response_from_json(r: Array) -> Array:
	if String(r[0]) == "SHIFT":
		if r[1] is int or r[1] is float:
			var cells: Array = []
			for c in r[2]:
				cells.append(StringName(String(c)))
			return ["SHIFT", int(r[1]), cells]
		return ["SHIFT", StringName(String(r[1])), StringName(String(r[2]))]
	return [String(r[0])]
