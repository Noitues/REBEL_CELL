# Breach prototype fix list R1 (from my play pass, 2026-12-11 night)

Folder: `tools/proto_web/raid_breach/`. Rules: `BREACH_SPEC.md`, `PROTO_BRIEF.md`. Every number stays in LEVERS.

1. **Waves must change roads.** On L seed 2 Heat 50 all three waves used the same two routes, so re-placing never
   mattered (the spec's reason for option B). Author per layout a road pool; each wave uses 1 or 2 roads (Heat 25:
   one road) and each wave differs from the previous one in at least one road. Deterministic from the seed.
2. **Intel crossing.** Route A on L passes intel spot 2,6 and ends at 6,9. Rule: a unit pulls at the FIRST intel
   spot it reaches. Fix routes/authoring so every route ends at its first spot; add a check.
3. **ASCII bug:** `play.js show` prints `undefined` at the end of row 2 (L layout); some row is one cell longer than
   the grid. Check all layouts' row widths; add a check.
4. **Status sources** (designer wants TOXIN and CORRODE tested in play): HACKER talent L2 = VIRUS or TOXIN, L4 =
   EXPOSED or WEAKENED (replacing today's pair); corp Shield applies CORRODE to the wall it hits from Heat 75; the
   Jammer applies HAYWIRE instead of JAM from Heat 75; Boss keeps CORRODE. Every status is then reachable in a raid.
5. **Perch only if useful:** a roof is a perch only if at least one legal stack cell is within its reach (removes the
   overpass trap perches).
6. **Page readability:** distinct fills: road (asphalt), alley (narrower, darker), overpass (raised, striped),
   central-block roof (warm), facing roofs (cool grey), open lot (black hatch). Perches light only while placing.
   Intel spots: one clear icon; a route's target spot glows in the route's color. Board scales to fit the viewport and
   the panel sits beside it at widths >= 1100 px (no dropping below on a 1280 screen). No people; units are markers.
7. **Monte Carlo runner** `mc.js` (designer: "make fast version"): N random raids (default 2000; Heat x layout x
   seeded crew roll x bot) in under 60 s. Add a `planner` bot that re-places each wave (smart already rolls out one
   wave; make sure one bot uses the re-place step). Output per Heat: held %, pull histogram (0/1/2/3/4/5), mean HQ
   loss, fell %, per-class damage share, held % with and without each one-raid bonus, top-3 perch share. `--sweep
   lever=a,b,c` reruns per value and prints a compact table. `--credits n` sets raid credits.
8. **Checks** for 1, 2, 3, 5 and one per new status source; `node checks.js` exit 0.
