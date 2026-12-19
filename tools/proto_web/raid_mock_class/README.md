# Raid Mock P: Class Installations

Browser page `index.html` (open it directly; no server). Rules: `class_sim.js` (deterministic, every number in `LEVERS` at the
top). Play from node: `node_api.js`. Bots and the balance bench: `bal.js`. Hidden prices: `price.js`. Checks: `node check.js`
(exit 0 = pass). How the mock got here, and every bench table: `HISTORY.md`.

## How to play
1. **Setup.** Pick a class, click rooftops to place the installations (free, as often as you like); click a SAPPER, then a
   street, to aim its first trap. Place the one BARRICADE on any street (B, then the street): every drawn route shows its length now and
   with it. Start runs wave 1 at once.
2. **A wave plays out by itself** until every corp unit has routed home, taken an outpost or reached the site. 7 to 10 waves by
   map, a pause between them.
3. **At a pause** (the last three: first LEAVE, or HOLD one of two waves), take 1 of the offers (one per class, and a fusion when one is
   ready) and keep one other for the next pause, spend up to 2 relocations (move an installation or the barricade, block or clear a
   wreck), aim traps, place signs, and Run (Space).
4. **Raids are never won.** Every corp unit you rout burns evidence. The burn still to go when the raid ends sets the penalty;
   none to go = CLEAN EXIT.
5. **Read the map:** drawn routes, traps (ARMED / re-arms N), sign arrows, outposts (red = taken), burned streets (+N), WRECKS, the
   outpost a wave marches on (red ring), gold T
   HUNTERs, the NEEDED mark (in units) and the penalty marks on the burn bar, the wave track under it.

Keys: 1-6 take an offer (a capstone: the key takes WIDE, Shift + the key TALL), R reroll, B barricade, L leave, H hold the PLAIN wave,
Shift + H the HARD wave, U undo, Space run.

## Current rules

### Evidence, the bar and the outcome
- Each rout (morale 0) burns 1 / (the raid's corp units, known at the start) of the evidence. A hunter that finishes its hunt
  escapes and leaves the unit total. Nothing else burns.
- When every unit of the total has been routed the raid ends CLEAN at once with its prizes, riders or not.
- The burn needed is counted in units ("16 of 18 needed"): the share needed x the raid's units, rounded up. Equal numbers always mean clean,
  whether a rout, a pick or a unit leaving the total made them equal, and a bar once met stays met.
- The share needed starts at 86% of the units. Every family's step 2 lowers it 6%, its capstone 9% more, never under 50%. Each
  FORENSICS not routed trims those depth cuts by 60%.
- The share of the needed burn still to go sets the outcome: none = CLEAN EXIT; under 25% = INTEGRITY LOSS; 25%+ = ELITES (the
  next netrun has more elites); 50%+ = WOUNDED (the next netrun starts at 75% health); 75%+ = OPERATIVE LOST. Penalties stack
  downward, and every tier costs HQ integrity (10 x the share, rounded up).

### The exit ladder
- The last three pauses on every map (after waves 7-9 of 10 on RIVER, 5-7 of 8 on GRID, 4-6 of 7 on PLAZA) ask LEAVE or HOLD
  before anything else. The buttons state what the rules will do, never what is likely. Late waves rise in danger; the final push
  is the hardest.
- LEAVE ends the raid at the tier the burn still to go gives right now (clean once a wave's routs have met the bar) and keeps
  every banked prize.
- **HOLD chooses the wave you get.** Two real waves are on the map and in the panel, each with its units, entries, drawn routes and prize: both
  have the same number of units, and both come from the seed, the map and the commander, never from your build. PLAIN: one entry, mostly
  patrols, morale x2, the smaller prize. HARD: 2 other entries, more of the commander's counters and (in a hunter's wave) a HUNTER, morale
  x2.8, the better prize. The final push is a choice too.
- Get through the wave and its prize is banked, and its routs improve your tier. A unit at the site in a held wave costs one tier more than
  leaving would have (ELITES when leaving was clean), and every banked prize.
- Prizes (PLAIN or HARD): third from last INTEL or BIG SALVAGE (120 credits); second from last SALVAGE (60 credits) or CARD PICK; final push
  REPAIR (HQ gets 3 integrity back) or RARE CARD.
- **The final push comes in two beats**: its squads, then 14 ticks later the outpost veterans (topped up from the squads to at least 2) by the
  approach where the fewest units were routed this raid. Its morale per unit is never under the wave before it.
- After the last wave the raid ends at the tier of the burn still to go, with every prize kept.
- Before the exit opens a unit at the site ends the raid at the tier of the burn still to go.
- Undo takes a HOLD back until you Run.

### Installations
| class | base action |
|---|---|
| GUNNER | every 3 ticks: a 1-tick pin and 3 morale on a unit another class is holding, else the unit nearest the site, on its streets |
| SAPPER | 2 traps on streets round its rooftop (one aimed, then the busiest): the first unit across is frozen 3 ticks and loses 2 morale; the trap re-arms after 5 ticks and at every pause |
| HACKER | every 6 ticks: jams the unit nearest the site on its streets 3 ticks, 1.5 morale; places the false signs SIGNAL picks give |
| FIXER | slows units on its streets 20% |

- Placement is free at setup. Each pause has 2 relocations: a move, a SHIELD, or the barricade, a wreck blocked or cleared costs one. Moving a
  HACKER takes its signs down.
- Stops never pile over 16 ticks on a unit, nor over 12 ticks on one street (STOP SPENT). Slows do not multiply: the strongest
  counts in full, each other source adds 15% of its depth. A held unit (stopped or slowed) loses 0.05 morale a tick.
- A routed unit running home takes 1.5 morale from each corp unit it passes (ROUT CASCADE).

### Upgrades
- Each pause offers one pick per class: a family's next step, up to its capstone at step 3. A family you hold is 5.5 times as
  likely to come up as one you do not. 2 rerolls a raid (3 on RIVER), never refunded by Undo.
- **Keep one offer.** After the pick, one untaken offer can wait: it is an extra offer at the next pause only, its rider with it, and its
  family is not dealt a second time beside it. A kept
  offer cannot be kept again.
- Step 1 already does what the family does, at a weak size; steps 2 and 3 scale it (x0.35 / 1.7 / 4.2 of the picks' average strength:
  common 1, uncommon 2, rare 3).
- **The capstone is a choice of two effects**, WIDE (reach, more units, more streets) or TALL (one street or one unit, much harder).
  Both lower the bar by the same 9%. The flat TALL hits are 10 to 14 morale, and every TALL has a verb of its own.
- AIM takes extra morale from a HELD unit: one another class is slowing, stopping or freezing (or was within the last 2 ticks), or one on
  a false sign. The hold counts only when the holding class has an upgrade of its own. The AIM and HOT TALL capstones work only on
  held units. AIM's own crit chance stops at 50% on other units.
- A family in all 4 classes unlocks one DOCTRINE, a small bonus of the axis you hold most picks in.

| family | class | axis | a first common pick | WIDE capstone | TALL capstone |
|---|---|---|---|---|---|
| FOLLOW-UP | GUNNER | STOP | stop +0.65 ticks, +1 unit per use, +0.41 morale per stop, cooldown 2 | adds: the base pin hits every unit on its streets and reaches +1 street | adds: the base pin (one unit) holds +5 ticks, and no unit behind it on the street can pass it |
| HOT | GUNNER | BREAK | +0.35 morale per tick on its streets | adds: its morale loss reaches +1 street | adds: the base shot leaves PANIC (12 morale per tick for 9 ticks) that jumps to the next unit on the street when the unit routs, only on a held unit |
| AIM | GUNNER | BREAK | +0.33 morale per shot, +0.41 more on a unit another class is holding, 3% chance of x2, reach +1, cooldown 2 | adds: the base shot hits 1 more unit, and the AIM shot reaches +1 street | x8: the base shot comes 1 tick sooner and always crits for 8 times the morale, and what it takes past 0 hits the next unit on the street, only on a held unit |
| DELAY | SAPPER | MISDIRECT | +2 detour traps | adds: +6 traps, and every trap of this class also turns the frozen unit back (a detour) | x2: its traps re-arm 2 times as fast; a unit a trap turns back loses 10 morale, and the units behind it on the street turn back with it |
| BLAST | SAPPER | TRAP | +2.06 morale per freeze, freeze +1.71 ticks, +1 trap | adds: +3 traps, and a trap freezes every unit on its street and on the streets next to it | x3: its traps re-arm 3 times as fast, the one unit a trap freezes loses 14 more morale, and if that routs it the trap is armed again at once |
| VIRUS | SAPPER | SLOW | +0.02 morale per tick on the units it slows, slow +10%, lingers +0.77 ticks, reach +1 | adds: its field reaches +2 streets | x6: on the trapped streets themselves its field takes 6 times the morale per tick, and a unit carries that dose on while the slow lingers |
| SIGNAL | HACKER | MISDIRECT | a unit that takes a sign is jammed +1.52 ticks, +3.99 morale on a unit that takes a sign, +2 signs per pick, sign reach +1 | adds: +8 signs for every HACKER | adds: a unit that takes a false sign loses 10 more morale, and the next unit to reach that junction follows it, even a NAV |
| JAM | HACKER | STOP | stop +0.65 ticks, +1 unit per use, +0.41 morale per stop, cooldown 2 | adds: the base jam hits +3 units and reaches +2 streets | adds: the base jam (one unit) takes 12 more morale, and when it ends it jumps to the next unit on the street |
| HAYWIRE | HACKER | BREAK | +1 unit per use, +0.94 morale on a unit it walks back, walk-back +1.35 ticks, cooldown 4 | adds: it walks back +3 units per use and reaches +1 street | adds: a unit it walks back loses 12 more morale and drags back every unit it passes |
| CHILL | FIXER | SLOW | +0.06 morale per tick on the units it slows, slow +11%, lingers +0.56 ticks, reach +1 | adds: its field and the base slow reach +2 streets | x5: on the streets round its own rooftop its field takes 5 times the morale per tick, and each unit is frozen 4 ticks the first time it steps there |
| MARK | FIXER | SUPPORT | reach +1, x1.11 from every effect | adds: the marks reach +2 streets | adds: +80% vulnerability on the one marked unit nearest the site; when it routs, every unit on its street loses 10 morale |
| REWIRE | FIXER | SUPPORT | reach +1, x1.17 action rate for allies | adds: its reach grows by 2 streets | adds: +80% action rate for the allies whose rooftop shares a junction with it, and when one of them routs a unit it is ready to act again at once |

### Fusions
Six pairs of families of different classes each own a FUSION: a pick that adds one new effect. When both families of a pair reach step 2, its
fusion joins the next pause's offers, in a slot of its own beside the four, and stays there until you take it. Up to 2 a raid. It uses the
pause's pick, lowers no bar, may carry a rider, cannot be kept, and a reroll leaves it. Each is stronger on the streets round a junction that
rooftops of its two classes share. The page never says which pair becomes what before it is offered.

| fusion | pair | effect |
|---|---|---|
| DEAD END | DELAY + SIGNAL | adds: when a unit takes a false sign, or a detour trap turns one back, every corp unit on that street and the streets next to it loses 12 morale (18 where a SAPPER's and a HACKER's rooftops share a junction) |
| BLACK ICE | VIRUS + CHILL | adds: a unit slowed by a SAPPER's and a FIXER's field at once loses 1.5 morale per tick (2.5 where a SAPPER's and a FIXER's rooftops share a junction) |
| LIVE WIRE | BLAST + REWIRE | adds: a trap that goes off, frozen unit or not, also takes 26 morale (36 where a SAPPER's and a FIXER's rooftops share a junction) from every unit on its street and the streets up to 2 away |
| LOCKJAW | FOLLOW-UP + JAM | adds: a pin or a jam that ends takes 6 morale (10 where a GUNNER's and a HACKER's rooftops share a junction) |
| TURNCOAT | AIM + HAYWIRE | adds: when HAYWIRE turns a unit back, every corp unit on its street and the streets next to it loses 26 morale (36 where a GUNNER's and a HACKER's rooftops share a junction) |
| COVER FIRE | HOT + MARK | x3 (x4 where a GUNNER's and a FIXER's rooftops share a junction): gunfire on marked units takes that many times the morale |

### Riders
About half of the strong offers (step 2 or deeper, or rare) carry a RIDER: taking the pick adds 2 named corp units (3 on a
capstone) to a named later wave: one before the exit opens (every raid plays those), else the next wave. They are the counter of the offer's own axis: MISDIRECT brings NAV, SLOW SPRINTER, TRAP SWEEPER,
STOP HARDENED, BREAK DISCIPLINED, SUPPORT FORENSICS. Riders are extra: outside the unit total, and routing them burns nothing.

### The corp
| unit | rule |
|---|---|
| PATROL | plain walker |
| NAV | ignores false signs and detour traps, strips the signs it passes (counters MISDIRECT) |
| SPRINTER | slows bite 5% as hard (SLOW) |
| SWEEPER | sets traps off without being frozen (TRAP) |
| HARDENED | immune to stops for 24 ticks from the start of each stop (STOP) |
| DISCIPLINED | ignores 81% of morale damage, cannot be walked back directly (BREAK) |
| FORENSICS | not routed, it trims the depth cuts (depth) |
| HUNTER | walks to the nearest working installation and switches it off for the wave and 2 more |

- Every wave has its units, morale, armor and speed fixed by the map. The corp never reads your build.
- **Commanders** each lean on two counters. LOCKDOWN (HARDENED, DISCIPLINED): from wave 4 one class is switched off each wave; the
  tray shows this lock and the next 2. At a pause 1 relocation SHIELDS one installation of the locked class for the next wave (one
  a wave); no HUNTER comes in a wave that locks the GUNNERs. DECOY (NAV, FORENSICS): ghost groups walk beside the real ones until
  their first junction. OVERWATCH (SPRINTER, NAV): a helicopter square halves what your installations do inside it. SIEGE
  (SWEEPER, SPRINTER): trap freezes last half as long.
- **Outposts.** A unit that reaches one takes it and leaves; it comes back in the final push's second beat. From the next wave a rising
  share of each squad enters at taken outposts, with x1.2 morale. Wave 1 takes none. From the pause after wave 3 each outpost still
  standing raises one offer by a rarity step.
- **The opening.** Waves 2 and 3 march on one outpost (ringed on the map), not on the site, strong enough to take it unless you
  guard it. Once it has fallen, the rest of that wave that reach it leave the map; they still count in the raid's units.
- **The barricade.** One, placed at setup on any street (free to move there; 1 relocation at a pause). The corp's routes count its street
  80 longer, so they go round when another way is shorter; units that still walk the street walk its real length. It never seals. Placing it, or
  a wreck move, shows each route's length now and after.
- **Burned streets and wrecks.** Each rout makes its street count 12 longer for the corp's routes from the next wave, up to 24: at 24
  the street is a WRECK and stays one. At a pause one relocation BLOCKS a wreck (60 longer still) or CLEARS it (its burned length
  and its block drop to 0, which invites the corp back). Nothing is ever sealed, and the walk itself is never longer.

## Levers (`class_sim.js` LEVERS)
| group | levers |
|---|---|
| burn and outcome | `EVIDENCE`, `BURN_TARGET`, `BURN_BASE_CUT`, `BURN_MIN`, `DEPTH_CUT`, `FORENSICS_CUT`, `FORENSICS_MIN`, `TIERS` |
| exit ladder | `EXIT_LAST` (how many pauses), `ARRIVE_STEP` and `ARRIVE_CLEAN` (the share an arrival in a held wave adds), `CHOICE` (the PLAIN and the HARD wave), `PUSH` (the second beat), `PRIZES`, `VALUE` (what an ending is worth: the bots and the bench only) |
| waves | `LAYOUTS` (per map and wave: `n`, `morale`, `armor`, `speed`), `WAVE`, `EARLY`, `HEAT`, `HEAT_X`, `UNIT`, `HUNTER`, `OUTPOST`, `OUTPOST_MORALE`, `OPENING`, `BURNED`, `WRECK`, `BARRICADE` |
| commanders | `CMD_MIX`, `CMD_LEAN`, `CMD_SHARE`, `CMD_MORALE`, `LOCK_FIRST`, `LOCK_SHOW`, `SHIELD_COST`, `SIEGE_X`, `OW_SIZE`, `OW_HALF`, `DECOY_GHOSTS` |
| base actions | `GUN_*`, `TRAP_*`, `HACK_*`, `SIGN_*`, `FIX_SLOW`, `MOVES_PER_PAUSE`, `STOP_MAX`, `STOP_STREET`, `SLOW_FLOOR`, `SLOW_STACK`, `HELD_MORALE`, `CASCADE_MORALE` |
| upgrades | `FAM` (each piece: a + b x strength), `STACK_CURVE`, `STR`, `FAM_CAP`, `CAP_AT`, `CAP` (WIDE) and `CAP2` (TALL), `SYNERGY_CAPS`, `HELD_NEEDS_STEP`, `HELD_LINGER`, `AIM_FREE_CRIT`, `DOCTRINE` |
| offers | `OFFER_W`, `OWN_TILT`, `REROLLS`, `REROLL_PER_WAVE`, `KEEP`, `RIDER`, `FUSION` |
| hidden prices | `PRICE`, `PRICE_REF` |

## Playing from node
```js
const { Game } = require('./node_api.js');
const g = new Game({ seed: 3, layout: 'GRID', commander: 'LOCKDOWN' });
g.legal();    // place / unplace / move / barricade / aim / sign / unsign / shield / block / clear / start / leave / hold / pick / keep / reroll / skip / run / undo
g.apply({ type: 'place', cls: 'GUNNER', block: 7 });      // {ok, error, events, state}
g.apply({ type: 'barricade', street: 'h3_2' });           // legal() lists every street and, where a route changes, its length before and after
g.apply({ type: 'hold', wave: 1 });                       // 1 PLAIN, 2 HARD; or leave: all listed with their outcome text; state.exit.waves shows both
g.apply({ type: 'shield', inst: 'G1' });                  // LOCKDOWN: keep G1 working through the next wave
g.apply({ type: 'pick', offer: 'O2', cap: 1 });           // cap (1 WIDE, 2 TALL) only on a capstone offer
g.apply({ type: 'keep', offer: 'O3' });                   // it comes back once, as K1
g.apply({ type: 'block', street: 'h2_3' });               // or clear: wrecks, one relocation each
g.state();    // everything the screen shows, no projection: state.exit, state.offers, state.commander, state.routes, ...
Game.help();  // every move with its fields
Game.replay({ seed: 3, layout: 'GRID', commander: 'LOCKDOWN' }, g.history());
```

## Bench
`node bal.js 24` runs every bot on 24 deals x 12 cells (layout x commander); `--jobs N` (1-4, default 4) splits the cells over
child processes with the same table. `--from N` starts at deal N, `--bots a,b` picks bots, `--r15` adds the exit, wave choice,
fusion, barricade, outpost, rider, wreck, kept-offer, shield, AIM and capstone reports to a picked list, `--lev PATH=JSON` sets a lever, `--price` re-measures the hidden prices (`node price.js` prints them).
