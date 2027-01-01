# Handoff — REBEL_CELL (game v2 port, coordinator session)

| | |
|---|---|
| Written | 2026-10-31 08:12 (local) |
| Session id | local_dedc18fe-d06f-4992-967a-40cf0cd1f4a7 (transcript: C:\Users\noitu\.claude\projects\D--Godot-rebel-cell--claude-worktrees-rebel-cell-combat-critic-91c106\b9148c69-6363-4add-9ce4-cac7c174fce4.jsonl) |
| Branch / commit | `game-v2` @ 59e08616, clean tree (only untracked .uid files), worktree `D:\Godot\rebel_cell\.claude\worktrees\rebel-cell-combat-critic-91c106`; nothing pushed; `main` untouched (old wheel game) |
| Reason for pause | User request: clear the session, resume after the Saturday token reset |

## Goal
Port "game v2" (Shifting Waves combat, Bloom Tide raid, fight HP = run HP; GDD `docs/GDD.md`) into a playable Godot 4.7
vertical slice on branch `game-v2`, then raise its critic/playtest scores. `game-v2` is swapped in whole over `main`
later (designer ruling); `main` stays the old game. The port is DONE and merged; the work now is quality (critic +
playtests), then the deferred motion pass.

## State of the tree
Clean and green: every slice merged with a green precommit. Merged this run (newest last): S2-S8, V1a-V1k, P1/P2,
R1/R2/R3, T1, T2, I1, A1, S10 (wheel retired: Waves is the only fight model; old wheel saves are refused with an OLD SAVE
notice). Head 59e08616. Nothing half-finished. Overnight report (read first):
`docs/design/_reviews/OVERNIGHT_2026-10-30.md` (+ evening update). Decisions log: `docs/DECISIONS.md` (append only).
Reviews: `docs/design/_reviews/REVIEW_V2_R9.md`, `D:/rc_tmp/gdd_v2/REVIEW_V2_R10.md` (committed copy under docs), `REVIEW_V2_R11.md`
(D:/rc_tmp/gdd_v2/, not committed). Playtests: `docs/playtest/claude/PB-V2-001..003/_FINDINGS.md`.

## Designer rulings in force (do not relitigate)
- Never push; `main` stays the old game. Precommit only, no full suite. US English. Text 1.0, mouse/keyboard only.
- NO tutorial in the slice (memory `no-tutorial-in-slice`). NO "safe first fight" (gentle first fight on Tier 1 netruns
  only = no Adjuster, R1). Halcyon Eye/corp HIBERNATED until its design.
- SET may preview landings (done, V1k). Motion/animation pass DEFERRED until after the Saturday token reset.
- Layer-4 jack-out is back (below 12 HP); Elite win adds a GUARD raid card (cap 8); home hits 13/20/26/44/48 (R2/R3, M12).
- A raid during a netrun is reached by zooming out to the city view (V1g). Wild Safehouse card names its type (P2).
- Token-saving: coordinator on Sonnet medium; agents Sonnet low/medium (Opus only with an `OPUS-BECAUSE:` line); judging
  via Batch API; no polling; no extra critic/playtest rounds before the reset. Playtester batch cap $40 (actual spend small).

## Decisions and rationale
- Scores: critic r9 31/60, r10 35/60 (Opus), r11 33/60 (Sonnet: not comparable). PB-V2-001 enjoyment 2.8, -002 3.2, -003 2.6
  (-003 used Haiku testers: noisy; mostly "clicks ignored" which I1 measured to be mostly tester-side; only a real
  "motion eats clicks on custom-drawn controls" bug was found and fixed).
- Action mode (A1) was chosen so cheap testers stop aiming the mouse: `actions` / `do ID` via `PlaytestBridge`
  (env REBEL_PLAYTEST_ACTIONS), raw clicks only behind `--raw-input`; separate deterministic click-coverage script.
- Many "bugs" from testers were misreads; always reproduce with a flow test (real `Input.parse_input_event`) before fixing.

## Constraints and gotchas (these cost hours)
- NEVER type `python -` in any form (no dash arg, no -c, no heredoc/stdin, no filler, not piped): hangs the machine (33
  slips so far, incl. agents). Write a .py file and run it by path. Don't put .py files in D:/rc_tmp itself (inspect.py there
  shadows the stdlib): use subfolders. Briefs in `D:/rc_tmp/gdd_v2/briefs/` repeat the rule.
- C: is full: use `TEMP=TMP=D:/rc_tmp/tmp`. Never pipe Godot output. Windowed Godot ONLY via `python tools/run_windowed.py`
  (private APPDATA copy, never the real profile). Don't touch D:/rc_art/* (art-pass session owns the look; ask via mailbox
  `docs/handoff/netrun_art/MAILBOX_TO_ART.md` on main: B-083 asks it about jack-in time ~21 s in scripts/city3d).
- Agent cap is 5 worktrees. Agents must commit themselves before handing back (V1i handed back uncommitted once).
  `general-purpose` agent type is rejected; use fix-rules / fix-visual / fix-mechanical / auditor / playtester.
- Merge recipe (in this worktree): remove untracked `.uid` files the merge would overwrite; `git merge --no-ff --no-commit
  refs/heads/<branch>`; DECISIONS.md / strings.csv conflicts are append-only: `python D:/rc_tmp/tmp/union_conflict.py <file>`;
  dup check `python D:/rc_tmp/tmp/csvdup.py assets/text/strings.csv`; `godot --headless --path . --import`; move the old
  `D:/rc_tmp/tmp/precommit_rebel-cell-combat-critic-91c106` aside; commit with `TEMP=TMP=D:/rc_tmp/tmp git commit -F msg` in
  the background (the hook runs precommit, 10-60 min). Failures: `python D:/rc_tmp/tmp/shard_fails.py <precommit>/tests`
  (read results.xml, not logs). Commit trailers end `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.
  (The `D:/rc_tmp/tmp/*.py` helper scripts live outside git; recreate them if the folder is gone.)
- Known test traps: tests clicking UI must `await StrayScene.clear(get_tree())` in before_all (a leftover Waves fight scene
  covers panels, `tests/helpers/stray_scene.gd`); the core `test_waves_core` bans number literals >= 2 in core waves files
  (read config); new tr() keys must be in `assets/text/strings.csv` (append by hand; export drops rows);
  `test_no_bare_id_sort` (use IdSort.sort_ids).
- PB-V2-002/-003 judge output: run `python tools/playtest/run_batch.py --batch ID --game v2 --build SHA --mix ... --limits ...`;
  v2 uses `docs/playtest/claude/playbook_v2.json`. The judge's proposals "restore the tutorial"/"align for Perfects" are noise.

## Verification status
Every merge ran its precommit (parse/rules/tests = 0). No full suite (ruled out). Fast tier run once on b09f9b9d (28 order/load
failures were load, 1 real fix). `check_all_clicks.py` (37 min) was never run end to end after its last edit (A1 caveat).
The bridge `reacted` check was verified on fight and route pages only; no real tester session has used action mode yet.

## Next steps (after the reset, in order, cheap models)
1. Re-run `python tools/playtest/check_all_clicks.py` end to end (30-40 min, no API); fix real dead controls (known small ones:
   end-screen "MORE BELOW" hint button, pause "Copy campaign code" feedback, setup "-" control).
2. One cheap tester in action mode to confirm the flow, then a small batch (Haiku/Sonnet, `--limits`), judged via Batch.
3. One Sonnet critic round with action mode (brief template: `D:/rc_tmp/gdd_v2/briefs/CRITIC_R11.md`; tell it: no tutorial by
   design, Halcyon hibernated, SET acts two turns out).
4. Start the motion pass (designer: after the reset): card plays, Nudge/Spin, end turn show no readable motion (PB-V2-002 §5).
5. Ask the art-pass session about jack-in time (mailbox B-083) and blank loot card faces (placeholder art is theirs).

## Open questions for the user
- SET acts two turns out (END TURN steps rings by THIS turn's step): is the GDD/HUD wording "SET NEXT" misleading? 
- Hungry routing still wins in more runs than okay (no raid-side reward can fix it); keep as the risky line or add a netrun-side payoff?
- Card pool = only the 10 starting kinds, so offers can never be "new" (thin content by design): leave?
- Genome Core is a placeholder fight and the six Solace enemies have no Waves units: when to design them (needs direction)?
- Cleanup only the user can do: stray processes PIDs 9748, 14236, 17000; undeletable worktree folders
  `agent-a7e0ab583fc31ee0c` and `agent-a48fd2cbf43024dd3` (+ branches worktree-agent-*); leftover branches `s10-triage-1..4`,
  `s10-fastfix`, `s10-tools`; `D:/rc_tmp/r10_wt` is a spare detached checkout used by critics.
