# REBEL_CELL — Game Design Document (v3)

**Genre:** Cyberpunk roguelite deckbuilder: Takeover fights on a 12-segment wheel, an 8-node street per netrun, a
guerrilla campaign that claims city sites, and raids in which evidence must burn before the corp gets in.
**Engine:** Godot 4.7 · **Platform:** PC (mouse + keyboard, text 1.0)
**Status:** v3, written 2026-11-21 (slice G5c) from the Campaign B port. **Raids** (chapter 7, rewritten
2026-12-31) are the browser build's; the port's grid raid is retired. The designer has not played them in the game yet. Fights were played on a phone on
2026-11-13 ("fine"). No human has played a full campaign since the prototype's V15.

**Where the rules come from.** Rules text is written from `tools/proto_web/export/ENGINE_ORDER.md` (the order of
resolution of the prototype the port reproduces move for move) and from the shipped content (`content/b/`, generated
from `tools/proto_web/export/data/`). Numbers are **levers** in the data: this document names a lever (`like this`)
where a number can change, and gives its default only where the designer's rulings fix it. Tuning is never a code
change (TECH_SPEC section 1). The previous GDD (Shifting Waves, the Infected Tide, firmware and daemons) is archived
at `docs/design/v2/GDD_v2_archived.md`. Port decisions: `docs/design/campaign_b/PORT_SPEC.md`; word choices:
`docs/design/campaign_b/NAME_MAP.md`.

---

## 1. Overview

### 1.1 Pitch
A cell of runners wages a guerrilla war on a corporation. **Netruns** take territory: each one is a run through a
site's network, and a won netrun claims the site. The corp answers with **raids** on what you hold. Claim three
of the five tier 3 sites, extract their hacks, and the Corp HQ opens; beat its boss to win.

### 1.2 Design pillars
- **Exact forecast, nothing hidden.** Before you end a turn the screen shows exactly what END TURN will do.
- **No forced health loss.** Damage comes only from mechanics the player can play around. There is no turn limit.
- **Every build viable, every build countered.** Twelve builds, each with an answer the corp can field.
- **The corp never scales off your build.** Fight strength depends on the site tier and the node type only.
- **Data driven.** A tuning change is a data change; only a new ability costs code.
- **Every element earns its place** with a narrative reason and a gameplay reason.

### 1.3 Structure
campaign > site > netrun (the street, 8 layers of nodes) > fight (Takeover); raids on claimed sites run beside the
campaign. Heat links them: netruns raise it, and its marks call the raids.

---

## 2. Combat: Takeover (the fight)

### 2.1 The wheel
The wheel has 12 segments, each with an owner (you or the corp), a type and an **integrity**. Segment 0 is yours (a
NODE at the start integrity `startHp`). The other 11 are the corp's: the wheel's layout lists their types (padded with
NODE), shuffled once on the fight stream, each at its type's integrity plus the strength row's bonus. With a fight plan
(the default) the corp's segment types and integrity come from the plan's setup instead and only the deck shuffle uses
the fight stream. You win when you own all 12 segments and lose when you own none or your run health reaches 0.
Segment types and their protocols are listed in Appendix A.6.

### 2.2 Start of a fight
Implants set their start statuses. The draw pile is shuffled; innate cards are drawn first into the opening hand (hand
size `hand`, energy `energy` per turn).

### 2.3 Playing a card
A card can be played when the fight is on, it is not unplayable junk, no lock card (HANDSHAKE) in hand forbids it, you
can pay its health cost (uniques) and its energy, its own rule holds, and, if it is aimed, a legal target exists. An
adjacent card needs a corp segment next to one of yours, an ours card one of your segments, a corp card any corp
segment, a corpv card an infected one; a sealed corp segment is never a target. A card that cannot be played shows red
with the reason. Cost: the printed cost of its tier, less content cuts (the first card while ZERO DAY holds, POWER cuts,
TEMPO on the first card), less the build's MARK cut, plus the wheel's kind tax and TOLL; after `freePerTurn` free cards a
zero-cost card costs 1. X cards spend all your energy. Paying moves the card to the discard (or exhaust) pile, then
the card's operations run in order, then the after-play riders (a replay power, kept marks, POWER hooks, implant hooks).
Then the card's kind is counted, the boss phase is checked (owning enough segments moves the boss to phase 2, which adds
integrity to every corp segment, and phase 3), and the fight ends when you own all 12 or none. Undo takes back cards of
the current turn only.

### 2.4 Damage
A hit on a corp segment is changed by the content's modifiers in a fixed order (statuses such as FOCUS, STATIC,
EXPOSED; implants; POWERs; area bonuses), then by seals, shields, BULWARK and GUARD on your side, then lands. A segment
broken to 0 integrity changes owner at the flip integrity; taking one in the play phase adds to CHAIN and gives the chain
energy; the take hooks run. A taken segment does nothing until the next END TURN. Carried hits (TETHER, BRITTLE
overkill, THORNS) do not carry again.

### 2.5 END TURN
The corp's turn resolves in this fixed order:
1. Last turn's corp seals drop and the start-of-END-TURN effects run (OVERWATCH, OVERSEER, TEMPO ENGINE, LEDGER,
   AUTODOC, spreading marks).
2. Ownership is noted: it is what health is counted against.
3. Unspent energy and junk in hand act (OVERCHARGE, LEAK); marks tick (TRACKER).
4. Virus ticks on corp segments, CORRODE ticks, virus ticks on yours, and the wheel's own clears run (QUARANTINE,
   scrubbers, PURGE). A boss DEFUSE step removes time bombs; your charges count down and go off.
5. The corp's walls of last turn fall.
6. The wheel spins (JAM stops it; REVERSE and NUDGE change it; some wheels spin twice). Each pointer fires your segment
   under it or arms the corp type under it; escalation arms more types; every corp segment of an armed type runs its
   protocol unless the type is disarmed. SPAWNERs brood.
7. The plan step of the turn runs (JAM stops it): strikes, statuses, junk shuffled into your draw pile, shields,
   retakes, WALLs and SEALs for your next turn, and a CRUSH or SURGE locked last turn lands. In boss phase 3 the CORE
   fires and LOCK ON segments fire.
8. Every unsealed corp segment next to one of yours counterattacks it.
9. The boss phase and the escalation step apply (+integrity on every corp segment).
10. Your seals and walls end, statuses tick down, the turn counter rises.
11. Health is lost (2.6), the fight is won if you own all 12, the hand is discarded, the next turn's energy is set and
    you draw back to your hand size. When the draw pile is empty the discard pile is sorted by card id and shuffled on
    the fight stream.

### 2.6 Health
You lose `hpPerLoss` (1) health for each segment you owned when END TURN began that the corp owns at its end; a
segment lost and taken back inside the same END TURN costs nothing, and a segment that was the corp's at the start
costs nothing. Add each BURN card in hand. TRACED doubles the total and clears. A CRUSH or SURGE that takes a segment
adds its penalty. SHROUD absorbs what it can. If you hold no segment at the end you are thrown out: `hpWipe` (8) more
health, and you re-enter on segment 0. At 0 health the fight is lost; in a street the runner is then lost for good
unless the once-per-campaign safety net applies (4.7). **There is no forced loss**: the prototype's opening trace was
removed on 2026-11-14 and nothing replaces it.

### 2.7 The corp's plan, walls, seals, escalation
- **Fight plans.** The setup and the sequence are fixed for the whole fight: an opening sequence of turns, a loop that
  repeats, and an enrage sequence after the enrage turn. The only randomness is which enemy (wheel) you face. The plan
  steps are listed in Appendix A.6.
- **Walls and seals.** A wall (between two of the caster's own segments, one turn) and a seal (a segment immune to
  everything for a turn) exist for both sides. A CRUSH or SURGE is locked a turn ahead on a target and lands at the
  next END TURN; walls and seals are the answers.
- **Escalation.** After the enrage turn END TURN arms more segment types, adds integrity to every corp segment and
  ramps protocol damage, softly and capped (types, integrity and damage each have a cap for `escCapTurns` turns, then the
  caps lift on a fixed formula, see ENGINE_ORDER H 6a). There is no turn limit.
- **Strength rows.** Each node's strength row depends on the site tier and the node type, never on your build
  (Appendix A.7). Elites start weaker (a soft opening).
- **Boss.** The boss wheel has phases (more integrity at phase 2, a CORE segment at phase 3) and variants.

### 2.8 Exact forecast
The forecast is END TURN itself run on a copy of the fight: what each pointer, protocol, plan step, tick and status
does to each segment, in order, and the health, owned and thrown-out totals. What the screen shows is what happens.

### 2.9 Display rules
- A card the player cannot play shows red with the reason.
- In the real game fight types are masked: the street map shows only regular versus elite (`maskTypes`; the default is
  ruled at gate G3). The wheel shows when the fight opens.
- Statuses, segment types and junk are listed in Appendix A.4 to A.6.

---

## 3. Campaign

### 3.1 The city and its sites
A seed fills the city: 5 chains of 3 tiers of sites (tier 1 open; each won site opens the next tier of its chain),
your HQ and the Corp HQ to the east. Our HQ is next to every tier 1 site and the Corp HQ is next to every tier 3 site.
A site is in one state: open (corp-held), claimed (yours), or taken (lost in a raid; a short street reclaims it). Every
campaign is played on the same drawn city, where each site has its fixed place.

### 3.2 Win and lose
Extract `hacksNeeded` (3) tier 3 hacks (a tier 3 site gives its hack when claimed) and the Corp HQ street opens (10
layers, ending in its boss). Beating the boss wins the campaign. You lose when HQ integrity reaches 0 or
when you have no operative left. A boss fight lost costs the runner and calls raid 4 (7.1); after it the boss can be tried again.

### 3.3 Heat
Heat is the campaign-wide pressure. Clearing sites, extracting hacks, elites and remote runs raise it (`heatHack`,
`heatElite`, `remoteHeat`, ...); a raid does not change it. Crossing 25, 50, 75 and 100 (`heatRaid1/2/3`, `heatPurge`)
calls a raid, each stronger than the one before (7.1). From the second mark every street fight gets more corp integrity
(`heat50Hp`). Heat shows in the world (9.4).

### 3.4 HQ integrity
Our HQ has an integrity bar (max 20). Only evidence left at the end of a raid damages it: up to 10, 30, 60 and 100% of
the maximum in raids 1 to 4 (7.2). Integrity 0 is a lost campaign.

### 3.5 Stationing and netruns
- Each operative is **stationed** at HQ or at a claimed site (`stationCap` 1 operative per site, HQ unlimited). A new
  campaign and every recruit start at HQ.
- **Launch** a netrun from the station at a site next to it. From HQ an operative may also run **remote** at any open
  site next to a claimed site, which adds `remoteHeat` Heat.
- **Advance.** When a street is won the site is claimed (assets from the banked fights; the next tier opens) and the
  runner may advance into it. No raid starts until that choice is made.
- **Restation** (on the map only) costs Heat (`restationHeat`) or rising credits (`restationCost` + `restationStep` per
  paid move since the last raid) unless the pin rule (`pinRule`) frees it. After a raid, everyone may regroup once for free.
  If no operative can launch, everyone may fall back to HQ for free.
- A lost runner leaves a dormant tap: the site stays claimed with nobody stationed.

### 3.6 Profile, saves, restart
Any move can be saved and loaded. Saves carry a version; a save from another version is refused with the reason. A
fight or a raid can restart from its start (same seed). A session log records the moves.

---

## 4. The street (a netrun)

### 4.1 Shape
A site visit is one street: `streetDepth` (8) layers (`hqDepth` at the Corp HQ, `reclaimDepth` for a reclaim) of
`streetMin`..`streetMax` nodes (2 to 4), each linked forward to one to three nodes of the next layer; every node of a
layer is reachable. The last node is a SERVER RACK (the BLOCK SERVER boss at the Corp HQ); layer `rackMid` holds a mid
RACK. Elites appear on layers `eliteFrom`..`eliteTo` (`elitePct`, more at the first raid mark), one MAINFRAME on layers
`mfFrom`..`mfTo`, more MAINFRAMEs (`mfExtraPct`) and TERMINALs (`terminalPct`) in layers with two or more fights. Each
fight node has a corp wheel: tier 1 uses the three basic wheels; tier 2 and up use every wheel, at most `archMax` of
each. From tier 2 a layer may hold a counter wheel (`counterPct`), never the only way through.

### 4.2 Run health
The runner starts at `runHp<class>` (Fixer 33, Gunner 30, Hacker 27, Sapper 30) plus `runHpPerLv` (2) per level above
1, less the max-health cost of a unique in the deck, and carries it over the whole street: **no refill**. It heals at a
MAINFRAME (a patch: `patchHeal` for `patchCost`, `patchStep` more each time), a TERMINAL (`termHeal`) and the mid RACK
(`rackHeal`).

### 4.3 Fights and rewards
A won fight pays credits for segments held over the per-type cap (`creditsPerSeg`, at most `creditsOverCap`); an elite
or the mid RACK adds `heatElite` Heat. The reward is 3 cards (`rewardClass` of them from the runner's class pool; rarer
when rich: elites and racks), 2 implants after an elite or rack, a POWER pick on the last tier 3 RACK (`bossPrep`) and the
unique roll there.

In a new campaign each corp wedge of an elite or rack fight has 2 less health on the first street (`first_street_elite_hp`);
from the second street on, and on a later recruit's first one, they are as strong as ever. Eight rare powers (AMPLIFIER,
CAPACITOR, CARRIER, DEADLINE, DEEP SCAN, INCUBATE, MOMENTUM, SIDE EFFECT) cost 0 and draw 1 when played; CAPACITOR gives 1
more energy and DEEP SCAN 1 more card each turn, SIDE EFFECT deals 2 (`content/config/fw_card_changes.tres`).

### 4.4 Uniques and implants
Every tier 3 RACK visit counts toward the unique roll; the chance is `uniquePct1/2/3` (33 / 66 / 100 %), one per
campaign (`uniquePerCampaign`); the offer (`uniqueOffer` uniques) leads with the build that dominates the deck. A unique
is a standing power with a cost (junk cards, max health, ...). Implants are passive items; each has a price by value
that never rises. Both are listed in Appendix A.2 and A.3.

### 4.5 MAINFRAME and TERMINAL
A MAINFRAME offers 3 cards (flat price per rarity, `priceCard<rarity>`), one implant for sale, upgrades (+ then ++,
rising per operative use), removals (rising, never below 6 cards), transforms, implant upgrades (rising per implant
upgraded) and patches. The first visit of a tier 1 site gives one free card action. A TERMINAL offers an implant, a heal,
or two free upgrades.

### 4.6 Prices
Repeatable actions rise per use; cards cost a flat price per rarity; implants are priced by value and never rise;
uniques have costs. There are no hired guns.

### 4.7 Banking and loss
Credits and fights are unbanked until a RACK banks them (and the deck as it stands). A lost fight loses the unbanked loot
and adds `heatDeath` plus tier Heat. The safety net (once per campaign) restores the deck of the last bank; otherwise
the operative is **lost for good** (runner loss is permanent).

---

## 5. Operatives

### 5.1 Model
Each operative has their **own deck**, a class, rolled traits, starter weapons, a level, XP and talents. At the start you
pick 2 of the rolled operatives; recruits join from the map (free while the cell is short of `crewPlaces` (4), else
`recruitCost` credits). Losing an operative is permanent. Between raids an operative keeps level, XP, talents, their
starter weapons' stars and their best merged drafted weapons (one more with PACK RAT).

### 5.2 Classes
There are four classes: Fixer, Gunner, Hacker and Sapper. Each has a netrun passive, a starter deck, a class card pool
and a raid role (Appendix A.11). A class is a weapon type plus a card type that work together.

### 5.3 Weapons and merging
Weapons are drafted and bought (Armory, resupply, lockers). Three copies of the same weapon at the same star merge into
the next star (two with ARMORER); a starter counts and is the survivor. A star 4 result costs `s4Fee` credits. Merges
can be done at any time on the city map and in raid setup.

---

## 6. The build: cards, implants, uniques

There are 12 **builds** (card families with a capstone, support implants, an answer set and the corp wheel that counters
them). Every build must be winnable and every build countered; the corp's counter wheels exist for that. Reference
decks per build and tier (`ref_decks`) are the tuning target: an OK reference deck should win, losing 10 to 20 %; an
overpowered deck losing 0 to 5 % is fine. Build diversity levers are in the data (`levers.json`). Lists: Appendix A.1,
A.2, A.3, A.11.

---

## 7. Raids

The corp breaks into one of our sites, and we buy time in the streets until the evidence there has burned. The rules
are the browser build's (J2.13), ported step for step; every table and text in full: `docs/design/raid_breach/RAID_RULES.md`
(where its numbers differ, the data holds). Numbers: `content/config/raid_b.tres`, `raid_b_after.tres`, `raid_b_ground.tres`.
The designer has not played the raid in the game yet.

### 7.1 When, and which
- A raid is called when Heat crosses a mark: 25, 50, 75 and 100 bring raids 1 to 4. There is **no raid inside a
  street**: it waits until the street ends (after the claim and the advance choice).
- After a **fight lost against the boss** raid 4 comes again, however high the Heat is. Each further raid 4 has
  `late_evidence` (12) more to burn.
- Raids 1 to 3 come for one site: one we hold that they have not come for yet, more often one with a long border.
  Raid 4 comes for **two of our sites, then our HQ**. Holding nothing, our HQ is what they want. Only raid 4 is HARD.
- Site, streets and column are drawn from the campaign's seed and the ground we hold, never from what we bring.

### 7.2 What is at stake
- **In raids 1 to 3 the site they come for is lost, however well we do,** in raid 4 every place they
  reach. What we save is our HQ: evidence that has not burned when they arrive costs it health (3.4). All burned: nothing.
- Each step burns 1 evidence; in raid 4 1 for each of the three places that still stands. To burn: `evidence` +
  `wave_evidence` (45, 106, 124, 222 for raids 1 to 4) and `per_block` (2) for each block of their way outside our ground.
- The cost falls along the marks `bands` (66, 75, 83, 92% burned), straight between them, from the raid's full price
  `full` (10, 30, 60, 100% of the HQ's health) through 75, 50, 25 and 10% of it to 0.

### 7.3 Ground, posts and what is in hand
- **Ground:** blocks are ours, DMZ (they touch ours) or the corp's. Pieces go on our ground, `outside` (2) a raid in the DMZ.
- **Posts:** whoever is stationed at a site we hold is posted there; the others are posted before the first piece is
  placed. One of them holds the site they come for. A site gives its ability only with somebody there (at most two of a kind count):

| Site | With somebody there |
|---|---|
| FREIGHT YARD | Once a raid a container on any street near the site: one unit out, the street shut. |
| HARBOR | A boat takes 2 evidence away whenever a new group comes; bridges can be raised every round. |
| MARKET | One free roadblock a round, thrown up right at them: whoever stands beside it is held 3 steps. |
| POWER STATION | Every trap lasts 1 step longer (FALSE ORDERS: 1 block further). |
| GARAGE | One more roadblock a round, one more may move, and a truck needs 2 steps longer for any. |
| RADIO MAST | 2 more traps a round for the DMZ, and traps there do not count. |

- **The crew brings the traps,** for the whole raid. In raids 1 to 3 the ability works for whoever holds the site, in
  raid 4 for everybody at one of the three places, in the streets round it; there each one's traps go only in those streets.

| Class | Brings | Ability |
|---|---|---|
| SAPPER | FOAM, CAR FIRE, 1 roadblock | One more roadblock a round. |
| GUNNER | 2 JAM | One more roadblock may move a round. |
| HACKER | FALSE ORDERS, BLACKOUT | One more FALSE ORDERS and one more piece in the DMZ. |
| FIXER | a copy of a trap the others bring | Once a raid a sprung trap is ready again. |

- **Roadblocks:** `roadblocks` (2) come each round, at most `roadblocks_held` (3) wait in hand.
- **Talents** work in the streets of the district where their owner is posted, and in the DMZ beside it.
- **Cards:** from raid 2 on three are dealt and one may be burned while they walk, then it is gone for the campaign: ROAD
  SPIKES (all held 3 steps), FALSE ALARM (all but trucks back 3 blocks), ACCELERANT (5 steps burn double), REROUTE (move 2
  traps), KILL SWITCH (the first unit is out).
- **Bought for one raid,** each dearer than the last: up to 3 roadblocks (8 credits, +4) and 2 traps (20, +10). They
  are bought on the city map while the raid waits, and can be given back until it begins.

### 7.4 A raid
Three groups come, each at its own gate. Before each one time stands still and we **plan**; then we press RUN and they walk.
- **Planning:** roadblocks on streets, traps on corners (one a corner, none on a site), at least 2 blocks from every unit.
  They must keep a way through, trucks too. A piece of this planning can be taken back.
- **While they walk:** spring a trap, a container or a bridge at any time; once a round place a held roadblock and a held
  trap, and move a roadblock up to 4 blocks.
- **The next group** comes when somebody crosses the round's line (and we had a piece to use on them) or after `clock`
  (10) steps, in raid 4 after `last_clock` (7) or as soon as the place it was sent to has fallen.
- **RUN stops** only when there is something to do: a piece that would catch somebody or is at its best, a trap about to be
  cut, somebody about to reach a site, a new round, a question. It never stops without a reason.
- **The end:** they stand in the site (in raid 4 in our HQ), or all has burned. When nobody can be there in time any
  more, the rest burns at once.

| Unit | What it does |
|---|---|
| SCOUT | Stops at a trap and cuts it in 3 steps. |
| TROOPER | No tricks. |
| RAM TRUCK | Smashes a roadblock in 2 steps, for all behind it. No alleys. |
| BIKE | 2 blocks a step; stops at a trap. |
| COMMANDER | Units within 3 blocks of it shake off a hold after 1 step and never walk back, until it is held itself. |

They always take the quickest way; ties go to the lower corner number, then the lower street number.

### 7.5 Pieces and combos
Nothing we place kills. It delays them or turns them back; only a container or two pieces together take a unit out.

| Piece | What it does |
|---|---|
| ROADBLOCK | Everybody but a truck goes round it. |
| JAM | Holds everybody on its corner 2 steps and shuts it. A bike twice as long. |
| FOAM | Holds everybody on its corner and those beside it 3 steps. A truck twice as long. |
| FALSE ORDERS | Everybody on its corner walks 3 blocks back. |
| CAR FIRE | Shuts its corner 3 steps, for whoever is not there yet. |
| BLACKOUT | 2 blocks round, for 3 steps, they walk every other step only; a scout finds nothing. |
| Container, bridge | On the map. The container takes one unit out and shuts its street for good; a raised bridge is shut 2 steps. |

30 **combos** work from the start (`content/raid_b/combo_*.tres`); 12 have a name on the board, such as WIPEOUT (FOAM
on a bike: it is out), STAMPEDE (FALSE ORDERS with the way ahead shut: twice as far) or CRUSH (a container on those
held: all of them out). The **upgrades** (four at most, ranks I to III) are won: one of three before the first raid (asked after the
first run), for a site of tier 2 or 3, and for a very good raid. Weapons and traits are out of new campaigns; the Armory sells
roadblocks and traps for a single raid.

### 7.6 Stay behind
When they stand at a site with evidence left, whoever holds it is asked: get out, or stay. Staying burns `stay` (10%)
of all evidence at once, and they are **caught**: gone for good. It is asked only when it would change what we lose.
In raid 4 it is asked at every place that falls; whoever gets out goes on to our HQ and helps there. Whoever holds our
HQ in raid 4 is caught, too, when under 66% has burned.

### 7.7 After a raid
- The site (in raid 4 each that fell) is **lost**, with its ability and everything of ours on its ground.
  If all has burned, its blocks are left as DMZ, and the next site we take beside them brings them back.
- HQ health is taken (3.4). A clean raid 4 gives `clean_back` (5%) back. Heat does not change.
- Roadblocks and unsprung traps on ground we keep are still there next time. What was bought is gone.
- **Keep one:** one of the raid's up to three best plays may stay in its streets for the rest of the campaign, where it
  happened or at another place that takes it. Or none stays. Only places in the streets of that raid are offered.

| A play with | Leaves |
|---|---|
| a container, CAR FIRE | DEAD END: this street and the one beside it are walled up. |
| FALSE ORDERS | ONE WAY: up to 4 streets in a row cannot be walked from one end. |
| JAM, FOAM | RUBBLE: each street at this corner takes 3 steps. |
| BLACKOUT | GRIDLOCK: this corner and those beside it, 4 at most, hold them 2 steps. |
| a roadblock put up or moved while they walk, a gate, a bridge | STEEL GATE over our border: shut, it opens and shuts once a round. |

- A container on a truck leaves its WRECK in the street for good. No work may leave them without a way; what stands on
  lost ground is lost.

### 7.8 What the screen says (binding)
- The raid is played on the one city. No forecast and no outcome is told before a click, and no hint at a combo.
- Said is **why something may not be done**, and whom a trap would leave out, as a mark on the unit.
- After the raid the last sheet tells what burned, what was lost and which combos there were, one line each.

### 7.9 The campaign's side
A finished raid is one input of the campaign: the list of what the player did in it. The campaign plays it again
itself and takes over the result (`RaidBFought`), so a save stays a seed and its moves. The port's earlier grid raid
(rounds of 8 ticks, weapons, routes) is retired; its code stays for the golden runs, its lists are A.8 to A.10.

---

## 8. World & Narrative

### 8.1 Tone map
| Tone | Where | Voice |
|---|---|---|
| Tech-Noir | City, Cell, operatives, narration | Street Merc (operatives) |
| Anarchic Punk | Combat, Terminal events, deals gone wrong | — |
| Transhumanist Dread | The overarching story, implants, the AI twist | AI Observer |
| — | Corporate messages, raid warnings, data dumps | Corpo |

Original slang lexicon (living list): *leash* (a subscription implant), *subbie* (the corp word for a customer, and a street
insult), *bricked* (an implant shut off for non-payment), *ghosting* (running without leaving traces). Do not borrow slang
from existing cyberpunk IP.

### 8.2 The Cell & DISPATCH
The player is the Cell's unseen leader. Orders come through **DISPATCH**, an encrypted handler everyone assumes is human.
DISPATCH is a rogue AI using the Cell to destroy its competitors, with hidden clues across campaigns. DISPATCH text is
always a clean CRT terminal feed.

### 8.3 Solace Biosystems (the first corporation)
Solace sells software for life-critical implants as the **Continuum** subscription; prices rose and missed payments get
implants bricked. One corporation at a time: Solace first, the others hibernate. Fight wheels, plans, doctrines and units
are **generic content** every corporation can use; Solace identity comes through art (corp color and material). The Bloom
remains a street look owned by the art pass; it has no rules. All corp HQ fights and designs are stubbed until the
Solace design pass. Final server in the old design: the Genome Core.

### 8.4 Story and delivery
Story beats, voice and Terminal events are kept from the earlier design where they do not depend on retired rules
(`docs/design/v2/GDD_v2_archived.md` sections 8.4 to 8.6). Events are reworked at the port's last slice.

---

## 9. UX & Visual Direction
- The art pass owns the look. `docs/STYLE_GUIDE.md` and `docs/ART_BIBLE.md` carry a banner: their combat and raid
  sections describe retired screens until the designer approves the picks in `docs/design/campaign_b/ART_CANDIDATES.md`.
- **9.1 Fight readability:** the exact forecast, unusable cards red with the reason, no hidden information.
- **9.2 Raid readability:** see 7.8.
- **9.3 Heat feedback:** Heat shows in the world (alarm beacons, then searchlights, then police lights as bands rise;
  distortion pulses when a mark is crossed), never as a HUD tint. A full-screen glitch is an Options extra, off by default.
- **9.4 Input:** hover for previews and right-click to inspect; Space ends the turn, Z or Ctrl+Z undoes, number keys play
  cards. Red is reserved. Text scale and high contrast are deferred until gameplay is final. Mouse and keyboard only, English only (designer 2026-12-30).

## 10. Audio
Kept from the earlier design: a click for each wheel step, a heavy hit on a take, music by context (HQ and city lo-fi,
netrun dark ambient or synthwave, combat synthwave, raids industrial), full voice for story beats. The sound pass comes
after gameplay is final.

---

## 11. Economy & balancing
- **Credits** are the one currency. Sources: fights, banked streets, a HAGGLER's traps in a raid. Sinks: shop prices (4.6),
  recruits, restation, weapon purchases and the star 4 fee.
- **Tuning method.** Reference decks per tier (`ref_decks`) and reference crews (`ref_crews`) are the target; strength
  rows are tier-only. Tune the data, never the code, and never off a player's build.
- **Open (PORT_SPEC section 10):** can a campaign afford an OK reference deck by tier 3? Known tuning gaps: OK decks lose too
  much health late; FIRE is weak against seals; VIRUS and ENERGY are weak at the boss; BLOCK boss fights run long.
- **Pacing:** a campaign of several hours.

## 12. Technical architecture (summary)
Data driven, three layers (data, pure rules, views); `ProtoRng` streams; a closed vocabulary of operations; an importer
(`tools/import_b/import_b.gd`) and golden parity runs against the prototype. Full text: `docs/TECH_SPEC.md`.

## 13. Open items
The designer's open questions live in `docs/DECISIONS.md` ("Open questions for the designer") and PORT_SPEC section 10.
Those that touch this document: the designer's verdict on the raid once it is played in the game; the `maskTypes` default (item 5), stale text strings in the export (`export_info.json` warnings), and the prototype and
code disagreements logged under G5C.

---

## Appendix: content lists (generated)

Generated from `tools/proto_web/export/data/*.json` (build `v50-2 (2026-11-16)`), the same data the importer (`tools/import_b/import_b.gd`) turns into `content/b/`, whose counts and hash `check_import.gd` verifies against it. Never edit by hand: change the data and regenerate. Names are the game words of `docs/design/campaign_b/NAME_MAP.md`. **A.8 to A.10 list the retired grid raid,** as do the raid halves of the texts in A.11.

### A.1 Cards (180)

| Class | Cards | common | junk | rare | start | uncommon | unique |
|---|---|---|---|---|---|---|---|
| FIXER | 32 | 10 | 0 | 7 | 0 | 15 | 0 |
| GUNNER | 31 | 13 | 0 | 7 | 0 | 11 | 0 |
| HACKER | 33 | 13 | 0 | 6 | 0 | 14 | 0 |
| SAPPER | 32 | 11 | 0 | 7 | 0 | 14 | 0 |
| (neutral) | 35 | 22 | 0 | 4 | 0 | 9 | 0 |

- **FIXER, common:** ANCHOR, BARBED WIRE, BARRICADE, BATTERY, BULKHEAD, DYNAMO, FLYWHEEL, GUARD, SANDBAG, TIME LOCK
- **FIXER, rare:** AEGIS, DISCHARGE, FUSION CORE, IRON CURTAIN, LOCKDOWN, METRONOME, OVERWATCH
- **FIXER, uncommon:** ABLATIVE, BASTION, BUFFER, BULWARK, CATALYST, COUNTERMEASURE, DISARM, GRID TIE, MIRROR PLATE, OVERDRIVE, REACTOR, SIPHON, SPILLWAY, SURGE, TEMPO ENGINE
- **GUNNER, common:** BURST, CROSSFIRE, DAISY CHAIN, FOLLOW-UP, FRACTURE, LASER SIGHT, OPPORTUNIST, OVERCLOCK, PINCER, RICOCHET, SHOVE, SHRAPNEL, SPLICE
- **GUNNER, rare:** CROSSHAIR, GUN LINE, KILLZONE, RAMPAGE, REDLINE, SUPPRESSION, WARPATH
- **GUNNER, uncommon:** COVERING FIRE, DOMINO, EXPLOIT, FOCUSED FIRE, HARDPOINT, LOCK-ON, MOMENTUM, PINPOINT, SALVO, SIGHTLINE, SNOWBALL
- **HACKER, common:** ARCHIVE, DEADLOCK, DETONATE, DOSSIER, JAM, MIND MELD, PROBE, PROFILE, SIGNAL LOSS, SPLICE, SPOOF, TAG, WEAKEN
- **HACKER, rare:** BROADCAST, DEATH WARRANT, KILL LIST, LOCKDOWN, SPOTLIGHT, STALL
- **HACKER, uncommon:** COLLECTOR, CORDON, DATA SPIKE, DISARM, EXECUTE, EXPLOIT, FLATLINE, HUNTER-KILLER, RECYCLE, REVERSE, SHOCK, SIGHTLINE, SOFT SPOT, TETHER LINE
- **SAPPER, common:** EXPOSE, INCUBATE, RUST BOMB, SCATTER, SHORT FUSE, SHRAPNEL, SLOW BURN, SPORE, TIME LOCK, VIRUS, WORM
- **SAPPER, rare:** CASCADE FAILURE, CONTAGION, DEADLINE, FIRESTORM, OPEN WIDE, PANDEMIC, ROOTKIT
- **SAPPER, uncommon:** ACID CHARGE, BARRAGE, CLUSTER CHARGE, COUNTERMEASURE, FALLOUT, NECROSIS, OUTBREAK, ROT, RUPTURE, SHOCKWAVE, SIGHTLINE, TIME BOMB, TOXIN, TRIPWIRE
- **(neutral), common:** AUDIT, BLACKOUT, BOOTSTRAP, CALIBRATE, CALIBRATION, DEBUG, DEEP SCAN, FEINT, FIELD REPAIR, FIREBREAK, HOT BOOT, LEECH, OVERLOAD, PATCH, SALVAGE, SANCTUARY, SCRAMBLE, SHRED, SKIM, SLEDGE, SWEEP, SYSTEM CALL
- **(neutral), rare:** ACID RAIN, CONVERGENCE, ORBITAL STRIKE, OVERFLOW
- **(neutral), uncommon:** BREAKWATER, DEFRAG, DISSOLVE, FACTORY RESET, FALSE FLAG, FEEDBACK LOOP, HIJACK, RECURSION, TRIANGULATE

### A.2 Implants (53)

| Implant | Rarity | Price | Build |
|---|---|---|---|
| ACID TIP | uncommon | 16 | VIRUS |
| ANTIBODY | uncommon | 14 | DRAW |
| AUTO-DOC | uncommon | 16 | BLOCK |
| AUTOLOADER | uncommon | 18 | FIRE |
| BACKDOOR | common | 10 | VIRUS |
| BLAST DOORS | uncommon | 18 | BLOCK |
| BUFFERED CACHE | uncommon | 15 | DRAW |
| CAPACITOR | rare | 28 | ENERGY |
| CHAIN REACTOR | uncommon | 16 | CHAIN |
| CLUSTER PACK | uncommon | 16 | SPLASH |
| OVERCLOCKED CORTEX | uncommon | 17 | FIRE |
| DEAD MAN'S SWITCH | common | 9 | FIRE |
| DEEP WELL | common | 10 | ENERGY |
| DEMOLITIONS | uncommon | 16 | DELAY |
| DOSSIER CHIP | uncommon | 15 | MARK |
| SHROUD EMITTER | uncommon | 15 | ENERGY |
| ETCHING ACID | common | 10 | DELAY |
| FAILSAFE | uncommon | 18 | DISABLE |
| TRASH FILTER | common | 12 | DRAW |
| FUSE WIRE | uncommon | 15 | DELAY |
| GHOST POINTER | uncommon | 16 | FIRE |
| GYRO STABILIZER | common | 10 | POINTER |
| HAIR TRIGGER | uncommon | 16 | CHAIN |
| HEATSINK | rare | 24 | BLOCK |
| HOLLOW POINT | common | 10 | CHAIN |
| HOT STREAK | uncommon | 17 | CHAIN |
| IRON HIDE | rare | 22 | BLOCK |
| LEDGER CHIP | uncommon | 14 | ENERGY |
| EXPOSURE LENS | uncommon | 15 | SPLASH |
| LIVE WIRE | common | 9 | FIRE |
| LONG NUDGE | common | 9 | POINTER |
| MARKSMAN CHIP | common | 10 | MARK |
| MOMENTUM CELL | uncommon | 17 | CHAIN |
| NEURAL CACHE | uncommon | 20 | DRAW |
| OVERCHARGE | common | 9 | BLOCK |
| OVERSEER | common | 10 | POWER |
| OVERVOLT | rare | 24 | ENERGY |
| PARALLAX | uncommon | 16 | POINTER |
| PLAGUE VECTOR | uncommon | 17 | VIRUS |
| PLATED CHASSIS | uncommon | 15 | BLOCK |
| POWER CELL | rare | 26 | POWER |
| PRIMED | common | 9 | DRAW |
| PYRE | uncommon | 16 | VIRUS |
| REGULATOR | uncommon | 15 | ENERGY |
| ROOT ACCESS | uncommon | 16 | DISABLE |
| SHAPED CHARGES | uncommon | 17 | SPLASH |
| SLEEPER CELL | rare | 26 | FIRE |
| SNAP NUDGE | common | 9 | POINTER |
| SNARE | common | 10 | DISABLE |
| THORN COAT | uncommon | 14 | POWER |
| TRACKER | uncommon | 15 | MARK |
| VIRAL LOAD | common | 10 | VIRUS |
| ZERO DAY | rare | 30 | ENERGY |

### A.3 Uniques (14)

| Unique | Build | Class | Cost |
|---|---|---|---|
| KINETIC WALL | BLOCK | FIXER | adds 1 GLITCH junk payload to your deck when you take it |
| UNBROKEN LINE | CHAIN | GUNNER | the corp wheel has HARDEN (untouched corp segments gain integrity at END TURN) |
| DEAD HAND | CLASS | SAPPER | playing it costs you 1 health |
| DEAD AIR | DISABLE | HACKER | your first implant is switched off in every fight |
| DOUBLE TAP | DELAY | SAPPER | the corp escalation starts 1 turn earlier in every fight |
| ECHO CHAMBER | POWER | FIXER | your max health is 4 lower on every street while it is in your deck |
| FIRST STRIKE | ENERGY | FIXER | your max health is 3 lower on every street while it is in your deck |
| CROSSFIRE NEXUS | FIRE | GUNNER | the corp retakes 1 more segment a turn in every fight |
| MASTER KEY | CLASS | HACKER | you start every fight FRAGILE 2 (segments you take enter with less integrity for 2 turns) |
| SPREADING BRAND | MARK | HACKER | you start every fight STATIC 1 (your payload damage is lower on the first turn) |
| PLAGUE HEART | VIRUS | SAPPER | adds 1 GLITCH junk payload to your deck when you take it |
| TARGETING SUITE | POINTER | GUNNER | playing it costs you 1 health |
| WILDFIRE | SPLASH | SAPPER | every corp segment has 1 more integrity in every fight |
| TWIN SOUL | DRAW | HACKER | you start every fight TRACED (the first segment the corp takes costs double health) |

### A.4 Junk (6)

| Junk | Rule |
|---|---|
| BURN | Junk. Cannot be played. If it is in your hand at END TURN you lose 1 health, then it goes to the discard. RECYCLE exhausts it for energy and payloads. |
| DEAD CODE | Junk. Cannot be played and does nothing: it only fills a hand slot, then goes to the discard and comes round again. SWEEP, DEFRAG and RECYCLE exhaust it. |
| GLITCH | Junk. Cannot be played. Exhausted (gone for the fight) when you end a turn holding it. RECYCLE turns it into fuel. |
| HANDSHAKE | Junk. Costs 1 and does nothing, but while it is in your hand you must play it before any other payload this turn (the answers SWEEP, DEFRAG and RECYCLE may go first). Exhausted when played. |
| LEAK | Junk. Cannot be played. For each LEAK in your hand at END TURN your weakest segment (lowest integrity, ties: lower index; a SEALED one is skipped) loses 1 integrity, never below 1: it cannot cost you a segment. Then it goes to the discard. The forecast names the segment. SWEEP, DEFRAG and RECYCLE exhaust it. |
| TOLL | Junk. Cannot be played. While it is in your hand each of your other payloads costs +1 (all TOLLs together add at most 1; the answers SWEEP, DEFRAG and RECYCLE are not taxed). SWEEP, DEFRAG and RECYCLE exhaust it. |

### A.5 Statuses (25)

| Status | Holder | Side | Text |
|---|---|---|---|
| ADAPT | wheel | buff | The wheel resists the damage source that dealt the most last turn (payload, area, fire or virus): hits of that source deal 1 less (at least 1). Mix your damage. |
| ANTIVIRUS | wheel | buff | A virus tick on this wheel deals at most 1. |
| BRITTLE | seg | debuff | Damage beyond what breaks it carries to its corp neighbor with the lower index. Stacks = turns left. |
| CORRODE | seg | debuff | Loses 1 integrity per stack at every END TURN (ignores shields) until it is taken. |
| ENRAGE | wheel | buff | The corp gains +1 protocol damage each time you play a POWER (permanent for the fight). Shown: the bonus so far. |
| EXPOSED | seg | debuff | Takes +50% damage from your payloads and area damage (rounded up). Stacks = turns left; loses 1 each END TURN. |
| FOCUS | runner | buff | +1 damage on every payload hit per stack, for the rest of the fight. |
| FRAGILE | runner | debuff | Segments you take enter with 1 less integrity (at least 1). Stacks = turns left. |
| HARDEN | wheel | buff | Every corp segment that was not damaged this turn (your turn and the END TURN) gains 1 integrity at END TURN. |
| JAMMED HAND | runner | debuff | You draw 1 fewer payload next turn per stack. |
| PLATING | runner | buff | Each of your segments gains +1 integrity per stack at END TURN. Loses 1 stack each time the corp retakes one of yours. |
| YOUR WALL | wheel | buff | A bar you raised between two of your own neighboring segments, for the corp's next END TURN: its protocols cannot reach across it (NODE reach). |
| REBOOT | seg | debuff | A key segment you took: it returns to the corp when the counter reaches 0, unless both its neighbors are yours (then the counter waits at 1). |
| REBOOT | wheel | buff | A key segment you take comes back to the corp 3 END TURNs later unless both its neighbors are yours. |
| SEALED (quarantined) | seg | buff | Sealed for your whole next turn: immune to all damage and all statuses (they neither land, tick nor expire), cannot be taken or targeted, its protocol and counterattack do not run. It cannot be sealed again right after. |
| SHROUD | runner | buff | The next health you would lose is prevented, 1 per stack. |
| STATIC | runner | debuff | Your payload damage is 25% lower (rounded up, never below 1). Stacks = turns left. |
| STUN | seg | debuff | Its next protocol does not run. It cannot be stunned again for 1 END TURN after that. |
| TEMPO | runner | buff | The first payload each turn costs 1 less. |
| TETHER | seg | debuff | When this segment takes damage, the corp segment 6 places round the wheel takes the same. Stacks = turns left. |
| THORNS | runner | buff | A corp protocol that damages one of your segments takes 1 per stack back (the segment that ran it). |
| THROTTLED | runner | debuff | You have 1 less energy next turn per stack. |
| TRACED | runner | debuff | The next health you lose is doubled, then this clears. |
| WALL | wheel | buff | A bar between two neighboring corp segments for your whole next turn: nothing you do crosses it (virus and marks spreading, splash, BRITTLE carry, TETHER, DEAD HAND, TIME BOMB splash). You can still target either side directly. |
| WEAKENED | seg | debuff | Its protocol deals 1 less damage. Stacks = turns left; loses 1 each END TURN. |

### A.6 Corp wheels (29), segment types and plan steps

| Wheel | Plan | Counters | Layout |
|---|---|---|---|
| BERSERKER [counters: POWER] | berserk | POWER | TURRET:4,NODE:4,RELAY:1,ICE:1,CACHE:1,SPAWNER:1 |
| BLOCK SERVER | None |  | CORE:1,TURRET:3,FIREWALL:1,SPAWNER:2,ICE:1,RELAY:1,NODE:2 |
| BREACHER [counters: BLOCK] | None | BLOCK | TURRET:4,NODE:3,FIREWALL:1,ICE:1,RELAY:1,CACHE:1 |
| BUNKER [counters: BLOCK] | bunker | BLOCK | FIREWALL:2,NODE:4,TURRET:2,RELAY:2,ICE:1,CACHE:1 |
| CITADEL [counters: SPLASH] | citadel | SPLASH | FIREWALL:3,NODE:3,TURRET:2,RELAY:2,ICE:1,CACHE:1 |
| DEFUSER [counters: DELAY] | None | DELAY | CACHE:3,NODE:3,TURRET:2,ICE:1,RELAY:1,SPAWNER:1 |
| DRAIN [counters: ENERGY] | None | ENERGY | CACHE:3,NODE:3,TURRET:2,FIREWALL:1,RELAY:1,SPAWNER:1 |
| FAILOVER [counters: DISABLE] | None | DISABLE | NODE:4,TURRET:3,ICE:2,RELAY:1,SPAWNER:1 |
| FIREBREAK [counters: CHAIN] | None | CHAIN | FIREWALL:2,NODE:4,TURRET:2,ICE:1,SPAWNER:1,CACHE:1 |
| FIREWALL [counters: FIRE] | firewall | FIRE | NODE:3,FIREWALL:3,TURRET:2,ICE:1,RELAY:1,CACHE:1 |
| GYRO | gyro |  | NODE:4,TURRET:3,ICE:2,RELAY:1,SPAWNER:1 |
| GYRO-LOCK [counters: POINTER] | None | POINTER | SPAWNER:3,NODE:3,TURRET:2,ICE:1,RELAY:1,CACHE:1 |
| IMMUNE SYSTEM [counters: VIRUS] | immune | VIRUS | ICE:3,NODE:3,TURRET:2,RELAY:2,CACHE:1,FIREWALL:1 |
| LANDFILL [counters: DRAW] | landfill | DRAW | CACHE:3,NODE:3,TURRET:2,RELAY:2,SPAWNER:1,ICE:1 |
| MIMIC [counters: CHAIN] | mimic | CHAIN | NODE:4,ICE:2,TURRET:2,RELAY:2,CACHE:1,FIREWALL:1 |
| MIRROR [counters: SPLASH] | None | SPLASH | ICE:3,NODE:3,TURRET:2,FIREWALL:1,RELAY:1,CACHE:1 |
| NOISE [counters: SPLASH] | noise | SPLASH | CACHE:2,NODE:3,TURRET:3,ICE:2,RELAY:1,FIREWALL:1 |
| NULL FIELD [counters: POWER] | None | POWER | ICE:3,NODE:3,TURRET:2,RELAY:1,SPAWNER:1,CACHE:1 |
| PHOENIX [counters: FIRE] | phoenix | FIRE | RELAY:3,NODE:4,TURRET:2,ICE:1,CACHE:1,SPAWNER:1 |
| PILEDRIVER [counters: BLOCK] | piledriver | BLOCK | TURRET:4,NODE:3,FIREWALL:2,RELAY:1,CACHE:1 |
| PURGE DAEMON [counters: MARK] | None | MARK | RELAY:2,NODE:4,TURRET:2,ICE:1,CACHE:1,FIREWALL:1 |
| QUARANTINE [counters: VIRUS] | None | VIRUS | FIREWALL:2,NODE:4,TURRET:2,ICE:2,RELAY:1 |
| SHATTER [counters: POINTER] | shatter | POINTER | SPAWNER:3,NODE:3,TURRET:3,ICE:1,RELAY:1,CACHE:1 |
| SWARM | swarm |  | SPAWNER:4,NODE:4,TURRET:1,RELAY:1,CACHE:1 |
| THROTTLE [counters: DRAW] | None | DRAW | CACHE:2,NODE:3,TURRET:3,ICE:1,RELAY:1,FIREWALL:1 |
| TRACER [counters: ENERGY] | tracer | ENERGY | NODE:4,TURRET:3,ICE:1,RELAY:2,CACHE:1,SPAWNER:1 |
| TSUNAMI [counters: BLOCK] | tsunami | BLOCK | NODE:4,TURRET:2,ICE:2,RELAY:1,SPAWNER:1,CACHE:1 |
| VAULT [counters: ENERGY] | vault | ENERGY | NODE:3,TURRET:3,FIREWALL:2,ICE:1,RELAY:1,SPAWNER:1 |
| WARDEN [counters: DELAY] | warden | DELAY | FIREWALL:3,NODE:3,TURRET:2,RELAY:2,ICE:1,CACHE:1 |

| Segment type | Integrity | Protocol | Text |
|---|---|---|---|
| CACHE | 2 | LOCKOUT | You draw 1 fewer payload next turn. |
| CORE | 8 | OVERRIDE | +1 integrity to every corp segment and 2 damage to each of your neighbors. |
| FIREWALL | 4 | SCRUB | Clears all virus from itself and its corp neighbors; +1 integrity to each corp neighbor. |
| ICE | 6 | INFECT | 1 virus on each of your neighbors (it ticks 2 a turn). |
| NODE | 4 | TRACE | 1 damage to each of your segments within 2. |
| RELAY | 4 | REPAIR | +2 integrity to each corp neighbor. |
| SPAWNER | 5 | REINFORCE | 2 damage to each of your neighbors, then takes back one of them with 3 or less integrity left (the weaker; ties: lower index): it becomes corp, but does nothing until the next END TURN. |
| TURRET | 5 | VOLLEY | 3 damage to each of your neighbors. |

| Plan step | Name |
|---|---|
| bn | DUMP BURN |
| ca | LOCK ON |
| ch | CHARGE |
| cr | CRUSH |
| dc | DUMP DEAD CODE |
| fr2 | FRACTURE AND SUMMON |
| frg | FRACTURE |
| gl | DUMP GLITCH |
| hs | DUMP HANDSHAKE |
| lk | DUMP LEAK |
| pg | PURGE |
| rt | SUMMON |
| sh | SHIELD UP |
| sig | SIGNATURE: CRUSH |
| sl | SEAL |
| sls | SEAL AND STRIKE |
| st1 | STRIKE |
| st2 | BIG STRIKE |
| st3 | HEAVY STRIKE |
| stat | STATIC BURST |
| stt | STATIC THEN HIT |
| tcs | TRACE AND STRIKE |
| thr | THROTTLE |
| tl | DUMP TOLL |
| trc | TRACE |
| wa | LOCK WAVE |
| wl | WALL |
| wv | WAVE |

### A.7 Strength rows (tier only)

| Row | buff | counter | crush | esc | flip | hit | hp | p4 | plan | pro | seal | seq | shield | wall | waveB | waveL | waveS |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | [] | 1 |  | 0 | 0 | 0 | 1 |  | 0 | 0 |  | 0 | 0 |  |  |  |  |
| 2 | [] | 1 |  | 0 | 0 | 0 | 3 |  | 0 | 0 |  | 0 | 0 |  |  |  |  |
| 3 | [] | 1 |  | 0 | 0 | 0 | 2 |  | 0 | 0 |  | 0 | 0 |  |  |  |  |
| 4 | [] | 2 | 10 | 3 | 1 | 0 | 6 |  | 0 | 0 |  | 0 | 0 |  | 3 | 4 | 3 |
| 5 | [] | 2 | 12 | 3 | 1 | 0 | 12 |  | 1 | 1 | 2 | 1 | 0 | 1 | 4 | 5 | 3 |
| 6 | [] | 2 | 14 | 2 | 2 | 0 | 20 |  | 1 | 1 | 2 | 1 | 0 | 2 | 4 | 6 | 4 |
| boss | [] | 2 |  | 0 | 0 | 0 | 14 |  | 0 | 1 | 2 | 1 | 0 | 2 |  |  |  |
| elite |  | 1 |  |  |  |  | 3 | True |  |  |  |  |  |  |  |  |  |

### A.8 Raid kit

**Weapons (25)**

| Weapon | Rarity | Cost | Roles |
|---|---|---|---|
| Barrier Kit | common | 2 | BLOCK |
| Monoblade | uncommon | 3 | SNIPE |
| Bounty Carbine | uncommon | 3 | ECON |
| Bulwark Plate | uncommon | 3 | BLOCK |
| Shaped Charge | uncommon | 3 | BLOCK, BOMBARD |
| Overload Coil | uncommon | 3 | SNIPE |
| Crossroads Cannon | uncommon | 3 | SNIPE |
| Drone Swarm | uncommon | 3 |  |
| Flak Cannon | rare | 4 | BOMBARD |
| Flamer | common | 2 | BOMBARD |
| Grenade Launcher | uncommon | 3 | BOMBARD |
| Jammer Rig | uncommon | 3 | SLOW |
| Pulse Lance | rare | 3 | SHRED |
| Lane Gun | common | 2 |  |
| Long Rifle | rare | 4 | SNIPE |
| Marksman Rifle | uncommon | 3 | SNIPE |
| Mortar Tube | uncommon | 4 | BOMBARD |
| Nail Gun | common | 2 | BLOCK |
| Suppressed Pistol | common | 2 |  |
| Pulse Beam | uncommon | 3 | SNIPE |
| Rail Rifle | uncommon | 3 | SNIPE |
| Breach Shotgun | common | 3 | SNIPE |
| Slick Grenade | uncommon | 3 | SLOW, BOMBARD |
| SMG | common | 2 |  |
| Razor Wire | common | 2 | BLOCK |

**Mods (11)**

| Mod | Cost |
|---|---|
| Flak Rounds | 2 |
| Tungsten Rounds | 3 |
| Belt Feed | 2 |
| Chokepoint Sights | 3 |
| Hot Load | 3 |
| Hair Trigger | 4 |
| Long Barrel | 2 |
| Shred Rounds | 3 |
| Sticky Rounds | 2 |
| Lone Wolf Rig | 4 |
| Scatter Round | 4 |

**Devices (11)**

| Device | Job |
|---|---|
| Barricade | stops the column |
| Beacon | boosts damage |
| Decoy | draws ranged fire |
| Repair Drone | mends barricades |
| Gate | redirects at a crossing |
| Lure | catches ground units |
| Relay Mast | +reach for neighbors |
| Mine | one big burst |
| Sentry | a gun beside the road |
| Shock Fence | chips every unit |
| Tar | slows the column |

**Emplacements (6):** CACHE, FIREWALL, NODE, RELAY, SPAWNER, TURRET

### A.9 Corp units, doctrines, chains, roles

| Unit | Health | Speed | Text |
|---|---|---|---|
| Bike | 7 | 2 | 2 cells a tick. Smashes a barricade for 1. |
| Drone | 5 | 1 | Flies over barricades and claymores. |
| EMP Drone | 8 | 1 | Flies over barricades and devices. Every tick it hits the operator holding a TECH weapon NEAREST to it in reach (any operator if none holds one; a DECOY in reach first): that operator loses shots and jams. |
| Flanker | 6 | 1 | Enters 4 cells before the Safehouse on a path in round 3+ (round 2+ in your first raid) and walks back toward the entrance, shooting the operator nearest to it in reach every tick (it loses shots). It never reaches the core and leaves at round end. A DECOY in reach takes its fire. |
| Heavy | 18 | 1 | Armor 1: every hit does 1 less unless it ignores armor. Smashes a barricade for 3. |
| Mortar | 10 | 1 | Walks 1 cell a tick and shells the operator NEAREST to it in reach and every operator within 1 cell of it (a DECOY first). Smashes a barricade for 1. |
| Riot | 11 | 1 | Armor 2: 1- and 2-damage hits do nothing unless they ignore armor. Smashes for 2. |
| Sniper | 7 | 1 | Walks 1 cell a tick and shoots every tick: it hits the operator NEAREST to it in reach (GHOST last; a DECOY in reach first); that operator loses shots (DUG IN armor resists). Smashes a barricade for 1. |
| Trooper | 8 | 1 | Walks 1 cell a tick. Smashes a barricade for 1. |
| Wrecker | 12 | 1 | Smashes ONE device within 1 cell each tick (3 damage) and must stop to do it: it does not move on until no device is left in reach. Smashes a barricade for 2. |

| Doctrine | Text |
|---|---|
| Armored | Riots (armor 2) replace some Troopers, Troopers replace Bikes: 1-damage hits do nothing. Bring HEAVY, AP or BLACKOUT. |
| Blitz | Bikes replace some Troopers, plus one more Bike each wave: fast units. Bring jams, barricades and reach. |
| Flanking | Three Flankers every round from round 2 (every raid): they come in from behind and shoot the operator nearest to them, so the back line is not free. Bring a DECOY, a rear guard, a SENTRY or reach. |
| Jamming | EMP Drones replace some Troopers and Bikes: they fly over devices and barricades and suppress your TECH operators first. Bring a DECOY, shoot them early, or win with damage that needs no jam. |
| Shelling | Mortars replace some Troopers: they shell the operator nearest to them and everyone linked to it, so clumping is punished. Spread out (no LINKS), keep reach, or give them a DECOY. |
| Siege | Snipers replace some Troopers and Wreckers replace the Bikes: Snipers pin your nearest operator, Wreckers smash your devices. Bring reach, DUG IN, a DECOY, and kill Snipers first. |
| Standard | The plain column. |
| Swarm | Drones replace some Troopers and each Heavy splits into a Bike and 2 Drones: many small units. Bring AUTO and EXPLOSIVE. |

| Chain | Text |
|---|---|
| BLOCK + MEND | A mended block heals +1 more for each unit pressing it that tick (up to 3) and hits every smasher for 2 (ignores armor). |
| ECON + COMBO | A kill on a unit any chain touched, by an operative with an ECON source, pays +2 credits. |
| HELD + BOMBARD | A splash, blast or mine on a HELD unit (stopped at a block, tarred, jammed, lured, redirected) deals x2, and +1 for each other held unit on its cell (up to +3). |
| PIN + SNIPE | A SNIPE hit on the HELD front unit of a path deals +6. A Heavy resists SNIPE (-1) until it is exposed or stripped. |
| REDIRECT + HELD | A unit sent onto another path by a Gate loses 1 move, so it is HELD on the longer way (the chains above then apply). |
| SHRED + ANY | A unit hit by a SHRED source is EXPOSED for the round: every OTHER source deals +75% (rounded up) to it. |
| SUPPORT + REACH | A SNIPE or BOMBARD weapon whose reach (from a Spotter, Uplink, Beacon or Relay Mast) covers 2 paths it could not cover without it deals +1 a hit. |

| Role | Meaning |
|---|---|
| BLOCK | stops the front (barricades, walls, bulwark) |
| BOMBARD | area damage: weak per target, strong on a bunched or held group |
| DAMAGE | plain damage: no role of its own |
| ECON | pays for kills and savings |
| MEND | keeps blocks standing (repair drone, mender) |
| REDIRECT | changes where units walk (gate, lure) |
| SHRED | exposes targets: every other source then deals more |
| SLOW | holds units in the kill zone (tar, jams, stun, sticky rounds, lure) |
| SNIPE | high single-target damage; full value on a pinned front unit |
| SUPPORT | buffs neighbors and reach (relay, spotter, beacon, decoy) |

### A.10 Raid layouts (16)

| Layout | Size | Paths | Note |
|---|---|---|---|
| Straight avenue | 9x5 | 1 | one path, one straight street: the plain case |
| Bridge chokepoint | 11x7 | 2 | every path crosses one bridge cell; water on both sides is no-build |
| Corner L | 9x7 | 1 | the HQ in a corner, one long L-shaped approach along two edges |
| Four-way crossing | 9x9 | 3 | a street crosses another in the middle of the map, a third joins from the south |
| Dense downtown | 11x9 | 4 | four paths over a street grid, many crossings |
| Fan | 11x7 | 3 | three entries merge into one final stretch |
| Parallel streets | 9x5 | 2 | two streets side by side that never cross; they meet only at the HQ |
| Ring road | 9x9 | 3 | the HQ sits in the center, a ring road around it, three entries on three edges, two spokes; the ring is two-way |
| Short rush | 9x5 | 1 | the entry is only four cells from the HQ: little time, little road |
| Four-entry siege | 11x9 | 4 | four entries from two edges (west and north) closing on one HQ |
| Split | 11x9 | 2 | one entry splits into two approaches that reach the HQ from opposite sides |
| Dead-end spur | 9x5 | 1 | a straight avenue with side-street stubs units never use |
| Tall and narrow | 5x9 | 2 | a 5 x 9 map: two streets merging near the HQ at the bottom |
| T junction | 9x7 | 2 | a stem from the south meets a main street and they share the last stretch |
| Wide and flat | 13x4 | 2 | a 13 x 4 map: two long streets, little room between them |
| Winding street | 9x7 | 1 | one long serpentine street, more than twice the width of the map |

### A.11 Classes, builds, talents, traits

| Class | Netrun passive | Starter deck |
|---|---|---|
| Fixer | Block payloads (GUARD, BULWARK) also give +1 integrity. | GUARD, BATTERY, SURGE, BASTION |
| Gunner | The first CHAIN payload (FOLLOW-UP, EXPLOIT, MOMENTUM) each turn counts its condition as met. | FOLLOWUP, OVERCLOCK, DAISY, PINCER |
| Hacker | MARK payloads (TAG, EXECUTE, DETONATE) cost 1 less. | TAG, DETONATE, SPLICE, JAM |
| Sapper | DELAY payloads (TIME BOMB, TIME LOCK) fire 1 END TURN sooner. | TIMEBOMB, TIMELOCK, WORM, VIRUS |

| Build | Class | Countered by |
|---|---|---|
| BLOCK | FIXER | breach |
| CHAIN | GUNNER | firebreak |
| DELAY | SAPPER | defuse |
| DISABLE | HACKER | failover |
| DRAW | HACKER | throttle |
| ENERGY | FIXER | drain |
| FIRE | GUNNER | firewall |
| MARK | HACKER | purge |
| POINTER | GUNNER | gyrolock |
| POWER | FIXER | null |
| SPLASH | SAPPER | mirror |
| VIRUS | SAPPER | quar |

| Talent | Text |
|---|---|
| AP ROUNDS | Its hits ignore armor. |
| BANKER | Raid interest cap +2 (once per crew): spend less, earn more; the credits come home to the Workshop. |
| CHAIN RUNNER | Netrun: +1 energy for each segment you take, in every fight while this operator is in your crew (holders stack). Raid: +1 damage on every hit against a unit that was already hit this round. |
| CLOSE QUARTERS | Sapper: +2 damage on hits within 1 cell of its own cell. Partners: BRAWLER (Shotgun, Monoblade, Flamer), BREACHER. |
| CROSS-TRAINED | Learns one more trait (named on the offer). |
| HOLLOW POINTS | +1 damage per hit. |
| EXECUTIONER | A hit that leaves a unit at 2 hp or less kills it. |
| FORTIFIER | Barricades on nodes within 1 of its spot +3 hp. |
| HAGGLER | Fixer: every weapon, device and mod in the raid shops costs 1 less (at least 1), once per crew. Partners: BANK, WIDE (many cheap buys). |
| HEADHUNTER | Its first kill each round pays 2 credits. |
| SECOND HOLSTER | Holds one more weapon. |
| FAST LEARNER | Earns double XP. |
| MENDER | Fixer: every barricade within 2 cells of it mends 1 hp a tick (to the hp it had at the start of the round). Partners: FORTRESS (Bulwark Plate, Barrier Kit), a Repair Drone, FORTIFIER. |
| OVERRIDE | +1 damage to a JAMMED unit, every hit. |
| OVERSEER | Fixer: devices right next to it (the TINKER reach, 1 cell) work as if a TINKER stood beside them (MINE +3, SHOCK +2, TAR +1, SENTRY +1, a DECOY's first shot free). Counts once with TINKER. Partners: ENGINEER, KILLZONE. |
| PACK RAT | Keeps one more drafted weapon of any star at the end of a raid (a merged weapon is kept anyway, 1 per operator): it starts the next raid on it. With weapon lockers: its locker also holds one unequipped spare. |
| OVERPENETRATION | Each hit also deals 1 to every unit on the node behind the target. |
| QUICK DRAW | One more action on tick 1. |
| RANGE FINDER | Gunner: no LONG-band damage penalty at any reach. Partners: NEST (Rail Rifle, Long Rifle, Marksman Rifle), LONG SHOT. |
| LONG ARM | +1 reach. |
| RESONANCE | Its splash hits deal +1 for each other unit on the node (up to +3). |
| LONG SHOT | +2 damage on hits at 4 or more nodes from the target. |
| EXTRA MAG | +1 shot for each shooting weapon. |
| SHRAPNEL | Sapper: its splash and blast damage +2. Partners: KILLZONE (GL, Flamer, Mortar Tube, Shaped Charge), DEMOLITION. |
| SIGNAL BOOST | Jams +1 and jam reach +1. |
| SKEET | +2 damage on Bikes and Drones. |
| STAR POWER | Its weapons count one star higher. |
| STATIC BURST | Hacker: each unit its jam hits also takes 2 (ignores armor). Partners: LOCKDOWN (Jammer Rig, Arc), BLACKOUT, OVERRIDE. |
| SWARM TACTICS | Hacker: its AUTO weapons fire +1 shot for each other operator within 2 cells who holds an AUTO weapon (up to +3). Partners: WIDE (SMG, Lane Gun, Bounty Carbine), VOLLEY, a SPOTTER. |
| TANK BUSTER | +2 damage on Heavies and Riots. |
| TRAINER | Every fielded operator earns +1 XP a round. Partners: LEARN, the training sink, a long campaign build. |
| VETERAN HANDS | Gunner: +1 damage a hit per star above 1 of the weapon (a star 3 weapon +2, a star 4 +3). Partners: TALL, STAR POWER, a MASTER, the merge sink. |

| Trait | Text |
|---|---|
| BRAWLER | +1 damage on units within 1 cell of its cell. |
| COOL HAND | Its first shot each round goes to the toughest unit in reach, ×2. |
| CROSSFIRE | +1 damage a hit while it stands within 1 cell of a crossing or chokepoint. Partners: FORTRESS, KILLZONE, the Crossroads Cannon. |
| DEMO | Barricades from its weapons +3 hp; splash and blasts +1 damage. |
| GHOST | May set up inside the no-go zone. |
| INVESTOR | Raid interest cap +1 for each INVESTOR in the crew. Partners: BANK, BANKER, the Vault. |
| LONER | +1 damage and +1 reach while no other operator stands within 2 cells (alone on its stretch of road). Partners: NEST, the Lone Wolf Rig mod, a Relay Mast. |
| MASTER | A weapon it holds ALONE counts one star higher (a second weapon takes that away). |
| OPPORTUNIST | +1 damage to a unit that is jammed, slowed (TAR, LURE, Slick) or held at a barricade. Partners: LOCKDOWN, FORTRESS, KILLZONE. |
| OVERCLOCK | Acts twice on tick 1. |
| POINT MAN | +2 damage on hits on the lead unit (the corp unit farthest down the track). |
| SCAVENGER | +1 credit for each kill it lands. |
| SPOTTER | Operators on the spots next to it get +1 reach. |
| STEADY | +1 reach. |
| STOIC | +1 armor against suppression (Snipers, Mortars, EMP Drones, Flankers cost it fewer shots). Partners: LOCKDOWN vs JAMMING, NEST vs SHELLING. |
| TINKER | Devices within 2 cells of its cell work harder: MINE +3, SHOCK FENCE +2, TAR +1 skipped move, SENTRY +1 damage, a DECOY takes no damage from the first shot each round. |
| TWO-GUN | Holds 2 weapons; both fire. |
| WIRED | Jams +1; every unit its other weapons hit is jammed too. |
