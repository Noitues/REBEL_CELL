# Brief for a builder of one raid package

The boards are approved: you start at stage 2 of `HELPER.md` (build), and end with films. Your package is a row of `docs/storyboards/raid/BUILD_PLAN.md`; its boards are `docs/storyboards/raid/<board>.md` + `.jpg`. `raid/COHESION.md` wins over a board. Read `docs/CURRENT.md` first.

## How a sequence is added (package 0 is in the hub)
1. Its cue list goes in your own `content/config/raid_shots/<clock|hand|walls|hold|voice|above|blast>.tres` (packages 1 to 7 in that order), under the combo's name or the trap's kind. `X` first time, `X_LATER` later, `X_AGAIN` on the map (else the shared `AGAIN`). No name in two files.
2. A cue: `{on: fact, after: s, do: ...}`. Facts: called, there, sprung, contact, last, settled, turned, landed, read, walked. Do: look, spring, name, hush, leave, out, part. `out` exactly once; `name` at most once and only on settled, last, turned, landed or walked. Look: event, held, trap, both, all, place, cause, joined with `+`.
3. Your numbers are in the same file: `look.number(&"KEY")`.
4. Things that move: `class X extends RaidBoardPart`, `view.join(X.new())` before `open`; `do: "part"` reaches `cue(q)`; `facts()` says when "settled" really is. Time only in `advance(delta)`. City nodes through `stage.add_to_city`, materials through `stage.add_material`.
5. What spreads along streets: `RaidBoardFront.new(model, corner, course)`.
6. Tests in your own `tests/unit/test_raid_<name>.gd` (exists, empty).
7. Film: `tools/raid_board_lab/raid_shot_film.tscn -- --raid= --from= --to= --mode=first|later|again|map [--parts=X]`.

## Files
Touch only the files of your row. `raid_board_view.gd`, `raid_board_marks.gd`, `raid_board_event.gd`, `raid_board_props.gd` and `shared.tres` belong to the joiner: need a hook there? Ask for it by name. Two builders outside the packages are at work: the units' acting (`raid_board_figures.gd`, acts) and the effects with their light (`raid_board_effects*`, their shaders). Begin with facts, marks and movement; take their pieces in when the orchestrator says they are joined.

## Bar
A film is judged beside `docs/storyboards/plates/street_*` and `raid/flashover.jpg`. Units stand and drive ON the street. Lit windows, neon, wet street; no flat blocks, no cartoon. Units are never destroyed except by the container, WIPEOUT, BACKFIRE and BUSY HANDS. No sound for trap hits. No forecast or result as text. Stickers: no outline. Design for Solace.
The raid's city is the real night city (designer, 30 December; CURRENT.md): package builders do not change its drawing.

## Hand-back, per board
Commit, what plays in which mode with its measured seconds, films, checks: parse check clean on the merged tree, your test script's own line with its number of tests, and the wide run's ERROR lines as well as its FAIL lines (a script that cannot be parsed shows only as ERROR "did not run").
