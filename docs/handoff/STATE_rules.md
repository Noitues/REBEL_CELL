# STATE rules: SY35 (branch port-b/sy35, base e3fa5dc71)

status: HANDOFF (context). Merge game-v2 52a38bd55 done; import + check_import PASS; rules written but NOT yet run or tested.

## Done
- Merge 52a38bd55 exact (one conflict, golden_port/README.md env line: port line kept, lost gapC1 / talentBoth / implantRaid, gained boss2Proto, boss3Proto, implTrig2, corpAllAct).
- Importer (`tools/import_b/b_import_lib.gd`): boss_bloom / boss_triage non-content; wheel rows lose faces / grows (text_old optional); doctrine `effects_old` gone; `price_base` = `price_credits_old`; TRIAGE (BOSS3 card, rarity unique, in no pool) exempt from the ops_ok rule; sequence_check at export lever corpAllAct 1 is reported not an error (98 violations, designer told). `tag_colors` survived.
- Schema: BImplantData +trigger +text_old, -raid_half / raid_hook / text_full; BCardData +tags; BTalentData -faces / grows; BCellDoctrineData -effects_old. Generated config classes re-generated (talentBoth, gapC1, implantRaid, c1/c2/c4 levers, raid talBenchTenths / imxPct gone).
- Removed: b_talent_both.gd, b_implant_raid.gd (price rules kept as `implant_prices.gd` ImplantPrices), cell_open / tal_open / c2pts / tal_* state, tests test_sy20_cell_doctrines, test_sy21_talents_both, test_sy22_implant_raid (and manifest rows), raid `talP` / `impP` producers.
- CORPACT: `TakeoverResolver._corp_acts` / `_corp_act` (lever `corpAllAct` via `C.lv`), TakeoverEvent cmark / cstun / cn, `armed_types` = ev.ran at lever 1. The forecast is the real resolver on a copy (preview == result by construction).
- implTrig2: `scripts/core/takeover_trig2.gd` (ON_FIRE CORTEX, ON_ASSIST_USED PLATED, ON_LOSE EMITTER, ON_BLOCKED THORNCOAT, ON_POINTER_LANDS DOSSIERCHIP, ON_REWARD DEEPWELL via StreetState.skip_en); legacy start bonuses (implStart*, deepWell, dossierMarks) at lever 0 in takeover_setup; `TakeoverHooks.rows` skips implants with a `trigger`; cfg.trig2 / trig_en from `street_request` (K.lv("implTrig2")).

## Left (in order)
1. Re-export text: `godot --headless --path . -s tools/export_text.gd`, then `check.py import` (implant text vs text_old at implTrig2 0 is not wired in the view: shown text is the new `text`).
2. Fix tests that name removed things: test_sy29_g2 (open:BLOCK / cell_open / implantRaid lines ~121-135, 468-470), test_import_b counts (levers 705 / 343 now ?), test_b_campaign_save (save format: no change intended), test_pcw1_cell_doctrine, test_sy18_tag_census, tools/schema_smoke_checks (add checks: BCardData.tags, implant `trigger`), `tools/validate_content.gd` (opening check runs pinned at corpAllAct 0: `TakeoverOpening` must pin K lever corpAllAct 0 and log it).
3. Goldens: `pin_legacy_levers` already pins implTrig2 / corpAllAct 0 (LEGACY_V56). New fight goldens 72-77 (header `levers` {corpAllAct:1}) must replay with the lever ON: see test_pv1_golden_parity (read the header levers). Fights 66-71 are BOSS2 / BOSS3 (not ported): skip and say so. Raids 40/40, campaigns 7/7 (headers pin corpAllAct 0, implTrig2 0), layout 7/7, golden_port.
4. New tests: corpAllAct (every wedge acts once ascending id, pointed / escalated twice, JAM / DISARM / SEALED / SCRAMBLED / STUNNED / fresh stop, elite soft cap, preview == result, lever 0 = arm-by-type); implTrig2 (each of the six triggers, lever 0 old numbers, DEEPWELL skip energy spent once, save/replay). Add to tests/test_manifest.json.
5. DECISIONS entry "2026-12-02 SY35" (schema change line, PGA2 Q7 removals, Q5 tag reads, Q3 triggers, CORPACT, 98 opening violations reported not tuned, port opening check pinned at corpAllAct 0).
6. Q5 tag reads (nine name reads -> card tags): the port reads its card tags through ops_tags / names in a few places; `BCardData.tags` is imported, the engine reads were NOT yet switched (grep takeover for "TWIN", "U_KEY", "BACKDOOR", "GYROSTAB", "LONGNUDGE", "SNAPNUDGE", "ROOTACCESS", "SNARE", "SHAPED", "CLUSTERPACK"); test_sy19_tag_reads / test_sy18_tag_census.
7. `python tools/dev/check.py pre --base e3fa5dc71`.

Notes: DISARM / JAM card text and the fight forecast line come from the re-imported strings; the fight view's armed ticks still draw per armed type (view layout is not this slice). Save format unchanged (no new saved field: skip_en is replayed).
