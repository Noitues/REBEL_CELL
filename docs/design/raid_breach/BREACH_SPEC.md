# Raid: the Breach (DRAFT spec, planning only)

Status: design draft from the raid design partner session, 2026-12-11. Nothing here is built. Rulings are logged in
`docs/DECISIONS.md` ("Raid simplification, sheet 2" and "Raid breach, sheet 3"); items marked OPEN await a sheet.
It replaces the current port raid (route of stops, sockets, in-raid shop, rounds per stop) once the designer turns to
building. Pillar 3 holds: plan, then watch it resolve.

## 1. One place: the preset site
- The city generator places about a dozen pre-built **site layouts** through the city. The HQ-to-HQ network is built
  from a subset of those candidates. A layout varies only in flavor, words, colors, rotation and mirroring.
- A **netrun** is the straight street leading up to a site, ending with the site itself being hacked.
- A **raid** zooms on that same lot: the site, its 2 to 4 approach streets, and a few **pads** for our pieces.
- Three zoom levels on one city (city view, raid zoom, netrun zoom) share one cinematic zoom.
- Every layout is built and tested in the web prototypes first, so it plays the same in Godot whatever the seed.

## 2. What starts a raid
- Heat marks (today 25 / 50 / 75 / 100) dispatch a corp **breach team** to ONE telegraphed site we hold.
- There is no march across the city and no separate HQ stop.
- Which site is chosen: OPEN (today's rule picks the site with the most netruns launched from it since the last raid).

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
- Each operative brings a small **kit** of pieces in its class's types; the kit grows with level. Sizes: OPEN.
- Each operative stands on a pad and **changes how pieces within its reach behave** (example: DEFEND hits back). Its
  class sets which type it changes; its talents change how.
- Growth comes from netruns only: experience and talents. **No shop in the raid**; no in-raid credits.
- Which operatives join a raid (all active, or only those stationed nearby): OPEN.

## 5. Information
- Like Guildrun: every stat of every piece and unit is shown; nothing previews the outcome. The player builds
  perceived gains in stats and combos, then watches it play out.
- Each wave's entry streets and unit mix are shown before it is placed against. How far ahead later waves are shown:
  OPEN.

## 6. Playout: plan, wave, re-place (option B, to adjust after play)
1. **Brief**: the site, the approach streets, the corp's strike profile for this Heat mark.
2. **Place**: put kit pieces on pads, operatives on their pads.
3. **Wave 1** plays out hands-off on its entry streets.
4. **Re-place**: the next wave's streets are shown; move pieces to answer it.
5. Waves 2 and 3 repeat steps 3 and 4. Waves come from different streets, so one fixed answer does not hold all raid.
- Why B: with waves from different paths, a single plan cannot cover everything and HQ damage would be inevitable.
  Re-placing between waves keeps a clean defense possible. Re-place freedom and damage carry-over: OPEN.

## 7. Stakes
- A corp unit that reaches the site **pulls intel** (forensic logs from our hardware): each costs **HQ integrity**,
  counted once. HQ integrity belongs to raids only; 0 loses the campaign.
- Whether the site itself can fall: OPEN.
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
Site choice rule; kit sizes; who joins; later-wave visibility; re-place freedom; damage carry-over; site fall; Heat 100
boss; what credits buy now; bot gunners; the boss retry raid.
