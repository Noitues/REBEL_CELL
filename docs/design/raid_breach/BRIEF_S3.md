# Build brief: Slow Burn (Mock S) version 3

**One sentence:** they drive one long run through the real city to your site, and everything you do to the column stays done while the evidence burns.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn/README.md` and `sim.js` (version 2),
`docs/design/raid_breach/CRITICS_S2.md`, and the last Slow Burn entries in `docs/DECISIONS.md`.

Work in a NEW folder `tools/proto_web/raid_mock_slowburn3/` (start from a copy). Leave the version 2 folder untouched: the designer still plays it.

## Designer rulings (do not break)
- The raid plays on the real streets of the procedural city, as one long route. Rounds are only camera framing, to keep a decent zoom.
- HQ integrity is 30 for the WHOLE campaign. Lost raids and lost netruns chip at the same number.
- The site is always lost; raids are never "won". One unit at the site ends the raid. No leaving early.
- Streets are new every raid, from the seed. No fires on the map. No enemy adapting. RUN goes on until there is something to decide. At most one card a raid.
- Anonymous cell: nothing on the scale of blowing up a building. No people in art. US spelling.
- Show no predictions beyond version 2's (the drawn quickest way, and who a trap would catch now).

## What changes

### 1. One map cut from the real city
- Source: `D:/rc_tmp/maps_s/city.json` (real export: 18,829 streets, 31,816 buildings; corners about 60 m apart). `make_maps.js` writes `maps.js` from it.
  `D:/rc_tmp/maps_s/make.py` shows the coordinates, and the hand-traced river, bridges, tunnel and motorway of the three version 2 windows (reuse them in city meters).
- Thin the streets to corners that are real choices: keep arterials and collectors, plus enough local streets. `lane` and `service` are alleys. The `motorway^` class is
  not walkable; where it crosses a kept street that street is an overpass. A street over the river is a bridge. Positions stay true; invent no streets.
- Several large regions or the whole city: your choice. `maps.js` at most 4 MB, page ready in under 2 seconds.
- Each raid draws from the seed: the site (a real building, marked), where the column comes in, and street works. The quickest way is 32 to 38 blocks.
- Reject draws without a second real way in every round, or with fewer than 2 bridges / overpasses / tunnels in reach.

### 2. Three rounds of one run
- The route is split by distance to the site into three rounds of about 12 blocks. The camera frames the live round at about version 2's zoom and glides on to the next. A small
  inset shows the whole run: column, round lines, site. The player can look ahead (drag, or click the inset) at any time.
- Nothing resets between rounds. Units keep their place, gaps, holds and spent tricks. Roadblocks, traps and shut streets stay where they are, also behind the front.
- Planning happens before round 1, and again when the first unit crosses a round line: time stops and you lay the next round's supplies while the rest of the column is wherever you left it.
  Each planning gives 3 roadblocks and 3 traps (one loan or crew may add to this). Unplaced ones carry over. Place anywhere at least 2 blocks ahead of every unit, also in a later round.
- Some units join later, from a side street at the next round line. The map shows where and who from the start. They never join ahead of the leading unit.
- Street features are once per raid each.

### 3. HQ 30 for the campaign
- At the end, every 2 evidence left costs 1 HQ (round up), at most 10 a raid. The page always says this in HQ ("6 left = 3 HQ"), also while you decide on a prize.
- Between raids one line reports what your netruns cost meanwhile: 0 to 3 HQ from the seed (a stand-in for the rest of the campaign). HQ 0 ends the campaign.

### 4. Power as a style, not a pile
- At most 5 picks at once. A sixth replaces one you choose. Offers lean to nothing; keep them random from the seed.
- The moved roadblock (DRIVER) must obey the same "2 blocks ahead of every unit" rule. Measure it: today it lasts 15.4 steps against 9.8 for three fixed ones; bring it under 12.

### 5. First minute and fairness
- Raid 1 opens on the map. No QUIET / LOUD, no loan and no card until raid 2. At most one short line of help at a time, shown when it first matters.
- Burning everything early is never worse: prizes still in reach are packed for free.
- Say what a prize costs before the click. Units sharing a corner fan out with a count, so each can be seen and hovered.
- A trap that holds the group but not the leader reports what it did ("Held 4. The SCOUT walks on alone."), never as a failure.

## Done when
1. `node check.js` passes, with a test for every rule above. It takes about a minute (split the work over processes, at most 4).
2. Bots over at least 60 seeds, reported in a table, met or missed, with no tuning to hide a miss:
   - a plain bot (places on the route, springs when it catches 2 or more) loses 12 to 20 HQ over four raids before netruns; a careful bot 3 to 9.
   - the version 2 recipe (one corridor, bunch, spring) is the best plan in at most 60% of rounds.
   - no trap kind or pick is in more than 80% of the careful bot's cheap raids.
   - at least three different builds finish within 3 HQ of each other.
   - 14 to 20 stops a raid, and at most 25% of them with nothing worth doing.
3. `node_api.js` plays a whole campaign; README updated for version 3; a screenshot tool run proves the three rounds, the inset, a join point and the end sheet (Edge headless, files in `D:/rc_tmp/s3/`).

Stop and hand off what you have if about 3 hours pass, or 45 minutes pass without progress. Never open the browser pane.
Log design calls the brief leaves open as a list in your report; do not write to `docs/DECISIONS.md`.
