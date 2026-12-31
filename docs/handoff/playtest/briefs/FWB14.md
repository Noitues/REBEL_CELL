# FWB14: designer answers G2 / G3 / G4 / G8 in the four-wedge campaign (signature at draft, integrity 15, holster pick, uniques offered)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md (screens.md for item 3's picker)
Base: port-campaign-b @ 0a3840e68 (port-fw merged at 0013d5553). Work on a NEW branch port-b/fwb14 in a NEW worktree
D:/rc_tmp/fwb14/wt. Read DECISIONS "2026-12-08: Designer answers on the port's four-wedge items" (designer's words) and
"2026-12-07 FWB9" / "FWB12" / "FWB13" (the seam, the adapter, the defaults these answers replace).
Items:
1. G2 "No operative can be in this state. They are drafted with a signature randomly selected." Every recruit (starting
   crew and hires) gets a signature at draft, drawn from its class's signatures by a seeded RngService stream (deterministic,
   tie-break by id). Level 2 no longer picks it. The adapter's class fallback becomes unreachable: remove it and its
   `fallback` record field; old saves with no signature get one on load by the same seeded rule (say so in DECISIONS).
   Applies with the switch either way (the signature is campaign state); Takeover's own use of the signature unchanged.
2. G3 "Start with 15 and keep tuning". Integrity scale = a lever in fw_seam_config (integrity_scale, 15): in =
   ceil(hp x scale / max), out = floor(left x max / scale). Check the four-wedge engine takes the player's integrity from
   the input (not a hard 5); if the engine caps it, stop that item and report where.
3. G4 "You pick the card to always be in starting hand." SECOND HOLSTER: the player picks one card of the operative's
   four-wedge deck; it stays picked until changed (campaign state, saved). Default place: a pick prompt when the talent is
   taken, changeable on the operative's talents / loadout panel (reuse scripts/ui/kit and the existing card sticker;
   no new art). Until picked, the signature card. The adapter passes the picked card as holster.
4. G8 "A": the 14 uniques (rarity Q) join the campaign reward offers where the old campaign offered uniques (find the
   existing unique offer path; reuse it), at its odds; taking one adds its card, plus GLITCH when adds_card is set
   (FWB13's adapter rule). GLITCH is never offered.
5. Tests per item (seeded draft signature, old-save migration, integrity round trip at 15 incl. 1 hp and full hp, holster
   pick saved + passed, unique offered + taken + GLITCH); switch-OFF tests unchanged except where G2 changes a recorded
   crew (say which goldens moved and why).
6. DECISIONS "2026-12-08 FWB14".
Owns: the recruit / draft code, fw_street_adapter.gd, fw_seam_config, the reward offer path for uniques, the holster
picker on the existing panel, tests. Not: four_wedge rules (scripts/core/four_wedge), generated content, Takeover internals.
Done when: `check.py pre --base 0a3840e68` green; `python tools/run_tests.py --select test_fwb` 0 failing; campaign /
street / takeover tests with the switch OFF pass (or moved goldens explained).
Stop when: 2.5 h or 140k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the branch head sha.
