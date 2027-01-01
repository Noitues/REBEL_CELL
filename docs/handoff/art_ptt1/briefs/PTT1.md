# PTT1 — operative talent view: two options as a picture sheet (art-pass, 2026-11-29)

Source: designer review 2026-11-28, item 2.7 (build DECISIONS ~line 17115), verbatim:
"Talent tree look "not great": iterate designs: (a) netrun-in-spirit: boxes joined by lines; choosing one grays the others in its
column and anything no longer reachable; (b) a wheel of wedges the player puts talent stickers into; designer: "I think I like the
talent sticker wheel idea most, as it could give us talent combination ideas for talents would combine together if they stack on
eachother ring on ring.""
Base: 865f17499 (port-campaign-b). Branch art/ptt1, worktree D:/rc_art/ptt1. Rules: docs/process/agent_rules/common.md.
STANDING (designer): "don't add things that weren't approved" / "Stop inventing new things". Existing pieces only (sticker kits:
HqStickerKit, talent stickers / talent_circuit, ImplantChipDress tag strips, NotebookBook spread, grease-pen lines, Palette).
Anything that needs a new piece: list under NEEDS, do not make it.

## The sheet (sketch for the designer to pick; no game wiring; build wires the pick as PTT2)
Both options on the ROSTER operative spread at the current (PHB3) page size, the same operative and the same real talents
(read from content, read-only), right page = the talent view.
(a) Boxes and lines, netrun-in-spirit: talent boxes in columns (tiers) joined by grease-pen lines; picking one greys the others
    in its column and every box no longer reachable.
(b) Talent sticker wheel: a wheel of wedges (same wedge-sticker language as the HQ /root doctrine wedges), talent stickers
    placed into wedges; rings outward; a sticker stacked on the ring above an adjacent/same wedge combines with it.
Each option: 3 frames: empty / mid-campaign with some picks / one combo shown. Show the BENCH tag (PCW1) on one talent in both.
Combos in (b): use an existing talent pair; if no combo rule exists in content, show it as a labelled hypothetical and list
"combo rules" under NEEDS (no new content files).

## Owns / Not
Owns: tools/b_capture/ptt1_sketch.gd (+ helpers under tools/b_capture/ptt1/). Not: any game code, content, data.
## Done when
- D:/rc_tmp/critic/ptt1/ptt1_sheet.png: 2 rows (a, b) x 3 frames, labelled in plain words; single frames beside it.
- The tool parses (QUICK `python tools/dev/check.py pre --base 865f17499` green). Committed on art/ptt1.
## Stop when
2 h, or 150k context, or 40 min without progress -> HANDOFF.
Report: RESULT block <= 12 lines: sheet path, sha, pieces used, NEEDS.
