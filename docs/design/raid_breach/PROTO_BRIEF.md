# Breach raid browser prototype: brief (BR1)

Designer 2026-12-11 (raid sheet 11, Q5): build the Breach as a browser prototype, then "Run a set of playtesters
through it to refine and balance it. I dont want to playtest a half baked error filled build."
Rules of the game: `docs/design/raid_breach/BREACH_SPEC.md` (draft 2 + sheets 10 and 11 in `docs/DECISIONS.md`). This
brief fixes the prototype's scope and STARTING numbers; every number lives in one LEVERS table so balance is one place.

## Files (all new, under `tools/proto_web/raid_breach/`)
| File | What |
|---|---|
| `sim.js` | the rules: pure, deterministic, no DOM; UMD (works in Node `require` and as a browser script). LEVERS, UNITS, CLASSES, HEAT profiles at the top. |
| `layouts.js` | the block layouts as ASCII maps + route lists (UMD). |
| `index.html` | the page: top-down board, placement by mouse, wave playback, stats on hover. Loads sim.js and layouts.js. |
| `play.js` | CLI for agent playtesters: game moves only (see below). |
| `checks.js` | rule checks, exit 0 = all pass. |
| `bench.js` | balance tables from bot players. |
| `README.md` | how to run each. |
No Godot, no repo code outside this folder. Node only for CLI tools.

## Board
- Grid about 12x12. Legend in `layouts.js`: `.` road, `:` alley, `#` central-block roof, `o` facing-block roof, ` `
  open lot (no roof, impassable), `I` intel spot (a road cell beside the block), `E` entry (road on the board edge),
  `=` overpass road.
- **Perch** = any roof cell (`#` or `o`) 8-adjacent to a road, alley or overpass cell. Derived, never authored.
- Four layouts for v1: **square**, **L wraparound** (open corner), **alley split** (one alley through the block),
  **overpass** (elevated road on one side). Rotation and mirroring are a later lever, not v1.
- Routes: per wave, per unit kind, a list of cells from an entry to an intel spot; drawn as arrows; shown, never
  hidden. A Burning Car (reroute piece) placed on a road cell switches the route to the layout's authored detour; it
  is legal only where every unit on that road keeps a legal route. Not in alleys.
- Alleys: only single-type corp units; bosses ignore the rule. Our stacks may stand in alleys.
- Overpass: units on it stay on it until its ends; every roof cell 8-adjacent to an overpass cell can be a perch that
  reaches it (designer's example). Our stacks cannot be placed on the overpass.

## Our side
- Defenders = roster minus the one who just ran (sheet 11): Heat 25 / 50 / 75 / 100 -> 1 / 2 / 3 / 4 defenders. The
  sit-out operative gives a passive help icon: all stacks get +1 to its class's main type value.
- Each defender stands on a perch and places its kit as ONE blended stack on a road or alley cell within its reach
  (8 surrounding cells). Level 3: a second stack, kit split freely. Level 5: every piece value x1.5 (round up).
- Classes (the game's four), main type, operative buff on stacks in its reach, level-1 kit (2 pieces), level-3 piece:
  | Class | Buff in reach | Kit L1 | L3 adds |
  |---|---|---|---|
  | GUNNER | ATTACK +1 | ATTACK, ATTACK | ATTACK |
  | SAPPER | DEFEND gains THORNS 1 | DEFEND, ATTACK | DEFEND |
  | FIXER | HEAL +1, heals walls too | HEAL, DEFEND | HEAL |
  | HACKER | STATUS fires every 2 ticks (not 3) | STATUS, ATTACK | STATUS |
- Talents at level 2 and 4: pick 1 of 2 per class. GUNNER: reach +1 / ATTACK applies MARK 1. SAPPER: wall +3 / THORNS
  +1. FIXER: HEAL also removes JAM / HEAL +1. HACKER: STATUS applies VIRUS 1 instead of JAM / STATUS hits 2 units.
- Stack: HP 4 + 2 per piece. Pieces (value 1 piece each, summed per type):
  - ATTACK 2 damage per tick to one unit in reach 1 (8-adjacent); target = the unit nearest its intel spot, ties by id.
  - DEFEND: the stack blocks its cell with a wall of 6 per piece; units must break the wall to pass; +1 wall per tick
    up to max unless CORRODE. A stack with no DEFEND does not block.
  - HEAL: +2 HP per tick to the most damaged own stack within 1 (self included).
  - STATUS: every 3 ticks, JAM 1 on one unit in reach (the class may change the status).
- One-raid bonuses at the briefing, with raid credits (a slider 0-10 in the prototype): a bot (a perch with no buff,
  stack ATTACK + DEFEND) 4; +1 to one type for this raid 3; Burning Car 3.

## Corp side
| Unit | Types | HP | Other |
|---|---|---|---|
| Breacher | ATTACK | 6 | 2 damage per tick to a stack / wall in reach 1 |
| Shield | DEFEND | 12 | armor 1 (each hit -1, min 1); moves every 2 ticks |
| Medic drone | HEAL | 5 | heals 2 to the most damaged corp unit within 1 |
| Jammer | STATUS | 5 | JAM 1 on a stack in reach every 3 ticks |
| Tank | ATTACK + DEFEND | 18 | armor 1, 3 damage, moves every 2 ticks, no alleys |
| Boss (Heat 100) | all four | 60 | after wave 1 closes a road (routes redrawn, shown); after wave 2 moves an intel spot |
- HP x 1.0 / 1.2 / 1.4 / 1.6 at Heat 25 / 50 / 75 / 100.
- Heat profiles, 3 waves: H25 one road, 3 / 4 / 5 units (Breachers, one Shield in wave 3). H50 two roads, 5 / 6 / 7
  with Medic and Jammer. H75 6 / 8 / 9 with a Tank. H100 7 / 9 / 10, Boss in wave 3. Authored per layout.
- Statuses (wheel meaning, spec section 3): JAM, MARK, EXPOSED, WEAKENED, VIRUS, TOXIN, CORRODE, HAYWIRE, THORNS.
  TOXIN and CORRODE are marked "check in proto".

## A wave
Units enter 1 per tick per entry. Each tick, in this order: status ticks (VIRUS) -> our stacks act (stack id order)
-> corp units act -> corp units move (1 cell per tick unless slow; a wall in the next cell is attacked instead) ->
a unit on an intel spot **pulls intel** and leaves. A wave ends when no unit is left.
Between waves: any defender and stack may move freely (re-place); damage stays; a broken stack is out for the raid.
Stakes: each pull = HQ -1 (HQ 20, carried in the CLI state); 5 pulls in one raid = the site falls and the raid ends.
Information: every stat shown on hover; NO outcome preview; the next wave's routes and units exact, later waves as a
count.

## CLI (game moves only; testers never read code)
`node play.js new <state.json> --heat 25|50|75|100 --layout square|L|alley|overpass [--seed n]` (crew rolled from
the seed: classes and levels fitting the Heat),
`node play.js show <state.json>` (ASCII board with a legend, crew, kits, next wave, HQ, pulls),
`node play.js moves <state.json>` (every legal move, numbered), `node play.js do <state.json> <move>`
(perch / stack / bonus / talent / reroute / send), `send` plays the wave and prints a short tick summary + result.

## Done when
1. `node checks.js` exits 0, with one check each: determinism (same moves -> same log hash, 3 seeds x 4 layouts);
   every route legal on every layout; perch derivation; alley rule both sides; reroute legality; overpass rule;
   each status's behavior; re-place keeps damage; 5 pulls end the raid.
2. `node bench.js` prints, per Heat x layout x bot (random-legal, greedy, smart): held % (0 pulls), mean pulls, site
   fell %, perch-use spread. Fixed seeds.
3. `index.html` opens in a browser with 0 console errors; a full raid at each Heat is playable by mouse.
4. A full raid at each Heat is playable through `play.js` start to end.
Starting balance target (to tune after): smart bot holds 80-90 % at the matching Heat; random play loses often.
