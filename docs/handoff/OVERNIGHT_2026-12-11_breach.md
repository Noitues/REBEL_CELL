# Overnight 2026-12-11 -> 12-12: Breach raid prototype (raid design partner session)

Designer, 2026-12-11 late: "Going to bed. Continue to playtest and refine and balance till morning or ready."

Goal: a Breach raid prototype the designer can play without errors (pillar 3: plan, then watch it resolve).
Deliverable at 08:00: `tools/proto_web/raid_breach/index.html` (preview config `breach-proto` in .claude/launch.json,
or an artifact link) + a morning report at the top of this file.
In scope: playtest (me through play.js and the page; bench bots), fix bugs and readability, balance with LEVERS.
Out of scope: new mechanics beyond BREACH_SPEC.md, Godot code, netrun design, art beyond a readable board, editing
the playtester guard hook (asked, not answered: no agent playtesters tonight).
Order: my play pass at each Heat -> fix list R1 (one fix agent) -> bench + my play pass -> fix list R2 -> balance
pass -> publish -> morning report. If a step blocks, skip to the next; never idle.
Stop rules: two rounds with no new bug or readability finding -> stop polishing, write the report; any refusal or
limit -> stop that lane and report it.
Decisions: take the default, log "OVERNIGHT default, designer to confirm" in DECISIONS.

## Heartbeat
- 23:xx plan written; prototype at c3d4c7700, checks 25/25.
