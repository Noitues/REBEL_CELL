# TOOLS1: playtest tooling plays Campaign B (alpha audit S7)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/tools1 in NEW worktree D:/rc_tmp/tools1/wt.
Audit S7 (docs/handoff/gates/ALPHA_AUDIT.md): scripts/ui/kit/game_moves.gd lists no Campaign B screen ("none yet"), so
black-box testers (tools/playtest, testers use function-call game moves only) see "loading" on every screen;
tools/b_capture stops under the four-wedge default (b_capture.gd:126, 'outcome' on Nil).
Items:
1. GameMoves for Campaign B screens: title, map (dispatch / site pick), street (room pick, GO), four-wedge fight (play a
   card on a wedge, END TURN / SEND IT, undo), reward pick, HQ (shop buy, workshop basics), raid planner (hold, place,
   SEND IT incl. the undocked question), raid playback (DONE), end screen. Each move calls the same intent the view's
   click sends (no second path), with its preview number where the screen shows one.
2. tools/b_capture runs under the four-wedge default (fix the Nil read; the fight record may be fw).
3. A test: a seeded bot plays a whole Campaign B campaign through GameMoves only to a win or a loss (headless), and
   every screen it meets lists at least one move.
4. DECISIONS "2026-12-10 TOOLS1".
Owns: scripts/ui/kit/game_moves.gd, B screens' move lists, tools/b_capture, tests. Not: rules, art, view layout.
Done when: `check.py pre --base <BASE>` green; the bot test passes; b_capture runs to its end under the default.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, screens covered.
