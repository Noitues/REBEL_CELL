# VS1 parity builds: common part (V52 to V55)

Browser prototype task (NOT Godot). Edit `tools/proto_web/campaign_auto.html` in place, bumping the build id as the
build brief says. Designer 2026-11-29 (route B): "we want the lightweight non godot system to be able to run monte
carlo balance passes without the overhead of godot. All of the data it acts on should be common to data files so godot
can just use them as resources."

## The port is the rules reference (read-only)
`D:/Godot/rebel_cell/.claude/worktrees/port-campaign-b`: `docs/DECISIONS.md` (huge: grep the heading, read ranges),
`scripts/core/`, `content/`. Mirror the port's rules, numbers, order of operations, content ids and .tres field names.
Hard rule (designer, repeated): "Stop inventing new things". Add NO content, mechanic or number the port does not have.
Where the port text and code disagree, mirror the code and say so. Where the port leaves a value as a placeholder,
keep the placeholder and list it.

## Data
Every table the new system reads lives in a JSON file under `tools/proto_web/export/data/` (written by
`export_proto.js` from the page's own tables, as the existing files are), with field names = the port's .tres field
names. The report gives the schema: file names, fields, types, one example row. The port builds an importer from it.

## Each build
- Lever-gated: one master lever per system; at its old value the page reproduces the previous build exactly
  (5 seed campaign fingerprint, 42 raid fingerprint, fights fingerprint).
- Forecast = real wherever a forecast shows the new rule; 10 random-move campaigns x 300 moves: 0 throws, 0
  no-legal-move states.
- The campaign bot and the bench get a deterministic policy for every new choice (state it in two lines); no policy may
  read hidden information.
- View: the smallest readable control for each new move, no panel of text, desktop width, US English.
- Export regenerated, goldens re-recorded under the new defaults (list each changed file and why), one or two new
  goldens per new rule, `node tools/proto_web/export/replay_golden.js` 0 mismatches, ENGINE_ORDER.md section.
- Bench: the tables named in the build brief, before (lever old) and after; `tools/proto_web/balance/BASELINE.md`
  replaced with the new header; tables whose inputs did not change are copied and labelled so. Do not tune; report.
- Commits, each on its own: page; `tools/proto_web/export/`; `tools/proto_web/balance/`.

## Rules
Work directly in D:/Godot/rebel_cell/.claude/worktrees/rebel-cell-combat-critic-91c106 (branch game-v2); you are the
only agent on it. Owns: `tools/proto_web/`. Shell: `docs/process/ONBOARDING.md` section 3. No Godot, no solvers. Bench
at most `--jobs 4`. Scratch in `D:/rc_tmp/<build>`. Commits with TEMP=TMP=D:/rc_tmp/tmp and QUICK=1. Never push. Do
not touch `.claude/HANDOFF.md`. The page is 1.6 MB: grep and read ranges only. Commit the page as soon as the rule and
its tests pass, before the bench.

## Stop when
Done, or 2 h without progress: stop at a committed, consistent point (replay 0 mismatches) and report what is left.

## Report (under 45 lines)
Rules as built (one line each, with the port location); levers; move ids; state fields; export schema; bot policy;
goldens changed / added; tables before / after; placeholders kept; commits; what was not done or not verified.
