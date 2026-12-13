# Breach prototype fix list R6 (raid sheet 12: bigger board, counters, funnels, range, synergies)

Folder: `tools/proto_web/raid_breach/`. Rules: `BREACH_SPEC.md` section 0b (overrides older lines). Every number in
LEVERS. Two parts, done in order by one agent each; part B starts from part A's commit.

## Part A: board, placement, funnels, range (BR7)
1. **Board**: the site block in the middle plus the ring of 8 blocks around it (3x3 blocks), two-lane roads between
   blocks, 1-wide alleys cut through some blocks; entries on the board edge. Four layouts (vary block shapes and
   alleys; keep square / L / alley-rich / overpass flavours). About 28x28 cells; the page scales the board to fit.
   Intel spots stay on the site block's edges (2-4).
2. **Routes**: each wave's units enter from 1-3 entries and take the shortest legal path to their intel spot,
   computed by the sim (not hand waypoints), shown as arrows. Deterministic tie-break.
3. **Funnel tools** (placed in planning, from one-raid bonuses and class signatures): roadblock (closes a road cell,
   both lanes if placed on a road cross-section rule of your choice, document it), Burning Car (closes a cell and
   deals damage to adjacent units each tick), slow zone (units move every other tick inside it). Routes recompute
   live when a tool is placed; a tool is legal only if every unit keeps a path. DEFEND stacks never reroute (units
   break them). Lane change rule stays.
4. **Placement**: stacks on any road or alley cell; a defender's buff reaches stacks within `buffRange` (default 2)
   of its roof; stacks attack/heal/status within `stackRange` (default 2). Talent options that trade range for power
   (e.g. "+1 range, -1 damage" / "-1 range, +2 damage") for each class.
5. **Show ranges**: hovering or selecting a stack, defender or corp unit draws its range ring; the corp unit's attack
   range too. Placement highlights the cells a selected stack would cover.
6. Checks for 2-5; mc.js still runs (bots updated to the new board; speed may drop, keep a `--fast` bot option).

## Part B: counters, synergies, waves, balance (BR8)
1. **Counter cycle**: DEFEND > ATTACK > HEAL > STATUS > DEFEND. Damage from a type to the type it beats x2, to the
   type that beats it x0.5 (lever). Blended stacks and units: a hit carries its source type; a blended target takes
   the best multiplier for the attacker among its types (document). Counter icons on stacks and units; the per-road
   panel shows which of your types counter the incoming mix.
2. **Cross-operative synergies** (examples, make each visible as a link line on the board when active): two SAPPER
   walls within range stack their wall max; GUNNER beside a HACKER: STATUS applies MARK and ATTACK consumes it for +2;
   FIXER beside any stack: heals walls; HACKER beside HACKER: statuses last +1 tick. 4-6 synergies total.
3. **Waves**: authored per Heat with mixes that reward a counter (e.g. HEAL-heavy waves for ATTACK builds to burn,
   DEFEND-heavy for STATUS builds) and grow much stronger per Heat, so a broken synergy is needed at Heat 75-100.
4. **Balance**: the designer found v8 hard at every Heat; target best-bot clean holds ~75 % at Heat 25-50 and ~60 % at
   75-100 with a good build, falls under 15 %. Paste mc.js per Heat and a short table of which synergies the smart
   bot used in held raids.
5. Checks for 1-3.
