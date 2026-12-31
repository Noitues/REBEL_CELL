class_name BFightPlay
extends Control
## PSA1 (CB20, CB30.7; designer playtest 2026-11-24): SEND IT's playback on the fight view (b_fight_view.gd), one overlay child
## of the view like BFightCine. After SEND IT each resolved step plays in the resolver's order, one at a time (steps on other
## wedges may overlap by `psa1_overlap`), then the board lands on the real end state:
##   attack     the source wedge turns and lunges at the target, bumps it, a small bounce, binary-bit sparks at the impact edge, back;
##   take       a wedge the corp takes dissolves to bits; one you take fills with your color's bits from the hub out to the rim;
##   shield     a seal or a wall rising: a shimmer across the wedge; a seal or a wall falling: tiny white bits shatter;
##   block      the BLOCK sticker lifts and runs into the hit it stops, rebounds with its new value, or tears in two and dissolves;
##   heal       green bits from the source to the target's number, then the number rises;
##   status     purple bits from the source, then the status sticker stamps onto the wedge (a cleared one: the bits leave);
##   gain       bits fly into the wheel's center (RAM, a runner status);
##   health     bits fly into the hub (red: lost, green: gained);
##   spin       the wheel physically turns (the END TURN spin, a NUDGE in it); the pointers stay;
##   flash      a corp special with no effect of its own yet: a short flash of the wheel (DECISIONS "PSA1").
## The timeline is built from the resolver's trace (TakeoverEvent.trace: hit points, virus, flips, health, in resolution order) and,
## for what the trace does not carry (blocks, statuses, seals, walls, gains, the spin), the forecast's end state and event: nothing
## is computed here that the resolver did not. `now` is the board as landed so far (the view draws it); the end is always the real
## state (the view rebuilds on fs.s). One press skips to the end (MotionSkip); headless / reduce effects never start it. View only;
## seconds in ui_motion (`psa1_*`), the turn held to `psa1_budget`.

const K_ATTACK := "attack"
const K_HIT := "hit"
const K_TAKE_US := "take_us"
const K_TAKE_CORP := "take_corp"
const K_HEAL := "heal"
const K_STATUS := "status"
const K_HEALTH := "health"
const K_BLOCK := "block"
const K_SHIELD := "shield"
const K_SHATTER := "shatter"
const K_GAIN := "gain"
const K_SPIN := "spin"
const K_FLASH := "flash"
## FXW1: moments that change no number (TakeoverEvent.stops): a hit a seal / BULWARK / FIREWALL stopped or cut, a charge's
## countdown, a status that expired. They land nothing; the kit plays them (`_fx3c_start`).
## FXSTOPS: the height (px) of a stop / tick stamp on the wheel: tall enough that its word reads on a wedge.
const STOP_STAMP_H := 60.0
const EXPIRE_PEEL_SCALE := 1.6
const K_STOP := "stop"
const K_TICK := "tick"
const K_EXPIRE := "expire"
## Each kind's ui_motion entry (its seconds).
const MOTION := {K_ATTACK: &"psa1_attack", K_HIT: &"psa1_hit", K_TAKE_US: &"psa1_take", K_TAKE_CORP: &"psa1_take", K_HEAL: &"psa1_heal",
	K_STATUS: &"psa1_status", K_HEALTH: &"psa1_health", K_BLOCK: &"psa1_block", K_SHIELD: &"psa1_shield", K_SHATTER: &"psa1_shatter",
	K_GAIN: &"psa1_gain", K_SPIN: &"psa1_spin", K_FLASH: &"psa1_flash", K_STOP: &"psa1_block", K_TICK: &"psa1_block",
	K_EXPIRE: &"psa1_status"}
## Where in its seconds a beat's change lands on the board (share): an attack at the bump, a take you make once filled, one the
## corp makes at once (the old color dissolves over the new), a heal once the bits arrive, the spin when the wheel stops.
const LAND := {K_ATTACK: 0.4, K_HIT: 0.3, K_TAKE_US: 1.0, K_TAKE_CORP: 0.0, K_HEAL: 0.6, K_STATUS: 0.55, K_HEALTH: 0.7, K_BLOCK: 0.45,
	K_SHIELD: 0.5, K_SHATTER: 0.0, K_GAIN: 0.8, K_SPIN: 1.0, K_FLASH: 0.3, K_STOP: 0.4, K_TICK: 0.4, K_EXPIRE: 0.4}
## Beats that hold the whole wheel (nothing overlaps them).
const WHOLE: Array[String] = [K_SPIN, K_FLASH]
## The hub's lane (health and gains go there; one at a time).
const HUB := -2

## The attack: the lunge's share of the distance to the target at most (the px are `psa1_attack`'s amplitude), the turn toward it
## (deg), the bounce (its share of the beat and how far back it springs), the sparks (count, share of the beat, spread px).
const REACH_SHARE := 0.45
const TURN_DEG := 6.0
const BOUNCE_SHARE := 0.15
const BOUNCE_BACK := 0.25
const SPARKS := 14
const SPARK_SHARE := 0.4
const SPARK_SPREAD := 46.0
const IMPACT_IN := 26.0
## The wedge's bit cells (rings from the hub out, columns across) and the bits that leave a dissolving cell (px they drift).
const RINGS := 9
const COLS := 6
const CELL_GAP_DEG := 1.2
const DRIFT_PX := 40.0
const JITTER := 0.25
## Flying bits: count, glyph px, the share of the beat they fly in and their stagger.
const FLY_BITS := 14
const BIT_PX := 17
const BIT_EDGE_PX := 4
const FLY_SHARE := 0.6
const FLY_LAG := 0.35
## The shimmer's band width (share of the wedge) and its peak alpha; the shatter's bits (count, px, drift, fall).
const SHIMMER_W := 0.35
const SHIMMER_ALPHA := 0.55
const SHARDS := 22
const SHARD_PX := 3.0
const SHARD_DRIFT := 34.0
const SHARD_FALL := 18.0
## The block sticker: its lift (scale, px), the share of the way to the wedge's middle it runs, the tear's spread (px, deg).
const LIFT_SCALE := 1.5
const LIFT_PX := 8.0
const RUN_SHARE := 0.55
## The block's impact point: this far out from the hub rim on its wedge (the incoming hit meets the sticker there, a run of most of
## the wedge's depth), the hit's red bits coming in from that far beyond it toward the hub, and the lift's share of the run-up.
const RUN_IN := 26.0
const HIT_FROM := 70.0
const LIFT_SHARE := 0.25
const TEAR_PX := 22.0
const TEAR_DEG := 18.0
## The status stamp: it lands from this scale (share of the beat after its bits arrive).
const STAMP_SCALE := 2.2
const STAMP_SHARE := 0.3
## The heal / health ring pulse (px it grows) and the flash's peak alpha.
const PULSE_PX := 18.0
const FLASH_ALPHA := 0.35
const RING_W := 3.0
## The kinds' colors that are not DefaceLook's: green bits (heal), purple bits (statuses), the shield's shimmer.
const HEAL_COL := Palette.GAIN
const STATUS_COL := Palette.NEON_VIOLET
const SHIELD_COL := Palette.RAID_SLOW_BLUE

## The fight view (its geometry: seg_point, wedge_poly, sticker_spot, ...), the replay it shows (its `at` follows the landed
## trace entries) and the board landed so far.
var view: Control = null
var replay: DefaceReplay = null
var now: TakeoverState = null
## The timeline: {kind, src, tgt, amt, k (trace index, -1 = not traced), id, word, edge, apply, t0, dur}, in resolver order.
var beats: Array[Dictionary] = []
var total: float = 0.0
var _after: TakeoverState = null
var _C: TakeoverContent = null
var _look: DefaceLook = null
var _t: float = 0.0
var _next: int = 0
var _last_land: float = 0.0
var _ended: bool = false
var _k: Dictionary = {}


# ---------------------------------------------------------------- the timeline (no nodes: tests read it)

## The beats of END TURN from fight `before` (untouched) to `after` (the forecast's end state = the real one): the trace's entries
## in order, the spin(s) before the pointers fire, the blocks the event counted right after, the defenses that fell first and the
## ones that rose, statuses and gains after the trace entries of the wedge that gave them (else before the clean-up), corp specials
## as a flash. Each traced entry is exactly one beat (`k`), in trace order.
static func beats_of(before: TakeoverState, trace: Array, after: TakeoverState, ev: TakeoverEvent, C: TakeoverContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var look: DefaceLook = DefaceLook.shared()
	# what fell at the start (seals drop first; corp walls just before the spin)
	for i in before.segs.size():
		if TakeoverEffects.is_sealed(before, i) and not TakeoverEffects.is_sealed(after, i):
			out.append(_beat(K_SHATTER, -1, i, 0, {"sealed": false}))
	for b in before.pw:
		if not after.pw.has(b):
			out.append(_edge(_beat(K_SHATTER, -1, int(b), 0, {"pw": false})))
	var walls_down: Array[Dictionary] = []
	for b in before.walls:
		if not after.walls.has(b):
			walls_down.append(_edge(_beat(K_SHATTER, -1, int(b), 0, {"wall": false})))
	# the pointer phase: the walls fall, the wheel turns, the hits the BLOCKs stop
	var n: int = 0 if (before.jam or before.stall or TakeoverRules.lock_on(before)) else before.nudge
	var spin1: int = ev.spin - n if ev != null else 0
	var spin2: int = ev.spin2 if ev != null and ev.spin2 != TakeoverEvent.SPIN_NONE else 0
	var rot1: int = TakeoverState.wrap(before.rot + (ev.spin if ev != null else 0))
	var phase: Array[Dictionary] = walls_down.duplicate()
	if spin1 != 0:
		phase.append(_beat(K_SPIN, -1, -1, spin1, {"rot": rot1}))
	var g_now: Dictionary = before.guard.duplicate()
	if ev != null:
		for gb in ev.gb:
			var i: int = int(gb["i"])
			var v: int = int(g_now.get(i, 0))
			g_now[i] = maxi(0, v - 1)
			var bk: Dictionary = _beat(K_BLOCK, -1, i, v, {"guard": maxi(0, v - 1)})
			bk["id"] = DefaceMarks.ST_BLOCK
			bk["word"] = TranslationServer.translate("BLOCK")
			phase.append(bk)
	# statuses and gains the trace does not carry, each after the last entry of the wedge acting on it
	var extra: Array[Dictionary] = []
	for i in before.segs.size():
		var src: int = DefaceMarks.acting_on(trace, i)
		var keys: Array = after.segs[i].st.keys()
		IdSort.sort_ids(keys)
		for key in keys:
			var d: BStatusData = C.statuses.get(String(key), null) if C != null else null
			var v1: int = int(after.segs[i].st[key])
			if d == null or v1 <= int(before.segs[i].st.get(key, 0)):
				continue
			var sb: Dictionary = _beat(K_STATUS, src, i, v1, {"st": [String(key), v1]})
			sb["id"] = String(key)
			sb["word"] = TextDb.t(d, "display_name")
			extra.append(sb)
		if after.marks.has(i) and not before.marks.has(i):
			var mb: Dictionary = _beat(K_STATUS, src, i, 1, {"mark": true})
			mb["id"] = DefaceMarks.ST_MARK
			mb["word"] = TranslationServer.translate("MARK")
			extra.append(mb)
		var g1: int = int(after.guard.get(i, 0))
		if g1 > int(g_now.get(i, 0)):
			var gb2: Dictionary = _beat(K_STATUS, src, i, g1, {"guard": g1})
			gb2["id"] = DefaceMarks.ST_BLOCK
			gb2["word"] = TranslationServer.translate("BLOCK")
			extra.append(gb2)
	var rkeys: Array = after.rs.keys()
	IdSort.sort_ids(rkeys)
	for key in rkeys:
		var rv: Variant = after.rs[key]
		var pv: Variant = before.rs.get(key, 0)
		if rv is int and int(rv) > (int(pv) if pv is int else 0):
			extra.append(_beat(K_GAIN, -1, HUB, int(rv), {"rs": [key, int(rv)]}))
	if after.bonus_e > before.bonus_e:
		extra.append(_beat(K_GAIN, -1, HUB, after.bonus_e - before.bonus_e, {"bonus_e": after.bonus_e}))
	# what rises at the end: seals, walls, planks; the corp specials with no effect of their own
	var tail: Array[Dictionary] = []
	for i in after.segs.size():
		if TakeoverEffects.is_sealed(after, i) and not TakeoverEffects.is_sealed(before, i):
			tail.append(_beat(K_SHIELD, -1, i, 0, {"sealed": true}))
	for b in after.pw:
		if not before.pw.has(b):
			tail.append(_edge(_beat(K_SHIELD, -1, int(b), 0, {"pw": true})))
	for b in after.walls:
		if not before.walls.has(b):
			tail.append(_edge(_beat(K_SHIELD, -1, int(b), 0, {"wall": true})))
	if ev != null and (ev.purge or ev.p3 or ev.crush_pen > 0 or ev.thrown):
		tail.append(_beat(K_FLASH, -1, -1, 0, {}))
	# the order: trace entries with the phase before the first pointer step, the second spin before its pass, the extras after their
	# source's last entry, the tail before the clean-up / health steps
	var last_of: Dictionary = {}
	for k in trace.size():
		last_of[int(trace[k]["src_seg"])] = k
	var phase_done: bool = false
	var spin2_done: bool = spin2 == 0
	var tail_done: bool = false
	var stop_beats: Array[Dictionary] = _stop_beats(ev, C)
	for k in trace.size():
		var e: Dictionary = trace[k]
		var step: int = int(e["step"])
		for sb in stop_beats:
			if int(sb["at"]) == k:
				out.append(sb)
		if not phase_done and step >= TakeoverResolver.STEP_POINTERS:
			out.append_array(phase)
			phase_done = true
		if not spin2_done and step >= TakeoverResolver.STEP_SPIN2:
			out.append(_beat(K_SPIN, -1, -1, spin2, {"rot_add": spin2}))
			spin2_done = true
		if not tail_done and step >= TakeoverResolver.STEP_CLEAN:
			_extras_left(out, extra)
			out.append_array(tail)
			tail_done = true
		out.append(_trace_beat(e, k))
		var src: int = int(e["src_seg"])
		if src >= 0 and int(last_of.get(src, -1)) == k:
			for x in extra:
				if int(x["src"]) == src and not bool(x.get("placed", false)):
					x["placed"] = true
					out.append(x)
	if not phase_done:
		out.append_array(phase)
	if not spin2_done:
		out.append(_beat(K_SPIN, -1, -1, spin2, {"rot_add": spin2}))
	if not tail_done:
		_extras_left(out, extra)
		out.append_array(tail)
	for sb in stop_beats:
		if int(sb["at"]) >= trace.size():
			out.append(sb)
	for b in out:
		b.erase("placed")
		b.erase("at")
	return out


## FXW1: the beats of the event's stops (TakeoverEvent.stops), each carrying its place in the trace (`at`).
static func _stop_beats(ev: TakeoverEvent, C: TakeoverContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if ev == null:
		return out
	for st in ev.stops:
		var kd: String = String(st["kind"])
		var b: Dictionary
		match kd:
			TakeoverEvent.STOP_TICK:
				b = _beat(K_TICK, -1, int(st["seg"]), int(st["amount"]), {"charge": String(st["id"])})
				b["word"] = str(int(st["amount"]))
			TakeoverEvent.STOP_EXPIRE:
				b = _beat(K_EXPIRE, -1, int(st["seg"]), 0, {})
				var d: BStatusData = C.statuses.get(String(st["id"]), null) if C != null else null
				b["word"] = TextDb.t(d, "display_name") if d != null else String(st["id"])
			_:
				b = _beat(K_STOP, -1, int(st["seg"]), int(st["amount"]), {"why": kd})
				b["word"] = _stop_word(kd, int(st["amount"]))
		b["id"] = String(st["id"])
		b["at"] = int(st["at"])
		out.append(b)
	return out


## The word on a stop's stamp.
static func _stop_word(kd: String, amount: int) -> String:
	match kd:
		TakeoverEvent.STOP_DOUBLE:
			return FxWords.twice()
		TakeoverEvent.STOP_BULWARK:
			return TranslationServer.translate("BULWARK")
		TakeoverEvent.STOP_FIREWALL:
			return "%s -%d" % [TranslationServer.translate("FIREWALL"), amount]
	return TranslationServer.translate("SEALED")


static func _extras_left(out: Array[Dictionary], extra: Array[Dictionary]) -> void:
	for x in extra:
		if not bool(x.get("placed", false)):
			x["placed"] = true
			out.append(x)


static func _beat(kind: String, src: int, tgt: int, amt: int, apply: Dictionary) -> Dictionary:
	return {"kind": kind, "src": src, "tgt": tgt, "amt": amt, "k": -1, "id": "", "word": "", "edge": false, "apply": apply, "t0": 0.0, "dur": 0.0}


static func _edge(b: Dictionary) -> Dictionary:
	b["edge"] = true
	return b


## The beat of trace entry `e` (index `k`).
static func _trace_beat(e: Dictionary, k: int) -> Dictionary:
	var src: int = int(e["src_seg"])
	var tgt: int = int(e["target"])
	var a: int = int(e["amount"])
	var kind: String = K_HIT
	match String(e["kind"]):
		TakeoverForecast.KIND_FLIP:
			kind = K_TAKE_US if a == 1 else K_TAKE_CORP
		TakeoverForecast.KIND_DAMAGE:
			kind = K_ATTACK if src >= 0 and src != tgt else K_HIT
		TakeoverForecast.KIND_HEAL:
			kind = K_HEAL
		TakeoverForecast.KIND_VIRUS:
			kind = K_STATUS
		TakeoverForecast.KIND_HEALTH:
			kind = K_HEALTH
			tgt = HUB
	var b: Dictionary = _beat(kind, src, tgt, a, {})
	b["k"] = k
	if kind == K_STATUS:
		b["id"] = DefaceMarks.ST_VIRUS
		b["word"] = TranslationServer.translate("VIRUS")
	return b


## Lays the beats on the clock: each starts once the last one is `overlap` done, after every earlier beat on its wedges and after
## the last whole-wheel beat (a spin, a flash: nothing overlaps those). The whole is scaled down to `budget` seconds when longer.
## `secs`: kind -> seconds. Returns the total seconds.
static func schedule(list: Array[Dictionary], secs: Dictionary, overlap: float, budget: float) -> float:
	var busy: Dictionary = {}
	var end_all: float = 0.0
	var barrier: float = 0.0
	var cursor: float = 0.0
	for b in list:
		var d: float = maxf(0.0, float(secs.get(String(b["kind"]), 0.0)))
		var t0: float = maxf(cursor, barrier)
		if WHOLE.has(String(b["kind"])):
			t0 = end_all
		else:
			for w in _lanes(b):
				t0 = maxf(t0, float(busy.get(w, 0.0)))
		b["t0"] = t0
		b["dur"] = d
		var t1: float = t0 + d
		end_all = maxf(end_all, t1)
		if WHOLE.has(String(b["kind"])):
			barrier = t1
		else:
			for w in _lanes(b):
				busy[w] = t1
		cursor = t0 + d * (1.0 - clampf(overlap, 0.0, 1.0))
	if budget > 0.0 and end_all > budget:
		var f: float = budget / end_all
		for b in list:
			b["t0"] = float(b["t0"]) * f
			b["dur"] = float(b["dur"]) * f
		end_all = budget
	return end_all


## The lanes (wedges, an edge, the hub) beat `b` holds.
static func _lanes(b: Dictionary) -> Array:
	var out: Array = []
	if bool(b["edge"]):
		out.append("e%d" % int(b["tgt"]))
		return out
	for w in [int(b["src"]), int(b["tgt"])]:
		if (w >= 0 or w == HUB) and not out.has(w):
			out.append(w)
	return out


## Lands beat `b` on board `s`: a traced entry as TakeoverForecast.replay_trace does, the rest by its `apply`.
static func land(s: TakeoverState, b: Dictionary, trace: Array) -> void:
	var k: int = int(b["k"])
	if k >= 0:
		var e: Dictionary = trace[k]
		var i: int = int(e["target"])
		var a: int = int(e["amount"])
		match String(e["kind"]):
			TakeoverForecast.KIND_FLIP: s.segs[i].owner = TakeoverSegmentState.OWNER_US if a == 1 else TakeoverSegmentState.OWNER_CORP
			TakeoverForecast.KIND_DAMAGE: s.segs[i].hp -= a
			TakeoverForecast.KIND_HEAL: s.segs[i].hp += a
			TakeoverForecast.KIND_VIRUS: s.segs[i].virus += a
			TakeoverForecast.KIND_HEALTH: s.rhp += a
		return
	var ap: Dictionary = b["apply"]
	var t: int = int(b["tgt"])
	if ap.has("rot"):
		s.rot = int(ap["rot"])
		s.nudge = 0  # the END TURN spin carried the NUDGE
	if ap.has("rot_add"):
		s.rot = TakeoverState.wrap(s.rot + int(ap["rot_add"]))
	if ap.has("guard"):
		s.guard[t] = int(ap["guard"])
	if ap.has("st"):
		s.segs[t].st[ap["st"][0]] = int(ap["st"][1])
	if ap.has("mark"):
		s.marks[t] = 1
	if ap.has("sealed"):
		if bool(ap["sealed"]) and not s.sealed.has(t):
			s.sealed.append(t)
		elif not bool(ap["sealed"]):
			s.sealed.erase(t)
	for key in ["pw", "wall"]:
		if ap.has(key):
			var arr: Array = s.pw if key == "pw" else s.walls
			if bool(ap[key]) and not arr.has(t):
				arr.append(t)
			elif not bool(ap[key]):
				arr.erase(t)
	if ap.has("rs"):
		s.rs[ap["rs"][0]] = int(ap["rs"][1])
	if ap.has("bonus_e"):
		s.bonus_e = int(ap["bonus_e"])


## The end: what no beat carries (a status that wore off, a guard cleared at the clean-up, a charge) takes the end state's value.
static func settle(s: TakeoverState, after: TakeoverState) -> void:
	s.guard = after.guard.duplicate()
	s.marks = after.marks.duplicate()
	s.sealed = after.sealed.duplicate()
	s.walls = after.walls.duplicate(true)
	s.pw = after.pw.duplicate(true)
	s.rs = after.rs.duplicate(true)
	s.bonus_e = after.bonus_e
	s.charges = after.charges.duplicate(true)
	for i in s.segs.size():
		s.segs[i].st = after.segs[i].st.duplicate(true)


## The seconds of each kind now (ui_motion; 0 for a switched-off entry).
static func secs_now() -> Dictionary:
	var out: Dictionary = {}
	for k in MOTION:
		out[k] = Motion.seconds_live(MOTION[k])
	return out


# ---------------------------------------------------------------- playing

## Starts the playback of `r` (the replay of END TURN from its `before`) toward `after` on fight view `v`. False (nothing added;
## the caller shows the end state) when motion is not live or there is nothing to play.
func play(v: Control, r: DefaceReplay, after: TakeoverState, ev: TakeoverEvent, C: TakeoverContent) -> bool:
	if not Motion.animating() or v == null or not v.is_inside_tree() or r == null or after == null:
		return false
	view = v
	replay = r
	_after = after
	_C = C
	_look = DefaceLook.shared()
	now = r.before.copy()
	beats = beats_of(r.before, r.trace, after, ev, C)
	total = schedule(beats, secs_now(), Motion.amplitude(&"psa1_overlap"), Motion.seconds_live(&"psa1_budget"))
	if beats.is_empty() or total <= 0.0:
		return false
	_k = (v.get_script() as Script).get_script_constant_map()
	name = "FightPlay"
	mouse_filter = Control.MOUSE_FILTER_STOP  # no input mid-playback but the skip
	set_anchors_preset(Control.PRESET_FULL_RECT)
	MotionSkip.register(self)
	v.add_child(self)
	set_process(true)
	return true


## Plays every beat now and lands the end (tests, the skip).
func finish() -> void:
	_land_to(INF)
	if _after != null:
		settle(now, _after)


## Seconds since the last step landed (the RETAKEN label's clock).
func since_land() -> float:
	return _t - _last_land


## True while the playback carries status sticker `id` of wedge `i` (the sticker layer leaves it out).
func lifted(i: int, id: String) -> bool:
	if _ended:
		return false
	for b in _active():
		var kd: String = String(b["kind"])
		if (kd == K_BLOCK or kd == K_STATUS) and int(b["tgt"]) == i and String(b["id"]) == id and int(b["amt"]) > 0:
			return true
	return false


## Ends the playback without landing (the view ended the replay).
func stop() -> void:
	_ended = true
	set_process(false)
	if is_inside_tree():
		queue_free()


func _process(delta: float) -> void:
	if _ended:
		return
	_t += delta
	_land_to(_t)
	_fx3c_start()
	var off: float = 0.0
	for b in _active():
		if String(b["kind"]) == K_SPIN:
			off = _ratchet_off(b)
	if view != null and is_instance_valid(view) and not is_equal_approx(off, float(view.get("spin_off"))):
		view.call("set_spin_off", off)
	if _t >= total:
		_end()
		return
	queue_redraw()


## FX3-C seam (ART-FX3, batch C): the beat's family event (attack / hit / health -> ImpactPunch, shatter / a BLOCK
## torn -> GlassShatter, take_corp / flash -> HoloGlitch), started once as the beat starts, fitted into the beat's
## seconds; the beat's own drawing then steps aside. Motion off: no player, the beat draws as before.
func _fx3c_start() -> void:
	for b in _active():
		if b.has("fx_on") or view == null or not is_instance_valid(view):
			continue
		var kd: String = String(b["kind"])
		var ctx: Dictionary = FxFightCtx.of_beat(view, b, float(b["dur"]))
		var center: Vector2 = (view.get_script() as Script).get_script_constant_map()["CENTER"]
		var fp: FxPlayer = null
		match kd:
			K_ATTACK, K_HIT:
				fp = ImpactPunch.play(StringName(kd), ctx, self)  # FX5-2 (#63): the hit alone, the new number under it
			K_SHIELD:
				# FX5-1 (#3): a seal / plank / wall rises: blue bits up the wedge, clear glass, a sheen, the SHIELD sticker
				# drops (the corp's colour: the event's own)
				var tape: Vector2 = ctx.get("size", Vector2(66, 30))
				ctx["size"] = Vector2(maxf(tape.x, 66.0), maxf(tape.y, 30.0))
				ctx["label"] = TranslationServer.translate("SHIELD")
				fp = FxStickerSlap.play(ctx, self, false, &"shield")
			K_HEALTH:
				ctx["at"] = center
				ctx["from"] = center
				ctx.erase("poly")
				fp = ImpactPunch.play(&"health_change", ctx, self)
			K_SHATTER:
				var ap: Dictionary = b["apply"]
				var ev: StringName = &"shatter_wall" if ap.has("wall") else (&"shatter_plank" if ap.has("pw") else &"shatter_seal")
				fp = GlassShatter.play(ev, ctx, self)
			K_BLOCK:
				if int((b["apply"] as Dictionary).get("guard", 1)) == 0:
					var sz: Vector2 = ctx.get("size", Vector2(64, 30))
					var at: Vector2 = _spot(int(b["tgt"]), String(b["id"]), String(b["word"]))
					ctx["poly"] = PackedVector2Array([at - sz * 0.5, at + Vector2(sz.x, -sz.y) * 0.5, at + sz * 0.5,
						at + Vector2(-sz.x, sz.y) * 0.5])
					ctx["at"] = at
					ctx["holo"] = false
					fp = GlassShatter.play(&"block_break", ctx, self)
			K_STOP, K_TICK, K_EXPIRE:
				fp = _fx_stop(b, kd, ctx)
			K_TAKE_US:
				# FX5-2 (#19 / #59): our bits rise from the hub like water until the wedge is ours (the board lands at the end)
				ctx["hub"] = center
				ctx["ink"] = DefaceLook.shared().vinyl_ours
				fp = FxFamCodeBits.play(&"take_us", ctx, self)
			K_TAKE_CORP, K_FLASH:
				var look: DefaceLook = DefaceLook.shared()
				ctx["from"] = center
				if kd == K_TAKE_CORP and int(b.get("tgt", -1)) >= 0:
					# FX5-2 (#19 / #85): the corp comes in from the rim toward the hub, leaving its own colour
					var k: Dictionary = (view.get_script() as Script).get_script_constant_map()
					ctx["from"] = view.call("seg_point", int(b["tgt"]), float(k["R_OUT"]) + 40.0)
				ctx["poly_color"] = look.enamel_corp
				if kd == K_TAKE_CORP:
					ctx["was_color"] = look.vinyl_ours
				fp = HoloGlitch.play(&"take_corp" if kd == K_TAKE_CORP else &"corp_special_flash", ctx, self)
		b["fx_on"] = fp != null


## FXW1 / FXSTOPS: a stop / a countdown tick / an expiry through the kit. The stop is a solid-ink stamp with a paper halo on
## its wedge (a corp stop in the corp's colour and holo, ours in ink on paper: philosophy 2 / 4A), sized by its word (not by the
## wedge: it reads, and may overhang the rim); the tick the same print with the countdown changing (3>2); the expiry the
## status sticker itself (its own die-cut and colour) peeling off from its top-right corner.
func _fx_stop(b: Dictionary, kd: String, ctx: Dictionary) -> FxPlayer:
	var tgt: int = int(b["tgt"])
	if tgt < 0:
		return null
	var look: DefaceLook = DefaceLook.shared()
	var ours: bool = _ours(tgt)
	ctx["label"] = String(b["word"])
	ctx["poly_color"] = Palette.INK if ours else look.enamel_corp
	ctx["halo"] = Palette.PAPER
	ctx["size"] = _stamp_size(String(b["word"]))  # as big as its word needs, not as small as the wedge
	match kd:
		K_STOP:
			if String((b["apply"] as Dictionary).get("why", "")) == TakeoverEvent.STOP_DOUBLE:
				ctx["label"] = FxWords.twice()  # PRP2: the wedge a pointer is on acts twice; its second firing
				ctx["size"] = Vector2(64.0, 30.0)
				return WheelRatchet.play(&"double_activation", ctx, self)
			return FxStampThunk.play(ctx, self, false, &"cleared" if ours else &"held")
		K_TICK:
			ctx["label"] = "%d>%s" % [int(b["amt"]) + 1, String(b["word"])]
			ctx["size"] = _stamp_size(String(ctx["label"]))
			return FxStampThunk.play(ctx, self, false, &"tick")
		K_EXPIRE:
			var word: String = String(b["word"])
			var col: Color = look.status_color(String(b["id"]), _side(String(b["id"])))
			var px: int = maxi(1, roundi(look.status_px * EXPIRE_PEEL_SCALE))  # bigger than on the rim: the peel reads
			ctx["size"] = DefaceDraw.word_body(word, px)
			ctx["to"] = ctx["at"] + Vector2(0.0, -60.0)
			ctx["paint"] = func(ci: CanvasItem, p: Vector2, tilt: float, lift: float) -> void:
				DefaceDraw.word_sticker(ci, p, word, col, px, tilt, look, false, lift)
			return FxPeelAway.play(ctx, self, false, &"expiry")
	return null


## FXSTOPS: the frame of a stop's stamp: STOP_STAMP_H tall, as wide as `label` needs at the print's label height.
func _stamp_size(label: String) -> Vector2:
	var h: float = STOP_STAMP_H
	var w: float = Palette.mono().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * FxStampThunk.LABEL_SHARE)).x
	return Vector2(maxf(w + h * FxStampThunk.PAD_SHARE * 2.0, h * 1.6), h)


## FX3-C seam: the END TURN spin's curve is the ratchet's (WheelRatchet: a hop per slot, landed by 300 ms, then held
## on the slot); its pawl, ticks and thunk play once as the beat starts (they do not drive the wheel: this does). The
## curve is the same with motion off (only the player is skipped).
func _ratchet_off(b: Dictionary) -> float:
	var amt: float = float(b["amt"])
	if not b.has("ratchet"):
		var ev: StringName = &"spin2" if (b["apply"] as Dictionary).has("rot_add") else &"spin"
		var k: Dictionary = (view.get_script() as Script).get_script_constant_map() if view != null else {}
		var ctx: Dictionary = {"seed": hash(["spin", int(b["k"]), amt, float(b["t0"])]), "amt": amt,
			"budget": float(b["dur"]), "center": k.get("CENTER", Vector2.ZERO), "r_out": k.get("R_OUT", 0.0),
			"slot_deg": k.get("SLOT_DEG", 30.0), "shake": FxFightCtx.shake_of(view) if view != null else null}
		b["ratchet"] = WheelRatchet.plan(ev, ctx)
		if view != null:
			WheelRatchet.play(ev, ctx, self)
	var p: Dictionary = b["ratchet"]
	if p.is_empty():
		return amt * CityZoomMotion.eased(_u(b), Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	return WheelRatchet.spin_off(p, _u(b) * float(b["dur"]), amt)


func _land_to(t: float) -> void:
	var moved: bool = false
	while _next < beats.size():
		var b: Dictionary = beats[_next]
		if float(b["t0"]) + float(b["dur"]) * float(LAND[String(b["kind"])]) > t:
			break
		land(now, b, replay.trace)
		if String(b["kind"]) == K_STATUS and String(b.get("id", "")) == DefaceMarks.ST_BLOCK and int(b["amt"]) > 0 and view != null 				and is_instance_valid(view):
			view.call("fx3a_block", int(b["tgt"]), String(b.get("word", "")), _look.status_color(DefaceMarks.ST_BLOCK, "buff"))  # FX3-A seam
		if int(b["k"]) >= 0:
			replay.at = int(b["k"]) + 1
		if String(b["kind"]) == K_SPIN and view != null and is_instance_valid(view):
			view.call("set_spin_off", 0.0)
		_next += 1
		moved = true
	if moved:
		_last_land = minf(t, _t)
		if view != null and is_instance_valid(view) and view.is_inside_tree():
			view.call("play_landed")


func _end() -> void:
	if _ended:
		return
	finish()
	_ended = true
	set_process(false)
	if view != null and is_instance_valid(view):
		view.call("_end_replay")
	if is_inside_tree():
		queue_free()


func _input(event: InputEvent) -> void:
	if motion_running():
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return not _ended


## MotionSkip: the end state at once.
func complete_motion() -> void:
	_end()


func _active() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in beats:
		var t0: float = float(b["t0"])
		if t0 <= _t and _t < t0 + float(b["dur"]):
			out.append(b)
	return out


func _u(b: Dictionary) -> float:
	return clampf((_t - float(b["t0"])) / maxf(0.001, float(b["dur"])), 0.0, 1.0)


# ---------------------------------------------------------------- drawing

func _c() -> Vector2:
	return _k["CENTER"]


func _r_in() -> float:
	return float(_k["R_IN"])


func _r_out() -> float:
	return float(_k["R_OUT"])


func _mid_r() -> float:
	return (_r_in() + _r_out()) * 0.5


func _draw() -> void:
	if _ended or view == null or not is_instance_valid(view):
		return
	for b in _active():
		var u: float = _u(b)
		if bool(b.get("fx_on", false)):
			continue  # FX3-C: the family draws it
		match String(b["kind"]):
			K_ATTACK:
				_draw_attack(b, u)
			K_HIT:
				_draw_sparks(view.call("seg_point", int(b["tgt"]), _mid_r()), Vector2.ZERO, u, int(b["k"]))
			K_TAKE_US:
				_draw_fill(int(b["tgt"]), u)
			K_TAKE_CORP:
				_draw_dissolve(int(b["tgt"]), u, int(b["k"]))
			K_HEAL:
				_draw_heal(b, u)
			K_STATUS:
				_draw_status(b, u)
			K_HEALTH, K_GAIN:
				_draw_to_hub(b, u)
			K_BLOCK:
				_draw_block(b, u)
			K_SHIELD:
				_draw_shimmer(b, u)
			K_SHATTER:
				_draw_shatter(b, u)
			K_FLASH:
				var col: Color = Palette.WHITE_HOT
				col.a = FLASH_ALPHA * (1.0 - u)
				draw_circle(_c(), _r_out() + 6.0, col)


func _ours(i: int) -> bool:
	return bool((view.call("_shown_seg", i) as Dictionary)["ours"])


## A cell of wedge `i`: ring `r` (0 at the hub) of RINGS, column `c` of COLS.
func _cell(i: int, r: int, c: int) -> PackedVector2Array:
	var a: float = float(view.call("seg_angle", i))
	var h: float = deg_to_rad(float(_k["SLOT_DEG"]) * 0.5 - CELL_GAP_DEG)
	var a0: float = a - h + 2.0 * h * float(c) / COLS
	var a1: float = a - h + 2.0 * h * float(c + 1) / COLS
	var ra: float = lerpf(_r_in(), _r_out(), float(r) / RINGS)
	var rb: float = lerpf(_r_in(), _r_out(), float(r + 1) / RINGS)
	var o: Vector2 = _c()
	return PackedVector2Array([o + Vector2.from_angle(a0) * ra, o + Vector2.from_angle(a1) * ra, o + Vector2.from_angle(a1) * rb,
		o + Vector2.from_angle(a0) * rb])


func _cell_mid(i: int, r: int, c: int) -> Vector2:
	var p: PackedVector2Array = _cell(i, r, c)
	return (p[0] + p[1] + p[2] + p[3]) * 0.25


func _bit(at: Vector2, seed: int, k: int, col: Color, px: int = BIT_PX) -> void:
	var p: Vector2 = at - Vector2(px * 0.3, -px * 0.35)
	var g: String = DefaceDraw.bit_glyph(seed, k)
	var edge: Color = Palette.NIGHT_STREET
	edge.a = col.a
	draw_string_outline(Palette.mono(), p, g, HORIZONTAL_ALIGNMENT_LEFT, -1, px, BIT_EDGE_PX, edge)  # reads on vinyl and enamel
	draw_string(Palette.mono(), p, g, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


## 1. Attack: the source wedge turns toward the target and lunges, bumps it (sparks at the impact edge), bounces, returns.
func _draw_attack(b: Dictionary, u: float) -> void:
	var src: int = int(b["src"])
	var tgt: int = int(b["tgt"])
	var from: Vector2 = view.call("seg_point", src, _mid_r())
	var to: Vector2 = view.call("seg_point", tgt, _mid_r())
	var dir: Vector2 = (to - from).normalized()
	var reach: float = minf(Motion.amplitude(&"psa1_attack"), from.distance_to(to) * REACH_SHARE)
	var hit_at: float = float(LAND[K_ATTACK])
	var k: float
	if u < hit_at:
		k = CityZoomMotion.eased(u / hit_at, Tween.TRANS_QUAD, Tween.EASE_IN)
	elif u < hit_at + BOUNCE_SHARE:
		k = 1.0 - BOUNCE_BACK * sin(PI * (u - hit_at) / BOUNCE_SHARE)
	else:
		k = 1.0 - CityZoomMotion.eased((u - hit_at - BOUNCE_SHARE) / (1.0 - hit_at - BOUNCE_SHARE), Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	var turn: float = signf(wrapf(float(view.call("seg_angle", tgt)) - float(view.call("seg_angle", src)), -PI, PI)) * deg_to_rad(TURN_DEG) * k
	var poly: PackedVector2Array = view.call("wedge_poly", src, _r_in(), _r_out())
	var moved := PackedVector2Array()
	for p in poly:
		moved.append((p - _c()).rotated(turn) + _c() + dir * reach * k)
	var ours: bool = _ours(src)
	draw_colored_polygon(poly, _look.enamel_lid)  # the socket the wedge left
	draw_colored_polygon(moved, _look.vinyl_ours if ours else _look.enamel_corp)
	var ring := moved.duplicate()
	ring.append(moved[0])
	draw_polyline(ring, _look.keyline if ours else _look.enamel_bevel, 2.0, true)
	var num_at: Vector2 = (view.call("seg_point", src, _mid_r() + float(_k["CONTENT_OUT"])) as Vector2 - _c()).rotated(turn) + _c() + dir * reach * k
	draw_string(Palette.display(), num_at + Vector2(-20, 8), str(int((view.call("_shown_seg", src) as Dictionary)["hp"])),
		HORIZONTAL_ALIGNMENT_CENTER, 40, UiTheme.font_px(UiTheme.HEADING), _look.ink_on_vinyl if ours else _look.engraved)
	if u >= hit_at:
		_draw_sparks(to - dir * IMPACT_IN, -dir, (u - hit_at) / SPARK_SHARE, int(b["k"]))


## Binary-bit sparks bursting from `at` (toward `away` when given), `u` 0..1 through the burst.
func _draw_sparks(at: Vector2, away: Vector2, u: float, seed: int) -> void:
	if u <= 0.0 or u >= 1.0:
		return
	var e: float = CityZoomMotion.eased(u, Tween.TRANS_QUAD, Tween.EASE_OUT)
	for s in SPARKS:
		var ang: float = TAU * BRoomFx.hash01(s, 41 + seed)
		var d: Vector2 = Vector2.from_angle(ang)
		if away != Vector2.ZERO:
			d = (away + d * 0.8).normalized()
		var r: float = SPARK_SPREAD * e * (0.5 + 0.5 * BRoomFx.hash01(s, 42 + seed))
		var col: Color = Palette.WHITE_HOT if u < 0.35 else _look.bits_color
		col.a = 1.0 - u
		_bit(at + d * r, seed, s, col)


## 2. A wedge you take: your color's bits fill it from the hub out to the rim (the board flips when it is full).
func _draw_fill(i: int, u: float) -> void:
	var f: float = CityZoomMotion.eased(u, Tween.TRANS_QUAD, Tween.EASE_IN_OUT) * (1.0 + JITTER)
	for r in RINGS:
		for c in COLS:
			var at: float = (float(r) + 0.5) / RINGS + JITTER * BRoomFx.hash01(r * COLS + c, 51)
			if at > f:
				continue
			draw_colored_polygon(_cell(i, r, c), _look.vinyl_ours)
			if f - at < 1.0 / RINGS:
				_bit(_cell_mid(i, r, c), i, r * COLS + c, Palette.WHITE_HOT, BIT_PX - 3)


## 2. A wedge the corp takes: your color breaks into bits that drift off (the corp's enamel is under it already).
func _draw_dissolve(i: int, u: float, seed: int) -> void:
	var out_dir: Vector2 = Vector2.from_angle(float(view.call("seg_angle", i)))
	for r in RINGS:
		for c in COLS:
			var h: float = BRoomFx.hash01(r * COLS + c, 61 + seed)
			if u < h:
				draw_colored_polygon(_cell(i, r, c), _look.vinyl_ours)
				continue
			var w: float = clampf((u - h) / maxf(0.01, 1.0 - h), 0.0, 1.0)
			var col: Color = _look.vinyl_ours.lightened(0.3)
			col.a = 1.0 - w
			_bit(_cell_mid(i, r, c) + out_dir * DRIFT_PX * w, seed, r * COLS + c, col, BIT_PX - 3)


## Bits flying from `a` to `b` (staggered), `u` 0..1 through the flight.
func _fly(a: Vector2, b: Vector2, u: float, col: Color, seed: int) -> void:
	for k in FLY_BITS:
		var lag: float = FLY_LAG * float(k) / FLY_BITS
		var w: float = clampf((u - lag) / (1.0 - FLY_LAG), 0.0, 1.0)
		if w <= 0.0 or w >= 1.0:
			continue
		var e: float = CityZoomMotion.eased(w, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		var side: Vector2 = (b - a).orthogonal().normalized() * (BRoomFx.hash01(k, 71 + seed) - 0.5) * 30.0 * sin(PI * e)
		_bit(a.lerp(b, e) + side, seed, k, Palette.WHITE_HOT if w < 0.2 else col)


## Where bits come from for beat `b`: its source wedge, else the rim above the target.
func _from(b: Dictionary) -> Vector2:
	var src: int = int(b["src"])
	if src >= 0:
		return view.call("seg_point", src, _mid_r())
	var t: int = int(b["tgt"])
	if t >= 0:
		return view.call("seg_point", t, _r_out() + 30.0)
	return _c() + Vector2(0, -(_r_out() + 30.0))


## 5. Heal: green bits from the source to the target's number, then it rises (the board lands) under a green ring.
func _draw_heal(b: Dictionary, u: float) -> void:
	var tgt: Vector2 = view.call("_num_at", int(b["tgt"]))
	var a: float = float(LAND[K_HEAL])
	if u < a:
		_fly(_from(b), tgt, u / a, HEAL_COL, int(b["k"]))
	else:
		_pulse(tgt, (u - a) / (1.0 - a), HEAL_COL)


func _pulse(at: Vector2, w: float, col: Color) -> void:
	var c: Color = col
	c.a = 1.0 - w
	draw_arc(at, 14.0 + PULSE_PX * w, 0.0, TAU, 32, c, RING_W, true)


## Health and gains: bits into the hub (red: health lost; green: gained; the bits' color for a gain), then a ring there.
func _draw_to_hub(b: Dictionary, u: float) -> void:
	var col: Color = _look.bits_color
	if String(b["kind"]) == K_HEALTH:
		col = Palette.PENCIL_THREAT if int(b["amt"]) < 0 else HEAL_COL
	var a: float = float(LAND[String(b["kind"])])
	if u < a:
		_fly(_from(b), _c(), u / a, col, int(b["k"]) + 7)
	else:
		_pulse(_c(), (u - a) / (1.0 - a), col)


## The spot of status sticker `id` on wedge `i` as the board shows it now (the rim when it has none yet).
func _spot(i: int, id: String, word: String) -> Vector2:
	var list: Array[Dictionary] = DefaceMarks.status_stickers(now, i, _C, _look)
	for k in list.size():
		if String(list[k]["id"]) == id:
			return (view.call("sticker_spot", i, k, word) as Dictionary)["at"]
	return view.call("seg_point", i, _r_out() - _look.status_inset)


## 6. Status: purple bits from the source, then the sticker stamps onto the wedge (a cleared one: the bits fly off).
func _draw_status(b: Dictionary, u: float) -> void:
	var i: int = int(b["tgt"])
	var at: Vector2 = _spot(i, String(b["id"]), String(b["word"]))
	if int(b["amt"]) <= 0:
		_fly(at, view.call("seg_point", i, _r_out() + 40.0), u, STATUS_COL, int(b["k"]))
		return
	var a: float = float(LAND[K_STATUS])
	if u < a:
		_fly(_from(b), at, u / a, STATUS_COL, int(b["k"]) + 3)
		return
	var w: float = clampf((u - a) / STAMP_SHARE, 0.0, 1.0)
	var sc: float = lerpf(STAMP_SCALE, 1.0, CityZoomMotion.eased(w, Tween.TRANS_BACK, Tween.EASE_OUT))
	var col: Color = _look.status_color(String(b["id"]), _side(String(b["id"])))
	DefaceDraw.word_sticker(self, at, String(b["word"]), col, maxi(1, roundi(_look.status_px * sc)), 0.0, _look)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _side(id: String) -> String:
	if id == DefaceMarks.ST_MARK or id == DefaceMarks.ST_BOMB:
		return "debuff"
	var d: BStatusData = _C.statuses.get(id, null) if _C != null else null
	return d.side if d != null else "buff"


## 4. Block (CB30.7, no shimmer): the BLOCK sticker lifts and runs into the hit, then rebounds with its new value, or tears in
## two and dissolves to bits when the hit used its last point.
func _draw_block(b: Dictionary, u: float) -> void:
	var i: int = int(b["tgt"])
	if not b.has("spot"):
		b["spot"] = _spot(i, String(b["id"]), String(b["word"]))
	var home: Vector2 = b["spot"]
	var goal: Vector2 = view.call("seg_point", i, _r_in() + RUN_IN)
	var hit_dir: Vector2 = (goal - _c()).normalized()
	var hit_at: float = float(LAND[K_BLOCK])
	var left: int = int(b["apply"]["guard"])
	var col: Color = _look.status_color(DefaceMarks.ST_BLOCK, "buff")
	var word: String = String(b["word"])
	var px: int = _look.status_px
	if u < hit_at:
		var lift: float = clampf(u / (hit_at * LIFT_SHARE), 0.0, 1.0)
		var run: float = CityZoomMotion.eased(clampf((u - hit_at * LIFT_SHARE) / (hit_at * (1.0 - LIFT_SHARE)), 0.0, 1.0), Tween.TRANS_QUAD, Tween.EASE_IN)
		var at: Vector2 = home.lerp(goal, run)
		# the incoming hit: red bits closing on the impact point from the hub side as the sticker runs at it
		_fly(goal - hit_dir * HIT_FROM, goal, u / hit_at, Palette.PENCIL_THREAT, i + 70)
		DefaceDraw.word_sticker(self, at, word, col, roundi(px * lerpf(1.0, LIFT_SCALE, lift)), 0.0, _look, false, LIFT_PX * lift)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_value(at, word, px, int(b["amt"]))
		return
	var w: float = (u - hit_at) / (1.0 - hit_at)
	_draw_sparks(goal, -hit_dir, w / SPARK_SHARE, i + 95)  # the impact
	if left > 0:
		var back: Vector2 = goal.lerp(home, CityZoomMotion.eased(w, Tween.TRANS_BACK, Tween.EASE_OUT))
		DefaceDraw.word_sticker(self, back, word, col, roundi(px * lerpf(LIFT_SCALE, 1.0, w)), 0.0, _look, false, LIFT_PX * (1.0 - w))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_value(back, word, px, left)
		return
	# overcome: the two halves part, turn and fade while bits leave the tear
	var half: int = maxi(1, word.length() / 2)
	var tan: Vector2 = (view.call("sticker_spot", i, 0, word) as Dictionary)["tan"]
	var fade: Color = col
	fade.a = 1.0 - w
	for side in [-1, 1]:
		var part: String = word.substr(0, half) if side < 0 else word.substr(half)
		var at2: Vector2 = goal + tan * float(side) * TEAR_PX * w + Vector2(0, SHARD_FALL * w * w)
		DefaceDraw.word_sticker(self, at2, part, fade, px, float(side) * TEAR_DEG * w, _look)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_sparks(goal, Vector2.ZERO, w, i + 90)


func _value(at: Vector2, word: String, px: int, v: int) -> void:
	var half: float = DefaceDraw.word_body(word, px).x * 0.5 + _look.value_gap
	draw_string(Palette.mono(), at + Vector2(half, px * 0.4), DefaceMarks.value_text(DefaceMarks.MODE_STACKS, v), HORIZONTAL_ALIGNMENT_LEFT,
		-1, px, Palette.WHITE_HOT)


## 3. Defense rising (a seal on a wedge, a wall or plank on an edge): a shimmer sweeps across it.
func _draw_shimmer(b: Dictionary, u: float) -> void:
	var t: int = int(b["tgt"])
	if bool(b["edge"]):
		var a: float = float(view.call("boundary_angle", t))
		var col: Color = SHIELD_COL.lerp(Palette.WHITE_HOT, 0.5)
		col.a = SHIMMER_ALPHA * sin(PI * u)
		draw_line(_c() + Vector2.from_angle(a) * _r_in(), _c() + Vector2.from_angle(a) * _r_out(), col, RING_W * 2.0, true)
		return
	var band: float = u * (1.0 + 2.0 * SHIMMER_W) - SHIMMER_W
	for r in RINGS:
		for c in COLS:
			var x: float = (float(c) + 0.5) / COLS
			var al: float = clampf(1.0 - absf(x - band) / SHIMMER_W, 0.0, 1.0) * SHIMMER_ALPHA
			if al <= 0.0:
				continue
			var col2: Color = SHIELD_COL.lerp(Palette.WHITE_HOT, float(r) / RINGS)
			col2.a = al
			draw_colored_polygon(_cell(t, r, c), col2)


## 3. Defense falling (a seal, a wall, a plank): tiny white bits shatter off it.
func _draw_shatter(b: Dictionary, u: float) -> void:
	var t: int = int(b["tgt"])
	var e: float = CityZoomMotion.eased(u, Tween.TRANS_QUAD, Tween.EASE_OUT)
	for s in SHARDS:
		var at: Vector2
		if bool(b["edge"]):
			var a: float = float(view.call("boundary_angle", t))
			at = _c() + Vector2.from_angle(a) * lerpf(_r_in(), _r_out(), BRoomFx.hash01(s, 81))
		else:
			at = _cell_mid(t, int(BRoomFx.hash01(s, 82) * RINGS) % RINGS, int(BRoomFx.hash01(s, 83) * COLS) % COLS)
		var d: Vector2 = Vector2.from_angle(TAU * BRoomFx.hash01(s, 84))
		var p: Vector2 = at + d * SHARD_DRIFT * e + Vector2(0, SHARD_FALL * u * u)
		var col: Color = Palette.WHITE_HOT
		col.a = 1.0 - u
		draw_rect(Rect2(p - Vector2.ONE * SHARD_PX * 0.5, Vector2.ONE * SHARD_PX), col)
