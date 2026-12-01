# Overnight 2026-12-01 (port coordinator)

Goal: get the port onto the tag template and fix every fast-tier red, so the gap drops (C1-C8) land on a clean, tagged base.
Deliverable at 08:00: port-campaign-b green on the fast tier, synced to the newest clean prototype drop; morning report at
the top of this file (what landed, defaults taken as a sheet, what is next).
In scope: RF1 (17 fast reds) -> SY18 (TS-A tag schema) -> SY19 (drop B: engine reads tags, levers tagHooks / chargeState)
-> SY20 (A2: v1.1 vocabulary) -> each C drop the prototype lands (C1 no-build objects, C2 talents both modes, C3 doctrines
both modes, C4 raid implants, C5 enemy axes, C6 weapons, C7 assists, C8 rarity / events / pools), one sync at a time.
Art asks for new rows (C6 weapons, new talents / doctrines / implants) routed to art-pass as they land.
In scope (designer 2026-12-01 "Feel free to work the autoclave boss prototype as well overnight"): the Autoclave boss browser prototype in the prototype session, published as an artifact.
Out of scope: other boss prototypes, new designs, other corps, balance tuning in the port,
pushing, full suite.
Stop rules: a sync red 2 attempts -> park it with a HANDOFF, continue with the next item; any limit hit (memory, disk,
refusal) -> stop that lane; never sit idle while a drop is waiting.
Resources: one build agent at a time; one windowed Godot; D: only; solvers only via tools/run_solver.py.
Decisions: take the default, log as "OVERNIGHT default, designer to confirm" in DECISIONS (drop B tag-vs-name differences
included).
