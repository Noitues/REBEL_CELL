# MORNING REPORT 2026-11-30 (read first)
Open: decision sheets https://claude.ai/artifact/Wj1WNYYS2CXe2hGMP9WE6j (4 sheets, 26 q, defaults = what the build does); game-v2 docs/design/v2/VS1_BALANCE.md, VS1_NEW_TONIGHT.md; art sheets D:/rc_tmp/critic/ptt3/ptt3_sheet.png, D:/rc_tmp/critic/ent1/ent1_sheet.png.
Done: prototype V51-V57 mirrored into the port (SY7-SY11 merged); parity fights 62/62, raids 40/40, campaigns 7/7 (layout set), street 288/288; balance tables + 19-row gap inventory; gap content built (new_1129).
Done since: SY12 + SY12F merged (V57 in the port; campaigns_layout 7/7 at gap1129 1; 32 replay/parity scripts green). Not done: LEAVE sticker unchecked in a window; city-grid campaign set needs a city in the replay.
New tonight: ENTRENCH doctrine (6th sticker) + pictogram; TILL / PATCH / RIG wheel minors; 11 talent tag pictograms; stash LEAVE sticker; raid bot level adds weapon stars; HQ sticker move tal:O@A@B (no on-screen control); aimed /root repair removed; HQ boss HP 3->10; tier-3 / fire / site raid numbers up.
Open question (art): Solace district has only 1-5 site buildings since the Central Park ruling; intended?

# OVERNIGHT 2026-11-29 -> AM 2026-11-30 (designer: "Run all night. Hope everything is done by morning")

Goal: VS1 route B. The browser prototype runs Monte Carlo balance on the game's own rules and on shared data files (pillar 5).
Deliverable at 08:00: docs/design/v2/VS1_BALANCE.md (game-v2): tables, gap inventory and option sheets as artifact links.
  Plus port-campaign-b: the importer reads the new tables, and the city grid dump JSON is committed.
In scope: prototype V51-V55 (fight rules, roster/bench/bots, doctrine, talent wheel, city grids); RGD1 grid dump; importer
  extension per schema as it lands; tuning of existing numbers (logged); the gap inventory; option sheets.
Out of scope: building NEW content, enemies or mechanics (options only, designer picks); views and art; other corps; pillar changes.
Order: RGD1 -> merge, send to the prototype -> importer for V52 / V53 / V54 schemas as each lands -> re-import + check_import
  -> tables / inventory / sheets (prototype). If one blocks, skip to the next; never sit idle.
Stop rules: any step stalled 2 h -> report its top 3 gaps; any limit (memory, disk, refusal, solver trip) -> stop that lane, report.
Resources: one build agent at a time; prototype runs one agent at a time; solvers only via tools/run_solver.py; D: only.
Decisions: take the default, log it as "OVERNIGHT default, designer to confirm" in DECISIONS.

## Heartbeat
- 20:44 started: RGD1 agent running; prototype on V51.
- 20:58 RGD1 merged ae30fc5a9 (433 grids, deterministic); sent to the prototype. Waiting on V52 schema.

## Change 2026-11-29 late (designer): build new content without asking; art-pass makes its art; new mechanics / animations built and listed under "New tonight".
- 21:02 prototype: V51-V55 strict mirrors first; gap content after V55, flagged new_1129 in the export; list at docs/design/v2/VS1_NEW_TONIGHT.md (game-v2).
- 21:04 art-pass PTT3 started on art/ptt3 (talent pictograms per tag, core sticker, pen loop, BENCH tag into the kit + a small view seam).
- 21:16 art/ptt3 merged 879414f86 (talent tests 18/18 green). New tonight: 11 talent pictograms, one per tag + neutral (ECON = coins, KIT = crate), first pass; sheet D:/rc_tmp/critic/ptt3/ptt3_sheet.png.
- 21:20 V51 landed on game-v2 8eb5f8c98 (PRP2, CB28, RW17, PTU1 levers; fights t1 100 / t2 100 / t3a 95 / t3b 94 / boss 100, campaign bot 20/20, HQ damage 12 -> 22). Stash LEAVE soft-lock gap found; port fix queued with V52.
- 21:32 SLV1 merged 4eec16be9: stash LEAVE (new: a LEAVE sticker on the stash page, only when it offers nothing; Enter or click; placement unchecked in a window).
- 22:23 V52 landed on game-v2 bc1374dfa (roster/bench/bots; port goldens replay 0 mismatches over 107 files / 14811 steps). SY7 agent syncing it + importer start_config + new_1129 collector. V53 doctrine running.
- 23:02 SY7 merged a96b73e50 (V52 synced; start config now generated; new_1129 list empty so far). PV1 agent: replay the new V51 goldens under the live Godot rules (reverse parity).
- 23:32 PV1 merged b673c4e37: new goldens under live Godot rules: fights 61/62, raids 39/39, campaigns 0/3 (DEAD MAN fresh-wedge diff; paired() keyed on city mode; page lacks the PNB1 branching street). Defaults logged; prototype mirrors DEAD MAN, adds V56 PNB1; port slice for paired() queued.
- 23:33 prototype: DEAD MAN mirror queued as V54 item 0; PNB1 branching street is already V55 item 3 (lever streetBranch), so no V56 (DECISIONS default 3 superseded). PV2 (paired() on lever) running.
- 00:39 PV2 merged 36e3f91e6 (paired() also on roster_rule; V51 campaign goldens pass start, now diverge on PNB1 until V55). Found 4 red scripts from the daytime merges (art1_material_kit, city_building_fields, solace_kits, b_city_underground); RF1 agent fixing.
- 01:03 V53 landed on game-v2 e8ce169f5 (doctrine, /root wedges, BENCH talents; bots 20 seeds: won 19 -> 20, HQ damage 24 -> 9, operatives lost 29 -> 18). SY8 sync queued after RF1. Gaps sent to gap stage: 6th milestone empty, SCORCHED / LEAK / bench talents unused, aimed repair rarely matters.
- 01:07 RF1 merged e11f4f816: the 4 reds were stale since the 11-20 / 11-23 rulings (page-turn shader registered; city/kit tests relaxed). Note for AM: Solace district has only 1-5 site buildings since the Central Park ruling; is that intended? (art). SY8 (sync V53) started.
- 01:53 SY8 merged (V53 synced: cell config + doctrine now generated, byte-identical; header levers in the replayer; parity fights 61/62, raids 39/39, campaigns 0/7 all on PNB1 until V55).
- 02:37 V54 landed on game-v2 d853a21e3 (talent wheel; DEAD MAN mirrored; bots 20 seeds wheel off -> on: won 20 -> 20, HQ damage 9 -> 13, operatives lost 18 -> 18). Prototype to add the HQ move tal:O@A@B. SY9 (sync V54) started. V55 (PNB1 + city grids) running.
- 2026-11-30 SY9 merged (b8ca8ac17): V54 synced, talent wheel imported, fights 62/62, raids 35/39 (4 = fired-list proc NAME tags for wheel damage; prototype to mirror port), campaigns 0/7 until V55 street.
- 2026-11-30 V55 landed (game-v2 d34dc5aa9): branching street, city grids (bot HQ dmg 13->33, flagged), tal move, proc names. SY10 started.
- 2026-11-30 SY10 merged (58ec3f137): street 288/288 bit-exact, RGD1 grids match, fights 62/62, raids 40/40; campaigns 0/7 only because the page plays city grids and the replay has no city. OVERNIGHT default: prototype also exports a gridSource 0 campaign golden set for end-to-end parity (grids covered by test_rgd1_city_grids).
- 2026-11-30 V56 landed (game-v2 d073f69c0): VS1_BALANCE.md, campaigns_layout goldens, bossHpBase 3->10, new botLevelStar. SY11 started.
- 2026-11-30 SY11 merged (de12755c2): bossHpBase 10, botLevelStar ported, campaigns_layout 7/7, fights 62/62, raids 40/40; 27 replay-dependent scripts 162 tests green. Waiting on V57 (gap content new_1129).
- 2026-11-30 V57 landed (game-v2 6e624b57d): VS1 deliverables out (VS1_BALANCE.md, VS1_NEW_TONIGHT.md, sheets https://claude.ai/artifact/Wj1WNYYS2CXe2hGMP9WE6j); new_1129 = ENTRENCH doctrine + TILL/PATCH/RIG minors; ENTRENCH motif routed to art-pass; SY12 started.
- 2026-11-30 art/entrench merged (880ec3bbd): ENTRENCH doctrine pictogram (sheet D:/rc_tmp/critic/ent1/ent1_sheet.png).
- 2026-11-30 SY12 merged (704593d3c): V57 in the port; pre green (55 tests); replay set 2 reds (save/load loses the legacy lever pin: site raid HP 170 vs 140); SY12F fixing.
- 2026-11-30 SY12F merged (7527f0f1b): loaded legacy sessions keep the v56 pin; replay + parity set green. Overnight lane complete; waiting on the designer's sheets.
