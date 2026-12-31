# FWB12 (B5b): the operative's talents, implants and signature reach a four-wedge street fight

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-fw @ f2bea6437 (FWB11: 73 FIGHT perks + holster / en_bonus inputs in the core; FwPerkData 127 rows). Continue on
port-fw. Read DECISIONS "2026-12-07 FWB9" (the seam + its defaults) and "FWB11"; the export's talents.json / implants.json
(claude/four-wedge-proto-abf076 @ edcf467a7, via git show) for the port-id mapping (implant ids = I_ + port id).
Designer rulings: signature = the talent core, picked at level 2, names the fight's family (four-wedge DECISIONS
2026-12-07, "use your defaults"); every build viable; no forced health loss; uniques stay unoffered (NEEDS_LINE).
Items:
1. FwStreetAdapter builds opt{perks, holster, en_bonus} from the operative: every owned talent node and implant whose
   FwPerkData state is FIGHT -> perks; INPUT rows -> CROSS-TRAINED into the deck, DEEP WELL -> en_bonus; holster per
   section G. Everything else (SEAM, NEEDS_LINE, NOT_BUILT, WAIT / DROP) stays in the record's `unhooked` list, by reason.
2. Family from the signature: an operative with a signature fights in that signature's family with its starter deck +
   signature card; one without (before level 2) keeps the FWB9 class default (logged as the fallback). Map campaign
   talent / signature ids to export ids by a generated table (import step), not typed by hand; an unmatched id = import
   error.
3. s.cred at the fight's end goes into the run's credits through the existing finish_fight path (HEADHUNTER, TILL), not
   double-counted with the Takeover-side credit rules (say which applies).
4. Tests: adapter unit tests (FIGHT / INPUT / unhooked split; signature -> family; fallback; cred); a street-run flow
   test with the switch ON and an operative holding at least one major, one minor, one implant and a signature, whose
   fight digest shows the perks held; switch OFF unchanged; save / load mid-fight with perks.
5. DECISIONS "2026-12-07 FWB12", incl. the Takeover-side items still unhooked in four-wedge (B5 leftovers: bench assists,
   GHOST PROTOCOL, Heat integrity bonuses, SY35 banked energy, dev:win / dev:lose) and whether each now has a perk.
Owns: scripts/core/fw_street_adapter.gd, street_session seam (only), import_fw mapping step, tests. Not: four_wedge rules,
Takeover internals.
Done when: `check.py pre --base f2bea6437` green; `python tools/run_tests.py --select test_fwb` 0 failing; the street
golden / campaign / takeover tests with the switch OFF still pass.
Stop when: 2 h or 130k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
