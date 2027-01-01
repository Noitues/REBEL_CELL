# The raid: complete rules (as Slow Burn version 13 plays it)

Source: `tools/proto_web/raid_mock_slowburn13/` (`sim.js`, `ground.js`, `index.html`). Where a document and the code differ, this file follows the code (section 15). This describes a browser prototype; no Godot code implements it yet. All tables with numbers are written from `sim.js`.

Words used here: a **step** is one tick of the raid. A **block** is one street between two corners. A **place** is something they come for (a site or your HQ). **Evidence** is what burns.

## 1. The raid in ten lines

1. The corp comes for one of your sites. You cannot keep it. **The site is always lost.**
2. What you can keep is your anonymity: the **evidence** in the site has to burn before they get in.
3. Each step, the evidence burns by 1. Your job is to buy steps.
4. You buy them in the streets: roadblocks, traps, containers, bridges, gates.
5. Nothing you place kills. It delays, turns back, or (only by combining) takes a unit out.
6. They come in three groups along the streets of the real city.
7. The more has burned when they arrive, the less your HQ pays. All burned: nothing.
8. Your operatives bring the traps; where you post them decides what your other sites do.
9. There are four raids. The last one comes for two sites and then your HQ.
10. What worked best stays in your streets; in the last raid you may leave people behind to burn more.

## 2. The campaign around it

### 2.1 Order of play

1. Pick 1 upgrade (from 3).
2. Raid 1. The first operative holds the site; posts for the others fill by themselves when there are enough people.
3. After raids 1 to 3, in this order: upgrade picks the raid earned (from 3 each), keep a best play (section 10), choose 1 of 3 netruns, raid.
4. Raid 4 is the last raid. If the HQ still has health afterwards, the campaign is won (the closing netrun is not part of this prototype).

HQ health starts at 100 and never goes above 100. At 0 the campaign is over.

### 2.2 Heat, evidence and what a raid costs

| Raid | Evidence (NORMAL) | Evidence (HARD) |
|---|---|---|
| 1 | 29 | 29 |
| 2 | 44 | 48 |
| 3 | 60 | 66 |
| 4 | - | 172 |

Add 2 evidence for every block of the first group's way that lies outside your ground.

How much burned decides the **band**:

| Band | Evidence burned |
|---|---|
| 0 | under 66% |
| 1 | from 66% |
| 2 | from 75% |
| 3 | from 83% |
| 4 | from 92% |
| 5 | all of it |

(Exact: `left <= floor(start * (1 - BANDS[k]) + 1e-6)` gives band k+1; `left <= 0` gives band 5.)

HQ health lost, by raid and band (`max(1, round(FULL * PART))`, 0 in band 5):

| Raid | Heat | band 0 | band 1 | band 2 | band 3 | band 4 | band 5 |
|---|---|---|---|---|---|---|---|
| 1 | 25 | 10% | 8% | 5% | 3% | 1% | 0% |
| 2 | 50 | 30% | 23% | 15% | 8% | 3% | 0% |
| 3 | 75 | 60% | 45% | 30% | 15% | 6% | 0% |
| 4 | 100 | 100% | 75% | 50% | 25% | 10% | 0% |

What else a result brings (raids 1 to 3; the last raid pays nothing):

| Result | NORMAL raid | HARD raid |
|---|---|---|
| all burned (band 5) | 1 upgrade pick, 1 kept play | 2 upgrade picks, 2 kept plays, +5 HQ health (after the loss) |
| band 4 | 1 kept play | 1 upgrade pick, 1 kept play |
| bands 2 and 3 | 1 kept play | 1 kept play |
| band 1 | 1 kept play | 1 kept play; you lose the newest upgrade rank |
| band 0 | 1 kept play | 1 kept play; the holder of the site is lost |

### 2.3 Territory

- Your blocks are **ours**. Every block that touches a corner of your ground is **DMZ**. All else is **corp**.
- Pieces go on our ground, or (a few per raid) in the DMZ. Never on corp ground.
- After every raid the raided site is no longer yours, however well you did.
- If all its evidence burned, its blocks stay DMZ ("left clean"). Otherwise they are corp.
- A netrun adds its district. It also gives you back every left-clean district that touches it or your ground.
- The site takes with it: its site ability, your kept plays on the lost ground, and your roadblocks and traps there.
- Roadblocks and unsprung traps on ground you keep are still standing next raid. A STEEL GATE is not counted as a standing roadblock.

### 2.4 Choosing netruns

- Three netruns are offered (fewer if the map has fewer). The netrun itself is not played: choosing it wins it.
- Each shows the ground it wins, its site kind, and the raid it draws (where they start, their way).
- The offer with the most ground draws a HARD raid (when there are at least two offers). The smallest is NORMAL. Any offer between them is HARD half the time. The raid before the last netrun is always HARD.
- Each pays one upgrade or rank. With fewer than 4 operatives, one offer may pay a recruit instead (50% chance; always if you have fewer than 2 people or there are not enough upgrades).

### 2.5 Crew

- You start with 3: one HACKER, one SAPPER or GUNNER, and one of any class. At most 4.
- You lose an operative when a HARD raid ends in band 0 (the holder), or when they stay behind (sections 3.6 and 11). Both are for good.

### 2.6 Upgrades and ranks

- You carry at most 4 different upgrades, each up to rank III. Taking a rank of one you hold takes no new slot.
- A fifth new upgrade replaces one you choose, with all its ranks.
- An upgrade is offered only if your crew can use it (its class, or a needed trap kind).

## 3. One raid, step by step

### 3.1 Posts

- In raids 2 to 4, you post your operatives before anything is placed. One operative per place.
- The **holder** is at the site under attack. Only the holder's class ability works (raids 1 to 3).
- A site you hold gives its ability only while somebody is posted there. At most two of one kind count.
- Everybody's traps and roadblocks come to the raid wherever they are posted (raids 1 to 3).
- With enough people for every other site, posts fill themselves. Posts lock when you place the first piece.

### 3.2 What you have in hand

- Traps: what every operative brings (section 6), plus upgrade extras. This is the stock for the whole raid. It is not refilled.
- Roadblocks: refilled each round (`had` = what the crew brought, or what is left over). The rule: `stock = max(had, min(3 + extra, had + 2 + extra))`. `extra` is 1 with LAST MINUTE plus 1 per GARAGE. A SAPPER holding the site adds 1 more.
- From raid 3, one crew member brings one more trap; in raid 4, two.
- Raids 2 to 4 deal you 3 cards (below). You may burn one per raid, only while units walk. A burned card is gone for the whole campaign.

Round 1 stock, checked in code (raid 1, no upgrade, no site):

| Holder (crew also has a HACKER and a GUNNER) | Roadblocks | Traps |
|---|---|---|
| SAPPER | 4 | 6 |
| GUNNER | 2 | 6 |
| HACKER | 2 | 7 |
| FIXER | 2 | 5 |

| Card | Effect |
|---|---|
| SPIKE | everyone on the map is held 3 steps, on top of any other hold |
| GHOST | everyone on the map but the truck walks back 3 blocks |
| OVERCLOCK | the next 5 steps burn double |
| REWIRE | move up to 2 of your ready traps to other corners |
| KILL SWITCH | the unit in front is out for good |

### 3.3 Planning (before a round walks)

- Time stands still. You place roadblocks on streets and traps on corners.
- A piece you placed in this planning can be taken back. Older pieces cannot.
- A piece goes at least 2 blocks of walking from every unit.
- A roadblock may never seal the map: they need one way through (trucks too).
- Routing: every unit takes the quickest way by walking cost (1 a street; RUBBLE costs more). Equal ways are broken by corner number, then street number. A unit waits at a shut corner when waiting is as quick as going round.
- No piece on a site or on the HQ.
- DMZ: 2 pieces per raid (3 with a HACKER on duty). RADIO MAST traps in the DMZ come on top, and with a RADIO MAST your traps there do not count.
- One trap per corner.
- STEEL GATES start shut.

### 3.4 Start, and what you may do while they walk

STEP walks one step. RUN walks until there is something to decide (section 12). While they walk:

| Action | Limit |
|---|---|
| place a held roadblock | 1 a round (LAST MINUTE: any number; may go right in front of a unit) |
| place a held trap | 1 a round (LAST MINUTE: any number; still 2 blocks away) |
| move a standing roadblock, up to 4 blocks | 1 a round, more with GUNNER, GARAGE, LOOSE BARRICADES |
| MARKET roadblock | 1 a round per MARKET, right at them |
| spring a ready trap | any time it would do something |
| drop an overpass container | 1 a raid (HEAVY LIFT: 2) |
| raise a bridge | once a raid per bridge (HARBOR: once a round); stays up 2 steps |
| FREIGHT YARD container | 1 a raid per FREIGHT YARD |
| open / shut a STEEL GATE | once each, per round |
| FIXER: make a sprung trap ready again | once a raid |
| burn a card | once a raid |

A sprung trap is gone. A trap you placed and never sprang stays on the corner.

A unit stops (within its step) on a corner with a ready trap, a REVOLVING DOOR or a GRIDLOCK, so a bike cannot jump over it.

### 3.5 Order of resolution inside one step (exact)

`step()`:

1. Step counter +1. Evidence burns: `(2 if OVERCLOCK else 1) * places still standing`, plus the LOADING TIME amount while a HARBOR bridge is up.
2. `advance()` (below).
3. If a new round began and you hold a HARBOR: the boat takes 2 more evidence (per HARBOR).
4. If evidence is 0: the raid ends, all burned. This wins even if a unit arrived in the same step.
5. Last raid: for each place that fell in this step with somebody posted, the game stops and asks (section 11). Then continue.
6. If any unit stands on the exit (site, or HQ in the last raid): the raid ends (with the STAY BEHIND question first, section 3.6).
7. If nobody can arrive before all has burned even if you do nothing: all burns at once and the raid ends.
8. If a new round began: refill (section 3.2) and go back to planning.

`advance()`, in this order:

1. Time +1. Note which held units hear a commander. TAILBACK corners whose truck is free open.
2. For each unit in order of its id: skip if not yet in or already at its place; waiting units count down; a unit in a BLACKOUT skips the step on its dark steps; a held unit counts its hold down (to 0 at once if it hears a commander) and does not move; a unit in a GRIDLOCK counts that down; a unit walking back walks back; a unit smashing a roadblock or climbing RUBBLE counts down; a scout cutting counts down and removes the traps on its corner at 0; PINBALL is checked; else it walks forward 1 block (bike 2). A roadblock met starts smashing; RUBBLE takes 3 steps.
3. All moves are applied together. Entering a GRIDLOCK corner sticks the unit for 2 steps. A truck entering a BLACKOUT loses 2 steps, once per blackout.
4. PINBALL turns, then REVOLVING DOOR turns whoever walked in.
5. FLYTRAP, then STICKY (whoever walked into a held unit is held as long).
6. HIJACK ramming, then STAMPEDE / PASS IT ON take others along, else HEAD-ON.
7. BOOMERANG is noted for units running back over a ready trap.
8. A scout that reached a trap finds it and starts cutting (3 steps).
9. Smashed roadblocks are removed. Timers tick down (shut corners and streets, dark, doors, fires, jams, cooling traps).
10. BOOMERANG springs, WRONG WAY shuts streets, RADIO SILENCE, then the TRIPWIRES trap.
11. Last raid: a place with a unit on it falls.
12. Round check, then units enter at their gates.

### 3.6 Rounds, new groups, and the end

- A raid has 3 groups. Groups 2 and 3 are shown one round ahead.
- The next group starts when the first of these is true (at most one new round per step):

| Trigger | Detail |
|---|---|
| clock | 10 steps after the round began (last raid: 7) |
| line | a unit is at or inside this round's line, and since the round began a piece of yours could have been used on somebody |
| last raid | the place the next group was sent to has already fallen |

- Line 1 = `max(4, min(round(way * 2/3), distance from your first corner to the site - 1, blocks of the way inside your ground))`. Line 2 = `max(2, round(line 1 / 2))`. (The last raid uses its own two lines, at least 4 and 3.)
- A new group enters one unit per step. A unit cannot enter on a shut corner.
- Arrival at the site ends raids 1 to 3 at once. What is left of the evidence sets the band.
- **STAY BEHIND (raids 1 to 3):** asked at arrival only if the holder would get out, evidence is left, and staying changes the band. Staying burns 8% of the starting evidence (rounded up) and loses the operative for good. It pays no upgrade and no HQ health back; you keep 1 play.

### 3.7 Who is lost

- Raids 1 to 3: the holder, in a HARD raid ending in band 0, or by staying.
- Last raid: see section 11.

## 4. Units

| Unit | Speed (blocks a step) | The page says |
|---|---|---|
| SCOUT | 1 | Stops at a trap to cut it. Spring it within 3 steps, or it is gone. |
| TROOPER | 1 | No tricks. |
| RAM TRUCK | 1 | Smashes a roadblock open for all in 2 steps. No alleys. FALSE ORDERS: it rams the first roadblock on its way back, or goes half as far. FOAM holds it twice as long. |
| BIKE | 2 | 2 blocks a step, but it stops at a trap. JAM holds it twice as long. |
| COMMANDER | 1 | While it walks free, units within 3 blocks of it shake off any hold after 1 step and never walk back. Hold it first; it is free again when that ends. |

- Nobody waits for anybody. One loose unit can decide a raid.
- A held unit is held for the longer of its holds; holds do not add (except the SPIKE card).
- RAM TRUCK: no alleys. It smashes a roadblock in 2 steps (+2 per GARAGE), a STEEL GATE in 6, and it stays open for everyone.
- COMMANDER: units within 3 blocks of a free commander lose any hold after 1 step and never walk back. A commander is free when not held and not walking back.
- SCOUT: finds a trap on reaching its corner and cuts it in 3 steps. Nothing is cut in the dark.

Marching order of the first group: scout, trooper, trucks, trooper, commander, other troopers, later groups' troopers, bikes. Units in the first group start 0 to 2 blocks apart beyond one block.

Who comes (ranges over 40 seeds of the real generator):

| Raid | Group 1 (at the start) | Group 2 | Group 3 |
|---|---|---|---|
| 1 | 1 SCOUT, 3 TROOPER | 1 TROOPER, 0-1 TRUCK, 0-1 BIKE | 2 TROOPER |
| 2 | 1 SCOUT, 4 TROOPER, 0-1 TRUCK, 0-1 BIKE | 1 TROOPER, 0-3 TRUCK, 0-3 BIKE | 2 TROOPER, 0-2 TRUCK, 0-2 BIKE |
| 2 HARD | 1 SCOUT, 4 TROOPER, 0-1 TRUCK, 0-1 BIKE | 1 TROOPER, 0-4 TRUCK, 0-4 BIKE, 1 COMMANDER | 2 TROOPER, 0-2 TRUCK, 0-2 BIKE |
| 3 | 1 SCOUT, 4 TROOPER, 0-1 TRUCK, 0-1 BIKE, 0-1 COMMANDER | 1 TROOPER, 0-3 TRUCK, 0-2 BIKE, 0-1 COMMANDER | 2 TROOPER, 0-2 TRUCK, 0-2 BIKE, 0-1 COMMANDER |
| 3 HARD | 1 SCOUT, 4 TROOPER, 0-1 TRUCK, 0-1 BIKE, 0-1 COMMANDER | 1 TROOPER, 0-4 TRUCK, 0-3 BIKE, 0-1 COMMANDER | 2 TROOPER, 0-3 TRUCK, 0-3 BIKE, 0-1 COMMANDER |
| 4 (last) | 1 SCOUT, 4 TROOPER, 0-1 TRUCK, 0-1 BIKE, 0-1 COMMANDER | 1 TROOPER, 0-3 TRUCK, 0-3 BIKE, 0-1 COMMANDER | 2 TROOPER, 0-2 TRUCK, 0-3 BIKE, 0-1 COMMANDER |

The specials are drawn from the seed, never from what you bring.

## 5. Traps and roadblocks

| Trap | Length | Reach (blocks round its corner) |
|---|---|---|
| JAM | 2 steps | 0 |
| FOAM | 3 steps | 1 |
| FALSE ORDERS | 3 blocks back | 0 |
| CAR FIRE | 3 steps | 0 |
| BLACKOUT | 3 steps | 2 |

| Trap | What it does |
|---|---|
| JAM | Holds everyone on its corner and shuts the corner for its length. TRUCK normal, BIKE twice as long. |
| FOAM | Holds everyone on its corner and the corners beside it. TRUCK twice as long (and TAILBACK); a BIKE is taken out (WIPEOUT). |
| FALSE ORDERS | Everyone on its corner walks back. A truck turns back to ram the first roadblock it passes on the way (never a STEEL GATE); with none it goes half as far. Nobody who hears a free commander. Never more than 10 blocks (bike 14). |
| CAR FIRE | Shuts its corner (not a street). Spring it before they get there. Whoever already stands there is not caught. |
| BLACKOUT | 2 blocks round: units move every other step; the scout finds nothing; a truck also loses 2 steps. |
| Roadblock | On a street. Units on foot and bikes always go round it. Only a truck may go through: it smashes it in 2 steps if that is the quicker way, and it stays open for all. |

A trap is 1 piece on 1 corner, sprung by hand. All lengths: +1 per POWER STATION (FALSE ORDERS +1 block). DOUBLE UP doubles length or distance; a doubled JAM also covers the corners beside it; a doubled BLACKOUT slows to one step in four.

Street features on the map, not from your hand: **overpass container** (takes out a unit whose next block is that street and shuts the street for good; may not leave them without a way) and **bridge** (raise it: nobody crosses for 2 steps).

A container hits one unit: a truck, bike or commander before a trooper. Taken out means gone; it burns no extra evidence.

## 6. Classes

| Class | Traps brought | Roadblocks brought | While on duty |
|---|---|---|---|
| SAPPER | FOAM, CAR FIRE | 1 | One more roadblock each round. |
| GUNNER | JAM, JAM | 0 | Moves one more roadblock a round while they walk. |
| HACKER | FALSE ORDERS, BLACKOUT | 0 | One more FALSE ORDERS, and one more piece in the DMZ. |
| FIXER | 1 copy of a kind the others bring | 0 | Once a raid, one sprung trap is ready again. |

In raids 1 to 3 the "while on duty" ability works only for the holder. A FIXER's copy is drawn from the seed among the kinds the others bring.

## 7. Sites

| Site | With somebody there |
|---|---|
| FREIGHT YARD | Once a raid, drop a container on any street near the site while they walk. It takes out a unit and shuts the street. |
| HARBOR | A boat takes 2 evidence away each time a new group comes. Bridges can be raised every round. |
| MARKET | A free roadblock each round, thrown up right at them while they walk. Whoever stands beside it is held 3 steps. |
| POWER STATION | Every trap lasts 1 step longer. FALSE ORDERS: 1 block further. |
| GARAGE | 1 more roadblock each round, 1 more may move while they walk, and a truck needs 2 steps longer for any. |
| RADIO MAST | 2 more traps each round for the DMZ. Traps there never count. |

With two of a kind:

| Site | Two of the kind |
|---|---|
| FREIGHT YARD | Twice a raid, drop a container on any street near the site while they walk. It takes out a unit and shuts the street. |
| HARBOR | A boat takes 4 evidence away each time a new group comes. Bridges can be raised every round. |
| MARKET | 2 free roadblocks each round, thrown up right at them while they walk. Whoever stands beside it is held 3 steps. |
| POWER STATION | Every trap lasts 2 steps longer. FALSE ORDERS: 2 blocks further. |
| GARAGE | 2 more roadblocks each round, 2 more may move while they walk, and a truck needs 4 steps longer for any. |
| RADIO MAST | 4 more traps each round for the DMZ. Traps there never count. |

- FREIGHT YARD reaches streets whose middle is within 600 m of the site under attack (or of a standing place in the last raid). If the container would leave them no way, you first remove one roadblock.

## 8. Combos

Combos work from the start. The six family upgrades make their own combos stronger. Units taken out by a combo burn no extra evidence. A piece reports a combo as part of one play.

### 8.1 The twelve with a name

| Combo | How the player sets it up | Pieces | Family | Without the family | Family rank III | Numbers (none / I / II / III) |
|---|---|---|---|---|---|---|
| CRUSH | First hold them on that street, then the container. | container + stuck units | HEAVY LIFT | Everybody stuck on the street it hits is out, 4 at most. | Everybody stuck on the street it hits, and within 2 blocks of it, is out, 4 at most. | r 0 / 1 / 2 / 2 |
| ROADBLOCK FOR GOOD | When the truck is about to drive down that street. | container + truck | HEAVY LIFT | The wreck shuts the street for good. | The wreck shuts the street for good, and the 2 streets nearest to it. | n 0 / 1 / 2 / 2 |
| BACKFIRE | First let it start on the roadblock, then CAR FIRE beside it. | CAR FIRE + truck smashing | GASOLINE | The truck is out. | The truck is out, and those within 1 block are stuck 8 steps. | n 0 / 5 / 8 / 8 |
| WIPEOUT | When the bike is in reach of the FOAM. | FOAM + bike | SUPERGLUE | The bike is out. | The bike is out, and those within 1 block are stuck 3 steps longer. | n 0 / 2 / 3 / 3 |
| STAMPEDE | First shut the way ahead of them, then FALSE ORDERS. | FALSE ORDERS + units whose way ahead is shut | SMOOTH TALKER | They run twice as far, 10 blocks (a bike 14) at most, and take along whoever they meet. | They run 5 times as far, 10 blocks (a bike 14) at most, and take along whoever they meet. | x 2 / 4 / 5 / 5 |
| BOOMERANG | Lay the other trap first, where they have already walked: FALSE ORDERS run them back into it. Not CAR FIRE. | FALSE ORDERS + ready JAM, FOAM or BLACKOUT behind them | SMOOTH TALKER | The trap catches them on the run and stays ready, once a raid. | The trap catches them on the run, 4 times as long, and stays ready, once a raid. | x 1 / 2 / 4 / 4 |
| BLIND PANIC | First BLACKOUT, then FALSE ORDERS. | FALSE ORDERS + BLACKOUT | SMOOTH TALKER | Whoever stands in the dark runs 2 blocks further, 10 blocks (a bike 14) at most. | Whoever stands in the dark runs 8 blocks further, 10 blocks (a bike 14) at most. | n 2 / 5 / 8 / 8 |
| MARKET DAY | First the MARKET roadblock at a corner the trap reaches, then the trap. | MARKET roadblock + JAM or FOAM | SUPERGLUE | It holds everyone 1 block further round. | It holds everyone 3 blocks further round, 2 steps longer. | n 0 / 1 / 2 / 2; r 1 / 2 / 3 / 3 |
| SPILL | When the bike is 4 blocks from that street or less. | roadblock + bike about to ride into it | ROAD CREW | The bike is stuck 3 steps, and those behind it stop. | The bike is stuck 7 steps, and those behind it stop. | n 3 / 5 / 7 / 7; b 1 / 2 / 3 / 3 |
| WILDFIRE | First FOAM, then CAR FIRE beside it. | CAR FIRE + sprung FOAM | GASOLINE | The fire takes every corner the FOAM covers and holds those in it. | The fire takes every corner the FOAM covers, burns 7 steps longer and holds those in it. | n 0 / 4 / 7 / 7 |
| BUSY HANDS | While the scout cuts one trap, spring another beside it. | scout cutting a trap + any other trap | SUPERGLUE | Within 1 block of the other trap the scout is out. | Within 3 blocks of the other trap the scout is out, and those beside it are stuck 2 steps. | n 0 / 1 / 2 / 2; r 1 / 2 / 3 / 3 |
| MUTINY | First BLACKOUT on the commander, then FALSE ORDERS on its corner. | FALSE ORDERS + commander in the dark | SMOOTH TALKER | Everyone within 3 blocks of the commander goes back too. | Everyone within 5 blocks of the commander goes back too, 5 blocks further. | n 0 / 3 / 5 / 5; r 3 / 4 / 5 / 5 |

### 8.2 The others (they work, told in plain words, no name shown)

| Combo | Pieces | Family | Without the family | Family rank III | Numbers (none / I / II / III) |
|---|---|---|---|---|---|
| BOXED IN | container behind + roadblock ahead | HEAVY LIFT | Everyone between them, 3 blocks apart at most, is stuck 2 steps. | Everyone between them, 4 blocks apart at most, is stuck 5 steps. | n 2 / 4 / 5 / 5; r 3 / 3 / 4 / 4 |
| HIJACK | FALSE ORDERS + truck stuck in FOAM | SMOOTH TALKER | The truck drives back, whoever it rams is stuck 2 steps, and it parks as a roadblock. | The truck drives back, whoever it rams is stuck 7 steps, and it parks as a roadblock. | n 2 / 5 / 7 / 7 |
| CROSSED LINES | RADIO MAST + FALSE ORDERS in the DMZ | SMOOTH TALKER | It reaches every unit in the DMZ. | It reaches every unit in the DMZ, 7 blocks further. | n 0 / 4 / 7 / 7 |
| HEAD-ON | FALSE ORDERS + units coming the other way | SMOOTH TALKER | Both groups are stuck 1 step where they meet. | Both groups are stuck 5 steps where they meet. | n 1 / 3 / 5 / 5 |
| WRONG WAY | FALSE ORDERS + ONE WAY street | SMOOTH TALKER | The street they run down beside it shuts behind them for 6 steps. | The street they run down beside it shuts behind them for 16 steps. | n 6 / 12 / 16 / 16 |
| CUT OFF | FALSE ORDERS + raised bridge | SMOOTH TALKER | Raised behind them, it stays up 4 steps longer. | Raised behind them, it stays up 9 steps longer. | n 4 / 6 / 9 / 9 |
| PINNED | JAM + BLACKOUT | SUPERGLUE | It holds everyone in the dark within 2 blocks. | It holds everyone in the dark within 4 blocks, 4 steps longer. | n 0 / 3 / 4 / 4; r 2 / 3 / 4 / 4 |
| TAILBACK | FOAM + truck | SUPERGLUE | As long as the truck is stuck nobody gets past it. | As long as the truck is stuck nobody gets past it, 3 steps longer. | n 0 / 2 / 3 / 3 |
| DEEP MUD | FOAM + RUBBLE | SUPERGLUE | It holds them twice as long. | It holds them 4 times as long. | x 2 / 3 / 4 / 4 |
| FLYTRAP | FOAM + JAM on neighboring corners | SUPERGLUE | Whoever bumps into the stuck is stuck as long as they are, and 1 step more. | Whoever bumps into the stuck is stuck as long as they are, and 3 steps more. | n 1 / 2 / 3 / 3 |
| BURNING BARRICADE | CAR FIRE + roadblock | GASOLINE | No truck can smash it while it burns. | No truck can smash it while it burns, 10 steps longer than the fire. | n 0 / 6 / 10 / 10 |
| PINBALL | FALSE ORDERS or REVOLVING DOOR + CAR FIRE | GASOLINE | Whoever was turned back before and comes up to the fire is turned back again, 3 blocks. | Whoever was turned back before and comes up to the fire is turned back again, 14 blocks. | n 3 / 9 / 14 / 14 |
| DEAD SIGNALS | BLACKOUT + GRIDLOCK | LIGHTS OUT | While it is dark every gridlocked corner holds twice as long. | While it is dark every gridlocked corner holds 4 times as long. | x 2 / 3 / 4 / 4 |
| RADIO SILENCE | BLACKOUT + commander | LIGHTS OUT | Nobody hears the commander while it stands in the dark. | Nobody hears the commander while it stands in the dark, which lasts 5 steps longer. | n 0 / 3 / 5 / 5 |
| CITY BLACKOUT | BLACKOUT + BLACKOUT, touching | LIGHTS OUT | They join and last as long as the longer one. | They join and last as long as the longer one, and 5 steps more. | n 0 / 3 / 5 / 5 |
| SLAMMED SHUT | late roadblock + three or more about to pass | ROAD CREW | They lose 2 steps turning round. | They lose 5 steps turning round. | n 2 / 4 / 5 / 5 |
| GATE JAM | STEEL GATE shut on a crowd | ROAD CREW | Everyone within 1 block of the gate is stuck 4 steps. | Everyone within 2 blocks of the gate is stuck 11 steps. | n 4 / 8 / 11 / 11; r 1 / 1 / 2 / 2 |
| LOADING TIME | HARBOR + raised bridge | ROAD CREW | The boat takes 1 more evidence a step while the bridge is up. | The boat takes 3 more evidence a step while the bridge is up. | n 1 / 2 / 3 / 3 |

If two rows would change the same unit, the first one in this order wins (rows that only widen the reach come before it): CRUSH, ROADBLOCK FOR GOOD, BOXED IN, HIJACK, STAMPEDE, BLIND PANIC, MUTINY, CROSSED LINES, BOOMERANG, HEAD-ON, WRONG WAY, CUT OFF, BUSY HANDS, PINNED, MARKET DAY, WIPEOUT, TAILBACK, DEEP MUD, FLYTRAP, BACKFIRE, WILDFIRE, BURNING BARRICADE, PINBALL, DEAD SIGNALS, RADIO SILENCE, CITY BLACKOUT, SPILL, SLAMMED SHUT, GATE JAM, LOADING TIME.

Priority inside a trap on one unit: BUSY HANDS first; FALSE ORDERS: HIJACK, then STAMPEDE, then BLIND PANIC; FOAM: WIPEOUT (bike), TAILBACK (truck), DEEP MUD.

## 9. Upgrades

Rank I changes a rule. Ranks II and III move one number.

| Upgrade | Class | Rank I | Rank II | Rank III |
|---|---|---|---|---|
| STICKY | SAPPER | Whoever walks into somebody held is held as long, whatever holds them; a FLYTRAP 2 steps longer. | FOAM holds 1 step longer | FOAM holds 1 step longer |
| BONFIRE | SAPPER | CAR FIRE shuts the corners beside it too, 1 step longer. | burns 2 steps longer | burns 2 steps longer |
| LOOSE BARRICADES | GUNNER | Move 3 more roadblocks a round while they walk, 6 blocks at most. They go up right at them and hold whoever stands beside them 1 step. | they hold them 2 steps longer | they hold them 2 steps longer |
| REVOLVING DOOR | GUNNER | JAM holds nobody. It turns back whoever stands there, and for 6 steps whoever walks in, 7 blocks. Not trucks. | turns them back 1 block further | turns them back 2 blocks further |
| PASS IT ON | HACKER | Every FALSE ORDERS takes others along like a STAMPEDE, trucks and commanders too. FALSE ORDERS: 1 block further. | FALSE ORDERS send 2 blocks further | FALSE ORDERS send 2 blocks further |
| LONG NIGHT | HACKER | BLACKOUT reaches 6 blocks for 10 steps and nobody in it hears a commander. They lose only every fourth step. | they lose every third step | they lose every second step |
| DOUBLE UP | FIXER | Each round, one trap you place is doubled: twice as long, as far or as slow. A JAM also covers the corners beside it. | doubles 2 traps a round | doubles 3 traps a round |
| LAST MINUTE | FIXER | Any number of held pieces while they walk. Roadblocks go up even right at them, traps still 2 blocks away. 1 more roadblock a round, 2 more traps a raid. Planning allows only 3 roadblocks. | 2 more traps a raid | 2 more traps a raid |
| TRIPWIRES | any | Once a raid, wire one trap: it springs by itself on the first unit it would touch and is set again after 10 steps. You cannot spring that one. | set again after 8 steps | set again after 6 steps |
| HEAVY LIFT | any | Combos with a container (CRUSH and ROADBLOCK FOR GOOD) are about twice as strong. One more container a raid over the streets. | they last longer or reach further still | the first in a raid gives its piece back |
| SMOOTH TALKER | any | Combos with FALSE ORDERS (STAMPEDE, BOOMERANG, BLIND PANIC and MUTINY) are about twice as strong. You bring one more. | they last longer or reach further still | the first in a raid gives its piece back |
| SUPERGLUE | any | Combos with FOAM or JAM (WIPEOUT, MARKET DAY and BUSY HANDS) are about twice as strong. You bring one more, FOAM if you have any. | they last longer or reach further still | the first in a raid gives its piece back |
| GASOLINE | any | Combos with CAR FIRE (BACKFIRE and WILDFIRE) are about twice as strong. You bring one more. | they last longer or reach further still | the first in a raid gives its piece back |
| LIGHTS OUT | any | What BLACKOUT does together with another BLACKOUT, a commander or a GRIDLOCK is about twice as strong. | they last longer or reach further still | the first in a raid gives its piece back |
| ROAD CREW | any | Combos with a late roadblock, a gate or a bridge (SPILL) are about twice as strong. | they last longer or reach further still | the first in a raid gives its piece back |

### Family upgrades (ranks I to III; numbers in section 8)

| Family upgrade | Needs in the crew | Extra trap a raid | Strengthens |
|---|---|---|---|
| HEAVY LIFT | nothing | none (1 more street container) | CRUSH, ROADBLOCK FOR GOOD, BOXED IN |
| SMOOTH TALKER | FALSE ORDERS | FALSE ORDERS | HIJACK, STAMPEDE, BLIND PANIC, MUTINY, CROSSED LINES, BOOMERANG, HEAD-ON, WRONG WAY, CUT OFF |
| SUPERGLUE | FOAM or JAM | FOAM or JAM | BUSY HANDS, PINNED, MARKET DAY, WIPEOUT, TAILBACK, DEEP MUD, FLYTRAP |
| GASOLINE | CAR FIRE | CAR FIRE | BACKFIRE, WILDFIRE, BURNING BARRICADE, PINBALL |
| LIGHTS OUT | BLACKOUT | none | DEAD SIGNALS, RADIO SILENCE, CITY BLACKOUT |
| ROAD CREW | nothing | none | SPILL, SLAMMED SHUT, GATE JAM, LOADING TIME |

- Rank III of a family: the first of its combos in a raid gives the piece that made it back (a trap returns to your hand).
- SMOOTH TALKER, SUPERGLUE, GASOLINE: one more of their trap per raid. SUPERGLUE gives FOAM if your crew brings it.
- With LAST MINUTE you may place only 3 roadblocks while planning.
- DOUBLE UP doubles only a trap you placed this round.
- TRIPWIRES: one trap a raid. It springs by itself on the first unit it would touch, resets after its cool time, and you cannot spring it by hand.

## 10. Lasting works (the best play stays)

After raids 1 to 3 you are offered up to 3 of that raid's own best plays and keep 1 (2 after a HARD raid with all burned), or nothing.

- A play counts if the crowd lost at least 3 steps in all, or a unit went out.
- Rank: steps lost by the whole crowd + 10 per unit out. Never two of the same kind in one offer. Pieces used within 12 steps of each other can be one play, named after the piece that finished it.
- A raid without such a play offers nothing and says so.
- You choose where it goes, on ground you keep. The spot where it happened is offered first.

| A play made by | Leaves | Effect in every later raid |
|---|---|---|
| container, BACKFIRE, CAR FIRE | DEAD END | A street inside your ground and the nearest one running beside it are walled up, for trucks too. |
| FALSE ORDERS (and combos), a REVOLVING DOOR | ONE WAY | Up to 4 streets in a row cannot be walked away from the end you click. |
| JAM, FOAM | RUBBLE | Every street at a corner takes 3 steps. |
| BLACKOUT | GRIDLOCK | A corner and its neighbors, 4 at most: 2 steps longer on each. Their route ignores it. |
| roadblock thrown or moved while they walk, gate, bridge | STEEL GATE | A street over your border and the nearest such street start shut. Open once and shut once a round. A truck breaks it in 6 steps. Shutting it right at them is allowed. |

Placement limits: not on the HQ or a site; not on an existing work; DEAD END never on the border; STEEL GATE only over the border and not in an alley; no tunnels for streets; a work may never leave them no way.

**WRECK** (not chosen): ROADBLOCK FOR GOOD shuts its street for the rest of the campaign if the street is on ground you keep and every next raid still has a way. Otherwise it is cleared and the report says so.

Works on lost ground are lost.

## 11. The last raid

- Heat 100, always HARD. They come for **two of your sites, then the HQ**: one group per place.
- Every place still standing burns 1 evidence a step (3 at the start).
- A site falls when a unit stands on it. It burns no more and gives nothing more. Units bound for it go on to the HQ.
- The raid ends when a unit reaches the HQ, or all has burned.

### Posts

- You need somebody at each of the two sites (the HQ too); extra people go where you like. Other sites you hold may also be posted and keep their ability, but **a post outside the three places brings no traps**. The page says so before you confirm.
- Each operative's traps go only in the streets round their place (the nearer standing place by walking distance), and their class ability works only there. Upgrade extras may go anywhere.
- A HACKER at a place adds one FALSE ORDERS. A SAPPER adds one roadblock a round, for their own streets only.

### When a place falls

- Its operative's traps not yet placed are **lost**. Traps already laid stay and work.
- If somebody was there the game stops and asks:

| Choice | Result |
|---|---|
| get out | they go to the HQ; their class ability works there from now on |
| stay | 4% of the starting evidence (rounded up) burns at once; the operative is lost for good |

An empty site asks nothing. At the HQ the question comes whenever any evidence is left.

## 12. RUN and warnings

### 12.1 When RUN stops

It never stops without something for you to click. It stops for:

- a ready piece that would now do something, told the first time, and again when different units stand in it, when at least 3 more units are in reach, or when it has become at least 4 steps better;
- "at its best now": a piece told before is now worth at least 4 steps more (or reaches a better band) and would be worth less a step later;
- "Fewer next step" / "Last chance";
- one step before a scout cuts a trap;
- a commander about to free held units;
- a unit about to walk into a site or the HQ while you still have something;
- the first unit 4 blocks from the site (again at 3), if you have roadblock tools left;
- a roadblock move that would now turn a crowd round (3 units losing 8 steps each, or the first unit 6 steps), once a round at its best;
- a FREIGHT YARD container that would hit a truck, bike or commander, or 3 units on one street;
- a container-for-roadblock swap worth 6 steps, once a raid;
- something that happened by itself: a named combo, the wired trap, a truck breaking a roadblock, a place falling;
- a new round (planning), a question, the end.

A piece that would only reach 3 units or fewer and do nothing for them is not a stop. When nothing of yours can change anything, one RUN plays to the end.

### 12.2 Warnings before a click

| Before | The page shows |
|---|---|
| placing or moving a roadblock | whose way gets shorter and by how much ("TROOPER 9: 11 shorter"), and which of your set traps nobody would pass any more; or why it cannot go there |
| a FREIGHT YARD container | its reach; "would hit nobody, only shut the street"; that you must remove a roadblock first |
| springing a trap | who is caught; who is not and why (held as long already, a commander, too heavy, in the dark, there before the fire) |
| a piece that cannot be used | the reason ("Nobody is in reach yet", "Too early", and so on) |
| taking a post | who brings no traps and what stays home |
| taking a fifth upgrade | which one it replaces |
| keeping a play | which of your works would no longer lie on their way |
| staying behind | what leaving and staying each come to, who is lost, which traps are lost |
| burning a card | that it is gone for good |

After a piece, the report says whose it was, what it did, and, for STAMPEDE, CRUSH, BACKFIRE and BLIND PANIC one condition short, which one was missing.

## 13. All levers

Values from `sim.js` and `ground.js`. Where three or four values are listed with slashes, they are per raid or per rank as the meaning says.

| Lever | Value | Meaning |
|---|---|---|
| SPACE | 1050 / 1250 | spacing of city street corners (map, meters) |
| EDGE | 1500 | map edge margin (meters) |
| REACH | 3200 | how far the city reaches (meters) |
| HOME | 3 | size of the HQ district (city build) |
| DMZ | 0 | streets beyond your border that still count as DMZ (0: only blocks touching your corners) |
| SITE_NEAR | 120 | a site corner needs a building this near (meters) |
| SITE_SIZE | 350 / 4000 | building size a site may have (min / max) |
| BIG | 300000 | building size treated as too big |
| WAY | 12 / 18 | blocks the first group walks, min / max |
| NEAREST | 3 | a raid starts at one of this many corp sites nearest to the target |
| OUT | 2 | blocks of the way outside your border, at least |
| INSIDE | 5 | blocks of the way inside your ground, at least |
| SLACK | 6 | extra blocks of street shown round the way |
| WORKS | 2 / 4 | closed (works) streets per raid map, min / max |
| OTHER_WAY | 4 | how much longer the second way may be (map build) |
| SHARED | 0.5 | share of streets two ways may share (map build) |
| GATES | 3 / 5 | gates per map, min / max |
| GATE_FAR | 5 | gate distance rule (map build) |
| WATER | 150 | distance to water rule (map build, meters) |
| JOIN_BACK | 6 | how far back later groups join (map build) |
| INTO | 1 | first round line lies at least this far before your first corner |
| ON_WAY | 2 | map build rule for features on the way |
| LOTS | 8 / 28 | preferred size of a netrun district in blocks, min / max |
| OFFERS | 3 | netruns offered |
| VIEW | 2750 / 2600 | map view size (meters) |
| MARGIN | 110 | view margin (meters) |
| APART | 74 | minimum spacing on screen |
| VIEW_LAST | 3400 / 3200 ; 4300 / 4000 | view sizes of the last raid |
| LAST_IN | 8 / 12 ; 9 / 14 | blocks from their gate to the site and to the HQ, last raid |
| GATE_APART | 3 | blocks between two gates, at least (last raid) |
| WORKS_LAST | 3 / 5 | closed streets in the last raid, min / max |
| SLACK_LAST | 5 | extra blocks shown, last raid |
| RUBBLE | 3 | steps a RUBBLE street takes |
| STEEL | 6 | steps a truck needs to break a STEEL GATE |
| GRID | 4 | corners in one GRIDLOCK |
| GRID_SLOW | 2 | steps a unit stands on each GRIDLOCK corner |
| GRID_OFF | 4 | how far off their way a GRIDLOCK may be placed by the map |
| EVIDENCE | 29 / 44 / 60 / 85 | evidence by raid 1-4 (the raid 4 entry is not used) |
| HARD_EVIDENCE | 0 / 4 / 6 / 0 | extra evidence in a HARD raid |
| PER_CORP | 2 | extra evidence per block of the first way that is outside your ground |
| TROOPERS | 3 / 4 / 4 / 4 | troopers in the first group by raid |
| LATE | 1 / 2 ; 1 / 2 ; 1 / 2 ; 1 / 2 | troopers in the second and third group by raid |
| RAIDS | 4 | raids in a campaign |
| CLOCK | 10 / 10 | most steps before the second and third group comes (raids 1-3) |
| EXTRA | 0 / 3 / 3 / 3 | extra trucks and bikes by raid |
| HARD_EXTRA | 0 / 2 / 2 / 1 | more extra specials in a HARD raid (raid 4 entry unused) |
| LAST.EVIDENCE | 172 | evidence of the last raid |
| LAST.TROOPERS | 5 | troopers in the first group, last raid |
| LAST.LATE | 2 / 3 ; 2 / 3 | troopers in the later groups, last raid [min / max ; min / max] |
| LAST.EXTRA | 4 | extra trucks and bikes, last raid |
| LAST.CLOCK | 7 / 7 | most steps before the next group, last raid |
| HEAT | 25 / 50 / 75 / 100 | Heat of raids 1-4 |
| FULL | 10 / 30 / 60 / 100 | HQ health (percent) a fully failed raid costs |
| BANDS | 0.66 / 0.75 / 0.83 / 0.92 | share burned at which the cost steps down |
| PART | 1 / 0.75 / 0.5 / 0.25 / 0.1 / 0 | share of FULL paid per band 0 (worst) to 5 (all burned) |
| CLEAN_BACK | 5 | HQ health given back after a HARD raid with nothing left |
| STAY | 0.08 | share of the evidence that burns when the holder stays behind (raids 1-3) |
| STAY_LAST | 0.04 | the same, per place, in the last raid |
| HQ | 100 | HQ health at the start (and the most) |
| MAX_PICKS | 4 | different upgrades you may carry |
| FIRST_PICKS | 1 | upgrades picked before raid 1 |
| ROADBLOCKS | 2 | new roadblocks each round |
| HOLD | 3 | most roadblocks in hand |
| CREW | 3 | operatives at the start |
| CREW_MAX | 4 | most operatives |
| RECRUIT | 0.5 | chance that one netrun offer brings a recruit |
| HOLDER_BLOCKS | 1 | extra roadblock of a SAPPER on duty |
| OUTSIDE | 2 | pieces that may go in the DMZ per raid |
| SCAVENGE | 1 | more DMZ pieces with a HACKER on duty |
| DRIVES | 1 | roadblock moves per round |
| GUNNER_DRIVES | 1 | more moves per GUNNER on duty |
| DRIVE_FAR | 4 | blocks a roadblock moves at most |
| JUMP_HQ | 75 | HQ health when a campaign is started in the middle (test button) |
| JUMP_PICKS | 3 | picks in a jump start |
| JUMP_WORKS | 2 | kept plays in a jump start |
| LESSON | 4 / 2 | first raid map: wanted value of its teaching trick |
| LESSON_HELD | 4 | first raid map lesson rule |
| LESSON_TRIES | 16 | first raid map: draws tried |
| SMASH | 2 | steps to smash a roadblock |
| CUT | 3 | steps a scout needs to cut a trap |
| COMMAND | 3 | blocks a commander is heard |
| BRIDGE | 2 | steps a raised bridge stays up |
| GAP | 0 / 1 / 2 | possible extra spacing in blocks between first-group units |
| AHEAD | 2 | blocks of walking a piece must be from every unit |
| TWICE | 2 | factor for TRUCK in FOAM and BIKE in JAM |
| LEN | JAM 2, FOAM 3, ORDERS 3, FIRE 3, DARK 3 | base length of each trap (steps; FALSE ORDERS: blocks) |
| REACHES | JAM 0, FOAM 1, ORDERS 0, FIRE 0, DARK 2 | blocks round its corner each trap reaches |
| CARD_HOLD | 3 | SPIKE: steps held |
| CARD_BACK | 3 | GHOST: blocks back |
| CARD_FAST | 5 | OVERCLOCK: steps burning double |
| REWIRE | 2 | REWIRE: traps moved |
| MORE | 0 / 0 / 1 / 2 | crew members bringing one more trap, by raid |
| BUNCH | 3 | RUN stops when so many units are on one street in reach of the FREIGHT YARD |
| NEAR_SITE | 4 | RUN warns when the first unit is this many blocks from the site |
| MORE_US | 3 | RUN names a piece again when this many more units are in reach |
| BETTER | 4 | or when it now costs them this many more steps |
| NEAR_AGAIN | 3 | blocks for the second site warning |
| HALF | 2 | a truck with nothing to ram goes back 1/HALF as far |
| BLIND | 2 | steps a BLACKOUT stops a truck |
| THROW | 10 | farthest FALSE ORDERS send anybody on foot or truck (blocks) |
| THROW_BIKE | 14 | the same for a bike |
| FEW | 3 | so few units a piece does nothing for are no stop |
| MOVE_FIRST | 6 | a roadblock move is named when the first unit loses this many steps |
| SWAP | 6 | a container-for-roadblock swap is named when it buys this many steps |
| TIGHT | 3 | streets in a row on their way where no roadblock can go (said before a work) |
| ROUND_US | 3 | LONG WAY ROUND: units |
| ROUND_STEPS | 8 | LONG WAY ROUND: steps each loses |
| RANKS | 3 | ranks per upgrade |
| NIGHT_REACH | 6 | LONG NIGHT: blocks of the BLACKOUT |
| NIGHT_LEN | 10 | LONG NIGHT: steps of the BLACKOUT |
| NIGHT_EVERY | 4 / 3 / 2 | LONG NIGHT: they lose every n-th step, rank I / II / III |
| BONFIRE_LEN | 1 / 3 / 5 | BONFIRE: extra steps, I / II / III |
| DOOR | 6 | REVOLVING DOOR: steps it turns |
| DOOR_BACK | 7 / 8 / 10 | REVOLVING DOOR: blocks back, I / II / III |
| PASS | 1 / 3 / 5 | PASS IT ON: extra blocks, I / II / III |
| STICKY | 0 / 1 / 2 | STICKY: extra FOAM steps, I / II / III |
| BONFIRE | 1 | BONFIRE: blocks CAR FIRE reaches |
| LOOSE | 3 | LOOSE BARRICADES: extra moves |
| LOOSE_FAR | 6 | LOOSE BARRICADES: move distance |
| LOOSE_HOLD | 1 / 3 / 5 | LOOSE BARRICADES: hold steps, I / II / III |
| MINUTE | 3 | LAST MINUTE: roadblocks allowed while planning |
| MINUTE_MORE | 1 | LAST MINUTE: more roadblocks per round |
| MINUTE_TRAPS | 2 / 4 / 6 | LAST MINUTE: more traps per raid, I / II / III |
| TWINS | 1 / 2 / 3 | DOUBLE UP: traps doubled per round, I / II / III |
| COOL | 10 / 8 / 6 | TRIPWIRES: steps until set again, I / II / III |
| COMBO | 30 rows | the combo table (section 8) |
| CRUSHED | 4 | most units one container takes out |
| CHAIN | 12 | pieces this many steps apart at most count as one play |
| LIFT_DROPS | 1 | HEAVY LIFT: extra containers |
| SOON | 4 | blocks ahead that count as about to pass a late roadblock |
| SLAM | 3 | units about to pass that make SLAMMED SHUT |
| CROWD | 2 | units needed for GATE JAM |
| STICKY_FLY | 2 | STICKY: extra FLYTRAP steps |
| FAMILY | 6 rows | the family upgrade table (section 9) |
| SITE_MOST | 2 | most sites of one kind that count |
| GARAGE | 1 | roadblocks and moves per GARAGE |
| PARKED | 2 | extra smash steps for trucks per GARAGE |
| MARKET | 1 | free roadblocks per round per MARKET |
| THROWN | 3 | steps a MARKET roadblock holds |
| FREIGHT | 1 | containers per raid per FREIGHT YARD |
| YARD | 600 | FREIGHT YARD reach (meters) |
| BOAT | 2 | evidence a HARBOR takes per new group |
| POWER | 1 | extra trap steps per POWER STATION |
| RADIO | 2 | DMZ traps per round per RADIO MAST |
| GATE_OPENS | 1 | times a STEEL GATE opens |
| GATE_SHUTS | 1 | times it shuts |
| GATE_ROUND | true | gate counts are per round (true) or per raid |
| PLAYS | 3 | plays offered to keep |
| PLAY | 3 | steps lost by the crowd for a play to count |
| PLAY_OUT | 10 | ranking value of a unit taken out |
| ONE_RUN | 4 | streets in a row of a ONE WAY |
| HOME_NEAR | 4 | blocks round the HQ marked as where the last raid comes |

## 14. Standing designer rulings

Do not break these. Source: `docs/DECISIONS.md`, 2026-12-19 to 2026-12-23.

**Theme and aim**
- The site is always lost. The player burns evidence to stay anonymous.
- One continuous raid on the real city; rounds are camera framing, not separate boards.
- No optimal single answer; the streets are new each raid; the enemy does not adapt to the player.
- No fires or other second goals on the map. No new "heart" for the raid: build a maze, set a network of traps, trigger them.
- Corp strength grows by raid number, never with the player's build.
- Units do not wait for each other. Crowds are fine.

**Pieces and control**
- Traps are sprung by hand. A second use is rare and belongs to the FIXER or an upgrade. A container is one drop.
- Containers remove whoever they hit, and there are few of them.
- TRIPWIRES automates a single trap spot only.
- Combos work from the start; upgrades make the favored ones much stronger. 12 are named; the others work silently.
- Every class has an answer to trucks. Combo kills burn no extra evidence.
- STEEL GATE opens once and shuts once a round. Everybody may move one roadblock a round.

**Campaign**
- HQ cost 10 / 30 / 60 / 100% at Heat 25 / 50 / 75 / 100. It does not fall until a share of the evidence has burned (66, 75, 83, 92%).
- Hard raids pay more and are about half as often clean.
- Posts only. A site works only while somebody is there.
- The last raid: two sites then the HQ. A stationed operative's traps and ability stay at their own site's streets.
- When a place falls, unused traps are lost and the stay-behind question is asked.
- A raid's own best plays stay; there is no menu of works.
- The first upgrade is picked before raid 1. Do not raise it again.
- Operatives are netrunners; losing one is very costly; they do not grow through raids.

**Turned down**
- Fires on the map; the corp "learning" your trap.
- Naming the evidence; calling a trap's catch in advance; evidence caches.
- QUIET / LOUD; the promise system (both replaced by burn thresholds).
- A big new idea for the raid heart (open door, moving fire, drawn detour).
- "Your own trick" (naming and keeping your own chain).
- Lie low (a post that does nothing).
- BURN ROOM (dropped with the menu of works).

**Lock:** after version 13 the designer plays, and that verdict decides whether the raid design is locked. No critic round before it.

## 15. Open questions and differences

### 15.1 Open questions

1. Is version 13 the locked raid design? (The designer's own play decides.)
2. Staying behind looks too cheap inside one raid: in the prototype's bot run, always staying lived 60% of last raids, never 35%. Its price is two people for a final netrun that is not built.
3. A HARD raid takes an operative about 27 to 32% of the time (wanted 5 to 20%), but the last raid is always HARD and half of the careful bot's campaigns are meant to die there.
4. Stops per raid are slightly above the wanted 20.2 (20.3 and 21.0).
5. 11.7 lines of text on the last raid's screen with 8 or more units (wanted 11).
6. What the netrun, and the netrun after raid 4, are in the real game is outside this document.

### 15.2 Differences between documents and code

| Document says | Code does |
|---|---|
| Version 13 README: evidence 29 / 44 / 60 / 172 by raid | those are bases; +2 per block of the way outside your ground is added |
| README: "more in a HARD one: always HARD" for raid 4 | no HARD bonus is applied in the last raid; the levers EVIDENCE[3] = 85 and HARD_EXTRA[3] = 1 are unused |
| README: "trucks or bikes more" 0 / 3 / 3 / 4 | raid 4 also brings three specials by itself (with a commander possible among them) before the extra 4; see section 4 |
| README wave table lists only "trucks or bikes more" | raids 3 and 4 also bring the specials of section 4 (truck, bike, commander) besides that number |
| Page help for a roadblock, and the levers, could read as if anyone may break one | only a truck smashes a roadblock; units on foot and bikes never go through one |

Not verified by playing: the "told again" conditions of section 12.1 (from lever comments and the README), the page's exact wording of every warning, and the last raid's post rules as seen on screen; both are taken from the code.
