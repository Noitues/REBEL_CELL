# JS1: jump-in start commands for designer testing (designer 2026-11-25; DECISIONS "jump-in saves")

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and screens.md
Base: port-campaign-b (sha in the prompt).
Designer: "make specific saves or godot start commands that put me right into the following states: 1. Raid incoming 2. Netrun final
boss 3. Campaign final boss 4. Campaign ready for final HQ netrun. Be sure to keep these maintained with every update."

Context: a B save (scripts/core/b_campaign_save.gd) is seed + every input + a digest; load replays the inputs and refuses on a digest
mismatch, so a hand-made save file breaks on the next rules change. The golden campaigns (tools/proto_web/export/data/golden/
campaigns) were recorded under the prototype rules (tests set TakeoverFightConfig.proto_replay); the game does not.

Owns: a jump driver (new, under scripts/dev/ or scripts/ui/b/ as fits: a deterministic script of session moves that reaches each
      state under the CURRENT rules), the start option in BGame, a fast-tier test, docs/process/agent_rules/common.md (one line),
      a short how-to doc (docs/handoff/playtest/JUMP_STARTS.md)
Not: rules in scripts/core (read only; a dev-only move or cheat must go through the session's input log so save/load still replays,
     and must be impossible in a normal run), raid / combat / screen visuals

Items
1. Four jump states, each reached from a fixed seed by the driver under the current rules (no stored move lists that rot):
   raid_incoming = on the city map with a corp raid announced and not yet fought (the raid brief / WEAPON ORDER usable);
   netrun_boss = on a netrun street with the final room next, at its fight start; campaign_boss = the corp HQ netrun's final fight
   start; hq_ready = on the city map with the final corp HQ netrun available to launch. Fights the driver must pass may use a
   dev-only win move (recorded in the input log, refused outside a jump / test).
2. Start command: `godot --path <project> -- --jump=<state>` opens the game straight into that state (windowed, normal UI; the
   title screen skipped). Also write each state as a normal save in its own named slot (e.g. "jump_raid_incoming") so the
   in-game LOAD works, rewritten at each start so it never goes stale.
3. Maintained: a fast-tier test (tests/test_manifest.json) drives all four and asserts each state's predicate, so any change that
   breaks a jump fails precommit. Add to common.md: "A change that breaks a jump start (test_js1_jump_starts) fixes the driver in
   the same commit."
4. JUMP_STARTS.md: the four commands for the integration worktree D:/Godot/rebel_cell/.claude/worktrees/port-campaign-b, what
   each state shows, and how to add a state.
Seeds, slot names, state predicates in config or the driver's constants file; no magic numbers in the logic.

Checks: QUICK=1 commits + run_tests --select test_js1_jump_starts plus test_b_campaign_save, test_b_screens_flow,
test_b_campaign_mouse, test_campaign_golden (replay tests set TakeoverFightConfig.proto_replay); no check.py pre. One windowed
Godot at a time via tools/run_windowed.py: launch each --jump once and capture a frame. Before handing back: godot_procs --kill-mine
AND no run_tests.py / precommit.sh of yours left (Get-CimInstance); if you cannot stop one, say so with its PID.
Done when: 1-4 hold; sheet D:/rc_tmp/port_b/js1/js1_sheet.png (one frame per jump state from the real start command); commit on
port-b/js1; DECISIONS entry "JS1".
Stop when: 2.5 h -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
