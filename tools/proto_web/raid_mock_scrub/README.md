# Raid Mock I: Scrub (mazing tower defense)

Open `index.html` in a browser (no server needed). Check without a browser: `node check.js [--log]` (a few seconds). Balance table: `node bal.js [deals] [bestTries]` (about a minute at the defaults 12 / 6).

1. The site always falls; you stall the corp while the cell scrubs its evidence. The big bar at the top is the scrub (10 evidence, one per 6 ticks); the red CORP ETA marker shows when the first corp unit arrives and how many evidence you lose if you do nothing more. Each squad appearing pauses the raid (3 squads).
2. At each pause draw 4 cards and play up to 3: click a card, click a street segment (hover shows the new ETA; a placement that leaves a unit no route at all is refused with a red X). SPOOF closes a street in the corp's nav (SCOUTs ignore it), BLOCK stops units until they break it (loud), SLOW doubles a segment's time, CAR BOMB (rare) removes one unit you click, the only way a unit is ever removed. Undo is U.
3. Put the 4 operatives on block rooftops (click one, then a dashed rooftop); each affects the 4 streets around its block: GUNNER halves speed (loud), SAPPER makes blocks last 50% longer, HACKER makes spoofs fool scouts, FIXER rebuilds one broken block.
4. Every delayed street shows its extra ticks; each unit's route is a line colored by type (patrol orange, scout cyan, breacher red, runner yellow). Loud tools raise the noise meter; at 7 and 15 the corp sends an extra fast runner.
5. Press Run (Space). WIPE (any time) completes in 24 ticks: no evidence lost but the stash is burned (counts 1 in the balance table); if the corp arrives first it fails. All tuning numbers are the LEVERS at the top of `scrub_sim.js`.
