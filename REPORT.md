# The first night and practice are in the joined game

Branch `claude/helper-firstnight` at 768a3d86e. It holds doors b3d3fdf4c and the hub's batch 25 (561ea7fa9).

- `films/start/first_start.mp4`: **from the title to the first run** (34 s), nobody has played before
- `films/start/later_start.mp4`: the same when another campaign is saved: the short night
- `films/start/practice.mp4`: Practice, won, and home again. `practice_left.mp4`: left in the middle
- `films/start/four.jpg`: US and THEIRS, the morning, our room, the guided fight in it

`first_start` and `practice_left` show the branch with batch 25. `later_start` and `practice` were filmed just before that merge.

## What happens
1. START: the power goes out, US, THEIRS, up to the city. Then the game's own page, who goes first. Then the morning on the map: the ways out, START HERE, END THERE. The page's own buttons come when it is over. A press ends it at once.
2. Long for whoever has no other campaign saved, short for everybody else. After an ended campaign START keeps the way up it had.
3. Practice is a line in MORE (key P), because SIMULATE is off the title. It is the guided fight of the rules, in our room; the fight's ring lies exactly on the ring on the wall. There is no campaign behind it, so nothing can be saved.
4. Both are switched on (`first_night_look.tres`, `practice_look.tres`).

## Seen in the films, not mended
- The first run's guided fight stands on a black ground, with a hard cut from the street. That is the fight before the run's first room, not from here. Practice shows how it looks in a room.
- END THERE's ring covers the S of SOLACE HQ.
- The tag PRACTICE is small and close to the wheel.
- When the game is left, our house goes dark with the city, but its wall stays a little paler than the houses round it.

## Checks
- Parse, schema smoke, content validation: pass.
- Selected against the hub, at 46f3443b4: 165 scripts, 1169 tests, **2 failing**, and the run is reported FAILED. With the sort test, run on its own afterwards, three fail:
  - `test_import_b` (fails alone too): doors 29f377e12 makes the importer write `levels_won` and `level_max`; the shipped file and the schema do not have them.
  - `test_no_bare_id_sort`: `scripts/ui/hq_edge/end_campaign.gd:79`, from doors' branch. **You asked for this one to stay green; it is not, until doors mends it.**
  - `test_ptt2_wheel2_view`: only after other scripts, passes alone. A deferred lambda whose owner is gone; which one is not found.
  - Also reported: SETTINGS LEAK `test_hq_table`: by_mouse. Not looked into.
- `test_visual_lint_static` passes.
- New: `test_b_first_start` (4 tests). `test_first_night`: its case "switched off" is now "no campaign waits", because the switch is on.
- After that run only the filming lab was changed.
- Flash limit, share of the worst window, limit 25 %: light 7.9 % (first), 7.8 % (later), 15.6 % (practice); red at most 0.2 %.

## For joining
- doors has the hook commit aa8326802 for review (`b_title_view.gd`, `run_bridge.gd`, `b_city_page.gd`, and `title_city.gd`, which was not in our agreement). No answer yet.
- Batch 25 and doors conflict in `b_city_page.gd`, `b_title_view.gd`, `test_b_city_page.gd` and `test_raid_above.gd`; resolved in 46f3443b4.
- docs/CURRENT.md: the rows "First night of a campaign" and "Practice" are changed.
- `PracticeFlight.LESSONS` is no longer used in the game.

## For the designer (in DECISIONS)
- Whoever has practised meets the same guided fight again in the first run. Default: it stays, it has SKIP GUIDE.
- The words US, THEIRS, START HERE, END THERE and PRACTICE are proposals.
