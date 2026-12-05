# FW4 — four-wedge round 4: card badge layout options, a home for powers (concept round)

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 at f0aa13f54 (FW3). Round tag: fw4. Generators: tools/art_pipeline/fourwedge/
(build_fw3.py). FW3 sheets: D:/rc_tmp/critic/fw3/. Rulings: art-pass DECISIONS "2026-12-04 FW3 review" (designer's words
+ target) and the FW2 / FW3 entries above it. Four-wedge rules (READ-ONLY): D:/Godot/rebel_cell/.claude/worktrees/
four-wedge-proto-abf076/docs/design/v2/FOUR_WEDGE_RULES_FREEZE.md and FOUR_WEDGE_SIGNATURES.md.
Owns: tools/art_pipeline/fourwedge/*, FW1_NOTES.md (add an FW4 section), renders in D:/rc_tmp/critic/fw4/.
Not: game code, scenes, content, rules, anything in D:/Godot/rebel_cell. Wedges and wheel: no change this round.

Items:
1. Card badge layouts, many options side by side, minimalist (fewer elements, less chrome, still the slap-sticker look).
   Same four cards in every option (AMP, VIRUS, DRAIN, SPIKE), plus a 1x hand strip per option. At least:
   a. corners: ATTACK NW, DEFEND NE, HEAL SE, STATUS SW (cost / name placed to suit);
   b. five-point star sticker: cost on the top point, the four categories on the other four points;
   c. two or three of your own (e.g. a four-lobed / clover die-cut, badges as notches or bites in the edge, a ring of four
      pips round the name). Name, cost, words and the sticker shape may all change.
   Rules for every option: the same category always in the same place; a category the card does not touch shows NO badge
   (nothing in that spot); badges stay inside the sticker footprint (nothing sticks out past the die-cut). Values read at
   1x; replace cryptic values ("+R", ">>", "ALL") with a glyph + number or a one-word value.
2. Powers: MOMENTUM is a POWER: "FOLLOW-UP gives two more actions instead of one" (FOLLOW-UP: one more action per wedge
   it breaks). Show a home for played powers that is NOT on the wedges (e.g. powers slapped onto the edge of the hand's
   notebook page, or a strip by the hub; pick one, show it with two powers). And show the rule: a power that changes a
   card updates that card's face in the hand (FOLLOW-UP before / after MOMENTUM, no extra symbol); a power that adds an
   effect just plays it (nothing drawn).
3. Corp: unchanged (no pen marks, fully clean).

## Done when
Sheets in D:/rc_tmp/critic/fw4/: fw4_layouts.png (options labelled A, B, C..., each with the four cards at 2x and a 1x
hand strip), fw4_powers.png (power home + FOLLOW-UP before / after). FW1_NOTES "FW4" with <= 5 questions and your pick.
`QUICK=1 git commit` on art/fw1. Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
90 min, or 30 min without progress, or a design answer you cannot take from the files -> HANDOFF with the question.
Report: RESULT block <= 15 lines: sheet paths, options, your pick, questions.
