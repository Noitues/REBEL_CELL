# JUMPFIX: jump starts, dev:win / dev:lose and the flow driver under the four-wedge default

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/jumpfix in NEW worktree D:/rc_tmp/jumpfix/wt.
Found by RAIDCHK (docs/handoff/gates/RAIDCHK.md "Bugs") after FWB32 made four-wedge the default:
(1) BJumpDriver cannot pass a four-wedge fight: c.fight is Nil, so `--jump=*` crashes at
    scripts/.../b_jump_driver.gd:125; dev:win / dev:lose also read c.fight. (2) tools/b_capture never reaches
    14_raid_board because Driver.next_move (tests/helpers/b_flow_driver.gd) returns "" on the brief and raid screens.
Items:
1. Jump starts and dev:win / dev:lose work with a four-wedge fight (win / lose it through the four-wedge state the
   same way the Takeover path does) and still work under `--takeover`. Every jump start in
   docs/handoff/playtest/JUMP_STARTS.md runs headless without errors in both modes (a test that loops them).
2. dev:win must be reachable in the dev panel at 1280x720 (audit S7: its line sits below the 720 px frame): a key or
   the line at the top.
3. The flow driver plays the brief and the raid screens (a simple legal plan: dock every weapon, place the devices),
   so b_capture reaches 14_raid_board and on; run the pack headless or via tools/run_windowed.py and report how far it
   gets.
4. DECISIONS "2026-12-10 JUMPFIX".
Owns: the jump driver, dev moves, tests/helpers/b_flow_driver.gd, tools/b_capture, tests.
Not: rules, content, art.
Done when: `check.py pre --base <BASE>` green; the jump-start loop test and `run_tests --select fwb` 0 failing.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, how far b_capture gets.
