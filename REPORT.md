# Reports of group "answer", newest first

## 31 Dec: the city's answer on the port's campaign (0fa1dc182, claude/helper-answer)

The page: `docs/handoff/raid_reintegration/PORT_ANSWER.md`. The adapter `CityAnswer` and its test: `docs/handoff/answer_port/`. In a tree of f5b1b990b 18 of 18 tests pass (11 mine, 7 city's);
five faults put in on purpose were each caught. Only facts are tested, nothing was seen on a screen. Nothing in the running game changed: **74b4aa8c7 stays the hash to join**.

**Questions to the orchestrator** (I go on without them)
1. **Who gives a level?** In the port levels come only from its own raid. If J2.12's raid replaces it, nobody levels up any more. My proposal: J2.12's rule, one level per won run, with the port's own offer.
2. **May a talent be picked on the map?** The port takes it only in the raid and on its aftermath page; `/root` it takes on the map. My proposal: on the map and the briefing too.
3. **Who mounts the port's HQ screen,** where `/root` is picked? It is a place of the city map, so in no slice of the plan. Panels would take it if you give it to them; I need from it where `/root` stands, and picked / closed.

**Found**
- The boss's five bars do have a meaning in the port: five abilities, each off while its tier 3 site is ours. City's README says otherwise; told them.
- Tier 2 opens with the first win there, their HQ with the third tier 3 site.

**Who owns what** (panels agrees; city and fight have not answered yet): the talent wheel and `/root` are the port's pages, my part is the way there and back. City asks "stay or move in". Fight calls `CityAnswer` from `BStage`.

**Waits for:** the joined tree. Then: no padlock while the question is open, the abilities' names and signs on the Core, chevrons on photos in the hand, the way to the port's pages, films.

## 74b4aa8c7 (claude/helper-answer): films of the merged state

City 9ed791d2 with the hub 17138b42. All films below are made on this hash, without a script error. I looked at stills of the G1 (one level, two people) and G3 films; the others were only checked for errors and length.

| Film (`films/`) | What |
|---|---|
| `G1_level.mp4` | a level is given; the notes not taken slide off, the lowest first |
| `G1_two_people.mp4` | two people wait, done in one go |
| `G1_closed_without_choosing.mp4` | the page is closed, the level waits |
| `G3_tier_2.mp4` | a new tier opens |
| `G3_their_hq.mp4` | their HQ opens: the powers from the foot up, then the gate |
| `G3_press.mp4` | the same, a press ends it: straight to the live map |
| `E1_E2_won / lost / raid / all / new_lamps.mp4`, `E2_press_*.mp4`, `G2_*.mp4` | made again on the merged state |

The two `*_before_and_now.mp4` are old and no longer count.

**Labs:** answer_lab, level_lab, root_lab run on this hash. round_lab runs too: `--edge=run`, `lost`, `raid`, each without a script error, stills looked at.

**Tests:** 321 selected against helper-city, 0 failing; the run ended red for the left over MeshInstance3D only (yours, batch 12). The full suite was not run.

**Questions:** none.
