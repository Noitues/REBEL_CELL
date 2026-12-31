# FWB32: four-wedge is the shipped street fight (designer 1A)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb32 in NEW worktree D:/rc_tmp/fwb32/wt. Pattern: FWB9.
Designer 2026-12-09 (DECISIONS "Alpha audit decisions", 1A). Audit B1: content/config/fw_seam_config.tres:7
netrun_fight = "takeover"; scripts/ui/b/b_game.gd:35-36,177 turn four-wedge on only from the `--fw` user arg.
Items:
1. Ship four-wedge: netrun_fight = the four-wedge value in fw_seam_config.tres. A new game started with no args plays
   four-wedge in every normal and elite street room. Keep a dev arg to fall back to Takeover (e.g. `--takeover`) for
   comparison; `--fw` becomes a harmless no-op.
2. The rack (street end, T_BOSS) and the HQ boss stay Takeover for now (2A is coming from the four-wedge engine);
   nothing else changes.
3. Tests and tools that assumed the Takeover default: update them to state the mode they need explicitly (do not
   weaken them). tools/b_capture stops under --fw (b_capture.gd:126, 'outcome' on Nil): fix so the capture pack runs
   with the shipped default.
4. Tests: a new campaign's first street fight is four-wedge with no args; the fallback arg gives Takeover; saves made
   with either mode load and replay (or are refused cleanly if not replayable: say which).
5. DECISIONS "2026-12-09 FWB32".
Owns: fw_seam_config.tres, b_game.gd arg handling, tests / tools that assumed the default, b_capture.
Not: four-wedge rules, Takeover rules, art.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` and the b_capture / street tests it selects 0
failing; the b_capture pack runs under the default (log path in the report).
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha.
