# D4-E11 Shifting Waves, eleventh pass (from D4-E10; Python sim + Tk prototype)
This pass is E10 without Trace (cards cost RAM only; no meter, no lockdown; the "heat" star is now CLEAN, take 0 HP this fight) plus the **netrun layer**:
HP lost in a fight is the operative's run HP (30 pips), carried through Router, Router, Elite, Router, REST (30 %), Server Rack. Fights are 4 waves (5 turns).
Rules: rules.md (E11 header). Numbers: sim.py (knobs E_*). Census: census.md / census.json.

Files: rules.md, sim.py, play.py (Tk prototype: no Trace meter, run HP pips that carry over: green left / red lost this fight / grey lost earlier in the run;
`--netrun` with `--shot` adds the run strip), shots/ (seeds 4, 9, 11 and netrun_seed9), tuning/.
tuning/ holds netrun.py (netrun and fight census over greedy / lookahead-2 / novice / rollouts / lookahead-3), fast.py (E10's policies, E11 paths, run HP in),
fast_e10.py (E10 rules with Trace on the E11 lineup: the card-use "before" reference; reads D4_E10 only), sw.sh / q2.sh (sweeps), finish11.py (rebuilds census.md / census.json),
diag.py / diag2.py (HP by source, novice soak loss), waitlog.py / waitgrep.py (capped waits), the patch_*.py files that turned E10 into E11, results11.jsonl, the logs s*.txt.

Run:
- `python sim.py --selftest`
- `python tuning/netrun.py TAG run NG NL NN NS N3` (netruns per policy: greedy, lookahead-2, novice, rollouts, lookahead-3) | `... TAG fight ...` (standalone fights)
- `python play.py --selftest` | `python play.py --shot shots/seed4.png --seed 4 [--netrun]` | `python play.py --seed N` (opens the window)

API as E10, plus `new(seed, hp=None, node='N')` (node 'N' / 'E' / 'R'), `node_cfg(node)`, `run_nodes()`, `heal_amount(hp, kind)`, `play_netrun(run_seed, play_fn)`,
`idle_fight(seed, hp, node)`. State loses `trace`, `maxtrace`, `locks`, `tgain`; gains `hp0` (HP at the fight start), `node`, `ngrow`. `preview()` loses `trace`.
