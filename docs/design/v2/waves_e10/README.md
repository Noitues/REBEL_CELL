# D4-E10 Shifting Waves, tenth pass (from D4-E9; Python sim + Tk prototype)
This pass is E9 plus three changes. The planner's score is **HP-first** (HP lost, then slice pips lost, then damage as a tie-break), and every policy uses it.
A **Trigger hit that kills a unit pays a refund** (+1 RAM this turn, or draw 1 card; capped per turn). The **opening turns are harder** (see rules.md for the lever picked).
Rules: rules.md (E10 header). Numbers: sim.py (knobs E_*).

Files: rules.md, sim.py, play.py (Tk prototype: display A, pips only, digits on hover; BEST LINE label, refund pop, landing bezel arcs, hollow growth chevrons,
the Adjuster as a body on its ring, shield icons), shots/ (seeds 4, 9, 11), census.md / census.json, codebase.md (E3 text, superseded), tuning/.
tuning/ holds fast.py (census runner: greedy, look, random, strong rollouts, novice, look3; real choice on the E9 and E10 definitions, turn-2 measures),
sw.sh (sweep), qb.sh (queued sweep), finish10.py (rebuilds census.md / census.json), waitlog.py (capped wait on a sweep log), st10.py (E10 selftest only),
results.jsonl, the sweep logs, and the patch_*.py files that turned E9 into E10.

Run:
- `python sim.py --selftest`
- `python tuning/fast.py TAG NG NL [NR] [NS] [NN] [N3]` runs greedy 1..NG, lookahead-2 1..NL, random 1..NR, rollouts 1..NS, novice 1..NN and lookahead-3 1..N3. Then `python tuning/finish10.py TAG tag=label ...`.
- `python play.py --selftest` | `python play.py --shot shots/seed4.png --seed 4` | `python play.py --seed N` (opens the window)

API as E9, plus `score_hp(o)` / `score_old(o)` (the census score; `E_SCORE=old` restores E9's), `turn_ram(t)`, `draw_peek(st, n)`, `refund(st, kind, log)`,
`tlog_as_preview(entries)` (Trigger log in `trigger_preview` format). `trigger_preview` gains `('refund', kind, card)` entries (card = None for a RAM refund);
the Trigger log gains `('trig_refund', kind, card)`. State gains `refn` (refunds this turn), `refl` (their list), `ndraw` / `dseed` (the refund draw stream).
