# Build brief: Slow Burn (Mock S) version 5: normal and hard raids, the crew's traps, ground you can see

**One sentence:** the corp's column pushes into your territory to reach one of your sites, and you slow it with what your crew can lay while the evidence burns.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn4/` (README, then the code), `CRITICS_S4.md`, `BRIEF_S4.md`, and the Slow Burn entries at the end of
`docs/DECISIONS.md` (the version 5 rulings are last).

Work in a NEW folder `tools/proto_web/raid_mock_slowburn5/` (start from a copy). Leave version 4 untouched: the designer still plays it.

## Designer rulings (do not break)
Everything under "Designer rulings" in `BRIEF_S4.md` still holds, except the stake: **the promise is gone.** New:
- **Burn thresholds, set by the game.** Marks on the evidence bar. What is left at the end decides what you lose: small things in a NORMAL raid, big things in a HARD raid. A HARD raid pays more.
- **Hard raids** should come out clean about half as often as normal ones, or cost about twice the HQ on average.
- **Operatives are the netrunners.** Losing one is very costly. They do not grow through raids.
- **Trap types and counts come from the operatives on the roster, by class.**
- Show where the next raid comes from, and their way for the netrun you point at.
- All evidence burned: the site is still lost, but its blocks become DMZ, not corp ground.
- No number for how far the first unit still has to walk. (So cut "N blocks away", which was wrong once roadblocks stood.)
- No new big idea in this round. The designer finds the game a touch overwhelming: when in doubt, cut.

## What changes

### 1. Normal and hard raids
- Raid 1 is NORMAL. After that the netrun you choose decides: each of the 3 options says "draws a NORMAL raid" or "draws a HARD raid", always at least one of each. A richer target (more blocks, better upgrade) draws the hard one.
- HARD = more evidence and more or tougher units. Never a new rule.
- Thresholds on what is left, as marks on the evidence bar, each with a short label. Penalties stack downward. Start with:

| Left at the end | NORMAL | HARD |
|---|---|---|
| nothing | pays 1 upgrade (1 of 3) | pays 2 upgrades (1 of 3 each) and 2 HQ back |
| up to a quarter | HQ only | HQ, pays 1 upgrade |
| more than a quarter | + the next netrun costs 1 HQ more | + you lose an upgrade |
| more than half | + the next raid has one more unit | + the operative who held the site is lost |

- HQ as now: 1 for every 2 left, with a cap (tune; the hard cap may be higher). Tune all numbers to the targets. The bar, not a text, must tell the player where they stand.

### 2. The crew
- Classes and what each brings, for the whole raid. Start with:

| Class | Brings | Skill when they hold the site |
|---|---|---|
| SAPPER | 1 FOAM, 1 CAR FIRE, 1 roadblock | 1 more roadblock each round |
| GUNNER | 2 JAM | moves a roadblock once a round while they walk (old DRIVER) |
| HACKER | 1 FALSE ORDERS, 1 BLACKOUT | 1 more piece in the DMZ, and 1 FALSE ORDERS |
| FIXER | 1 trap of a kind you already have | a sprung trap is ready again, once a round (old TINKER) |

- The campaign starts with 3 operatives (at least 2 classes, from the seed); room for 4, and two of one class are allowed. No portraits: a class mark and a call sign.
- Some netruns offer a recruit instead of an upgrade. Without a lost operative there is one free place, so a recruit is worth having early.
- Traps are now a stock for the whole raid, laid over three rounds as the player likes (still subject to a cap in hand if stacking wins; test it). Roadblocks still come each round, 2 as base.
- Before a raid ONE choice: who holds the site. They bring their skill and carry the risk in a HARD raid. Keep that screen to the crew's rows and one button.
- Every upgrade must still make sense with this kit: never offer a trap's II version when nobody on the roster brings that trap.

### 3. Ground you can see
- The corp's starting side and point for the next raid are fixed BEFORE the netrun choice and drawn as an arrow. Pointing at (or choosing) a netrun draws the way they would take with that ground added, and says "9 of your blocks on their way". Units are not shown.
- What the map draws there must be exactly what the raid then has (test it).
- Ground must pay: more depth on their way must visibly cut what is left. Close the gap the critics measured (5 sites were worth 0.5 HQ more than 2).
- Clean burn: the blocks become DMZ, and a later netrun there is cheaper or bigger. A clean campaign must end with more ground than it began with.

### 4. Repairs the critics asked for
- **RUN stops for the group, not only for the first unit:** when a group of 2 or more, or any special, is about to leave or pass a ready trap; when 3 or more are about to walk into a corner a JAM or CAR FIRE could shut, or under the container;
  when the held-back roadblock would lengthen the way of the first unit by 3 or more; when anyone stands on a re-armed trap. Each once. Keep 8 to 16 stops a raid.
- **Placing:** the rule is 2 blocks of walking from the nearest unit, not distance to the site, so ground behind a closed street can be prepared. Shade the streets and corners where a piece may go now. The refusal says the true reason.
- **Settled:** when nobody can arrive in time any more, say "They are too late", skip the planning and play the rest in about 2 seconds.
- **Raid 1:** fewer choices before the first click, and something new in its round 3 (a small group at another gate).
- **Round 1** must have a place for pieces: move the first line so that the DMZ and the border are inside round 1.
- **Marks:** a one-line legend or tooltip for gates, round lines, bridges, containers. DROP only on streets the next units will take, and gone once the container is used. "RAISE" and "DROP" say what they do.
- Labels and boxes must not cover the site, a gate or a unit. The run panel fits 768 px in every raid.
- A trap's report speaks for everybody it touched, not only for the first unit.

### 5. Keep
One screen, the white line, the DMZ and its 2 pieces, the reserve (one roadblock and one trap a round placed while they walk), cards, gear, old pieces that still stand on ground you keep, the game log (BUILD 5.0, replay test).

## Done when
1. `node check.js` passes in about a minute, with a test for every rule above.
2. Bots over at least 60 seeds, checked again on 60 fresh ones, in a table, met or missed, no tuning to hide a miss:
   - careful bot: HARD raids clean about half as often as NORMAL (0.4 to 0.6 of the rate), or 1.7 to 2.4 times the HQ. NORMAL clean in 50 to 75%.
   - over four raids before netruns: plain bot loses 12 to 20 HQ, careful 4 to 10. Always choosing HARD and always choosing NORMAL end within 3 HQ of each other, with HARD ahead in upgrades and ground.
   - losing an operative costs at least 2 HQ over the raids that follow.
   - 5 sites against 2 saves a careful bot at least 1.5 HQ in one raid; 4 or more extra blocks on their way cut what is left by at least 3.
   - raid 1 without roadblocks 2 to 4 HQ; three roadblocks buy at least 3 steps; stacking for round 3 never better by more than 1 HQ.
   - no trap kind or upgrade in more than 80% of cheap raids; every class is in the best crew of three at least 15% of the time; three builds within 3 HQ.
   - 8 to 16 stops a raid, at most 25% empty; a group leaves a ready trap unnamed in fewer than 0.1 cases a raid.
3. `node_api.js` plays a whole campaign; README for version 5; screenshots (Edge headless, `D:/rc_tmp/s5/`, 1000 x 768 and 1400 x 860) prove: the map with an arrow and the way for two different netruns, the crew screen, raid 1 at start,
   a HARD raid in round 2 with the threshold marks, shaded streets while placing, a clean burn's DMZ on the map, the end sheet.

Stop and hand off what you have if about 3 hours pass, or 45 minutes pass without progress. Never open the browser pane.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
