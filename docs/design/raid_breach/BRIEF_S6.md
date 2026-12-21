# Build brief: Slow Burn (Mock S) version 6: a raid that can sink you, sites that bring something, upgrades that change a rule

**One sentence:** the corp's column pushes into your territory to reach one of your sites, and you slow it with what your crew and your other sites give you while the evidence burns.

Browser prototype only, no game code. Read first: `tools/proto_web/raid_mock_slowburn5/` (README, then the code), `CRITICS_S5.md`, `BRIEF_S5.md` and `BRIEF_S4.md` ("Designer rulings"), and the last entry of `docs/DECISIONS.md` (version 6 rulings).

Work in a NEW folder `tools/proto_web/raid_mock_slowburn6/` (start from a copy). Leave version 5 untouched.

## Designer rulings (do not break)
Everything in `BRIEF_S5.md` still holds unless changed here. New, 2026-12-21:
- **HQ loss is not linear.** Full loss if you play poorly or not at all. It only starts to fall once most of the evidence is burned, then in uneven steps: "at 66 percent, then 75, then 83, then 92 for instance". Up to about 8 in a NORMAL raid, 12 in a HARD one.
- **The operative** is lost in a HARD raid with more than about a third left. "Generally a good player should not risk an operative, but a desperate one will."
- **Too late = over.** "Just speedily have the corp units run through till they capture the site."
- **Each site you hold brings its own ability to raids.** Lose the site, lose the ability.
- **Upgrades must break or change a rule**, not only add strength. His examples: two different traps on one corner; BLACKOUT's range tripled but its slow halved.
- **Maybe later: traps that spring themselves**, with a short cooldown, if the active part of the run is missed too often; the container stays by hand. "Still strategic to place, but more of a watch it happen."
- The game is a touch overwhelming: when in doubt, cut.

## What changes

### 1. What a raid costs
Bands on the share BURNED, drawn on the evidence bar with one number each. "1 for every 2 left" and the old quarter and half marks go. Start with:

| Burned | NORMAL | HARD |
|---|---|---|
| under 66% | 8 HQ | 12 HQ, and the operative who held the site |
| 66% | 6 | 9, and your newest upgrade |
| 75% | 4 | 6 |
| 83% | 2 | 4 |
| 92% | 1 | 2, still pays 1 upgrade |
| all | 0, pays 1 upgrade | 0, pays 2 upgrades and 2 HQ |

- Keep at most one extra loss per band, so the bar can be read at a glance. HQ 0 ends the campaign, clearly.
- **STAY BEHIND** (the desperate choice): only when the first unit gets to the site, something is left, and the operative is not already lost. One question: "Leave now" or "SALT stays and burns 6 more: lost for good". Both results are shown exactly.
  In NORMAL and HARD raids. The amount should usually be worth one or two bands. If a bot that uses it whenever it pays ends better than one that never does, it is too good for a healthy campaign: it should pay only when the HQ is nearly gone.

### 2. Too late
The moment nobody can arrive in time: "They are too late", then every unit left runs to the site at high speed, about 2 seconds, no clicks, and the result comes up. Nothing the player holds matters then, so nothing may ask for a click.

### 3. Sites that bring something
- Every district gets one kind, from the seed but true to the map where it can be (a harbor touches the river, a freight yard has an overpass). About 6 kinds. The kind stands on the map as a small mark and word, for your sites, the site under attack and the netruns on offer.
- One line each, and mostly passive or an extra of something that already exists: no new button if it can be avoided. Start with, and change what does not work:
  - FREIGHT YARD: one more container drop each raid.
  - HARBOR: a raised bridge stays up twice as long.
  - MARKET: one alley or street in it may be shut for free each raid.
  - POWER STATION: once a raid, a used trap is ready again.
  - GARAGE: one more roadblock in the first planning.
  - RADIO MAST: a trap may stand in the DMZ without counting.
- It works in every raid while you hold the site, the raid on that site included. When it cannot matter on the next raid's map (no bridge in reach), the netrun card says so, or the kind is defined so that it always matters.
- Two of a kind add up at most twice. The netrun cards now say blocks, kind, NORMAL or HARD, and upgrade or recruit. Keep the card to four short lines.
- The kinds of the two sites most at risk must make the player care which one is hit: say on the map what you lose with it.

### 4. Upgrades that change a rule
- Drop every upgrade that only adds length or strength (JAM II and so on, CROWD CONTROL, CHAIN REACTION, FURNACE unless it earns its place). About 10 to 12 new ones, most with a price. Carry 4 at most. Start with:
  - DOUBLE UP: two different traps on one corner, sprung together.
  - LONG NIGHT: BLACKOUT reaches three times as far, slows half as much.
  - BOOBY TRAP: a trap the scout starts to cut springs on its own.
  - BURNING BLOCKS: a truck that smashes your roadblock is held 4; your roadblocks do not survive the raid.
  - REVOLVING DOOR: JAM does not hold; whoever walks into it is turned back 3.
  - PASS IT ON: a unit sent back takes everyone it meets with it; FALSE ORDERS send them 1 block less.
  - STICKY: held units also hold whoever walks into them; FOAM holds 1 step less.
  - LOOSE BARRICADES: a roadblock may be picked up and put elsewhere during the run; you get one fewer each round.
  - FALSE CHAIN OF COMMAND: a held commander holds everyone in his voice too; a free one's voice reaches 1 further.
  - NO MAN'S LAND: as many pieces in the DMZ as you like; none within 4 blocks of the site.
- By raid 3 a player should be able to say their build in one line, and builds must play differently: check that the best corner or the best moment for a trap changes with them, not only the result.
- Every one must work with the roster that is offered it, and the preview, RUN stops and reports must know every one.

### 5. By hand or by themselves (a switch, to compare by feel)
- A small switch at the start of a campaign: TRAPS: BY HAND (default) or BY THEMSELVES. In the second a trap springs when somebody walks into it, then is ready again after a short cooldown (start with 5 steps); the player still places, uses the container, the held-back pieces and the card.
  RUN then stops only for the container, the held-back pieces and a new round.
- Tune by hand mode first. For the other mode only the numbers it needs (cooldown, fewer traps) so that a careful player's loss lands within 3 HQ over a campaign.
- Measure in by hand mode how often a good moment passes without a stop (per kind of trap, the container and the bridge) and report it: this decides whether the designer switches over.

### 6. Repairs all critics asked for
- **RUN and the container:** always stop when a truck, bike or commander is about to walk under a ready container, and name who it hits. Also one step before a shut corner, street or bridge opens with 2 or more waiting. In return no stop for units with 2 or more steps of hold left, and drop "is on your ground". Keep 8 to 16 a raid.
- **Reports tell the truth:** everyone hit is named as hit, with their steps ("3 TROOPERS walk back 9"); who arrives later is a second sentence. A test compares every report with what happened. "Best moment" may be a roadblock.
- **Raid 1 teaches the main trick** in its own streets: shut the corner ahead, they pile up behind it, send them back; and a roadblock held back shuts the last way in late. One short hint line at a time, and 2 roadblocks that visibly matter. Pointing at a street while planning shows how the way would change.
- **The map can be read:** one container drawn as one thing over its streets, with how many are left; tags never on top of each other, a unit, a gate or the site; one count on a group; fewer lit dots (corners you could use near the way, the rest faint).
- **Round 3 has something to play**, also when rounds 1 and 2 went well.
- Raids 3 and 4: at most about 9 units and 5 gates in reach.
- Pointing at FALSE ORDERS shows the streets they would walk back.

### 7. Keep
One screen, the white line, territory and the DMZ with its 2 pieces, the held-back roadblock and trap, four classes, who holds the site, cards, the commander, the arrow and the shown way, old pieces on kept ground, the 2-block rule, the game log (BUILD 6.0, replay test, the switch recorded in it).

## Done when
1. `node check.js` passes in about a minute (split into parts that run side by side), with a test for every rule above.
2. Bots over 60 seeds, checked again on 60 fresh ones, in a table, met or missed, no tuning to hide a miss:
   - Four raids: placing nothing loses the campaign in at least 95%; the plain bot loses it in 25 to 60%; the careful bot loses 6 to 12 HQ and never the campaign more than 5%.
   - NORMAL clean in 50 to 75% for the careful bot; HARD clean about half as often (0.4 to 0.6), or 1.7 to 2.4 times the HQ. Always HARD and always NORMAL within 4 HQ, HARD ahead in upgrades and ground.
   - The careful bot loses an operative in 3 to 15% of HARD raids. STAY BEHIND pays for a bot with 6 HQ or less, not for one with 20 or more.
   - Every kind of site saves something in the raids where it can matter, none more than 3 HQ a campaign; choosing netruns by kind beats choosing by blocks alone in some campaigns and loses in others.
   - No upgrade in more than 60% of the best builds, none below 10%; three builds within 3 HQ; the corners and moments used differ between them.
   - 8 to 16 stops a raid, at most 20% empty; a truck, bike or commander passes a ready container unnamed in fewer than 5% of cases. 0 false reports.
   - Every class in the best crew of three at least 15%; the FIXER best holder in at most 50%.
3. `node_api.js` plays a whole campaign; README for version 6 with short tables; screenshots (Edge headless, one process at a time, closed after each; `D:/rc_tmp/s6/`, 1000 x 768 and 1400 x 860) prove: the map with the kinds and three netrun cards, the bar in a NORMAL and a HARD raid,
   raid 1 with its hint, a double trap, a wide BLACKOUT, a crowded raid 4 with readable tags, STAY BEHIND, the switch, the end sheet.

Stop and hand off what you have if about 3 hours pass, or 45 minutes pass without progress. Never open the browser pane. Bot runs: at most 4 processes at once, never two batches at the same time.
List design calls the brief leaves open in your report; do not write to `docs/DECISIONS.md`.
