# FW5 — four-wedge round 5: clover card variations (concept round)

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 at ab86c1e2a (FW4). Round tag: fw5. Generators: tools/art_pipeline/fourwedge/
(build_fw4.py). FW4 sheets: D:/rc_tmp/critic/fw4/fw4_layouts.png (option C clover, option D numbers) and fw4_powers.png.
Rulings: art-pass DECISIONS "2026-12-04 FW4 review" and the FW2-FW3 entries above it. In-game slap-sticker reference:
D:/rc_tmp/port_b/js1/netrun_boss/f00000014.png (hand at the bottom).
Owns: tools/art_pipeline/fourwedge/*, FW1_NOTES.md (add an FW5 section), renders in D:/rc_tmp/critic/fw5/.
Not: game code, scenes, content, rules, anything in D:/Godot/rebel_cell (read-only). Wheel and wedges unchanged.

Chosen: C clover with D numbers. Four lobes, fixed places (ATTACK NW, DEFEND NE, HEAL SE, STATUS SW unless a variation
needs otherwise; keep it the same across all variations so they compare), a lobe is coloured only when the card touches
that category and shows ONE big number or short word (no glyph plates); an untouched lobe stays plain (no badge). Name +
kind tag + cost in the centre. No icon above, no rarity dots, no slot number. Nothing protrudes past the die-cut.

Items:
1. At least 8 clover variations, labelled, each with the same four cards (AMP, VIRUS, DRAIN, SPIKE) at 2x and a 1x hand
   strip. Ideas to cover (and your own): a different shape per leaf (e.g. ATTACK a spike / arrowhead leaf, DEFEND a
   shield or square leaf, HEAL a round / cross leaf, STATUS a jagged or bug-wing leaf) so the category reads from the shape
   alone; the clover layered over a spiky burst circle (bring back the slap-sticker burst); leaves as torn-paper / sticker
   layers stacked on the burst; leaves as die-cut tabs; a punk / grease-pen outline variant; a two-tone print variant.
   Keep the slap-sticker punk feel and the minimalist rule.
2. Non-category effects (e.g. FOLLOW-UP: "one more action per wedge it breaks") are not lobe values: show one way to put
   them on the centre (a short word or mark), on one card, per variation family or once on the sheet.
3. Card values: use the FW4 guesses for now; if a file of real values arrives from the four-wedge session I will send its
   path, then use it.

## Done when
D:/rc_tmp/critic/fw5/fw5_clovers.png (variations labelled 1..N, 2x + 1x strip each) readable when shrunk to fit a phone
screen width (split into fw5_clovers_a.png / _b.png if needed). FW1_NOTES "FW5": one line per variation, your top 3,
<= 5 questions. `QUICK=1 git commit` on art/fw1. Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
90 min, or 30 min without progress -> HANDOFF. Report: RESULT block <= 15 lines: sheet paths, variations, top 3, questions.
