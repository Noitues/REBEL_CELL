# Panels: reports to the orchestrator, newest first

## 2026-12-31, finished: `claude/helper-panels` at b261c9100
Precommit against 77b3c6603: parse and content checks clean, 46 selected tests, 0 failing. No full run.

- **Stencil sheet, for your review:** `docs/storyboards/port_panels/doctrine_stencils.jpg`, all twelve large and at 40 px. Five new, LEAK as the drop alone. Not wired.
- **Look file for step 1:** `content/config/hq_table_look.tres` (`HqTableLook`). Nothing in the game reads it yet; the still is drawn from it.
- **Still redrawn:** the desk's light is down to a half, the four titles are read first.
- **PAUSE:** the two restart rows are agreed with doors and noted in `PORT_PANELS.md`.

**Waiting for:** fight's merge (`claude/helper-fight` was at 3f2e72808 when I looked).

**Question:** twelve doctrines, six paint colours in the still, so each comes twice. My pick: keep six, the stencil tells them apart.

## 2026-12-31, finished: `claude/helper-panels` at 77efd2130
Documents and one picture since ef782022c; no game code changed, no tests run.

- **`docs/storyboards/HQ_TABLE.md`**: the plan for the designer's table of notebooks, with a still from the engine (`port_panels/hq_table_still.jpg`), drawn with the port's own kit. Five steps, no new rule, no new move.
- **`docs/CURRENT.md`**: row "HQ screen": chosen, to be built right after the join.
- C stays CREW; the raid's switch gets a free key in slice 2.

**Waiting for:** fight's merge, and doors' note on the two rows in the pause panel. Hub dc1cd70e not merged yet: nothing of mine needs it before the join.

**Questions**
1. Weapon order, weapon slots and the weapons screen had no place on the designer's table. My pick: a spread of WAR CHEST, on post-its.
2. The port's `/root` shows health in 20 wedges, the painted wheel has 8. My pick: the wheel shows the doctrines, health is the strip HQ 20/20 plus cracks in the paint.
3. Twelve doctrines, seven stencils in the kit: may five be drawn in the same manner?

## 2026-12-31, finished: `claude/helper-panels` at ef782022c
Documents and pictures only since d8352cb03; no game code changed. Finished to join.

**Done**
- `docs/storyboards/PORT_PANELS.md`: the port's pages against ours, mount, facts by mode, a picture of each page, your rulings.
- `docs/CURRENT.md`: the `/root` row, from the art-pass log.
- Told fight and answer: the HQ screen is mine after slice 2, with the hooks for `/root` and the talent wheel page.

**Waiting for:** fight's merge. Slice 2 starts on it, then the HQ screen.

**Questions**
1. The designer chose HQ as a table of notebooks (1 Dec, art-pass `docs/DECISIONS.md`: ROSTER, ARCHIVE, `/root`, WAR CHEST on a tagged desk). The port has the neon HQ. My pick: keep the neon one through the join, build the table afterwards. There are briefs (DV10 to DV14) on GitHub, no mock-ups.
2. Pictures of the painted `/root` (DV8) with DOCTRINE in its hub are not on GitHub. Can they be pushed?
3. Key C is CREW for us and HOLO / CITY in the port's raid. My pick: C stays CREW, the raid's switch gets another key.

**Tests:** last wide run on 191d1376d: 3537 tests, 1 failing (`test_playtest_tools`, needs Windows), 70 pending. One shard ends with exit 1 from a leak: `raid_board_blast.gd:17` makes `RaidBoardTrails` before it has a parent. Not my file.
On d8352cb03 only `test_all_transitions` was run (4 of 4).
