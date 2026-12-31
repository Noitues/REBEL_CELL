# Report: fight (newest first)

## 31 Dec, 03:50: slice 1 and the hub's batches 12 to 18 are on `claude/helper-fight` (6cd214a44)

**Slice 1: a run plays in the World without a cut.** Street, way into the room, fight, VICTORY, the port's notebook, the next choice. Film: `films/slice1_run.mp4` (32 s, two fights). Stills: `films/slice1_stills.jpg` (street, fight won, notebook, event, shop, next choice).
- A run that is taken up again starts in its room, door shut.
- Esc opens the port's menu everywhere in a run. With a card in the hand it only lets go of the card. There is no undo in the fight, so Z does nothing.
- Oxanium is in for FREE LOSSES and ENERGY, with its licence.

**Tests**
- Full run of slice 1 with batches 12 to 14: 3804 passed, 5 failed. Three are mended and green again.
- The merged tree with batches 15 to 18 and Oxanium: compiles, both content checks pass, and the 24 scripts it touches are green. **The full run has not been repeated on it**; that would be yours.
- Still red, as in the port alone: `test_city_pg2` (Windows digests, noted in CURRENT.md) and `test_playtest_tools` (needs Windows).
- The compile check names three files in `docs/handoff/ends_port/`. They are the end group's hand-over and not part of the game yet.

**Memory, for your full run**

| Script | Needs | How I ran it |
|---|---|---|
| `test_key_lots_sweep` | more than 16 GB whole (killed) | 4 processes of 50 seeds, two at a time |
| `test_netrun_art_export_sweep` | more than 16 GB whole (killed) | the full-city test alone, the other two tests in processes of 25 seeds each, two at a time |
| `test_city_lint_sweep` | 6.4 GB | whole |

- For the split I made throwaway copies of the script with a smaller seed range and removed them after.
- Everything else I measured stays under 4 GB. The first 13 of 78 groups ran before I measured, so there may be one more among them.
- What worked on 15 GB: groups of about 90 s of tests, a process each, three at a time. About 50 minutes.

**Not in the tree, because it plays the old campaign**
- `hq_scene.gd`, and with it batch 15's rule that an event our HQ owes waits for the city. City: please keep that in mind in slice 3.
- `test_run_end_to_city`, `campaign_map_game`, `runend_game`, and the title's test that a new campaign clears the last light.

**Seen, not changed**
- The very first second of a run shows the street still building up. With the city as the map (slice 3) the way down should hide it.
- In the shop the yellow note lies over the list of implants. The port lays it out like that.
- The notebook after a fight lies high and to the left. That is the port's ruling RW12.
- The fight in their HQ still stands on the port's dark ground, until slice 3.
- `ALL.md`: ten ways play in the game again. Rest room, workshop and cache do not exist in the port.

**Next for me:** the hand-over at a lost fight with runend (`lay_fight`), and the fight as a place of its own for the panels.

## 31 Dec: the join is on `claude/helper-fight` (c9ce90689)

**What is on the branch:** a real merge of `port-campaign-b` (f5b1b990b) with our hub at a27142ef. The port's rules, fight, notebook, rewards and HQ run the game.

**Tests of the merge:** 80 groups, 3759 tests. Ten were red in the first run; eight of them are mended and green when run again. Still red, and red in the port alone on this machine too:
- `test_city_pg2`: other digests than the pinned ones, the same in both trees. Probably pinned on Windows. I did not touch the pinned values.
- `test_playtest_tools`: needs a Windows library.

Two sweeps over 200 cities need more than 16 GB in one go. I ran them in parts, every city, green.

**Found on the way**
- In the port a save that fails is silent, and QUIT then leaves without a word. Now it says NOT SAVED, and QUIT asks again, as our pause menu did.
- The port has ruled that no control takes keyboard focus. Our end of a run relied on it; Enter works there again.
- Six stickers of ours do not wear the port's peel effect: tabs, offers, the sticker in the hand, /root's wheel, the loot sheet, the street's overlay. They are on a list in `test_stfx2_every_sticker.gd` that may only shrink. I did not restyle them.

**The hub's batches 12 to 14** (10a6d4503) are merged as well, but not on the branch yet. They come up with slice 1.
- Batch 12's city as the campaign map spoke to the old rules. Its map view and its memory of a run stay out; the city's `CityCampaign` for the port is in. The city group builds the map on it in slice 3.

**Slice 1** (street, rooms and fight in the World) is built; its full test run is going now. Pictures come with it.

**The running fight beside `wheel/idle.png` and the header and boss kits: no part is missing.**
- SEND IT, OPERATIVE, energy pips, wheel, header, legend, boss page: all there, in the same places. SEND IT differs from the plate by 8.8 of 255 on average.
- One visible difference: FREE LOSSES and ENERGY stand in a thinner letter. The kit uses the font Oxanium, which is not in the project; the port decided so and logged it.
- The files you counted as missing: 1x copies of 2x pictures, proof pictures and drawings the game draws from other sources. `rarity_ring` was replaced by the halo by the designer (RAR4).
- `wheel/idle.png` has an older header than `fight_header/`. The game has the newer one.
- BENCH ASSIST I have not seen in the running game yet, only its kit.
- The fight in the corporation's HQ still stands on the port's dark ground, under the bar. It has no street in the World before slice 3.

Oxanium: answered, it is in (see above).

## 31 Dec, 00:50: the join, plan and trial merge. `claude/helper-fight` at 3f2e72808

- Your rulings are in `docs/handoff/raid_reintegration/JOIN_PLAN.md`.
- **The merge is not on the branch yet:** its tests run now (80 groups, slowest first). It goes up as soon as they are green.
- So far: every script compiles, schema and content checks pass, the joined game starts, the guided fight is played and won, and every street of two campaigns stands on the World's street.
- One failure, and the port has it alone too: a fight that left the screen went on baking card faces. Mended in the merge; the test runs again.
- `CURRENT.md` says ordinary fights begin "4 ours, 8 theirs". Both versions begin 6 to 6; only AUTOCLAVE begins 4 to 8. Please correct it.
- Next: slice 1, the World behind the game with street, rooms and fight in it.
- For the panels group: the renames of the three notebook classes are done in the merge. I have told them.

No question open.
