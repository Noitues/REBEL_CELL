# Raid: the Breach (spec draft 2, planning only)

Status: clean read-through after raid sheets 2 to 9 (designer, 2026-12-11). Nothing here is built. Every ruling is in
`docs/DECISIONS.md` under "Raid simplification, sheet 2" and "Raid breach, sheet 3" to "sheet 9". Marks used here:
**[check in proto]** = ruled, but the designer wants to see it play; **[my reading]** = I joined two rulings, please
confirm; **OPEN** = not ruled yet.

It replaces today's port raid (a route of stops, docking sockets, an in-raid shop, rounds per stop). Pillar 3 holds:
plan, then watch it resolve. The same move as the four-wedge combat: four types, few pieces, one small board.

## 0. Approved look (designer via art-pass 488e3f525: "A. This look is finally where I want it")
Plates: `D:/rc_art/art-pass/docs/concepts/raid_breach_r9/BPC_50_{plan,exec,action}.png` (see APPROVED_PLATES on the
art-pass branch), built on real-city captures. The real night city at 50 % under blueprint lines in each building's own
color; ground, painted cell grid, the site block and labels in the BP1 blue, the site block lit and the rest dimmed;
type stickers per cell, grease-pen reach, red chevron routes, unit plates, splats, LEAKED, a fall meter. The browser
prototype stays a rules testbed (its placeholder look is not a target).
**Roads are two lanes** (designer 2026-12-12, "B"): units walk their route's lane and step into the other lane when
the next cell is walled and the cell beside it is open (same road, not a reroute); a DEFEND blocks only its own
lane, so sealing a road takes two DEFEND stacks. Alleys stay one lane.

## 0b. Draft 3 changes (raid sheet 12, designer 2026-12-12; these override older lines below)
- **Counters**: DEFEND beats ATTACK, ATTACK beats HEAL, HEAL beats STATUS, STATUS beats DEFEND. Double damage to the
  type you beat, half to the type that beats you; counter icons on every unit and stack.
- **Board**: the site block plus the ring of 8 blocks around it, two-lane roads, alleys cut through blocks; longer
  routes, several entries. Site falls at 5 pulls (kept).
- **Funnel tools**: roadblock (closes a cell), Burning Car (closes and damages), slow zone; placed during planning and
  routes recompute live, shown. DEFEND stacks never reroute.
- **Placement**: stacks on any road or alley cell; the operative's buff reaches stacks within its range of its roof.
  Default range 2 for operative buffs and stack attacks; build options trade range for power. Ranges of stacks,
  operatives and enemies are shown (rings on hover / select).
- **Stacks**: 1-2 blended stacks per operative (kept).
- **Builds**: synergies across operatives, matched by authored waves that grow much stronger per Heat.

## 1. One place: the site
- The city generator places pre-built **site layouts** (a library of 18 block templates, section 9) through the
  city. The HQ-to-HQ network is built from a subset of them. A layout changes only flavor, words, colors, rotation and
  mirroring, so it plays the same whatever the campaign seed.
- A **netrun** is the straight street leading up to a site, ending with the site itself being hacked.
- A **raid** zooms on that same site: one central city block holding the site's building, the roads around it, and the
  roofs our operatives stand on.
- One city, three zooms: city view, raid zoom, netrun zoom, sharing one cinematic zoom.
- Every layout is built and tested in the web prototypes first.

## 2. What starts a raid
- Heat marks (25 / 50 / 75 / 100) each send a corp **breach team** to ONE site we hold. No march across the city, no
  separate HQ stop.
- Target: the **front line** (the held site fewest network hops from corp HQ; ties: newest, then id), unless one site
  had 3 or more netrun launches since the last raid; then that site.
- **3 waves** every raid; later Heat marks bring a harder mix.
- **Heat 100** is a boss breach: a big boss unit that blends all four types and ignores alleys, and also changes the
  board (closes a road, moves an intel spot between waves), plus a normal wave mix.
- The old retry raid after losing the HQ boss fight is gone; losing that fight costs HQ integrity.

## 3. The four types (one rulebook with the wheel)
| Type | Ours | Corp |
|---|---|---|
| ATTACK | hits units in reach | breaks our stacks |
| DEFEND | blocks its cell; units must break through | shielded / tanky |
| HEAL | repairs our stacks | repairs corp units |
| STATUS | applies a wheel status (jam, etc.) | jams our stacks |
- Statuses, icons and words are the four-wedge fight's own. Statuses never move units in a raid. No NULL type.
  | Status | In a raid (same meaning as on the wheel) |
  |---|---|
  | JAM | the unit or stack skips its next action |
  | MARK | the next hit on it deals +n |
  | EXPOSED | it takes +n from every damage |
  | WEAKENED | it deals less damage |
  | VIRUS | damage every tick; it cannot be healed |
  | TOXIN | the next heal on it becomes damage **[check in proto]** |
  | CORRODE | DEFEND on it cannot rebuild **[check in proto]** |
  | HAYWIRE | it hits the nearest unit or stack, either side |
  | THORNS (good) | whatever hits it takes damage ("DEFEND hits back") |
- Corp uniques are blends of the four; only bosses break the rule.
- No counter cycle: each type does its job, and each raid's corp mix decides what is valuable.

## 4. The board
Reference (layout idea only): `ref/designer_block_layout_2026-12-11.webp`. Example, an L-shaped building:
```
      |   |           |   |        = and | : road cells (a road side is about 1x4 cells)
  ====+===+===========+===+====    + : intersection; roads run on off the board
      | R  #########  R   |        # : the building the site is in (no doors)
  ====+    #########      +====    R : roof cells beside a road: perches
      |    ####.....      |        . : open corner of the lot (no roof, no perch)
      | R  ####.....      |        corp routes: arrows along the roads, set and shown
  ====+===+===========+===+====
      |   |           |   |
```
- One central block; shape, size and building types vary by layout (square, L, U, two buildings, open corner...).
- Big, few cells. Roads on all sides; the corp uses 1 or 2 roads per wave.
- **Perches**: every roof cell beside a road or alley, on the central block and on the blocks facing it. Nothing is
  authored; the buildings' shape decides.
- **Intel spots**: 2 to 4 marked spots on the block; each route ends at one. No doors: the site is a building.
- **Alleys** are special roads: only single-type corp units fit (blends such as the ATTACK+DEFEND tank stay on roads;
  bosses ignore the rule). Our stacks may stand in alleys; reroute pieces may not. (Corner cases: section 10.)

## 5. Routes
- Routes are **set and shown**: drawn arrows from the entry road to an intel spot, per unit kind.
- **Reroute pieces** (example: a Burning Car) change a route during planning, and the player sees the new route before
  committing. A reroute piece lights only where every unit keeps a legal route. They come from one-raid bonuses and
  from class signatures.
- DEFEND never reroutes: units break through it.

## 6. Crew
- **Roster cap 5** (was 6). The roster grows over the campaign through netrun rewards and credit buys.
- No fixed crews: a raid comes right after a netrun, so **the operative who just ran sits the raid out** and the rest
  defend (at most 4). Rough roster targets per Heat raid: sheet 11.
- **Help** is passive, one bonus each way, shown as an icon. Its kind is set by the helper's class and grows with its
  level (example: the HACKER sitting a raid out adds +1 to STATUS in raid stacks). Netrun-side help: sheet 11.
- Each defender stands on a perch. It **changes how stacks within its reach behave** (example: DEFEND hits back): its
  class sets which type, its talents set how. Reach: the 8 surrounding cells; talents or class abilities may extend it.
- Each defender's **kit** is pieces of its class's types, placed as **one blended stack** in one cell within reach:
  the stack has all of its pieces' types (for example ATTACK + DEFEND + STATUS).

## 7. Growth
- **Cell-wide experience**: the cell levels up as a whole; each cell level gives operative levels the player spends on
  any operative.
- Every operative both netruns and defends. Its netrun side grows through implants, cards and talents; its raid kit
  grows through spent levels only **[check in proto]**:
  | Level | Gain |
  |---|---|
  | 1 | one stack, kit of 2 pieces |
  | 2 | a talent |
  | 3 | a second stack, +1 kit piece; the kit splits freely between the two stacks |
  | 4 | a talent |
  | 5 | both stacks upgrade (a big spike that rewards focusing levels on one operative) |
  **[my reading]** sheet 4 also gave +1 kit piece at level 5; sheet 9's level path has an upgrade there instead.
  Raid gear like implants only if the raid power curve falls short.
- Credits stay on the map: recruiting, rerolling talents, repairing HQ.
- **One-raid bonuses**: a bot that brings basic pieces, or a temporary buff to one type (also reroute pieces). Bought
  with credits at the briefing, or earned in netruns as "favors" cashed in at a raid.

## 8. Playing a raid
1. **Brief**: the site, the roads, the corp strike profile for this Heat mark; buy or cash in one-raid bonuses.
2. **Place**: defenders on perches, their stacks in cells within reach, any reroute pieces.
3. **Wave 1** plays out hands-off.
4. **Re-place**: the next wave's roads and mix are shown exactly; move any stack or defender freely.
5. Waves 2 and 3 repeat 3 and 4. **[check in proto]** (designer: "adjust later if it isnt working")
- Information, like Guildrun: every stat is shown; nothing previews the outcome. Later waves show only a rough count.
- **Retreat clock** (designer 2026-12-12): each wave shows a countdown; when it runs out, corp units still on the
  board fall back without pulling. Holding long enough is a win, so DEFEND + HEAL stalls are a real plan.
- Stacks keep their damage between waves; a broken stack returns at the next wave break at 50 % HP (OVERNIGHT
  default after fun critic round 1, designer to confirm; was "out for this raid").
- No shop and no credits inside the raid.

## 9. Stakes and difficulty
- A corp unit that reaches an intel spot **pulls intel** (forensic logs from our hardware): each costs **HQ
  integrity**, once. HQ integrity belongs to raids; at 0 the campaign is lost.
- The site **falls** after a set number of pulls (about 5, a lever); it is taken and must be netrun again.
- Operatives are never lost in a raid.
- Default corp: an **authored strike profile per Heat mark**, shown in advance. Higher campaign difficulty: the corp
  **adapts to the player's last raid** ("patch notes"). Default difficulty never scales off the player's build.
- **Layout library: all 18** (Gemini catalog). Fit our rules now: square, long avenue, sliver, mega-block, alley
  split, cross-alley courtyard, T-alley, Z-bend alley, L wraparound, podium and tower, canal (3 roads). Need diagonal
  streets in the city generator: wedge, diagonal boulevard, 5-way pentagon, roundabout. Need height and line-of-sight
  rules: skybridge, overpass, sunken plaza.

## 10. Alleys: corner cases
1. A reroute would leave a big unit no legal road: the reroute piece does not light there.
2. A wave splits (small units through the alley, big ones round the road): authored and drawn per unit kind.
3. A status that would push a tank into an alley: statuses never move units.
4. DEFEND in an alley: units break through, as on roads.
5. An intel spot reachable only by alley: only small units hit it; a deliberate weak spot.
6. Our stacks are allowed in alleys, or alleys would be a free lane for the corp.

## 11. Removed from today's raid
The route of stops and the 30 % leak carry; double-counted leaks; EVACUATE; docking sockets and "not docked";
supporters at 25 %; the in-raid shop, credits, interest, resupply, merges and mods; most of the nine device kinds;
BOT gunners as automatic filler (bots return as a one-raid bonus); the boss retry raid; when-do triggers (cut for now;
they may return as the way operative buffs are written).

## 12. Height types (designer, sheet 10: a short rule per type for range, routing and targeting; no line of sight)
Proposals for sheet 11:
| Height type | Routing | Range / targeting |
|---|---|---|
| Overpass (elevated road) | units on it stay on it until its ends | every roof around it can hit units on it (designer's example) |
| Skybridge (walkway over a road) | units pass under freely | a perch on the bridge reaches both sides of the road |
| Sunken plaza (pit) | units enter only by its ramps | only cells on its rim reach units inside |
| Podium and tower | normal | the tower roof perch gets +1 reach |

## 13. Open
- Diagonal streets in the city generator.
- Numbers: unit stats, stack values, intel pulls before a site falls, bonus prices, cell level pace, help values.
- Roster targets per Heat raid; help toward netruns; the height rules above.
