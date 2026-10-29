# D4-E12 Shifting Waves, twelfth pass (from D4-E11; Python sim + Tk prototype)
E11 plus a rule that makes the third printed turn matter (critic v2_r1 change 5 / C12): **Trigger fires ring +2 units only** (decide two turns before a wave lands whether
to spend its hit now), **SET** (at END TURN choose next turn's wave step 0 / +1 / +2; the ring +2 wave lands at sector + this step + the set step), and the Router climax
width cap 4 -> 3 to pay for it. Knob `E_E12` (default `trig2,set`; `off` = E11). E11 defaults otherwise (run HP 30, 4 waves, climax by node, REST 30 %).
Rules: rules.md (E12 header, E11 kept below). Census: census.md (candidate table) / tuning/cand12.jsonl, tuning/results12.jsonl.

Files: rules.md, sim.py, play.py (SET dial on the +1 box of the WAVE TURNS strip, cyan landing ticks past the rim for ring +2 units), shots/ (seed4, seed9, netrun_seed9),
tuning/ (cand.py = paired candidate census, netrun.py, fast.py (E12 planners: root two-stage SET choice), table.py / show.py / cards.py, patch_*.py that turned E11 into E12,
logs c_*.txt / r_*.txt, selftest logs).

Run:
- `python sim.py --selftest`
- `python tuning/cand.py TAG NG NL N3 [NS] [NN]` (paired Router fights; env `E_E12=...`) | `python tuning/netrun.py TAG run NG NL NN NS N3`
- `python play.py --selftest` | `python play.py --shot shots/seed4.png --seed 4 [--netrun]` | `python play.py --seed N`

API as E11, plus `end_options()` returns soak options and `('set', soak, step)`; `split_opt(opt)`, `set_choices(st)`, `set_choices_after(st)`, `set_variants(st, xs)`,
`printed_next(st)`, `twdelay(d)`. State gains `setx`, `twp`.
