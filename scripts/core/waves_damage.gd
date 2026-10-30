class_name WavesDamage
extends RefCounted
## Damage for Shifting Waves (GDD 2.3, 2.4, 2.6, 2.8): one hit on a unit (armor and ward, then barrier, then HP),
## a unit's hit value, and one landing on the tower (Brace, the slice's block and chip, soak, Worm wear, Glitch, thorn).
## Pure static functions; every number comes from WavesConfigData / unit and slice data.

## Where a hit on a unit comes from (the ward cuts GUN and STRIKE only).
enum Source { GUN, STRIKE, TRIGGER, SCORCH, BUMP }


## The unit's defense now: the Adjuster is armored in its armor phase; a barrier unit with no pips left is plain.
static func defense(state: WavesState, u: WavesUnitState, rules: WavesRules) -> WavesUnitData.Defense:
	if u.kind == WavesRules.ADJUSTER_KIND:
		var armored := WavesGeometry.adj_phase(state.turn, rules) == rules.config.adjuster_armor_phase
		return WavesUnitData.Defense.ARMOR if armored else WavesUnitData.Defense.PLAIN
	var df: WavesUnitData.Defense = rules.unit(u.kind).defense
	if df == WavesUnitData.Defense.BARRIER and u.barrier <= 0:
		return WavesUnitData.Defense.PLAIN
	return df


## Pure: one hit of `n` on defense `df` with `barrier` pips and `ward` -> Vector2i(barrier pips lost, HP budget).
## Order (GDD 2.4): armor and ward first, then barrier pips, then HP.
static func absorb(df: WavesUnitData.Defense, barrier: int, n: int, ward: int, rules: WavesRules) -> Vector2i:
	var armor := rules.config.armor_reduction if df == WavesUnitData.Defense.ARMOR else 0
	var left := maxi(0, n - ward - armor)
	var s := mini(barrier, left)
	return Vector2i(s, left - s)


## Applies one hit of `n` from `src` to unit `u`; returns the pips removed (barrier + HP). Counts `dealt` and marks
## the unit hit. Does not remove a dead unit (dmg_unit does).
static func hurt(state: WavesState, u: WavesUnitState, n: int, src: Source, rules: WavesRules) -> int:
	var wd := 0
	if (src == Source.GUN or src == Source.STRIKE) and WavesGeometry.warded(state, u, rules):
		wd = rules.config.ward
	var ab := absorb(defense(state, u, rules), u.barrier, n, wd, rules)
	var h := mini(u.hp, ab.y)
	u.barrier -= ab.x
	u.hp -= h
	state.dealt += ab.x + h
	if ab.x + h > 0:
		u.was_hit = true
	return ab.x + h


## hurt plus bookkeeping: a ring unit at 0 HP leaves ring `ring`; a kill of a counting kind (Payload, Adjuster) adds to
## `kills`. The Adjuster's death is read by WavesGeometry.adj_down.
static func dmg_unit(state: WavesState, ring: int, u: WavesUnitState, n: int, src: Source, rules: WavesRules) -> int:
	var h := hurt(state, u, n, src, rules)
	if u.kind == WavesRules.ADJUSTER_KIND:
		if u.hp <= 0 and h > 0:
			state.kills += 1
		return h
	if u.hp <= 0:
		state.rings[ring].remove(u.id)
		if rules.unit(u.kind).counts_kill:
			state.kills += 1
	return h


## A unit's hit per slice: printed hit + growth, never above its HP left (wounds) or the hit cap, never below 0.
static func unit_hit(u: WavesUnitState, rules: WavesRules) -> int:
	var v := mini(rules.unit(u.kind).hit + u.growth, u.hp)
	return maxi(0, mini(rules.config.hit_cap, v))


## The value `u` lands with now (the Adjuster: its lash for this lash count).
static func hit_value(state: WavesState, u: WavesUnitState, rules: WavesRules) -> int:
	if u.kind == WavesRules.ADJUSTER_KIND:
		var hits := rules.config.adjuster_lash_hits
		return hits[state.lash_count % hits.size()]
	return unit_hit(u, rules)


## A slice is active: not broken and not glitched.
static func active(sl: WavesSliceState) -> bool:
	return sl.hp > 0 and sl.glitched == 0


## One landing hit of `dmg` on slice `sl` -> Vector2i(blocked, to run HP). A broken slice, or a glitched SHIELD,
## blocks nothing and is not chipped; otherwise the slice blocks up to its block (+ `extra_block`, a build hook) and is
## chipped 1 pip.
static func hit_slice(sl: WavesSliceState, dmg: int, rules: WavesRules, extra_block: int = 0) -> Vector2i:
	var data := rules.slice(sl.kind)
	if sl.hp <= 0 or (sl.glitched > 0 and data.role == WavesSliceData.Role.SHIELD):
		return Vector2i(0, dmg)
	if dmg <= 0:
		return Vector2i.ZERO
	var ab := mini(dmg, data.block + extra_block)
	sl.hp -= 1
	return Vector2i(ab, dmg - ab)


## One hit of value `v` from unit `u` at `sector` onto the tower, with the turn rider cut `rider`; `soak` lists the
## slice indices that soak (a Trigger's tower hit passes none). Returns the `land` event (FIXTURES.md).
static func land_on_slice(state: WavesState, u: WavesUnitState, sector: int, v: int, rider: int,
		soak: PackedInt32Array, rules: WavesRules) -> Dictionary:
	var i := WavesGeometry.slice_at(state, sector, rules)
	var sl: WavesSliceState = state.tower[i]
	var data := rules.slice(sl.kind)
	var hp_before := sl.hp
	var braced := state.brace[i] > 0
	var v2 := 0
	var res := Vector2i.ZERO
	if braced:
		state.brace[i] = 0
	else:
		v2 = maxi(0, v - rider)
		res = hit_slice(sl, v2, rules, rules.build.extra_block(state, i))
	var to_hp := res.y
	var soaked := 0
	if to_hp > 0 and sl.hp > 0 and soak.has(i):
		soaked = mini(to_hp, sl.hp)
		to_hp -= soaked
		sl.hp -= rules.build.soak_cost(state, i, soaked)
	var ud := rules.unit(u.kind)
	var wear := 0
	if ud.wear > 0 and sl.hp > 0 and not braced:
		wear = mini(sl.hp, ud.wear)
		sl.hp -= wear
	if ud.glitches and not braced:
		sl.glitched = rules.config.glitch_turns
	state.run_hp -= to_hp
	state.taken += to_hp
	state.raw += v
	var thorn_h := 0
	if data.thorn > 0 and res.x > 0 and u.hp > 0:
		thorn_h = mini(data.thorn, u.hp)
		u.hp -= thorn_h
		state.dealt += thorn_h
		if u.kind == WavesRules.ADJUSTER_KIND and u.hp <= 0:
			state.kills += 1
	return {"type": "land", "sector": sector, "kind": String(u.kind), "hit": v, "rider_cut": v - v2, "blocked": res.x,
		"to_hp": to_hp, "wear": wear, "slice": String(sl.kind), "slice_hp_before": hp_before, "slice_hp_after": sl.hp,
		"thorn": thorn_h, "rider": rider, "unit_id": u.id, "soaked": soaked, "braced": braced}
