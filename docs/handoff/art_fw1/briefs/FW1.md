# FW1 — four-wedge cards, wheel and status stickers in the art's sticker style (concept round)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 (from godot_look 3f3b19db0). Round tag: fw1.
Request: ART-FW1 from the four-wedge prototype session, at the designer's ask (2026-12-04): "Can you engage the art-pass
session to mock up some version of our cards in the art's sticker style? As well as your wheel mock up in the art's style."
**The request brief is the spec — read it first, all of it:**
D:/Godot/rebel_cell/.claude/worktrees/four-wedge-proto-abf076/docs/handoff/fourwedge/briefs/ART_FW1_cards_wheel.md
It lists the files to read in that worktree (layout mock tools/proto_web/four_wedge_forecast.html, rules freeze,
signatures, the DECISIONS entry) and the three items: 1 card sheet (six faces, three states, 2-3 style variants),
2 wheel at 1920x1080 with and without the pen layer (mock | yours), 3 status stickers.
READ-ONLY there: never write, build or run anything inside D:/Godot/rebel_cell. To view the HTML mock, copy it (and
anything it loads) into D:/rc_tmp/critic/fw1/mock/ and screenshot it from there (headless Chrome/Edge `--screenshot`, or
any browser tool you have).

Owns: tools/art_pipeline/fourwedge/* (generator scripts), docs/handoff/art_fw1/FW1_NOTES.md, renders in D:/rc_tmp/critic/fw1/.
Not: game code, scenes, content, rules, anything in D:/Godot/rebel_cell.

Art language (standing rules): mixed-media zine. Stickers = static things, buttons, card faces, statuses (die-cut, white
border, slight drop shadow, matte print; stickers never go holo). Grease pen = paths, marks, the forecast (waxy, uneven
stroke, slight wobble). Yours amber, corp cyan; red reserved (do not use). No people, hands, eyes or faces. No walls of
text: icons carry meaning, words short. US English. Reuse the art's existing sticker / pen treatment: look at
D:/rc_tmp/critic/nw5/nw5_board.png, D:/rc_tmp/critic/rw2/rw2_sheet.png, docs/concepts/combat_redesign/ and
tools/art_concepts/ for the current card and sticker look; keep consistent with them.
Open problem to solve, not hide: on a loaded turn the reach lines crowd the hub (mock frame 2). Show your answer.

Port rule (designer, standing): a concept made outside Godot ships with its generator plus a short recipe saying which
Godot pieces (StyleBox / shader / texture / Line2D etc.) would rebuild each element. Put the recipe in FW1_NOTES.md.

## Done when
Sheets in D:/rc_tmp/critic/fw1/: fw1_cards.png, fw1_wheel.png (mock | pen on | pen off, labelled), fw1_status.png, each
readable at 1x. FW1_NOTES.md: what changed against the mock's information and why, the port recipe, open questions
(<= 5, with your default). Generators committed: `QUICK=1 git commit` on art/fw1 (no Godot check needed; nothing in
scripts/ changes). Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
2 h, or 40 min without progress, or a design answer you cannot take from the files -> HANDOFF with the question.
Report: RESULT block <= 15 lines: sheet paths, changes vs the mock, questions.
