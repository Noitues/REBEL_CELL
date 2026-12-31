# V58e: finish V58d (export, goldens, checks, tables). No tuning.

Browser prototype task (NOT Godot). Page stays `v58-3` unless a fix is needed (then v58-4). V58d changed the page and
the bench but ran out of time before the export. Read `docs/design/v2/VS1_BALANCE.md` section "V58d" and
`docs/handoff/vs1/briefs/COMMON.md` ("Data", "Each build"). Budget: 60 minutes wall. Change no balance number.

## Items, in order
1. **Raid mix as data.** `RAID_MIX` (per-Heat unit sets) and `RAID_COUNTER` (unit -> countering role, with the reason)
   leave the page as constants and become export files `export/data/raid_mix.json` and `raid_counter.json`, read by
   the page from the embedded export the same way the other tables are; levers `mixRule`, `soloSplit`,
   `hqRaidCapPct` and the three hp levers in `levers.json` with old values. ENGINE_ORDER.md new section (where the mix
   is rolled, which rng stream, in which order relative to the old doctrine roll). README V58d line.
2. **Goldens.** Remove the PIN58D shim from `replay_golden.js`: goldens carry their own header levers. Re-record the
   raid goldens and the 7 main campaign goldens under the v58-3 defaults (siteShield 1, mixRule 1; the main set no
   longer pins siteShield 0). `campaigns_layout` and `campaigns_gap0` keep header pins (add the V58d old values).
   `golden_port` README env line gains `hqRaidCapPct:20,mixRule:0` plus the three hp levers' old values if needed.
3. **Checks.** `replay_golden.js` 0 mismatches on main, `campaigns_layout`, `campaigns_gap0`, `golden_port`;
   `cell_fuzz.js 10 300` and `wheel_fuzz.js 10 300` clean; `lever_fingerprint.js` with every V58 lever at its old
   value equals f30973ea (let it finish; report the value).
4. **Tables.** `balance/BASELINE.md` at v58-3: shield table (6 rows), campaign 40 seeds (default bot), and the site /
   spread / role tables re-run (labelled "carried" since v56). Copy the campaign and shield tables into the "V58d"
   doc section, replacing the 12-seed campaign line.

## Output
Do not try to commit (the hook's Godot tests fail in agent worktrees): `git add -N` new files, write
`git diff HEAD --binary > D:/rc_tmp/v58e/full.patch`, hand back.

## Report (under 25 lines)
Export schema deltas (file names, fields), ENGINE_ORDER section, goldens re-recorded, check results with counts, the
fingerprint value, the 40-seed campaign line, patch path, not done.
