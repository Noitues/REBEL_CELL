# Build brief: Slow Burn (Mock S) version 4, territory

**One sentence:** the corp's column pushes through the contested strip into your territory to reach one of your sites, and you slow it with what you hold while the evidence burns.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn3/` (README, `sim.js`, `index.html`, `log.js`, `bal.js`), `BRIEF_S3.md`, and the Slow Burn
entries at the end of `docs/DECISIONS.md` (the designer's playtest of version 3 and the version 4 rulings).

Work in a NEW folder `tools/proto_web/raid_mock_slowburn4/` (start from a copy). Leave version 3 untouched: the designer still plays it.

## Designer rulings (do not break)
- Real streets of the procedural city, positions true, nothing invented. New streets from the seed.
- HQ 30 for the whole campaign. The raided site is always lost; raids are never won. One unit at the site ends the raid. No leaving early.
- No fires on the map, no enemy adapting. RUN goes on until there is something to decide. One card a raid at most (from raid 2).
- **Territory.** City blocks belong to you, to the corp, or to the contested strip (DMZ) between them. Roadblocks and traps go inside your territory. The only place outside it
  where pieces may go is the DMZ: 2 pieces a raid.
- **Lost raid:** the site goes, its blocks change hands, everything placed there is lost, and the evidence left costs HQ.
- **Netruns move the border.** Between raids the player picks 1 of 3 netruns on the map, each showing the blocks it adds. The netrun is not played.
- **New enemies** come between rounds at another gate, shown one round ahead. No surprises.
- **Reserve:** one roadblock and one trap may be held back at START and placed live during the run.
- **The stake** replaces QUIET / LOUD: the player chooses how much evidence may be left. More left than that = the operative at the site is lost. A harder promise pays more.
- No naming of evidence, no calling a trap's catch, no evidence caches.
- Everything the player needs in a raid is on ONE screen without panning. Anonymous cell, no people in art, US spelling.
- No predictions beyond version 3's (the drawn quickest way, who a trap would catch now).

## What changes

### 1. Territory
- Divide the city into small districts of real blocks (bounded by real streets). Each is YOURS, CORP or DMZ. DMZ = the strip of blocks where yours and the corp's meet, about 2 to 4 blocks deep.
- Each site you hold gives you the blocks round it. Start the campaign with three connected sites; the HQ is in the middle and is not raided in this mock.
- Your territory, the DMZ and corp ground must read at a glance by fill and border line, not by words. Red is reserved for the corp's units; pick a calm color for yours.
- **Gate** = a street where your border is crossed. Gates are marked on the map. Draw 3 to 7 gates in reach of a raid; reject other draws.
- One small campaign map (between raids) shows all you hold, the corp's side and the three netrun choices with the exact blocks each adds. This is the 4X layer: keep it to one screen.

### 2. The raid on one screen
- The corp raids one held site, picked from the seed with a lean to the border, and named on the campaign map BEFORE you choose the netrun.
- The view frames column start, DMZ, the gates and the site at once: no panning, no inset needed. Aim for a quickest way of 16 to 24 blocks. Corners must stay clickable (test it);
  keep fewer small streets if you must, and say so. Clickable targets at least 18 px apart at a 1000 x 768 window.
- Still three rounds by distance to the site, planning at each line, nothing resets. Later units enter at another gate, shown one round ahead on the map.
- Supplies: version 3's 3 + 3 a round on a map this size is a pile. Tune the number (start with 2 + 2). Unused ones carry over, but cap what can be held (start with 4 of each),
  so that the first rounds cannot be ignored to stack everything at the end.
- DMZ pieces come out of the same supplies, at most 2 a raid.
- Reserve: at START the player may hold one roadblock and one trap. While the column walks, each can be placed once a round at least 2 blocks ahead of every unit. No extra supply: it is what you did not place.

### 3. The stake and the operatives
- Four operatives, no portraits, each with one raid skill: WELDER, DRIVER, TINKER, and a fourth, SCAVENGER: one more piece may go in the DMZ. PACKER and the prizes are cut.
- Before each raid (from raid 1, in one screen): who holds the site, and the promise. Start with: "Gets out whatever happens" (no gain) / "Out if 8 or less is left" (+1 upgrade) / "Out only if all is burned" (+2 upgrades).
  A failed promise loses the operative for the campaign and the gain. Tune the numbers so that each choice is best for someone.
- The live evidence bar shows the promised line. Without any operative left you raid with no skill and no promise.
- LOUD and loans are cut (loans were rarely taken; the designer finds the game a touch overwhelming).

### 4. Growth
- After a raid: one netrun (blocks, and one upgrade fixed to it and shown, so that ground and upgrade are chosen together), plus the upgrades the promise earned (1 of 3 each). At most 5 upgrades.
  A netrun should gain about as much ground as the raid takes, and a good player should be ahead after four raids.
- Ground must matter in the raid in two ways: more depth to slow them, and more gates to watch. Show both effects in numbers in the report.
- Corp side: raise pressure every raid, not only in raid 4 (evidence, units, mix, later groups). Raid 1 with no roadblocks at all must cost a new player about 3 HQ.

### 5. Keep
Trap kinds and II versions, unit kinds, gear, cards, the reports, the game log (`log.js`, set BUILD to 4.0, record the new moves, replay test). The netrun stand-in loss of 0 to 3 HQ stays.

## Done when
1. `node check.js` passes in about a minute, with a test for every rule above.
2. Bots over at least 60 seeds, in a table, met or missed, no tuning to hide a miss:
   - plain bot loses 12 to 20 HQ over four raids before netruns, careful bot 3 to 9; the careful bot's loss is spread: no raid holds more than half of it.
   - no roadblocks in raid 1 costs 2 to 4 HQ on average.
   - three roadblocks at gates or inside buy at least 3 steps a round (version 3: 3.0).
   - one corridor + bunch + spring is best in at most 55% of rounds; stacking everything in round 3 is never better by more than 1 HQ than spending as you go.
   - no trap kind or upgrade in more than 80% of cheap raids; each of the three promises is the best choice in at least 15% of raids.
   - holding the reserve beats placing everything in 30 to 70% of rounds.
   - three builds within 3 HQ of each other; 8 to 16 stops a raid, at most 25% empty.
3. `node_api.js` plays a whole campaign; README for version 4; screenshots (Edge headless, `D:/rc_tmp/s4/`) prove: campaign map with netrun choices, stake screen, a raid at start on one screen at 1000 x 768 and 1400 x 860, a DMZ piece, a live reserve placement, a later gate, the end sheet.

Stop and hand off what you have if about 3 hours pass, or 45 minutes pass without progress. Never open the browser pane.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
