# Raid Mock P: Class Installations

Browser page `index.html` (open it directly; no server). Rules: `class_sim.js` (deterministic, every number in `LEVERS` at the
top). Play from node: `node_api.js`. Bots and the balance bench: `bal.js`. Hidden prices: `price.js`. Checks: `node check.js`
(exit 0 = pass). How the mock got here, and every bench table: `HISTORY.md`.

## How to play
1. **Setup.** Place the installations on rooftops (free). Aim each SAPPER's first trap. BLOCK or BAIT one street. Pick 1 of the 4
   families shown: its step 1 is installed. Start runs wave 1.
2. **A wave plays out by itself.** A map has 7 to 10 waves.
3. **At a pause** take 1 offer, work 1 street, spend up to 2 relocations, aim traps, place signs, and Run. At the last three pauses first LEAVE, or
   HOLD one of two waves.
4. **Raids are never won.** Every corp unit you rout burns evidence. The burn still to go at the end sets the penalty.
5. **Read the map:** drawn routes, traps, sign arrows, outposts, burned streets (+N), street work, DUG IN marks, shaken units
   (red zigzags), where units went to ground (red diamonds) and THE CORP GOES HERE.

Keys: 1-6 take a family or an offer (a capstone: the key takes WIDE, Shift + the key TALL), R reroll, L leave, H hold the PLAIN wave,
Shift + H the HARD wave, B block, N bait, U undo, Space run.

## Current rules

### Evidence and the outcome
- Each rout burns 1 unit. A rout in a HARD wave burns 1.5. A rider burns 1 as a bonus.
- The burn needed is a share of the raid's units, rounded up. It starts at 80%. Every family's step 2 lowers it 6%, its capstone 9%
  more, never under 50%. Each FORENSICS not routed trims those cuts by 60%. Once met, it stays met.
- A hunter that finishes its hunt escapes and leaves the unit total. When every unit of the total is routed the raid ends clean at once.
- The share of the needed burn still to go sets where you stand: none = CLEAN EXIT; under 25% = INTEGRITY LOSS; 25%+ = ELITES (the next
  netrun has more elites); 50%+ = WOUNDED (the next netrun starts at 75% health); 75%+ = OPERATIVE LOST. Penalties stack downward.
  Every tier costs HQ integrity (10 x the share, rounded up).
- A unit at the site ends the raid where you stand; in a held wave it costs more (below).
- **Surplus burn.** Every 3 units burned past the need raise the next banked prize one rank: INTEL < SALVAGE < BIG SALVAGE < CARD PICK < REPAIR < RARE CARD.

### The two-stage fight
- A unit that falls to half of its morale is **SHAKEN**, once. It runs to the next junction and **goes to ground** there for 6 ticks, or
  until another shaken unit joins it. Then it comes on with the morale it has. If another class
  held it, it stays down 3 ticks.
- Nothing touches a unit from the moment it is shaken until it comes on. It never runs onto the site or an
  outpost: it runs back.
- One hit takes at most 50% of a unit's full morale, or 75% while another class holds it. The rest hits the next unit on the street.
  Damage per tick is free of it.

### The exit ladder
- The last three pauses ask LEAVE or HOLD before anything else.
- **LEAVE** ends the raid one tier milder than you stand, and keeps every banked prize. In INTEGRITY LOSS you keep the tier and lose half
  the integrity. With the burn met you leave clean.
- **HOLD** plays one of two waves, both drawn on the map. They have the same number of units. PLAIN: one entry, mostly patrols, the smaller prize. HARD: the 2 entries nearest the street that
  routed most, more of the commander's counters, morale x2.35,
  sometimes a HUNTER, the better prize.
- Get through the wave and its prize is banked. A unit at the site in a held wave costs every banked prize and one
  tier more than the burn at that moment: ELITES if you stood clean when you held, INTEGRITY LOSS if you met the need in that wave.
- Prizes (PLAIN or HARD): third from last INTEL or BIG SALVAGE; second from last SALVAGE or CARD PICK; final push REPAIR (3 integrity) or
  RARE CARD. After the last wave the raid ends where you stand.
- **The final push comes in two beats**: 14 ticks after the first, the outpost veterans (at least 2 units) enter by the approach where
  the fewest units were routed.

### Installations
| class | base action |
|---|---|
| GUNNER | every 3 ticks: a 1-tick pin and 3 morale on a held unit, else the unit nearest the site, on its streets |
| SAPPER | 2 traps on streets round its rooftop (one aimed, then the busiest): the first unit across is frozen 3 ticks and loses 4 morale; the trap re-arms after 5 ticks and at every pause |
| HACKER | every 6 ticks: jams the unit nearest the site on its streets 3 ticks, 1.5 morale; places the false signs SIGNAL picks give |
| FIXER | slows units on its streets 30% |

- Each pause has 2 relocations. A move or a SHIELD costs one. Moving a HACKER takes its signs down.
- **DUG IN.** An installation that has not moved gains 8% to all its numbers at each pause, up to 24%. Moving it starts again from 0.
- Stops never pile over 16 ticks on a unit, nor over 12 ticks on one street (STOP SPENT). Slows do not multiply: the strongest
  counts in full, each other source adds 15% of its depth. A held unit (stopped or slowed) loses 0.05 morale a tick.
- A routed unit takes 1.5 morale from each corp unit it passes on its way home (ROUT CASCADE).

### Upgrades
- Setup shows 4 families, one per class, from the seed. The one you pick starts at step 1.
- Each pause offers one pick per class: a family's next step, up to its capstone at step 3. A family you own, or the fusion partner of one,
  is 5.5 times as likely to come up. 2 rerolls a raid (3 on RIVER).
- **Act two.** After your first capstone, a family you do not own comes with steps 1 and 2 in one pick, and one of the four offers always
  builds on what you hold: a next step, a fusion or a fusion partner.
- Steps scale the family: x0.35 / 1.7 / 4.2 of the picks' average strength (common 1, uncommon 2, rare 3).
- **The capstone is a choice of two effects**, WIDE (more units or streets) or TALL (one street or one unit, much harder).
- A unit is HELD when another class slows, stops or freezes it (or did within 2 ticks), or it took a false sign. AIM
  takes extra morale from a held unit. HOT TALL needs a held unit, AIM TALL a held or a shaken one.
- A family in all 4 classes unlocks one DOCTRINE, a small bonus of the axis you hold most picks in.

| family | class | axis | a first common pick | WIDE capstone | TALL capstone |
|---|---|---|---|---|---|
| FOLLOW-UP | GUNNER | STOP | stop +0.65 ticks, +1 unit per use, +0.4 morale per stop, cooldown 2 | adds: the base pin hits every unit on its streets and reaches +1 street | adds: the base pin (one unit) holds +5 ticks, and no unit behind it on the street can pass it |
| HOT | GUNNER | BREAK | +0.34 morale per tick on its streets | adds: its morale loss reaches +1 street | adds: the base shot leaves PANIC (12 morale per tick for 9 ticks) that jumps to the next unit on the street when the unit is shaken or routs, only on a held unit |
| AIM | GUNNER | BREAK | +0.33 morale per shot, +0.41 more on a held unit, 3% chance of x2, reach +1, cooldown 2 | adds: the base shot hits 1 more unit, and the AIM shot reaches +1 street | x7: the base shot comes 1 tick sooner and always crits for 7 times the morale, only on a shaken or held unit |
| DELAY | SAPPER | MISDIRECT | +1.91 morale on a unit its trap turns back, +2 detour traps | adds: +6 traps, and every trap of this class also turns the frozen unit back (a detour) | x2: its traps re-arm 2 times as fast; a unit a trap turns back loses 10 morale, and the units behind it on the street turn back with it |
| BLAST | SAPPER | TRAP | +3.49 morale per freeze, freeze +1.71 ticks, +1 trap | adds: +3 traps, and a trap freezes every unit on its street and on the streets next to it | x3: its traps re-arm 3 times as fast, the one unit a trap freezes loses 14 more morale, and if that routs it the trap is armed again at once |
| VIRUS | SAPPER | SLOW | +0.02 morale per tick on the units it slows, slow +10%, lingers +0.77 ticks, reach +1 | adds: its field reaches +2 streets | x6: on the trapped streets themselves its field takes 6 times the morale per tick, and a unit carries that dose on while the slow lingers |
| SIGNAL | HACKER | MISDIRECT | a unit that takes a sign is jammed +1.52 ticks, +3.16 morale on a unit that takes a sign, +2 signs per pick, sign reach +1 | adds: +8 signs for every HACKER | adds: a unit that takes a false sign loses 10 more morale, and the next unit to reach that junction follows it, even a NAV |
| JAM | HACKER | STOP | stop +0.65 ticks, +1 unit per use, +0.4 morale per stop, cooldown 2 | adds: the base jam hits +3 units and reaches +2 streets | adds: the base jam (one unit) takes 12 more morale, and when it ends it jumps to the next unit on the street |
| HAYWIRE | HACKER | BREAK | +1 unit per use, +1.28 morale on a unit it walks back, walk-back +1.85 ticks, cooldown 4 | adds: it walks back +3 units per use and reaches +1 street | adds: a unit it walks back loses 12 more morale and drags back every unit it passes |
| CHILL | FIXER | SLOW | +0.06 morale per tick on the units it slows, slow +11%, lingers +0.56 ticks, reach +1 | adds: its field and the base slow reach +2 streets | x5: on the streets round its own rooftop its field takes 5 times the morale per tick, and each unit is frozen 4 ticks the first time it steps there |
| MARK | FIXER | SUPPORT | reach +1, x1.22 from every effect | adds: the marks reach +2 streets | adds: +80% vulnerability on the one marked unit nearest the site; when it routs, every unit on its street loses 10 morale |
| REWIRE | FIXER | SUPPORT | reach +1, x1.42 action rate for allies | adds: its reach grows by 2 streets | adds: +80% action rate for the allies whose rooftop shares a junction with it, and when one of them routs a unit it is ready to act again at once |

### Fusions
Six pairs of families each own a FUSION, one new effect. When one family is at step 2 and the other at step 1, it joins the next
pause's offers in a slot of its own, and stays until you take it. Taking it also installs the next step of the weaker family. Up to 2 a
raid. The page never says which pair becomes what before it is offered.

| fusion | pair | effect |
|---|---|---|
| DEAD END | DELAY + SIGNAL | adds: when a unit takes a false sign, or a detour trap turns one back, every other unit on that street and the streets next to it turns back too and takes another road (once per unit, never a NAV). They all lose 14 morale (21 where a SAPPER's and a HACKER's rooftops share a junction) |
| BLACK ICE | VIRUS + CHILL | adds: a unit slowed by a SAPPER's and a FIXER's field at once is frozen 3 ticks, once on each street, and loses 1 morale per tick (1.5 where a SAPPER's and a FIXER's rooftops share a junction) |
| LIVE WIRE | BLAST + REWIRE | adds: a trap that goes off sets off every armed trap up to 2 streets away. Each freezes every unit on its street, and they lose 18 morale (27 where a SAPPER's and a FIXER's rooftops share a junction) |
| LOCKJAW | FOLLOW-UP + JAM | adds: when a pin or a jam ends, the unit walks back 2 ticks (once on each street) and loses 5 morale (8 where a GUNNER's and a HACKER's rooftops share a junction) |
| TURNCOAT | AIM + HAYWIRE | adds: when HAYWIRE turns a unit back, every other unit on its street and the streets next to it stops 3 ticks. They all lose 12 morale (18 where a GUNNER's and a HACKER's rooftops share a junction) |
| COVER FIRE | HOT + MARK | adds: every GUNNER's base shot also hits every marked unit, wherever it stands. Gunfire on marked units takes x1.35 morale (x1.8 where a GUNNER's and a FIXER's rooftops share a junction) |

### Riders
About half of the strong offers (step 2 or deeper, or rare) carry a RIDER: taking the pick adds 1 named corp unit (2 on a capstone) to a
named later wave, the counter of the offer's own axis, with half its usual morale. Riders are outside the unit total. Each one you rout
burns 1 unit as a bonus.

### The corp
| unit | rule |
|---|---|
| PATROL | plain walker |
| NAV | ignores false signs and detour traps, strips the signs it passes (counters MISDIRECT) |
| SPRINTER | slows bite 5% as hard (SLOW) |
| SWEEPER | sets traps off without being frozen (TRAP) |
| HARDENED | immune to stops for 24 ticks from the start of each stop (STOP) |
| DISCIPLINED | ignores 86% of morale damage (69% while another class holds it), walks back half as long (BREAK) |
| FORENSICS | not routed, it trims the depth cuts (depth) |
| HUNTER | walks to the working installation nearest the street that routed most, and switches it off for the wave and 2 more |

- The corp never reads your build. The map fixes every wave.
- **Commanders** each lean on two counters. LOCKDOWN (HARDENED, DISCIPLINED): from wave 4 one class is switched off each wave; the
  tray shows this lock and the next 2. At a pause 1 relocation SHIELDS one installation of the locked class for the next wave (one
  a wave); no HUNTER comes in a wave that locks the GUNNERs. DECOY (NAV, FORENSICS): ghost groups walk beside the real ones until
  their first junction. OVERWATCH (SPRINTER, NAV): a helicopter square halves what your installations do inside it. SIEGE
  (SWEEPER, SPRINTER): trap freezes last half as long.
- **Outposts.** A unit that reaches one takes it and leaves; it comes back in the final push's second beat. From the next wave a rising
  share of each squad enters at taken outposts, with x1.2 morale. Wave 1 takes none. From the pause after wave 3 each outpost still
  standing raises one offer by a rarity step.
- **The opening.** Waves 2 and 3 march on one outpost (ringed on the map), not on the site, strong enough to take it unless you
  guard it.
- **Burned streets.** Each rout makes its street count 6 longer for the corp's routes from the next wave, up to 12. The walk itself is
  never longer.
- **Street work.** At setup and at each pause work 1 street. BLOCK: it counts 60 longer. BAIT: it counts as 1 long, burned or not. At most
  2 works stand; a newer one removes the oldest. Nothing is ever sealed.
- **The corp answers the fight.** The street that routed the most units in the last wave is marked THE CORP GOES HERE. The next HUNTER
  walks to the working installation nearest to it.

## Levers (`class_sim.js` LEVERS)
| group | levers |
|---|---|
| burn and outcome | `EVIDENCE`, `BURN_TARGET`, `BURN_BASE_CUT`, `BURN_MIN`, `DEPTH_CUT`, `FORENSICS_CUT`, `FORENSICS_MIN`, `TIERS` |
| exit ladder | `EXIT_LAST` (how many pauses), `LEAVE_STEP` and `LEAVE_HALF` (how much milder LEAVE is), `ARRIVE_STEP`, `ARRIVE_CLEAN` and `ARRIVE_MET` (the share an arrival in a held wave adds), `CHOICE` (the PLAIN and the HARD wave), `PUSH` (the second beat), `PRIZES`, `SURPLUS`, `VALUE` (what an ending is worth: the bots and the bench only) |
| waves | `LAYOUTS` (per map and wave: `n`, `morale`, `armor`, `speed`), `WAVE`, `EARLY`, `HEAT`, `HEAT_X`, `UNIT`, `HUNTER`, `OUTPOST`, `OUTPOST_MORALE`, `OPENING`, `BURNED`, `WORK` |
| two stages | `SHAKE` (when a unit is shaken, how long it goes to ground, how fast it runs), `HIT_CAP`, `HELD_CAP` |
| commanders | `CMD_MIX`, `CMD_LEAN`, `CMD_SHARE`, `CMD_MORALE`, `LOCK_FIRST`, `LOCK_SHOW`, `SHIELD_COST`, `SIEGE_X`, `OW_SIZE`, `OW_HALF`, `DECOY_GHOSTS` |
| base actions | `GUN_*`, `TRAP_*`, `HACK_*`, `SIGN_*`, `FIX_SLOW`, `MOVES_PER_PAUSE`, `DUG`, `STOP_MAX`, `STOP_STREET`, `SLOW_FLOOR`, `SLOW_STACK`, `HELD_MORALE`, `CASCADE_MORALE` |
| upgrades | `FAM` (each piece: a + b x strength), `STACK_CURVE`, `STR`, `FAM_CAP`, `CAP_AT`, `CAP` (WIDE) and `CAP2` (TALL), `SYNERGY_CAPS`, `HELD_NEEDS_STEP`, `HELD_LINGER`, `AIM_FREE_CRIT`, `DOCTRINE`, `DISC_ARMOR`, `DISC_HELD`, `DISC_BACK` |
| offers | `OFFER_W`, `OWN_TILT`, `REROLLS`, `REROLL_PER_WAVE`, `SETUP_FAMS`, `ACT_TWO`, `RIDER`, `FUSION` |
| hidden prices | `PRICE`, `PRICE_REF` |

## Playing from node
```js
const { Game } = require('./node_api.js');
const g = new Game({ seed: 3, layout: 'GRID', commander: 'LOCKDOWN' });
g.legal();    // place / unplace / family / move / aim / sign / unsign / shield / block / bait / start / leave / hold / pick / reroll / skip / run / undo
g.apply({ type: 'place', cls: 'GUNNER', block: 7 });      // {ok, error, events, state}
g.apply({ type: 'family', name: g.state().setupFamilies[0].family }); // the first pick, needed before start
g.apply({ type: 'hold', wave: 1 });                       // 1 PLAIN, 2 HARD; or leave: all listed with their outcome text; state.exit.waves shows both
g.apply({ type: 'shield', inst: 'G1' });                  // LOCKDOWN: keep G1 working through the next wave
g.apply({ type: 'pick', offer: 'O2', cap: 1 });           // cap (1 WIDE, 2 TALL) only on a capstone offer
g.apply({ type: 'bait', street: 'h2_3' });                // or block: one street work a pause; legal() lists every route's length before and after
g.state();    // everything the screen shows, no projection: state.exit, state.offers (with facts), state.units (shaken, untouchable), state.wentToGround, state.commander, state.routes, state.streetWork, state.corpGoesFor, installations[].dugIn, exit.surplus, ...
Game.help();  // every move with its fields
Game.replay({ seed: 3, layout: 'GRID', commander: 'LOCKDOWN' }, g.history());
```

## Bench
`node bal.js 24` runs every bot on 24 deals x 12 cells (map x commander) and the controls: no street work, static boards with and without
it, each class taken away, random late picks, counter majorities, riders refused / weighed / all taken, and LEAVE / PLAIN / HARD replayed from every exit pause. `--quick` skips the
controls, `--from N` starts at deal N, `--bots a,b` picks bots, `--jobs N` (1-4) splits the cells over child processes with the same table,
`--caps` compares the two effects of every capstone, `--lev PATH=JSON` sets a lever, `--price` re-measures the hidden prices
(`node price.js` prints them).
