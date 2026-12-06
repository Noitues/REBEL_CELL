# WV1 — four-wedge wheel mockups: wedge identity, statuses, target forecast, DV8 splat look (concept round)

OPUS-BECAUSE: an unattended overnight concept for a new screen judged on taste (identity, readability, splat-paint look);
the designer rejected flat Sonnet rounds earlier in this series and the Opus rounds carried the look.

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/wv1).
Base: worktree D:/rc_art/wv1, branch art/wv1 at e1f1858b7 (from the card work; reuse its icons, marks, spray stencil and
sticker code in tools/art_pipeline/fourwedge/, fw17_lib.js and earlier). Round tag: wv1.
Designer, verbatim (2026-12-06): "i want some wedge wheel mockups in the AM. I am looking for clear wedge identity, clear
statuses applied, clear target forecast, and strong visuals that match the splat painting approach we took with the
notebooks".
Read: the four-wedge rules D:/Godot/rebel_cell/.claude/worktrees/four-wedge-proto-abf076/docs/design/v2/
FOUR_WEDGE_RULES_FREEZE.md section 1 (READ-ONLY; never write there); the layout mock D:/rc_tmp/critic/fw1/mock/
mock_frame2.html (a loaded turn: 12 wedges, three needles, hub, forecast); earlier wheel rounds D:/rc_tmp/critic/fw2/,
fw3/ (fw3_wheel_1920_pen.png, fw3_wedges.png) and fw1/; the DV8 notebook splat look D:/rc_tmp/critic/dv8/dv8_sheet.png
(torn-paper wedges, multicolour watercolour spray, speckle, drips, black stencil icons). Approved card system: the art-pass
DECISIONS entries from "2026-12-04 FW1 review" on (grep, read ranges only) and the newest card sheets
D:/rc_tmp/critic/fw19/, fw17/ (context sheets).
Standing direction for the wheel (rulings FW1-FW3): ours = chaotic netrunner (DV8 paint stencil + grease pencil + slap
stickers); corp = clean, crisp, clinical plate and font; grease-pen forecast arcs through the hub (amber you gain, cyan
corp gains; solid = hits, dotted = helps); no composition-notebook marble ground (plain dark); stickers never go holo.
Owns: tools/art_pipeline/wheel/* (new), WV1_NOTES.md in docs/handoff/art_fw1/ of your worktree, D:/rc_tmp/critic/wv1/.
Not: card faces (locked tonight in another worktree; reuse, do not edit them), game code, rules, D:/Godot/rebel_cell.
No test suite, no godot.

Make (1920x1080 frames of the same loaded turn from mock frame 2, so they compare):
1. Three directions, A / B / C, each a full frame (wheel + hub + needles + hand row with the new cards + SEND IT):
   - identity: each wedge's type reads instantly (the card system's category icons and colours: sword ATTACK crimson,
     shield DEFEND cyan, patch-plus HEAL mint, virus orb STATUS purple); ours vs corp reads instantly (splat paint vs
     clinical plate); wedge value as a stencil number.
   - statuses: VIRUS (biohazard), JAM (mute), MARK (crosshair), block, etc. shown ON the wedge, with counts, readable at
     1x; harmful vs helpful distinguishable.
   - forecast: what SEND IT will do, readable, in grease pen (target lines / arcs, damage numbers, TAKE / LOSE), not
     crowding the hub.
   - look: DV8 splat painting on our wedges (multicolour spray, splatter, drips, torn paper edge, stencil icon), each
     direction pushing it differently (e.g. A paint-heavy, B paint + clean info layer, C stencil-forward).
2. For each direction: the same frame with the forecast OFF, and a 2x crop of 3 wedges with statuses.
3. One comparison sheet (A | B | C) and your pick with reasons in WV1_NOTES.md (<= 5 questions with defaults).

## Done when
D:/rc_tmp/critic/wv1/: wv1_A.png, wv1_B.png, wv1_C.png (1920x1080, forecast on), wv1_A_off.png etc., wv1_crops.png,
wv1_compare.png. View every render and iterate before handing back. `QUICK=1 git commit` on art/wv1. Never run python with
cwd D:/rc_tmp; python only via script files.

## Stop when
4 h, or 45 min without progress -> HANDOFF with the top 3 gaps and crops. No open-ended polishing loop: one pass of fixes
after you review your own sheets, then hand back. Report: RESULT block <= 15 lines: paths, pick, weak spots, questions.
