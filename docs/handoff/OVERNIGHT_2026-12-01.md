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
- 22:13 TS-B landed (game-v2 98b3003cd); SY19 brief queued after RF1 -> SY18. RF1 running.
- 22:41 RF1 merged 0a610e2c4 (17 reds fixed; fast tier re-run in progress). SY18 (TS-A) started. SY19 queued (sync point 3e6cf0fe0). Morning item: PTN1 CY7 city change re-pinned in test_city_pg2 but never checked against the plate census (plate-parity gate open, art-pass).
- 23:07 fast tier green on 0a610e2c4.
- 23:14 SY18 merged 598650ab0 (tag schema in the port, census test). SY19 (TS-B + A2) started.
- 23:35 Autoclave boss prototype published (game-v2 0b3e98db1, page v61-1): https://claude.ai/artifact/RShW7PB5uKDDg17s6TLrQs -> Dev tools > Scenarios > "HQ boss: AUTOCLAVE"; five site checkboxes on the fight screen. Untuned: OK deck 7/87/93% at 0/3/5 sites held, STRONG 48/96/100; BLOCK countered (40% at 3). Not built: bench assists, losing, retry raid. Prototype morning sheet: docs/handoff/vs1/sheets/MORNING_2026-12-01.md (game-v2). Port: not ported (awaits the designer); later syncs carry it behind bossProto.
- 23:48 SY19 merged a08d112e0 (engine reads tags, CHARGED state, v1.1 words). Fast tier re-run started on it. Waiting for the C1+C3 drop.
- 00:17 fast tier on a08d112e0: 2536 tests, 1 red (bare sorts in SY19 tag_reads / tag_vocab) -> fixed with IdSort.
- 01:54 C1 + C3 landed on game-v2 (0d07e222f). SY20 brief committed (533db9c00); SY20 agent launched (SCORCHED EARTH K3 held for the designer).
- 02:47 SY20 merged (28e94b219): C1 + C3 doctrines both modes behind gapC1, SCORCHED held. Fast tier at 28e94b219: 2544 tests, 0 failing, 26 pending.
- 04:02 C2 landed (game-v2 7f8133c10). SY21 brief committed; SY21 agent launched.
