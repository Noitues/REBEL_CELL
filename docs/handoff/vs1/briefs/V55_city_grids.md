# V55: raids on the port's real-city grids, branching street (port RR1 / RS1b / RC1 / RB2, PNB1)

Read `docs/handoff/vs1/briefs/COMMON.md` first; it applies in full. Build id -> `v55-1`. Base: the head V54 left.
Port data (read-only, copy into ours): `tools/proto_web/export/city_grids/` on port-campaign-b @ ae30fc5a9:
seed_01..12.json + index.json + README (433 grids over 180 raids: seeds 1-12, street rows 0-4 x target columns 1-3,
every stop; README maps each field to our `gridFromLayout` names; index.json has entry_gap 4, stop spacing 9 lots,
grid 9x5, camp_gap 2, spot_beside 2; paths carry no `col`, the page draws it; `city` has no counterpart here).
Port rules: DECISIONS near 14207 (RR1), 14485 (RS1b), 15360 (RC1), 15756 (RB2), 16803 (PNB1) and
`content/config/street_branch.tres`.

## Items
1. Lever `gridSource` (`city` default; `layout` = v54): under `city` a raid stop's grid comes from the dumped city
   grids instead of genLayout / gridFromLayout. The node side loads the JSON files; the page embeds a compact copy
   (say the size added; if over 300 KB embed seeds 1-4 only and keep all 12 for the bench). Mapping from a campaign
   raid (seed, target site, stop index) to a dumped grid: mirror the port's key (seed, street row, target column,
   stop); for campaign seeds outside 1-12 use a deterministic hash onto the sample and say so.
2. Slot / free-cell rules exactly as the port's grids give them (1-lot cells, entry gap 4): the port measured median 5,
   min 1 free cells per stop; report ours on the same sample (must match the port's rb1 numbers if you can find them
   in DECISIONS).
3. PNB1 lever `streetBranch` (1; 0 = v54): netrun street with 3 start rooms and 1-2 non-crossing links per room, as
   `street_branch.tres` and the port's generator do it (same layer count and room mix).
Standing rulings: never add slots; raids must work on arbitrary street layouts (keep `layout` working).

## Data
`export/city_grids/` copied as-is (do not re-derive); `export/data/street_branch.json`.

## Bench
`site`, `spread`, `role`, `route` 10 seeds on city grids against the same on layouts; `campaign` 20 seeds. Add a table
"held % by free cells at the stop" (1-2, 3-4, 5+), all four Heat columns.
