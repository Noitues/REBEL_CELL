# Build brief: joined campaign, first version (netruns + raids in one page)

**One sentence:** you play the netrun you choose, and what it wins you, and who you lose in it, is what you have in the next raid.

Browser prototype only, no game code. A rough first version the designer can click through from start to end: it must be whole and free of errors, not balanced. No critics.

Two finished halves exist. Join them, do not rewrite them:
- **Raids:** `tools/proto_web/raid_mock_slowburn13/` (rules: `docs/design/raid_breach/RAID_RULES.md`, README there).
- **Netruns:** the street and the wheel fights ("Takeover") of `tools/proto_web/campaign_auto.html` (Campaign B; engine `CMA` / `TK`, a node loader in `tools/proto_web/balance/load.js`, order of play in `tools/proto_web/export/ENGINE_ORDER.md`, rules in `docs/GDD.md`). Useful functions: `newCampaign`, `startStreet`, `newRun`, `streetGen`, `startStreetFight`, `streetOver`, `streetDeath`, `loseRunner`, `enterHQ`, `doMove`, `legal`, `apiState`, bot `CMA_BOT` / `TKB`.

New folder `tools/proto_web/joined1/`. Do not change either source folder or page.

## How the campaign runs
1. **Slow Burn's campaign leads.** Its city map, territory, Heat 25 / 50 / 75 / 100, raids, posts, best plays, upgrades, HQ health and end rules stay exactly as version 13 has them. The old raids of Campaign B, its city map, Heat, stations, weapons, armory, devices, talents and cell documents are OFF and never shown: no reward, shop entry or text may mention them. A reward that only served the old raid is replaced by a plain card offer or credits, whichever is simpler.
2. **One crew.** The same people with the same call signs and classes (SAPPER, HACKER, GUNNER, FIXER exist in both). Each has their own deck, as in Campaign B. A recruit joins with a starter deck. Whoever is lost in a raid is gone from the netruns with their deck, and the other way round.
3. **Between raids** you choose 1 of the 3 netruns on the map as today. Then you choose who runs it, and play the street: 8 nodes, branching, tier 1 before raid 2, tier 2 before raid 3, tier 3 before raid 4.
4. **Won:** the ground, the site and the upgrade or recruit the offer promised, as today. Cards, implants and credits won on the street stay with the cell for the next netrun.
5. **Lost:** the runner is lost for good (standing ruling), and you win nothing: no ground, no site, no upgrade. The raid comes all the same. Nobody left: the campaign is over.
6. **After the last raid,** if the HQ stands: the last netrun, the corp HQ street with its boss. You choose who runs. If they are lost, the next one may try, from the start of the street. Won: the campaign is won. Nobody left: lost. Every person missing makes the boss harder, by the lever that already exists (`bossShortHp`). This is what staying behind in the last raid costs: the question there must now say it in one line ("X people left for the last netrun").
7. The first upgrade before raid 1 stays. Raid 1 comes before the first netrun, as today.

No other links between the halves. Ideas for more go in your report.

## The page
- One document without iframes (the page is shown where frames may be blocked): `index.html` plus script files loaded by relative path, no outside requests. Take the netrun half from `campaign_auto.html` with a build script (`node tools/proto_web/joined1/make_netrun.js`) that writes a generated file, so the source stays the one truth. Wrap each half so that names, ids and styles do not collide.
- One half is on screen at a time, each with its own look for now. A thin bar on top at all times: where you are (raid 1, netrun, raid 2, ... last netrun), HQ health, crew by call sign (lost ones struck through), upgrades, credits.
- A short line at each handover says what came across: "ONYX is back. You hold the HARBOR. New: GASOLINE." / "ONYX is lost. No new ground."
- **Test buttons**, small and marked TEST: "Win this netrun" (skips it, with an average haul from the bot), "Raid 4", "Last netrun". The designer may want to look at one half only.
- The game is long: it is saved after every step and "Continue" brings it back after a reload (seed and moves, replayed, or a snapshot; localStorage in try / catch). If replaying takes more than 3 seconds, snapshot.
- Game log as in version 13 (`log.js`, BUILD J1.0), with the netrun moves in it.
- Readable at 1400 x 860, mouse. US English. No people in art.

## Done when
1. `node tools/proto_web/joined1/check.js` passes in about two minutes, parts side by side: version 13's raid rules give the same results inside the joined game as alone (same seed, same moves, same digest) while every netrun is won; netrun fights give the same results as in `campaign_auto.html`; won, lost, recruit, lost operative in both directions; the last netrun with several tries; no text or offer of the old raid systems reachable (scan every offer and screen over 20 seeds); save and continue at every kind of screen; seeded replay matches.
2. `node tools/proto_web/joined1/bal.js` plays whole campaigns with the existing bots (careful raid bot, `CMA_BOT` fights), 4 processes at most, 12 seeds: no crash, no dead end. Table in the README, nothing tuned: how often each netrun is won by tier, who is lost where, how many come to the last netrun, how often it is won, fights and moves per campaign, cards in a deck at the end. Say plainly what looks broken.
3. `node_api.js` plays the joined campaign without a page.
4. Screenshots (Edge headless, one process at a time, `D:/rc_tmp/j1/`, 1400 x 860), each looked at: choosing the runner, the street, a fight, a reward, the handover after a win and after a loss, a raid, the question who stays behind, the last netrun, the end won and lost.
5. README: how it runs, what was switched off, every design call you had to make.

Order: engine glue with node tests, then the page, then save, then bots. Commit after each (`QUICK=1 git commit`). If the pre-commit hook fails because the worktree was never imported, run `python tools/dev/check.py import` once. Measuring scripts finish in about a minute where they can; never two batches side by side. Never open the browser pane. Stop and hand off after about 5 hours, or 45 minutes without progress: better a whole campaign with rough edges than one half polished.
List design calls in your report; do not write to `docs/DECISIONS.md`.
