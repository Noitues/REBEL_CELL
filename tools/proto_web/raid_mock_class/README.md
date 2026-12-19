# Raid Mock P: Class Installations

Browser page `index.html` (open it directly; no server). Rules: `class_sim.js` (deterministic, every number in `LEVERS` at the
top). Play from node: `node_api.js`. Bots and the balance bench: `bal.js`. Hidden prices: `price.js`. Checks: `node check.js`
(exit 0 = pass). How the mock got here, and every bench table: `HISTORY.md`.

## How to play
1. **Setup.** Pick a class, click rooftops to place the installations (free, as often as you like); click a SAPPER, then a
   street, to aim its first trap. Start runs wave 1 at once.
2. **A wave plays out by itself** until every corp unit has routed home, taken an outpost or reached the site. 7 to 10 waves by
   map, a pause between them.
3. **At a pause**, from the halfway one on, first LEAVE or HOLD. Then take 1 of the offers (one per class), relocate up to 2
   installations, aim traps and place signs, and Run (Space).
4. **Raids are never won.** Every corp unit you rout burns evidence. The burn still to go when the raid ends sets the penalty;
   none to go = CLEAN EXIT.
5. **Read the map:** drawn routes, traps (ARMED / re-arms N), sign arrows, outposts (red = taken), burned streets (+N), gold T
   HUNTERs, the NEEDED mark and the penalty marks on the burn bar, the wave track under it.

Keys: 1-4 take an offer (Shift + the key takes a capstone's second effect), R reroll, L leave, H hold, U undo, Space run.

## Current rules

### Evidence, the bar and the outcome
- Each rout (morale 0) burns 1 / (the raid's corp units, known at the start) of the evidence. A hunter that finishes its hunt
  escapes and leaves the unit total. Nothing else burns.
- The burn needed starts at 90% of the units. Every family's step 2 lowers it 6%, its capstone 9% more, never under 50%. Each
  FORENSICS not routed trims those depth cuts by 60%.
- The share of the needed burn still to go sets the outcome: none = CLEAN EXIT; under 25% = INTEGRITY LOSS; 25%+ = ELITES (the
  next netrun has more elites); 50%+ = WOUNDED (the next netrun starts at 75% health); 75%+ = OPERATIVE LOST. Penalties stack
  downward, and every tier costs HQ integrity (10 x the share, rounded up).

### The exit ladder
- From the halfway pause on (after wave 5 of 10 on RIVER, 4 of 8 on GRID, 4 of 7 on PLAZA) every pause asks LEAVE or HOLD
  before anything else. The buttons state what the rules will do, never what is likely.
- LEAVE ends the raid at the tier the burn still to go gives right now (clean when a wave's routs have met the bar) and keeps
  every banked prize.
- HOLD plays the next wave. Get through it and you bank that wave's prize, and its routs improve your tier. A unit at the site
  in a held wave costs one tier more than leaving would have (a clean LEAVE becomes INTEGRITY LOSS), and every banked prize.
- Prizes, better each wave: RIVER waves 6-10 SALVAGE, SALVAGE, INTEL, CARD PICK, RARE CARD; GRID waves 5-8 SALVAGE, INTEL, CARD
  PICK, RARE CARD; PLAZA waves 5-7 INTEL, CARD PICK, RARE CARD.
- After the last wave the raid ends at the tier of the burn still to go, with every prize kept.
- Before the halfway pause a unit at the site ends the raid at the tier of the burn still to go.
- A pick can lower the bar, but only routs in a wave make LEAVE clean. Undo takes a HOLD back until you Run.

### Installations
| class | base action |
|---|---|
| GUNNER | every 3 ticks: a 1-tick pin and 3 morale on the unit nearest the site on its streets |
| SAPPER | 2 traps on streets round its rooftop (one aimed, then the busiest): the first unit across is frozen 3 ticks and loses 2 morale; the trap re-arms after 6 ticks and at every pause |
| HACKER | every 6 ticks: jams the unit nearest the site on its streets 3 ticks, 1.5 morale; places the false signs SIGNAL picks give |
| FIXER | slows units on its streets 20% |

- Placement is free at setup. Each pause has 2 relocations. Moving a HACKER takes its signs down.
- Stops never pile over 16 ticks on a unit, nor over 12 ticks on one street (STOP SPENT). Slows do not multiply: the strongest
  counts in full, each other source adds 15% of its depth. A held unit (stopped or slowed) loses 0.05 morale a tick.
- A routed unit running home takes 1.5 morale from each corp unit it passes (ROUT CASCADE).

### Upgrades
- Each pause offers one pick per class: a family's next step, up to its capstone at step 3. A family you hold is 2.5 times as
  likely to come up as one you do not. 2 rerolls a raid (3 on RIVER), never refunded by Undo.
- Later steps are worth more (x0.3 / 1.8 / 7 of the picks' average strength: common 1, uncommon 2, rare 3).
- **The capstone is a choice of two effects.** Both lower the bar by the same 9%.
- The AIM and HOT capstones' first effects work only on a unit another class is holding: slowed, stopped, frozen, or on a false
  sign. The hold counts only when the holding class has an upgrade of its own. AIM's own crit chance stops at 50% on other units.
- A family in all 4 classes unlocks one DOCTRINE, a small bonus of the axis you hold most picks in.

| family | class | axis | a first common pick | capstone effect 1 | capstone effect 2 |
|---|---|---|---|---|---|
| FOLLOW-UP | GUNNER | STOP | stop +0.55 ticks, +1 unit per use, +0.4 morale per stop, cooldown 2 | adds: the base pin hits every unit on the target's street | adds: the base pin holds +2 ticks |
| HOT | GUNNER | BREAK | +0.34 morale per tick on its streets | adds: the base shot leaves PANIC (1.4 morale per tick for 3 ticks), only on a unit another class is holding (slowed, frozen, stopped, or it took a false sign this wave; that class needs an upgrade of its own) | adds: its morale loss reaches +1 street |
| AIM | GUNNER | BREAK | +0.46 morale per shot, 2% chance of x2, reach +1, cooldown 2 | adds: the base shot always crits (x2 morale), only on a unit another class is holding (slowed, frozen, stopped, or it took a false sign this wave; that class needs an upgrade of its own) | adds: the base shot hits +1 unit (the next nearest the site on its streets) |
| DELAY | SAPPER | MISDIRECT | +2 detour traps | adds: every trap of this class also turns the frozen unit back (a detour) | adds: a unit its traps turn back also loses 3 morale |
| BLAST | SAPPER | TRAP | +0.3 morale per freeze, freeze +0.75 ticks, +1 trap | adds: a trap freezes every unit on its street, not just the first | x2: its traps re-arm 2 times as fast |
| VIRUS | SAPPER | SLOW | +0.04 morale per tick on the units it slows, slow +11%, lingers +0.66 ticks, reach +1 | adds: a unit a trap froze stays slowed 6 ticks after | x1.5: its field takes 1.5 times the morale per tick |
| SIGNAL | HACKER | MISDIRECT | a unit that takes a sign is jammed +1.3 ticks, +4.39 morale on a unit that takes a sign, +2 signs per pick, sign reach +1 | adds: a unit that takes a false sign is jammed +6 ticks (lost signal) | adds: a unit that takes a false sign loses 6 more morale |
| JAM | HACKER | STOP | stop +0.55 ticks, +1 unit per use, +0.4 morale per stop, cooldown 2 | adds: the base jam hits two units | adds: the base jam takes 2 more morale |
| HAYWIRE | HACKER | BREAK | +1 unit per use, walk-back +1.08 ticks, cooldown 4 | adds: the base jam ends with a walk-back of 3 ticks | adds: a unit it walks back loses 1.5 morale |
| CHILL | FIXER | SLOW | +0.04 morale per tick on the units it slows, slow +11%, lingers +0.48 ticks, reach +1 | adds: the base slow reaches +1 street | adds: its slow lingers +4 ticks |
| MARK | FIXER | SUPPORT | reach +1, x1.11 from every effect | adds: the marks reach +1 street | adds: +25% vulnerability on marked units |
| REWIRE | FIXER | SUPPORT | reach +1, x1.14 action rate for allies | x3: traps in its reach re-arm 3 times as fast | adds: +30% action rate for the allies in its reach |

Reach: AIM reaches +1 street at steps 1 and 2, +2 at its capstone with either effect.

Combos (live where the two installations' streets share a junction): KILL BOX (FOLLOW-UP + BLAST) x3 gunfire on units a trap
froze; CHAIN PIN (AIM + JAM) a jammed unit is pinned 6 ticks when the jam ends; GHOST TRAP (DELAY + SIGNAL) traps turn the
frozen unit back; REGROW (VIRUS + CHILL) traps re-arm twice as fast; COVER FIRE (HOT + MARK) x3 gunfire; FIREWALL (HAYWIRE +
REWIRE) LOCKDOWN cannot switch installations off.

### Riders
About half of the strong offers (step 2 or deeper, or rare) carry a RIDER: taking the pick adds 2 named corp units (3 on a
capstone) to a named later wave. They are the counter of the offer's own axis: MISDIRECT brings NAV, SLOW SPRINTER, TRAP SWEEPER,
STOP HARDENED, BREAK DISCIPLINED, SUPPORT FORENSICS. Riders are extra: outside the unit total, and routing them burns nothing.

### The corp
| unit | rule |
|---|---|
| PATROL | plain walker |
| NAV | ignores false signs and detour traps, strips the signs it passes (counters MISDIRECT) |
| SPRINTER | slows bite 5% as hard (SLOW) |
| SWEEPER | sets traps off without being frozen (TRAP) |
| HARDENED | immune to stops for 24 ticks from the start of each stop (STOP) |
| DISCIPLINED | ignores 80% of morale damage, cannot be walked back directly (BREAK) |
| FORENSICS | not routed, it trims the depth cuts (depth) |
| HUNTER | walks to the nearest working installation and switches it off for the wave and 2 more |

- Every wave has its units, morale, armor and speed fixed by the map. The corp never reads your build.
- **Commanders** each lean on two counters. LOCKDOWN (HARDENED, DISCIPLINED): from wave 4 one class is switched off each wave; the
  tray shows this lock and the next 2. At a pause 1 relocation SHIELDS one installation of the locked class for the next wave (one
  a wave); no HUNTER comes in a wave that locks the GUNNERs. DECOY (NAV, FORENSICS): ghost groups walk beside the real ones until
  their first junction. OVERWATCH (SPRINTER, NAV): a helicopter square halves what your installations do inside it. SIEGE
  (SWEEPER, SPRINTER): trap freezes last half as long.
- **Outposts.** A unit that reaches one takes it and leaves; it rejoins the final push there. From the next wave a rising share
  of each squad enters at taken outposts, with x1.2 morale.
- **Burned streets.** Each street a unit routs on counts 8 longer for the corp's routes from the next wave, up to 24.

## Levers (`class_sim.js` LEVERS)
| group | levers |
|---|---|
| burn and outcome | `EVIDENCE`, `BURN_TARGET`, `BURN_BASE_CUT`, `BURN_MIN`, `DEPTH_CUT`, `FORENSICS_CUT`, `FORENSICS_MIN`, `TIERS` |
| exit ladder | `EXIT_FROM` (share of the waves), `ARRIVE_STEP` and `ARRIVE_CLEAN` (the share an arrival in a held wave adds), `PRIZES`, `VALUE` (what an ending is worth: the bots and the bench only) |
| waves | `LAYOUTS` (per map and wave: `n`, `morale`, `armor`, `speed`), `WAVE`, `EARLY`, `HEAT`, `HEAT_X`, `UNIT`, `HUNTER`, `OUTPOST`, `OUTPOST_MORALE`, `BURNED` |
| commanders | `CMD_MIX`, `CMD_LEAN`, `CMD_SHARE`, `CMD_MORALE`, `LOCK_FIRST`, `LOCK_SHOW`, `SHIELD_COST`, `SIEGE_X`, `OW_SIZE`, `OW_HALF`, `DECOY_GHOSTS` |
| base actions | `GUN_*`, `TRAP_*`, `HACK_*`, `SIGN_*`, `FIX_SLOW`, `MOVES_PER_PAUSE`, `STOP_MAX`, `STOP_STREET`, `SLOW_FLOOR`, `SLOW_STACK`, `HELD_MORALE`, `CASCADE_MORALE` |
| upgrades | `FAM` (each piece: a + b x strength), `STACK_CURVE`, `STR`, `FAM_CAP`, `CAP_AT`, `CAP` and `CAP2` (the two capstone effects), `SYNERGY_CAPS`, `HELD_NEEDS_STEP`, `AIM_FREE_CRIT`, `DOCTRINE` |
| offers | `OFFER_W`, `OWN_TILT`, `REROLLS`, `REROLL_PER_WAVE`, `RIDER` |
| hidden prices | `PRICE`, `PRICE_REF` |

## Playing from node
```js
const { Game } = require('./node_api.js');
const g = new Game({ seed: 3, layout: 'GRID', commander: 'LOCKDOWN' });
g.legal();    // place / unplace / move / aim / sign / unsign / shield / start / leave / hold / pick / reroll / skip / run / undo
g.apply({ type: 'place', cls: 'GUNNER', block: 7 });      // {ok, error, events, state}
g.apply({ type: 'hold' });                                // or leave: both listed with their outcome text
g.apply({ type: 'shield', inst: 'G1' });                  // LOCKDOWN: keep G1 working through the next wave
g.apply({ type: 'pick', offer: 'O2', cap: 1 });           // cap (1 or 2) only on a capstone offer
g.state();    // everything the screen shows, no projection: state.exit, state.offers, state.commander, state.routes, ...
Game.help();  // every move with its fields
Game.replay({ seed: 3, layout: 'GRID', commander: 'LOCKDOWN' }, g.history());
```

## Bench
`node bal.js 24` runs every bot on 24 deals x 12 cells (layout x commander); `--jobs N` (1-4, default 4) splits the cells over
child processes with the same table. `--bots a,b` picks bots, `--r14` adds the exit, rider, shield, AIM and capstone reports to a
picked list, `--lev PATH=JSON` sets a lever, `--price` re-measures the hidden prices (`node price.js` prints them).
