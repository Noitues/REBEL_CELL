# REBEL_CELL — Instructions for Claude Code

Cyberpunk roguelite deckbuilder in **Godot 4.7 / GDScript** (Campaign B). Fights are Takeovers on a
12-segment wheel; a netrun is an 8-node street; the campaign claims city sites, with Heat triggering
grid raids that defend them.

## Read before working
- `docs/GDD.md` — v3, the rules. It is the source of truth for game behaviour (the old Waves / Tide GDD
  is archived in `docs/design/v2/`).
- `docs/design/campaign_b/PORT_SPEC.md` — the port spec: data-driven architecture, slices S0 to S10,
  gates G1 to G5, constraints and open items. Companions in that folder: `NAME_MAP.md` (words),
  `ART_CANDIDATES.md` (art picks).
- `docs/MILESTONES.md` — what to build now and how it's accepted (the Campaign B port block is the live
  plan). Work on the current slice only.
- `docs/TECH_SPEC.md` — architecture, determinism, RNG, saving, testing.
- `docs/STYLE_GUIDE.md` — visuals (carries a banner: combat and raid sections describe retired screens).
- `docs/DECISIONS.md` — decision log. Append to it; never silently change the GDD.

## Commands
- Tests: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
- Tests in parallel (same scripts, shards balanced by measured time, each shard its own
  user://; exits non-zero on any failure, crash or skipped script):
  `python tools/run_tests.py` (4 shards; `-j N` for N). Fast tier for iteration (a
  couple of minutes): `python tools/run_tests.py --tier fast`. See `docs/TEST_SUITE.md`.
- Schema smoke test: `godot --headless --path . -s tools/schema_smoke_test.gd`
- Campaign B import (generated content, never hand-edited): `godot --headless --path . -s tools/import_b/import_b.gd`
- Campaign B import check (counts + content hash vs the export): `godot --headless --path . -s tools/import_b/check_import.gd`
- Golden parity: the port's golden tests run in the fast tier (`test_takeover_golden_fights`, `test_street_golden`,
  `test_raid_golden`, `test_campaign_golden`); the prototype replays its own goldens with
  `node tools/proto_web/export/replay_golden.js` (exit 0 = all digests equal; regenerate with `export_proto.js`).
- Content validation (from M0): `godot --headless --path . -s tools/validate_content.gd`
- Anything that must render in a real window (Movie Maker captures, storyboard, motion
  lab, profiling): `python tools/run_windowed.py --log <file> -- <godot args>`, from a
  worktree or a copy. Never launch a windowed `godot` directly: it can take the user's
  keyboard and mouse focus and play sound. See `docs/TEST_SUITE.md` "Windowed checks".
- Between gates (an edit, a commit, an agent hand-back): `bash tools/precommit.sh [--base main]`
  (parse check, smoke / validate only when touched, diff-selected tests). At a **User-Ready
  Gate** (a merged feature, a milestone group, before any push of main): all three, with the
  **full** suite (single process or the parallel runner) run **once**, in isolation. Never run
  the full suite three times: a red run is investigated with the runner's rerun-alone verdict
  (`ORDER-DEPENDENT` / `fails alone too`), fixed, and run once more. A new test script goes into
  `tests/test_manifest.json` with its tier (`test_suite_integrity.gd` checks it). Process:
  `docs/process/00_README.md` (CP-001 rulings, 2026-10-11).

## Solver runs (memory guard; designer 2026-11-04, after two PC crashes)
Parallel headless `*_solver.gd` runs exhausted the PC's memory (57 + 11 + 5 GB) and crashed it twice. For every
session and every sub-agent:
- Run solvers ONLY through the guarded launcher: `python tools/run_solver.py --log <file> -- --path <project> -s
  res://tools/.../<x>_solver.gd -- <solver args>`, or a batch with `--jobs <file.json>` (or `run_solver.run_batch`
  from Python). Never start `godot --headless -s ..._solver.gd` yourself, and never several at once by hand, from a
  shell loop, `&`, or your own Popen pool.
- Limits (the launcher's defaults; never raise them without the designer): at most 4 solver processes at once; a run
  above 12 GB is killed; no new run while solver memory would pass 32 GB in total or the system has under 16 GB free.
- Before a batch, check for solver processes already running (the launcher refuses while any it did not start are
  live): do not start a second batch beside another session's.
- If a run hits the watchdog or a limit, or the launcher refuses: STOP and report it with the numbers. No retry, no
  relaunch, no raised limits, no `--clear-trip` until the cause is found. Never relaunch a batch after a crash or reboot
  without asking.
- A new solver keeps its caches bounded by what they hold (states), not by entry count; measure one run's peak under
  the launcher (it prints each run's peak; proto_slice's `--memstats=1` prints cache sizes) before any batch, and give
  jobs an `expect_gb`. proto_slice after the fix: under 2 GB per run up to beam 6 for swap / redraw / none; consistency=keep 1.15 GB at beam 3
  once its beam was capped (2 keep variants per board, fe8f2e2b; before that one seed reached the 12 GB watchdog).

## Non-negotiable rules
1. **Deterministic core.** Game rules live in pure `RefCounted` classes under
   `scripts/core/` with no Node or scene dependencies. Same seed + inputs = same result.
2. **Randomness only via `RngService` streams**, passed in as parameters. Never call
   global `randi()`, `randf()` or `randomize()`.
3. **Never modify a loaded Resource at runtime.** Content (`scripts/data/` schemas,
   `content/*.tres`) is read-only; runtime values live in `scripts/state/` objects.
4. **Signal Up, Call Down.** Views emit signals upward and never change game state.
5. **No magic numbers.** Tuning comes from the generated lever configs
   (`content/config/b_fight_config.tres`, `b_street_config.tres`, `b_raid_config.tres`,
   `b_campaign_config.tres`, and `b_city_config.tres` for the city), the older
   `content/config/campaign_config.tres`, or content `.tres` files (`content/b/`, generated by
   `tools/import_b/import_b.gd` from the export data and never hand-edited).
6. **Every rule gets a test.** Preview must equal the real result; rewind must not cross a
   checkpoint; seeded replays must match. "Rule" means rule-bearing code: `scripts/core/`,
   `scripts/state/`, resolvers, save, RNG, content validation, layout at text 1.0 (1.6 / 2.0 deferred), reduce
   effects = end state. View glue, labs and tools get one flow test per screen and the Human
   Playtest gate, not unit tests; no tests for getters, setters or data round trips without
   logic (CP-001.1, 2026-10-11). **Scope until gameplay is final (designer 2026-10-13):** text 1.0 and mouse/keyboard only; no text-scale, high-contrast, gamepad or accessibility work (deferred tier).
7. Break ties deterministically (content id, then node id), never by dictionary order.
8. Keep `scripts/data/` schema changes minimal; add its check to `tools/schema_smoke_checks.gd` and
   log the change in `docs/DECISIONS.md`.

## When the docs don't answer something
Pick the simplest option consistent with the GDD pillars, implement it behind config if
it's a number, and add an entry to `docs/DECISIONS.md` under "Open questions for the
designer". Don't invent new mechanics or content beyond the current milestone.

## Style
- GDScript: static typing everywhere, `snake_case`, `class_name` for shared classes,
  `##` doc comments on public functions.
- One class per file; file name = snake_case of the class name.
- Small commits per acceptance criterion, with the criterion in the message.
