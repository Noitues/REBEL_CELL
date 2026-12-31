# Report: fight (newest first)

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

**One question, nothing waits for it:** shall Oxanium come in for those two small labels?

## 31 Dec, 00:50: the join, plan and trial merge. `claude/helper-fight` at 3f2e72808

- Your rulings are in `docs/handoff/raid_reintegration/JOIN_PLAN.md`.
- **The merge is not on the branch yet:** its tests run now (80 groups, slowest first). It goes up as soon as they are green.
- So far: every script compiles, schema and content checks pass, the joined game starts, the guided fight is played and won, and every street of two campaigns stands on the World's street.
- One failure, and the port has it alone too: a fight that left the screen went on baking card faces. Mended in the merge; the test runs again.
- `CURRENT.md` says ordinary fights begin "4 ours, 8 theirs". Both versions begin 6 to 6; only AUTOCLAVE begins 4 to 8. Please correct it.
- Next: slice 1, the World behind the game with street, rooms and fight in it.
- For the panels group: the renames of the three notebook classes are done in the merge. I have told them.

No question open.
