# Breach prototype fix list R3 (fun critic round 2: 6/10, NOT YET; last overnight round)

Folder: `tools/proto_web/raid_breach/`. Rules: `BREACH_SPEC.md`. Designer rulings stay: defenders 1/2/3/4 by Heat,
1 road per wave at Heat 25 and 1-2 after. Every number in LEVERS. Overnight defaults, designer to confirm.

1. **More live choices without more defenders.** (a) Level-3+ defenders start with their kit SPLIT into two stacks
   (the player may merge back to one); the panel says "2 stacks" plainly. (b) From Heat 50, each wave's routes end at
   2 or more DIFFERENT intel spots (all spots live over a raid), so one choke point never covers a wave.
2. **Smoother tension.** Retune the HEATS waves so wave 2 can hurt and wave 3 is the peak, not a cliff. mc.js
   prints pulls per wave (mean per wave 1/2/3 per Heat for planner and smart); target for smart: wave 1 about
   0.1-0.3, wave 2 0.3-0.8, wave 3 0.6-1.5 pulls; keep falls under 15 %.
3. **Per-road numbers in the preview** (stats, not outcome): for each road of the next wave: incoming units, total
   HP, damage per tick, and "your stacks covering this road: damage per tick, walls". Uncovered roads say "nothing
   covers this road".
4. **Post-wave recap** card after each wave: per road: in / killed / pulled; which stacks broke and what broke them;
   the units that pulled are highlighted on the board with their path until the next placement starts.
5. **Replay scrub**: after a wave, a slider and step buttons move through the recorded frames (rules untouched).
6. **No spoiler**: the header shows "RAID OVER" / wave result only after the playback reaches the end (or the player
   skips to it).
7. **Threat tint** uses its own scale (amber -> red outline/hatch on road cells), never the central-roof brown.
8. `checks.js`: split default, multi-spot waves from Heat 50, recap totals equal the wave log, no result text before
   the last frame (page smoke). Paste mc.js pulls per wave and held % for planner and smart.
