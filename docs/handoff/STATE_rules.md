# STATE — rules (Campaign B port, slice S1b) — 2026-11-14

S1b items 4 and 5 are done on `port-b/s1b` (see `git log -1`, not pushed). Nothing is open for this slice.

- `BOpData` / `BOpVocabularyData`, `ops` fields on every in-scope schema, importer without the temporary bridge, grep test,
  schema smoke checks, tuning test with a card op number: all green (`QUICK=1 bash tools/precommit.sh --base game-v2`).
- Coverage report: `node tools/proto_web/export/ops_coverage.js` -> `docs/design/campaign_b/OPS_COVERAGE.md` (rerun after each re-export).
- Held: 31 talents, 18 traits, 67 AM.* raid functions. Designer question (TURRET / NODE fire text) logged in DECISIONS.
