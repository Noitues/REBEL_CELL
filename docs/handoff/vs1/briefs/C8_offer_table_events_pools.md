# C8: one rarity offer table, events as data, pool sizes counted

Browser prototype task (NOT Godot). Rulings (read them first): `docs/DECISIONS.md` lines with "K2", "K6", "K7 A"
(designer, relayed 2026-11-30; grep `K6 "Definitely not one pool`) and the 2026-12-01 entries on scope (payloads
netrun-only, implants netrun-only, free implants two per netrun, doctrines campaign-only). Plan row:
`docs/design/v2/TAG_SCHEMA_PLAN.md` "C8". State of the build: `tools/proto_web/export/ENGINE_ORDER.md` (last
sections AF to AH), export README "G2" to "G4", `docs/design/v2/TAG_READS.md` row H10 (`rewardPools`, `rollOffer`),
`docs/handoff/vs1/briefs/COMMON.md`. Budget: 180 minutes wall. Page version: next after the base. NO win-rate
benches: correctness checks only. A replay set takes about 4 minutes, the export about 12: full export ONCE at the
end, one node process at a time. This checkout is CRLF: run the export on an LF copy of the page
(`HTML=D:/rc_tmp/c8/page_lf.html node tools/proto_web/export/export_proto.js`), or its RBUILDS regex fails.

## Part 1: the offer table, lever `rarity5Rule` (CL, 1; 0 = the base page exactly)
Designer K6: one pool and ONE table "Fight Type, Tier Netrun, Percent for Common, Uncommon, Rare, Epic, Unique. Then
at each fight reward, all we do is look up the table, roll to see what card rarity we get, then look in the card
rarity pool for that type and randomly choose one."
- Data `offer_table.json` (read by the page from an embedded copy, exported as is): one row per fight type on the
  page (normal, elite, mid rack, final boss, HQ room, event / stash: list what exists) x netrun tier (1, 2, 3, HQ),
  five percentages summing to 100. Starting numbers: derive them from what the page's current pools hand out per
  fight type and tier (measure, then round), so the lever changes the MECHANISM, not the feel; say the measured
  shares beside each row.
- Every payload reward offer rolls each of its cards through the table on the existing reward RNG stream (state the
  draw order; one draw for rarity, one for the card; deterministic ties by id). Class gate and the runner's families
  apply inside the rarity pool as they do today. An empty rarity pool for that class falls to the next lower rarity
  (state it); never an empty offer. UNIQUE keeps its existing rules (one copy, costs) and is offered only through
  the table.
- EPIC: the vocabulary has it and no card carries it. Do NOT invent cards. Propose in the report which existing
  rares / uniques would be re-tagged EPIC (a list with one-line reasons), built as data behind `epicRetag` (CL,
  default 0), table EPIC column at 0 until ruled.
- Implants, weapons and doctrines are NOT on this table in this drop (implants follow G4's rule).

## Part 2: events as data, lever `eventData` (CL, 1; 0 = the base page exactly)
Designer K7: "a system that is formulaic for events ... Is it random, fixed; is it a decision or unknown, is there a
cost or free, what is gained or lost ... a whole table of events of just data ... what netrun tiers an event can
occur in, are their any dependencies (event #43 must have been seen, or Must have item #123)". Narrative text comes
later and must not touch the data.
- Data `events.json`: id, tiers allowed, weight, `pick` RANDOM / FIXED, `kind` DECISION / UNKNOWN, options each with
  `cost` (credits, integrity, a payload, none), `gain` / `loss` as typed effects from the page's existing reward and
  penalty verbs (list the closed verb set you used), `requires` (seen event ids, held item ids, class in crew),
  `once` per campaign, one plain `label` per option (no story text).
- Re-express EVERY event / stash the page has today as rows (lever on must reproduce today's outcomes for those
  rows: prove it with an A/B fixture), then add rows only where a tier has fewer than 4 eligible events, built from
  existing verbs, tagged `new_1201`, listed in `docs/design/v2/VS1_NEW_TONIGHT.md`. G4's free-implant ledger still
  applies (an event's implant gain respects it). No forced health loss (standing ruling): a loss is always the
  price of a chosen option.

## Part 3: pool sizes (report + check, no content)
Designer K2: "if a run can have 6 reward offers, we should have 30 options in the pool". `pool_census.json` and a
table in the README: per class x rarity x netrun tier, pool size vs offers per run (measured on 8 bot seeds, counts
only), ratio, and every cell under 5x flagged. No new cards in this drop: the flagged cells are the content order.

## Checks and output
Own worktree under `D:/rc_tmp/c8` (branch `c8` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/c8/full.patch`. Goldens: campaign sets pinned `rarity5Rule: 0,
eventData: 0` in sources AND generated files; fight / raid goldens must not change; `golden_port` and export README
env lines gain both at 0. `replay_golden.js` 0 mismatches on all four sets; the previous commit's goldens replay
clean with `RC_LEVERS_CL='{rarity5Rule:0,eventData:0}'`; both fuzzers (G3=1) 10 x 300 clean with the levers on;
every existing fixture exits 0. New `c8_fixture.js`: lever-0 identity against the base page; table rows sum to 100;
over 20000 seeded rolls per row the rarity shares match the table within 1.5 points; fallback when a pool is empty;
no empty offer in 10 x 300 random campaigns; events: schema closed (unknown verb fails), today's events reproduce,
`requires` / `once` / tier gates hold, preview = result for every option. `TAG_CENSUS.md` regenerated; export README
"C8"; ENGINE_ORDER.md section; TAG_READS.md row H10 updated.
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 40 lines)
The table (rows x 5 columns, measured shares); the EPIC proposal; event count per tier (existing / new); pool cells
under 5x; readings to confirm; replay counts; patch path; not done.
