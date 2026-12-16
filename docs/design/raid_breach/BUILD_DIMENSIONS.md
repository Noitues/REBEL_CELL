# Raid build dimensions (plan for review, 2026-12-16)

The designer's brief, quoted: "the assumption being the site is lost regardless, we just burn all evidence or not
before they get there ... Our job is to slow them down via misdirection, meandering, slowing/blocking effects, or
demoralization (our HP equivalent). ... make multiple builds and types capable in winning, and burning faster is not
the only way."

## Rulings (designer, 2026-12-16): these override the sections below
1. **Rout = walk back** toward the entry until the unit rallies, and it shares that mechanic with REVERSE.
2. **One shared stat set**, kept small: "We don't need our Raid system to be as complicated as Guildrun as its only
   half the game. I just want to ensure there is strategic depth."
3. **No burn for extra road.** Drop §4.1: mazing only delays.
4. **Spoof becomes a maze piece:** false signs placed at a pause, NAV sees through them, the run-time spoof goes.
5. **REVERSE is not its own axis.** It folds into BREAK (a rout is the reverse), but a class may also trigger the
   walk-back directly. That leaves six axes: MISDIRECT, SLOW, BLOCK, STOP, BREAK, BURN. ANCHORED folds into
   DISCIPLINED.
6. **Hidden pricing in ticks bought.** Designer: "want to ensure our hidden pricing scheme stays up to date as we play
   test so we can accurately gauge the cost of a new card based on the pieces it is built with. i.e. REVERSE for 3
   ticks would have a REVERSE/Tick cost times 3." Each primitive gets a unit cost (per tick, per HP, per % per tick,
   and so on). An upgrade's internal cost is the sum of its pieces. The bench re-measures the unit costs.
7. **Round 6 builds all archetypes at once.**
8. **Reroutes are drawn on the map only**, with no log line.

The original plan follows.

## 1. The frame: one clock and two ways to beat it

- **Win:** evidence reaches 10 of 10 before the first corp unit reaches the site.
- **Evidence** burns at a base rate set by the clock. With no upgrades at all, it finishes on its own at roughly the
  last wave.
- So a raid can be won in two ways:
  1. **Burn faster.** This is the BURN axis.
  2. **Arrive later.** These are the six delay axes below. They are the "kill" side of a normal tower defense.
- **Rule for every axis:** each upgrade is priced in **ticks bought**, measured on reference boards. A burn upgrade's
  ticks are the ticks of burning it saves; a delay upgrade's ticks are the ticks of arrival it pushes back. Equal
  prices mean equal picks. Round 5 failed this rule: a burn pick bought more ticks than a delay pick, so it was always
  the answer.
- **Answer to item 2 of the round 5 sheet (burn-first dominates picks):** burn becomes one axis of seven, not a
  required one. A pure delay build wins on the bare clock, because it pushes arrival past the point where the base
  burn finishes.

## 2. The seven axes (what an installation does to the corp)

| axis | the verb | stand-in for this in other games | today's pieces |
|---|---|---|---|
| MISDIRECT | send units down a longer road | maze building (Fieldrunners, Desktop TD) | aimed spoof, DELAY hidden wall |
| SLOW | units walk slower | slow towers (Kingdom Rush ice), chill | FIXER base slow, VIRUS |
| BLOCK | units must break through | walls / blockers (Kingdom Rush barracks) | SAPPER wall, BLAST, REFLECT |
| STOP | units stand still for a while | stun / freeze (Bloons ice, TFT stun) | GUNNER pin, HACKER jam |
| REVERSE | units walk back the way they came | knockback, push (Plants vs. Zombies, Bloons) | none (new) |
| BREAK | wear down morale until a unit routs | damage to HP | none since ROUT was removed (new) |
| BURN | evidence burns faster | economy / scaling builds | SMOKE, THERMITE, WIPE, SCORCH, DRAIN |

**BREAK (morale) in one paragraph.** Every corp unit has morale, which is our HP equivalent. GUNNER fire and some
effects deal morale damage. When a unit's morale hits 0 it **routs**: it turns around and walks back toward its
entry until it rallies, so it loses all the streets it gained and then some. A routed unit is never removed, so
"the site is lost regardless" still holds. Later waves bring more morale and morale armor, which keeps the impending
doom. This brings back the full damage stat family (crit, damage over time, rate, area) as a delay tool, not as a
second win condition.

## 3. Generic stat dimensions: one set, used on every axis

These are the stats players already know from tower defense, autobattler and survivor games (Kingdom Rush, Bloons,
Teamfight Tactics, Vampire Survivors, Guildrun). In Guildrun, for example, crit chance can go past 100% and attack
speed is a multiplier. Each stat is defined once in the sim and applies to whichever axis an installation carries, so
content grows as axis × stat rather than one-off cards.

| stat | meaning in the raid | example on each axis |
|---|---|---|
| Power | size of one effect | slow 20%→35%; wall HP 7→12; jam 6→9 ticks; morale hit 2→4 |
| Rate | how often it fires (cooldown, attack speed) | pin every 3→2 ticks |
| Area | streets covered (radius 0, 1 or 2) | slow field over 2 streets; AOE freeze pulse |
| Duration / linger | how long an effect stays after the unit leaves | slow lingers 3 ticks off the zone |
| Crit | chance to double the effect (past 100% raises the multiplier, Guildrun style) | crit freeze; crit rout |
| Over time | effect that ticks after the hit (bleed, poison) | PANIC: morale loss per tick; corroded wall |
| Chain | effect jumps to the next unit | jam chains to 2 units (exists as PIN_CHAIN) |
| Count / capacity | how many of a piece you can place | spoofs 1→3; walls 1→2 |
| Vulnerability | marked units take more from everything | MARK (exists) |
| Ramp | gets stronger the longer it runs | HOT (exists): stronger the longer a unit stays |
| Execute | finishes off a weakened unit | units under 25% morale rout at once |

## 4. Dimensions unique to our win condition

These are new levers that only exist because we win on time, not on kills.

1. **Road length pays.** Every street a unit walks beyond its shortest route burns a little evidence ("they're lost,
   we keep shredding"). Mazing pays twice, in delay and in burn. This is what breaks the door-turtle routine.
2. **Distance bands.** Some upgrades are stronger far from the site ("upstream +50%") and some near it ("last
   stand"). Picks then decide *where* a build plays, not only how strong it is. Round 5's dominant routine only used
   the last 2-3 streets.
3. **Time bank.** Ticks of delay that a build piles on one unit spill to the unit behind it (overflow), so pure
   stalling cannot be beaten by one runner slipping through.
4. **Panic spreads.** A rout spreads morale loss to units on the same street. This is the BREAK axis's area stat and
   its combo with STOP: frozen units are easy to break.
5. **Lost signal.** A unit that is misdirected or reversed loses its route sense for a few ticks and walks at random
   at the next junction. This is MISDIRECT's crit stat.
6. **Burn conversion.** Each delay axis carries one upgrade that turns its own delay into burn (DRAIN already does
   this for stall). Hybrid builds get a bridge without burn being required.
7. **Abandon.** During a pause you can torch an installation for a lump of burn. It trades board presence for clock,
   which matters most for the last push.

## 5. Spoof rework (the designer's point A)

- **What it becomes:** the spoof is the maze piece. During a planning pause, a HACKER places a **false sign on a
  junction** that points one exit. Every unit that reaches that junction takes that exit. It is planned like a wall
  and drawn with the route redraw.
- **Counter:** one corp type, **NAV** (working name), sees through every false sign and every hidden wall, and its
  squad-mates follow it.
- **Build stats:** capacity (signs 1→2→3), reach (how many junctions from the HACKER), and lost-signal crit (§4.5).
- **Removed:** the run-time aimed spoof and its backfire cases. This also clears the round 5 fix "spoof one direction
  only".

## 6. Corp counters: every build has one

These go into the wave construction rules (ruling 5): mixed squads are enforced, and the mix comes from heat,
difficulty and the rules. A counter is never chosen by reading the player's build.

| axis | corp counter type (working name) | what it does |
|---|---|---|
| MISDIRECT | NAV | ignores false signs and hidden walls; its squad follows it |
| SLOW | SPRINTER | slow resistance 50% |
| BLOCK | BREACHER | breaks walls 3× faster |
| STOP | HARDENED | after a stop, immune to stops for N ticks |
| REVERSE | ANCHORED | cannot be turned back |
| BREAK | DISCIPLINED | morale armor; rallies fast |
| BURN | FORENSICS | while alive on the map, burn runs 20% slower |

Existing types (DEFEND, SCOUT and the rest) are renamed or folded into this table in the build round.

## 7. Seven archetype builds, each with its counter and its answer

| build | core | wins by | hard counter | the hybrid that beats it |
|---|---|---|---|---|
| Labyrinth | HACKER signs + DELAY walls | road length (+ §4.1 burn) | NAV | add BLOCK on NAV's road |
| Glacier | FIXER slow, area + linger | slow everywhere | SPRINTER | add STOP (sprinters still stop) |
| Fortress | SAPPER walls, HP + REFLECT | walls that hold | BREACHER | add SLOW around the walls |
| Stasis | HACKER jam + GUNNER pin, rate + chain + AOE freeze | stop-locks | HARDENED | add BREAK during immunity |
| Rewind | REVERSE + knockback | units lose ground | ANCHORED | add MISDIRECT |
| Terror | GUNNER morale, crit + PANIC + execute | routs | DISCIPLINED | add STOP (frozen = break-able) |
| Pyre | burn upgrades (today's dominant build) | fast burn | FORENSICS | add any delay to outlast them |

**Class ownership.** Each class leans on two axes, so a class is never just one axis:

| class | axes |
|---|---|
| GUNNER | STOP, BREAK |
| SAPPER | BLOCK, SLOW |
| HACKER | MISDIRECT, REVERSE (plus STOP via jam) |
| FIXER | SLOW plus support multipliers (rate, area, vulnerability) |

Each class also keeps one BURN upgrade.

## 8. How it gets balanced (sim, for the campaign session later)

- **bal.js gains archetype bots:** one scripted bot per build above, each picking its axis only, plus a mixed bot.
- **Targets:** every archetype's smart-bot win rate within ±7 points of the others on neutral wave rules. Each
  archetype loses 30+ points when its counter is the squad majority, and gets most of that back with the hybrid.
- **Ticks-bought table:** for every upgrade at levels 1, 2 and 3, on 3 reference boards. Upgrades priced more than
  15% off their rarity's price are flagged.
- **Wave construction rules (ruling 5) are levers:** heat, difficulty, the mixed-type minimum and the counter share.
  They are tuned in the same bench.

## 9. Decision sheet (A = my default)

1. **Morale (BREAK).** A: a routed unit walks back toward its entry until it rallies (it is never removed). B: a
   routed unit freezes in place for N ticks.
2. **Generic stats.** A: one shared stat set (§3) applied to every axis. B: hand-made upgrades per axis, no shared
   stats.
3. **Road length pays (§4.1).** A: yes, every extra street walked burns a little. B: no, mazing only delays.
4. **Spoof as a maze piece (§5).** A: false signs placed at a pause, NAV sees through them, run-time spoof removed.
   B: keep the aimed spoof and add the NAV counter.
5. **REVERSE.** A: a new axis owned by the HACKER (turn a unit back for N ticks). B: fold it into BREAK (routs are
   the only reverse).
6. **Pricing.** A: price every upgrade in ticks bought on reference boards (§1), equal per rarity. B: tune by
   playtest feel only.
7. **Round 6 scope.** A: build the frame, the shared stats and 4 archetypes (Labyrinth, Fortress, Terror, Pyre) plus
   their counters first, then the other three in round 7. B: all seven at once.
