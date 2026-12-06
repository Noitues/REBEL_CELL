# LOCK1 — four-wedge cards: last fixes, then lock (rules doc + final sheets)

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 at e1f1858b7 (FW19). Round tag: lock1. Generators: tools/art_pipeline/fourwedge/
(build_fw19.py, fw17_lib.js with the FW18 / FW19 blocks at the end). Rulings: art-pass DECISIONS, every entry from
"2026-12-04 FW1 review" to "2026-12-06 FW19 review", plus docs/handoff/art_fw1/FW13_DESIGNER_REVIEW.md,
FW14_DESIGNER_REVIEW.md, FW15_DESIGNER_REVIEW.md (all in D:/rc_art/art-pass; read DECISIONS by grep + sed ranges, never
whole). Card text v15 (READ-ONLY): D:/Godot/rebel_cell/.claude/worktrees/four-wedge-proto-abf076/docs/handoff/fourwedge/
CARD_FACE_TEXT.md. Owns: tools/art_pipeline/fourwedge/*, FW1_NOTES.md, D:/rc_tmp/critic/lock1/, and the new file
D:/rc_art/art-pass/docs/handoff/art_fw1/CARD_LOCK.md (you may write this one file in the art-pass repo; commit it there
with `QUICK=1 git commit -q -F <msgfile> -- docs/handoff/art_fw1/CARD_LOCK.md`, message ending with
"Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>").
Not: game code, scenes, rules, anything in D:/Godot/rebel_cell. No test suite, no godot.

Items:
1. CASCADE (38): move the dominoes picture down so the title touches it, and overlay the "1" on the picture roughly over
   the middle falling domino (designer: "overlay the number on the dominoes picture roughly over the middle falling
   domino. Which means move the dominoes picture down").
2. RANGE (25) and PAYLOAD (43): close the gap so picture and title touch (rule: picture and title are one sticker).
3. CARD_LOCK.md: the approved card system as rules, one line each, grouped: card families (clover, unique, change-wedge,
   power, NOW), the eight-position layout and which families use which slots, the NE mark family (NOW, current turn, next
   turn, player, enemy, delayed, exhaust SW, debuff), cost (navy grease pen, NW), numbers (stencil + spray, unsigned; "+"
   only as +sword / +spike per hit; DEADLINE's +1 exception), titles (sticker-bomb tag, slanted, sizes), fills (fine
   halftone), sticker border (5 px), colours (ATTACK crimson #ff2a5f, DEFEND cyan, HEAL mint, STATUS purple, power orange;
   red not reserved), the pictogram key (every approved icon, its meaning), icons per card (a table of all 65), and the
   generator paths + how to rebuild. Cite the DECISIONS entry for each rule. End with "Open" (anything not ruled).
4. Final sheets: all 65 cards at 2x, clean (no CHANGED tags, no review captions, just the card name under each), grouped by
   family; plus the pictogram key sheet and the starter hand. Phone-width readable (split as needed).

## Done when
D:/rc_tmp/critic/lock1/: lock1_changes.png (FW19 | LOCK1 for 38, 25, 43), lock1_cards_1..N.png, lock1_pictos.png,
lock1_hand.png; CARD_LOCK.md committed in art-pass; generators committed on art/fw1 (`QUICK=1 git commit`). View every
render before handing back. Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
2.5 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 12 lines: paths, commit shas, the "Open" list.
