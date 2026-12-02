# MORNING REPORT 2026-12-01 (port coordinator) - read first

## 1. What to open
- Autoclave HQ boss prototype: https://claude.ai/artifact/RShW7PB5uKDDg17s6TLrQs -> Dev tools > Scenarios >
  "HQ boss: AUTOCLAVE" > Load. Five checkboxes on the fight screen = tier 3 sites held (ticked = that ability off).
- Prototype's own defaults sheet (more detail, Autoclave readings 1-7): docs/handoff/vs1/sheets/MORNING_2026-12-01.md on game-v2.

## 2. Done / not done against the plan
- Done: RF1 (17 fast-tier reds fixed), SY18 (tag schema), SY19 (engine reads tags, CHARGED state, v1.1 words),
  SY20 (C1 + C3: every object a build, 7 doctrines in both modes), SY21 (C2: 48 talents in both modes).
- SY22 (C4: 18 implants act in raids, new prices) merged e6997bfdf; fast tier 2562 tests, 0 failing (port-campaign-b green at the newest sync).
- port-campaign-b at the SY21 merge (ff7f2d4e4): fast tier 2555 tests, 0 failing. Parity with the prototype held at
  every sync (fights, raids, campaigns, layout, golden_port). Nothing pushed.
- Not ported on purpose: the Autoclave boss (waits for your play), SCORCHED EARTH's proposed effect (waits for 3 below).
- Not done: C4..C8 (prototype still producing them; C4 implants-in-raids was running at 04:30), the Power Growth Audit
  rework and balance (after the gap drops), art asks for new rows (none needed yet: no new rows through C2).
- Open gate: a city change (PTN1 CY7) was re-pinned in a test but never checked against the plate census (art-pass).

## 3. Decisions to confirm (defaults are live behind levers; off = yesterday's game)
1. Talents in a netrun: each talent opens every fight with its family's opening bonus (a virus on each wedge, +1 energy,
   PLATING...), signature talents 2 stacks, others 1, max 3 per family. A: keep (default, cheap, readable) | B: talents
   do something during the fight instead | C: netrun face only for signatures.
2. Benched operatives' talents count 10 % in both modes. A: keep (default) | B: 0 % | C: other number.
3. SCORCHED EARTH rework (fights open with 1 virus on every corp wedge | raids: exposed units +10 %), measured too
   strong (+10 points win rate). A: keep at half strength (prototype default) | B: first fight of a netrun only |
   C: drop it, keep the old effect (port default tonight).
4. Doctrines' new second faces (HARDLINE fights open PLATING 1; ENTRENCH TIME BOMB on the strongest corp wedge; GHOST
   PROTOCOL raid flankers 1 round late; OPEN SOURCE +1 Resupply offer; LEAK Resupply reroll; CELL DISCIPLINE SHROUD 1).
   A: keep all (default) | B: list the ones to change.
5. Three tag rules kept on old names: BLOCK and MEND stay separate for raid combos; SKEET does not hit the flying EMP
   Drone; SOFTSPOT / DEADLOCK / CORDON do not count as disable cards. A: keep (default, no result changes) | B: follow
   the template (results change, re-tune).
6. Autoclave counters BLOCK hard (its barrier cleanse strips guard and plating: BLOCK wins 40 % vs ~85 % for others
   with 3 sites held). A: a hard counter is fine, other bosses favor BLOCK (default) | B: the cleanse spares the player's guard.
7. Autoclave readings (barrier position, what the cleanse removes, quarantine, phase at 4 / 8 wedges): see the
   prototype sheet; default = as built.
8. Implants in raids (C4, syncing as SY22): 18 implants now also act in raids (reusing raid talent effects or +15 % damage), with new prices. The prototype gives each implant a CARRIER (the runner who earned it; only carriers get the raid effect; a lost carrier's implants pass on). A: carriers as the prototype (adds campaign state) | B: cell-wide like today (port default tonight, carrier rule not ported; stronger than the prototype since every fielded operative gets every half, and the implant text still says "its carrier").
Answer format: `1A 2A 3C 4A 5A 6A 7 ok 8B`. Unanswered = defaults stay.

## 4. Next
Keep syncing C4..C8 one at a time as the prototype lands them (implants in raids, enemy axes, new weapons with art asks
to art-pass, bench assists, rarity / events / pools). Then rework the Power Growth Audit on the template, then a
balance pass to the reference decks (campaign win is 20 of 40 vs your 10-20 % loss target). Play the Autoclave when you
can: its port starts on your word.

---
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
- 04:47 SY21 merged (ff7f2d4e4): 48 talents both modes behind talentBoth, bench points, raid bench fraction. Fast tier re-run started.
- 05:09 fast tier at ff7f2d4e4: 2555 tests, 0 failing. Morning report written at the top.
- 05:54 C4 landed (game-v2 e7e0e1881). SY22 brief committed (carrier rule held, raid halves cell-wide); SY22 agent launched.
- 06:26 SY22 merged (e6997bfdf): implant raid halves cell-wide, prices. Fast tier re-run started. Note: raid-card implant chips not drawn yet (view work).
- 06:52 fast tier at e6997bfdf: 2562 tests, 0 failing. Waiting for C5.
- 08:45 C5 landed (game-v2 d46ba65aa; raid goldens re-recorded). SY23 brief committed; SY23 agent launched. C6 held by the designer.
- 10:11 fast tier at 1712efece: 2 reds (test_raid_look: the four C5 units unmapped; test_sy19_tag_reads: Crawler K is a tank by armor, not by the old letters). Fixed: placeholder looks A special, K heavy, N fast, Z fast in raid_look.tres until art RU1; tank test checks pre-C5 units both ways and K by armor.
- 13:26 Synced through C6 (SY24 + art RU1 / RW1) and FX1 (SY25) plus game-v2 759768d09. Fast tier at 3fbef6907: 2619 tests, 0 failing (one order-dependent red fixed: test_site_shield restores routeRule).
- 15:17 Autoclave ported (SY26 rules e0aa48764, BV1 view + dev entry c3694dc79), FX2 FAST tag (SY27 a4662eabb). Fast tier at a4662eabb: 2638 tests, 0 failing. G1 part 1 (wheel2) landed partial on game-v2 63443ee6d: waiting for G1b before the wheel rebuild.
- 20:28 SY28 (wheel2 rules) 3eed8f467, PTT2 (wheel screens) 6609d216c, SY29 (G2) 8fd4ad2bb merged. Fast tier at 8fd4ad2bb: 0 failing, but shard 0 segfaulted (signal 11) in test_phb2_keys_pages after 'lambda with an invalid instance' deferred calls from NbTabDock / ArchiveBook (b_dossier_screen.gd); all 106 skipped scripts pass alone and the last 6 scripts of the shard pass together: intermittent, not reproduced. SV1 (G2 screens) next, then SY30 (G3 assists).
- 21:52 SV1 898fae225, SY30 (G3 assists) c6489464b merged. Fast tier at c6489464b: 2716 tests, 0 failing, no crash. AV1 (assists on the fight screen + leftovers + one capture sheet) launched; designer: assists netrun-only, so no raid assist panel.
