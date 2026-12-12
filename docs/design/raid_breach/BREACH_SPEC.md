# Raid: the Breach (DRAFT spec, planning only)

Status: design draft from the raid design partner session, 2026-12-11. Nothing here is built. Rulings are logged in
`docs/DECISIONS.md` ("Raid simplification, sheet 2" and "Raid breach, sheet 3"); items marked OPEN await a sheet.
It replaces the current port raid (route of stops, sockets, in-raid shop, rounds per stop) once the designer turns to
building. Pillar 3 holds: plan, then watch it resolve.

## 1. One place: the preset site
- The city generator places about a dozen pre-built **site layouts** through the city. The HQ-to-HQ network is built
  from a subset of those candidates. A layout varies only in flavor, words, colors, rotation and mirroring.
- A **netrun** is the straight street leading up to a site, ending with the site itself being hacked.
- A **raid** zooms on that same lot: one central city block holding the site's building, the roads around it, and
  the rooftops our operatives stand on (section 12).
- Three zoom levels on one city (city view, raid zoom, netrun zoom) share one cinematic zoom.
- Every layout is built and tested in the web prototypes first, so it plays the same in Godot whatever the seed.

## 2. What starts a raid
- Heat marks (today 25 / 50 / 75 / 100) dispatch a corp **breach team** to ONE telegraphed site we hold.
- There is no march across the city and no separate HQ stop.
- Which site: the **front line**, the held site fewest network hops from corp HQ (ties: newest, then id), unless a
  site had 3+ netrun launches since the last raid (then that one). Analysis in section 11.
- **Heat 100** is a boss breach: one boss unit that breaks the four-type rule, plus a normal wave mix.
- **3 waves** per raid at every Heat mark; later marks bring a harder mix.
- The retry raid after losing the HQ boss fight is dropped; losing that fight costs HQ integrity.

## 3. The four types (one rulebook with the wheel)
| Type | Our piece | Corp unit |
|---|---|---|
| ATTACK | hits units in reach | breaks our pieces |
| DEFEND | blocks a street; units must break through | shielded / tanky |
| HEAL | repairs our pieces | repairs corp units |
| STATUS | applies a wheel status (jam, etc.) | jams our pieces |
- Statuses, icons and words are the four-wedge combat's own.
- Corp uniques are blends of the four. Only bosses break the restriction (Heat 100 boss: OPEN).
- No strict counter cycle: each type does its job; the corp mix of each raid decides what is valuable.

## 4. Crew, kits and operatives
- Each operative brings a small **kit** of pieces in its class's types: 2 pieces at level 1, +1 at level 3, +1 at
  level 5.
- Each operative stands on a pad and **changes how pieces within its reach behave** (example: DEFEND hits back). Its
  class sets which type it changes; its talents change how.
- **Cell-wide experience**: the cell levels up as a whole; each cell level gives operative levels the player spends on
  any operative. Netrun operatives grow through implants, cards, and spent levels (talents). Defenders grow through
  spent levels only (implant-like raid gear only if the raid power curve falls short). **No shop in the raid**.
- Level 3 gives a defender its second stack (kit split freely between the two); level 5 upgrades both stacks, a big
  spike that rewards focusing levels on one operative.
- Crew help is passive: one bonus each way, not an active ability.
- **Two crews**: the 4 active operatives are the defend crew (every raid); the 2 bench operatives are the netrun crew.
  Each crew helps the other (defenders help in netruns, runners help in raids); the shape of that help is OPEN.
- Each defender places its kit as **one blended stack** in one cell within reach; a later level adds a second stack.
- Credits are map-side only: recruiting, rerolling talents, repairing HQ.
- **One-raid bonuses**: a bot that brings basic pieces, or a temporary buff to one type. Bought with credits at the
  briefing, and earned as netrun rewards ("favors") cashed in at a raid.
- **Operative reach**: the 8 surrounding cells; talents or class abilities may extend it.

## 5. Information
- Like Guildrun: every stat of every piece and unit is shown; nothing previews the outcome. The player builds
  perceived gains in stats and combos, then watches it play out.
- The next wave's entry streets and unit mix are shown exactly before it is placed against; later waves only as a
  rough count.

## 6. Playout: plan, wave, re-place (option B, to adjust after play)
1. **Brief**: the site, the approach streets, the corp's strike profile for this Heat mark.
2. **Place**: put kit pieces on pads, operatives on their pads.
3. **Wave 1** plays out hands-off on its entry streets.
4. **Re-place**: the next wave's streets are shown; move pieces to answer it.
5. Waves 2 and 3 repeat steps 3 and 4. Waves come from different streets, so one fixed answer does not hold all raid.
- Why B: with waves from different paths, a single plan cannot cover everything and HQ damage would be inevitable.
  Re-placing between waves keeps a clean defense possible.
- Between waves any piece may move freely. Pieces keep their damage across waves; broken pieces are out for this raid
  and back afterward.

## 7. Stakes
- A corp unit that reaches the site **pulls intel** (forensic logs from our hardware): each costs **HQ integrity**,
  counted once. HQ integrity belongs to raids only; 0 loses the campaign.
- The site **falls** when the corp pulls intel a set number of times (about 5, a lever); it is then taken and must be
  netrun again.
- Operatives are not lost in a raid.

## 8. Corp variety and difficulty
- Default: an **authored strike profile per Heat mark**, shown in advance.
- Higher campaign difficulty lever: the corp **adapts to the player's last raid** ("patch notes": shielded breachers,
  decoy-bypassing scouts, new entry streets). Default difficulty never scales off the player build.

## 9. Removed from today's raid
Route of stops and the 30 % leak carry; double-counted leaks; EVACUATE loophole; docking sockets and "not docked";
supporters at 25 %; the in-raid shop, credits, interest, resupply, merges, mods; most of the nine device kinds;
when-do triggers (cut for now, may return as the way operative buffs are written).

## 10. Open list
Perches authored or every roof; alley rules (section 14) to confirm; what each level gives a defender; moving
operatives between crews; passive help values; bonus prices; cell level pace.

## 11. Site choice analysis (for the designer)
All 4 active operatives join every raid, so the target site decides the board layout and what can be lost.
- Loudest (most netruns launched since the last raid): the player steers raids by where they launch. Hard to read
  ahead; invites launch-point juggling.
- Newest: punishes expansion; predictable. In a war-crawl toward corp HQ it is usually the same site as the front line.
- Front line (fewest hops to corp HQ): the guerrilla front, readable before you act. Claiming a site picks your next
  battlefield, and layouts differ, so "which site do I take next" becomes a defense choice too. A lost site moves the
  front back, a readable push-back. Risk: sites behind the front are never raided (safe rear); fine, since HQ integrity
  still pays for every leak.
Recommendation: front line.

## 12. Board: one central block, roads around it (designer, sheet 6)
Reference (layout idea only): `ref/designer_block_layout_2026-12-11.webp`. Example, an L-shaped building:
```
      |   |           |   |        = and | : road cells, about a quarter of a block side each (1x4 per side)
  ====+===+===========+===+====    + : intersection; roads run on off the board both ways
      | R  #########  R   |        # : the building the site is in (no doors)
  ====+    #########      +====    R : a rooftop an operative can stand on
      |    ####.....      |        . : open corner of the lot (an L leaves it empty)
      | R  ####.....      |
  ====+===+===========+===+====    corp routes: drawn arrows along the roads, set and shown
      |   |           |   |
```
- One central city block. Block shape, size and building types vary by layout: square, L, U, two buildings, an open
  corner. Not every corner is a usable rooftop.
- Cells are big and few: a road side between two intersections is about 1x4 cells.
- Operatives stand on rooftops; only the 4 active operatives are placed.
- No doors: the site is a building, not a room.
- The corp enters along the roads. Routes are **set and shown**. Some planning options force a reroute (example: a
  Burning Car), and the player sees the route change while planning. DEFEND never reroutes; units break through it.
- **Blended stacks**: an operative's whole kit goes into one cell as a single stack that has all of its types (for
  example ATTACK + DEFEND + STATUS). One stack at first, a second one at a later level.
- **Perches**: corner or mid-street roofs, on the central block and on the blocks facing it across the road (a 4x4
  block could offer 8 inner and 8 outer). Each layout marks which roofs are perches.
- **Intel spots**: each route ends at a marked spot on the block where a unit pulls intel; a layout has several, so
  different routes can end at different spots.
- Roads on all sides; the corp uses 1 or 2 per wave. Reroute pieces come from one-raid bonuses and class signatures.

## 13. Layout library candidates (Gemini catalog, designer wants variety; review in sheet 8)
| # | Template | Fits as is? |
|---|---|---|
| 1-4 | Square, long avenue (2x1), sliver (3x1), mega-block (2x2) | yes |
| 5-8 | Alley split, cross-alley courtyard, T-alley dead end, Z-bend alley | yes, if an alley is just another road and intel spots may sit in it |
| 13 | L-shaped wraparound (open corner) | yes |
| 16 | Podium and tower (continuous roof track) | yes: many perches |
| 18 | Canal / waterfront (3 roads) | yes, a small exception to "roads on all sides" |
| 10-12 | Wedge, diagonal boulevard, 5-way pentagon | needs diagonal streets in the city generator |
| 17 | Roundabout | needs curved one-way roads; its loop idea leaned on triggers |
| 9, 14, 15 | Skybridge, overpass, sunken plaza | add line-of-sight and height rules (new rules) |
Authoring per layout, as in the catalog: route graph (roads and alleys), stack cells, perches with reach, intel spots.
Designer (sheet 8): all 18 go in the library, angled and height blocks included. 2 to 4 intel spots per layout; 6 to 12
perches for now.

## 14. Alleys analysis (designer asked: alleys only for some unit and defense types)
Proposed rule, one line each, using the four types:
- Corp: only **single-type** units fit an alley. Blends (uniques, the ATTACK+DEFEND tank) stay on roads. Bosses break
  the rule, as bosses do.
- Ours: stacks may stand in an alley; **reroute pieces** (Burning Car) may not.
Corner cases and the fix for each:
1. A reroute leaves a big unit no legal road (its only detour is an alley). Fix: a reroute piece lights only where
   every unit on that road still has a legal route; the planning view shows the new route before you commit.
2. A wave splits (small units take the alley, big ones the road), so arrival times differ. Fix: routes are authored
   per wave and drawn per unit kind; this is a design tool, not a surprise.
3. A status that moves units (the wheel's scramble) pushes a tank into an alley. Fix: statuses never move units in a
   raid (same as "DEFEND never reroutes").
4. A DEFEND stack in an alley: units break through it, as on roads; no reroute.
5. An intel spot reachable only through an alley can only be hit by small units. Fine: a deliberate weak spot.
6. If our stacks could not enter alleys, alleys would be a free lane for the corp. Hence stacks are allowed.
Verdict: it works if the corp side is the single-type rule and the only thing barred on our side is rerouting.
