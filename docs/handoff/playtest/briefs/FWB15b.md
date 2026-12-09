# FWB15b: four-wedge view fixes from the art-pass review of the in-game capture + loot stickers

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ 132acfc9d (FWB15 kit + FWB16 loot merged). NEW branch port-b/fwb15b in NEW worktree D:/rc_tmp/fwb15b/wt.
Items:
1. Clover zine center (art-pass review, CARD_LOCK §1 "black zine-halftone centre behind all"): clover cards draw a plain
   white disc where the kit has the torn paper disc with the black halftone (DRAIN, JAM, VIRUS, MARK, PROBE, REFLECT,
   FOLLOW-UP, TARGET ALL, COUNTERMEASURE, RAMPAGE, WEAKENED, TOXIN, EXPOSED_V21; clearest on COUNTERMEASURE / RAMPAGE).
   Likely the `zine` role in tools/fw_lab/kit cards_layers.json is skipped or drawn under the die-cut. Compare
   tools/fw_lab/kit refs/cards/COUNTER.png with D:/rc_tmp/critic/fwb_review_counter.png. Fix in the card bake; check all
   clovers.
2. Mode wedge chip: frames 4 / 8 show the id "SIGMODE" on the wheel's top wedge. Designer G7 "Icon only": a corp wedge
   turned by a mode card shows its type icon only, no text, no id. Check all four modes (WALL, MEDIC, TURRET, SIGNAL).
3. Loot stickers (FWB16 finding): with the switch on, the reward screen draws loot stickers via gs.K.card(key), which is
   null for four-wedge ids, so the four-wedge loot page shows blank stickers. Draw four-wedge offers with the kit card face
   (the same face the fight hand uses), reusing the reward sticker (BRewardSticker) frame.
4. Re-capture with tools/fw_lab/fw_faces_capture and fw_campaign_capture (via tools/run_windowed.py, one window):
   D:/rc_tmp/captures/fwb_art2/faces.png, sheet.png (incl. a four-wedge loot reward frame and the mode wedge), crops of
   COUNTERMEASURE + RAMPAGE beside the kit refs.
5. DECISIONS "2026-12-08 FWB15b".
Owns: scripts/ui/fw, the four-wedge card bake, the reward screen's sticker source for four-wedge ids, capture tools.
Not: rules, generated content, art-pass clone, the kit files themselves.
Done when: `check.py pre --base 132acfc9d` green; `run_tests --select fwb` 0 failing; captures exist.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 12 lines, with paths.
