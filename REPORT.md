# Report of group runend (newest first)

## 2026-12-31, 1: both ends of a run go on to the city. Ready: `claude/helper-runend` bcaaede49

**The join.** After TO THE CITY the camera climbs from the street to the city, and the city tells what the run changed. Won (TAKEN) and lost (DOWN) are filmed in the real game: last fight, loot, end, climb, news. No cut in either. `claude/helper-city` cf7afb49 is merged; most of the join was already in it. The switch is still `on` in `city_view_look.tres`.

**Mended: the game stood still after every third won run.** `hq_event_every_runs` is 3: our HQ then owes an event. The run's last picture stayed on the screen for good, because each side waited for the other. CONTINUE at the title had the same fault. Now the city tells the run first, then the event opens.

**Mended: a lost run that ends the campaign.** Its last picture used to vanish in one frame; it now fades into the campaign's end page.

**Quitting in the climb is safe.** The save has no open run from the moment of the press (tested won and lost).

**Two places still change by a fade, not by the one camera**, because the pages behind them are old ones: city to the HQ's event, and last run to the end of the campaign.

**Rulings on the raid's ground are in:** one city for every campaign (`city_seed`, `RaidBGround.the_city()`); the corp's HQ stands at its drawn tower (`corp_at`). The browser's place stays for the comparison only (`corp_by_seed`). `RaidBDice` is by now a thin cover over `ProtoRng` on raidend's branch.

**Checks**
- Flow test `tests/unit/test_run_end_to_city.gd`: 5 tests, 0 failing. It covers won, lost, owed event, end of campaign, and CONTINUE with an owed event. The two about owed events fail without the change.
- Precommit against the hub (ae68bcf99), run on 41fc70291: parse, smoke, validate, rules 0; 2,233 tests, 1 failing, 94 pending. The failing one, `test_no_bare_id_sort`, was mine since R2: sorts of plain numbers that were not on its list. I checked their types and listed them; it passes on bcaaede49. The whole precommit was not run again after that one-file change.
- `parse_check.gd` on the whole tree: only `hq_compound_lab.gd` and `landmark_review.gd` fail, as before (`CitySpikeConfig` is missing; not mine).

**R2, in case the earlier report never reached you:** 200 campaigns with 14 raids each against the browser, 95,215 answers, 0 differ.

**Films** (`films/`, each with a sheet): `game_end_won`, `game_end_lost`, `game_end_owed`, `game_end_over`.

**For `docs/CURRENT.md`:** row "How a run ends": from "in the labs" to "in the game".

**Seen, not changed:** a place that was just TAKEN turns lime and is offered again in yellow as soon as the news is over, under the same name (RAVEN MAST in `game_end_won`). That is `CityCampaign`'s rule: today's campaign has several sites at one place. To a player it looks as if the win was taken back.

**Question:** should such a place stay lime, with the next site shown some other way, until the new campaign rules are in? I go on without the answer.

**Next, nearly done:** aim, orders and ahead for raidend, with the worker that finds an announced raid. 3,863 questions against the browser, 0 differ. Its precommit is running.
