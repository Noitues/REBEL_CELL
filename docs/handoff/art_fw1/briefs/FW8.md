# FW8 — four-wedge round 8: D-pad emblem stickers with paint, drips and stencil type (concept round)

OPUS-BECAUSE: continues FW7 (Opus), which the designer accepted as the direction after rejecting two Sonnet rounds as
flat; this round blends the emblem rendering with paint / drip / stencil, which is again a taste-and-rendering problem.

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 at cd143ccc2 (FW7). Round tag: fw8. Generators: tools/art_pipeline/fourwedge/
(build_fw7.py, fw7_lib.js, fw7_pages.js, fw7_sheets.js). FW7 sheets: D:/rc_tmp/critic/fw7/ (fw7_comp_1.png = the pick).
Paint reference: D:/rc_tmp/critic/dv8/dv8_sheet.png (DV8 spray, splatter, drips, stencil bridges). Card text (READ-ONLY):
D:/Godot/rebel_cell/.claude/worktrees/four-wedge-proto-abf076/docs/handoff/fourwedge/CARD_FACE_TEXT.md.
Rulings: art-pass DECISIONS "2026-12-04 FW7 review" (designer's words + target), the red ruling and FW entries above.
Owns: tools/art_pipeline/fourwedge/*, FW1_NOTES.md (add an FW8 section), renders in D:/rc_tmp/critic/fw8/.
Not: game code, scenes, content, rules, anything in D:/Godot/rebel_cell.

Items:
1. D-pad with the sword pointing UP: ATTACK top, HEAL right, DEFEND bottom, STATUS left. Sword words shortened and set
   along the upright blade (reading bottom-to-top or stacked); every arm the same reach from the hub (fix FW7's long
   ATTACK arm). No BUFF / SIGNATURE tag under the name. Cards: AMP, VIRUS, DRAIN, FOLLOW-UP.
2. The sticker concept: keep the emblem shapes, bevel / rim / glow and the solid category colours, and pull the paint
   in: spray-paint grain and overspray on the faces, paint splats and spatter dots, drips running off the lower edges,
   a slightly rough die-cut, the colour still solid enough that the category reads instantly. All lettering and numbers
   in STENCIL type (stencil bridges, sprayed through: soft edge, a little overspray). Show 3 levels side by side on the
   same card (light / medium / heavy paint) and then commit to one for the rest.
3. RANGE: three wedges edge to edge like a slice of the wheel (a fan sharing edges, each slightly smaller left to right),
   meaning "we reach further"; REACH and +1 printed ON the wedge symbol; no separate plate or word strip.
4. OVERCLOCK: a wide circular-arrow symbol, ouroboros-like (an arrow loop swallowing its own tail), "ACTS AGAIN" or just
   the loop + cost; two or three versions.
5. SPIKE (S3 spiked star, "2 DMG") and FOLLOW-UP x2 / x3 in the new paint + stencil treatment.
6. Starter hand at 1x (AMP x3, RANGE x3, OVERCLOCK, SPIKE x2, one signature) on the dark ground in the chosen level.

## Done when
D:/rc_tmp/critic/fw8/: fw8_dpad.png (FW7 | FW8 sword-up, then the 3 paint levels), fw8_cards.png (four cards 2x + 1x),
fw8_unique.png (RANGE, OVERCLOCK, SPIKE, FOLLOW-UP), fw8_hand.png; phone-width readable (split if needed). View every
render and iterate before handing back. FW1_NOTES "FW8": chosen level, <= 5 questions.
`QUICK=1 git commit` on art/fw1. Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
2 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 15 lines: sheet paths, chosen level, weak spots, questions.
