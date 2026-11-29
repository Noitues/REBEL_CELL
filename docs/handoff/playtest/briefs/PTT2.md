# PTT2: the talent sticker wheel (designer approved 2026-11-29: "Yes, build it")

Rules: docs/process/agent_rules/common.md, then rules.md (PTT2a) / screens.md (PTT2b)
Record: DECISIONS "2026-11-29 Designer answers: talent sticker wheel rules (PTT2)" (answers 1-7 + the approved proposal), "PCW1"
(BENCH talents), "PHB3" (ROSTER spread size). Art hand-off: docs/handoff/art_ptt1/PTT2_HANDOFF.md (geometry tools/b_capture/ptt1/
wheel_geom.gd, sketch tools/b_capture/ptt1_sketch.gd + ptt1/wheel_view.gd, HqStickerKit.doctrine_wedge die_col, tag + seam rules, NEEDS).
Today: levels only rise in raids (raid_round_resolver.gd ~1215, thresholds b_raid_config xp2..xp5), MAX_LV 5 (raid_plan.gd:14), an
offer = 3 talents (raid_rolls.gd roll_offer), BOperativeState.tal / offers, pick at raid_plan.gd:333-362 and b_campaign_raid.gd ~1806
(talent:OP@I), raid role chains (b_raid_rules role_tab "T", chain_order; raid_digest.gd / raid_acts.gd).
Standing: the corp never scales off the player build; deterministic; no magic numbers (config / content); add nothing beyond this.

## PTT2a (rules + content)
1. Tiers in BTalentData (minimal schema change + schema smoke + DECISIONS): SIGNATURE / MAJOR / MINOR, a tag (for enhancer matching).
2. Level 2 offer = 3 SIGNATURE talents (class-fitting) -> the wheel core. Levels 3 / 4 / 5 offer 3 sticker sheets; a sheet = 1 MAJOR + 2
   MINOR = one ring (level 3 inner, 4 middle, 5 outer). Paid training follows the same path. Max level stays 5.
3. Wheel state per operative: core + 3 rings x 3 segments (geometry from wheel_geom: each outer segment overlaps 2 inner). Placing a
   sheet = assigning its 3 stickers to the ring's segments (moves `tal:place:...` or similar, saved, preview = result); moving freely at
   HQ (6A). Old saves: existing talents land as MAJORs in order (inner ring first), core empty until... (decide: log as default).
4. Synergy: a MINOR boosts each talent it overlaps or borders that shares its tag (the boost in content); two overlapping talents whose
   raid roles form an existing chain fire that chain for this operative alone. Pure function `TalentWheel.synergies(op)` (seams) used by
   both rules and view.
5. Content: SIGNATURE talents (start from the 9 class talents; at least 3 per class), the existing pool sorted into MAJOR, MINOR
   enhancers (enough for 3 distinct sheets per offer); BENCH talents are MAJORs (PCW1 bench_talents unchanged). Log every number.
6. Bots / jump starts / goldens: bots pick and place deterministically; legacy goldens stay on proto_replay; campaign goldens re-pinned
   only with a logged reason.
DECISIONS entry "PTT2a". Tests: wheel placement, synergy function, offer shapes, save round-trip, preview = result.

## PTT2b (view + interaction), after PTT2a merges
1. The ROSTER operative right page draws the wheel from the art sketch (core sticker, ring outlines, die-cut wedge stickers with icons,
   BENCH tag, highlighter seams from TalentWheel.synergies). Implants off the operative page (5A).
2. Level-up: pick a signature / a sheet, then place the sheet's 3 stickers by drag (or click sticker, click segment); preview of seams
   before confirming. HQ: drag to move.
3. Right-click a sticker opens its ARCHIVE entry. No tooltips. Art NEEDS (icons, round core sticker, pen-polygon helper): use the
   sketch's stand-ins, list what is still a stand-in.
DECISIONS entry "PTT2b". Sheet D:/rc_tmp/port_b/ptt2/ptt2_sheet.png (empty, signature picked, sheet being placed with seam preview,
full wheel with 2 synergies, HQ move).
