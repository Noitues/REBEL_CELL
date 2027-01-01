# Waves golden fixtures (S0): schema

`export_goldens.py` (this folder, run by path) imports the adopted sim, `docs/design/v2/waves_tadj/sim.py`, with
`E_TIER=1 E_E12=trig2,set E_TADJ=1 E_NODEN=0,0,10,2,3,0` and the 13-card Breaker deck (no Hold), clears every other
`E_*` knob, and writes `tests/fixtures/waves_golden/NNN_<kind>_<node>_s<seed>_t<turn>.json` (300 files: 160 END TURN,
110 card plays, 30 turn starts). Running it twice gives byte-identical files (sorted keys, compact separators, `\n`).
Before writing it runs the M7 reach check (a Trigger targets ring +1 exactly while the Adjuster lives; never the Halo).
Every fixture is a deterministic span: no RNG inside it (a turn start names the cards it draws).
Tier: T1 only (the sim's tier table is out of date against GDD §11.5; coordinator note, DECISIONS).

`WavesState.to_dict()` / `from_dict()` (scripts/state/waves_state.gd) produce and read exactly this state dict.

## File
| Key | Meaning |
|---|---|
| `name` | the file name without `.json` |
| `tags` | sorted list of what the span exercises (`end_turn`, `play`, `begin_turn`, `card_<id>`, `ward`, `armor`, `barrier`, `worm_wear`, `glitch_land`, `growth`, `halo`, `adjuster`, `adjuster_kill`, `lash`, `brace_used`, `soaked`, `refund`, `set0..2`, `step0..2`, `rider_cut`, `scorch_burn`, `repair`, `trigger_ring1`, `end_win`, `end_lose`, ...) |
| `pre` | state dict before the action |
| `action` | one of the three below |
| `post` | state dict after it |
| `events` | the event list the action logs (END TURN: the end-turn log; a play: the Trigger log; a turn start: `[]`) |

## Actions
- `{"type": "end_turn", "soak": [slice index, ...], "set": -1 | 0 | 1 | 2}`: soak lists the tower slices (indices into
  `tower`, not sectors) that soak; `[]` = none. `set` = next turn's step, `-1` = keep the printed one.
- `{"type": "begin_turn", "draws": [card id, ...]}`: the start of turn (§2.2 step 1) with the drawn cards named in draw order.
  Each named card is taken from `draw_pile`; when the pile is empty the discard becomes the pile first (the sim's rule).
- `{"type": "play", "card": card id, "target": ...}`: Nudge / Spin2 / Spin3: the turn (`1`, `-1`, `2`, `-2`, `3`);
  Strike / Trigger / Pull: a unit id (`0` = the Adjuster); Shove: `[unit id, +1 | -1]`; Twist: `[ring, +1 | -1]`;
  Scorch: a sector; Brace: a tower slice index.

## State dict
Names follow the GDD (sim names in brackets). Card ids: `nudge spin2 spin3 strike shove pull twist scorch trigger brace`.
Unit kinds: `packet worm glitch [Jammer] payload halo [Ring] adjuster`. Slices: `burst shield turret repair`.
Nodes: `router [N] elite [E] rack [R] rack_l4 [K]`.

| Key | Type | Meaning (sim key) |
|---|---|---|
| `node` | string | the fight's node (`node`) |
| `has_adjuster` | bool | false for a fight without the Adjuster (`not noadj`) |
| `entry_growth` | int | growth every unit enters with (`ngrow`) |
| `run_hp`, `run_hp_start` | int | run HP now and at the fight's start (`hp`, `hp0`) |
| `turn`, `ram` | int | the turn (1-based) and RAM left |
| `hand`, `draw_pile`, `discard` | [card id] | sorted by id (a multiset; the sim rebuilds the pile sorted) |
| `tower` | [6 x {slice, hp, max_hp, glitched}] | tower slices by index (`wheel`; `glitched` = `jam` turns left) |
| `rotation` | int | the tower's turn: slice index i faces sector (i + rotation) mod 6 (`rot`) |
| `rings` | [3 x {wave, units}] | ring NOW, +1, +2; `wave` = lineup index or -1; `units` in the sim's list order |
| unit | {id, kind, width, sector, hp, max_hp, barrier, barrier_max, growth, was_hit} | `sector` = first covered sector; covers sector..sector+width-1 mod 6; `was_hit` = hit since the last END TURN (`h`) |
| `lineup` | [[{kind, width, sector}]] | the printed lineup, one list per wave |
| `next_wave`, `next_uid` | int | next lineup index to enter ring +2 (`nfut`); next unit id (`uid`) |
| `adjuster_sectors` | [20 int] | the Adjuster's printed sector per lash (`sched`, index `lash_count`) |
| `steps` | [60 int] | the printed step per turn (`rsched`, index turn - 1; SET writes index `turn`) |
| `adjuster` | {hp, max_hp} | the Adjuster (0 / 0 when `has_adjuster` is false) |
| `lash_count` | int | lashes so far (`nstrike`) |
| `adjuster_pulled` | bool | Pull dragged it into range this turn (`apull`) |
| `twist_ring`, `twist_amount` | int | the pending Twist: ring 1 or 2 and +1 / -1; 0 / 0 = none (`twr`) |
| `twisted_ids` | [int] | units moved by last END TURN's Twist (`twl`, stats only) |
| `brace` | [6 int] | per slice index: 1 = braced this turn |
| `scorch` | [6 int] | per sector: burns left (`fw`) |
| `turn_rider` | bool | a tower turn was played this turn (`rider`) |
| `dealt`, `taken`, `kills`, `raw` | int | this turn's counters (reset at turn start) |
| `trigger_hits` | int | Trigger hits on units this fight (`interf`) |
| `refunds` | int | kill refunds this turn (`refn`) |
| `refund_kinds` | [kind] | the kinds whose kill paid a refund this turn (`refl`) |
| `challenges` | [id] | drawn star challenges (`scrap` -> `broken_slices`, `card` -> `trigger_hits`, `daemon` -> `adjuster`, `clean`) |
| `set_step` | int | the step the last END TURN set, -1 = none (`setx`) |
| `done` | bool | END TURN has resolved and the next turn has not started |

Not in the dict (always off under the adopted rules, or sim bookkeeping): Hold, Stall, Swap, bank, the V2 Twist,
`twp`, whole-landing SHIELD, decoy, Firmware chips, free soak, the planner `use` counters, `carry`, the refund draw.

## Events
| `type` | Keys |
|---|---|
| `fire` | sector, slice, target (kind, `""` = nothing in reach), ring (-1 = none), target_id (-1), pips (removed) |
| `repair` | sector (of the REPAIR slice), target_sector, pips |
| `land` | sector, kind, unit_id, hit, rider (the cut offered), rider_cut (taken), blocked, to_hp, soaked, wear, slice, slice_hp_before, slice_hp_after, thorn, braced |
| `scorch` | sector, kind, pips, killed |
| `trigger_unit` | sector, ring, target_id, target, pips, hp_before, hp_after, barrier_before, barrier_after |
| `trigger_tower` | sector, slice_index, hit, land (a `land` event) |
| `refund` | kind |
