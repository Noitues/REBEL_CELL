# SAVE2: autosave and a session log a tester can send (alpha audit M2, M3)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/save2 in NEW worktree D:/rc_tmp/save2/wt.
Audit M2: the campaign is written only by MENU > SAVE (scripts/ui/b/b_game.gd:436). M3: the log is a dev panel of raw
JSON rows (b_game.gd:930-936), nothing written to disk. The save user://campaign_b.save is seed + inputs and replays.
Items:
1. Autosave: write the campaign save at every screen change and after every resolved fight / raid / reward pick (not
   mid-fight unless the save format already holds a mid-fight state; FWB32 says it does: then also at each END TURN).
   Write atomically (temp file + rename) so a crash never leaves a broken save. Continue on the title loads it.
2. Session log: append one readable line per player action and result (screen, action, outcome, seed, build sha) to
   user://logs/session_<date>_<seed>.log, plus the save path; keep the last 10 logs. A menu item "OPEN LOG FOLDER"
   (OS.shell_open on the folder) in the campaign menu.
3. Tests: autosave after a fight and a screen change; kill-and-reload equals the no-save run (replay); a broken temp
   file never replaces a good save; the log gets a line per action.
4. DECISIONS "2026-12-10 SAVE2" (log format, where, how many kept).
Owns: save service / b_game save calls, a session log class, the campaign menu item, tests.
Not: rules, art.
Done when: `check.py pre --base <BASE>` green; the save / flow tests it selects 0 failing.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha.
