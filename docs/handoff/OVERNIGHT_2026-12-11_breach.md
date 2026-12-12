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

Added by the port coordinator (designer's overnight words relayed: "working good raid, and if a fun critic of the
raid pass comes back favorable (or after 3 rounds is favorable) then see if you can start some art idea rounds"):
after the fixes and balance, publish the prototype as an artifact and run a FRESH fun critic each round (judge, real
screenshots, no prior reviews, structure not content depth). Favorable = positive overall fun verdict and >= 7/10
(port DECISIONS 71a83981a, overnight default). Unfavorable -> fix from the critic, new critic, at most 3 rounds.
Then message the port coordinator (local_675ea8e1-d5ac-4cb6-9cf5-5c7e3f1632fd) and art-pass
(local_ee8b6ba4-2583-40e2-8d93-eb4e1d12879b): artifact link, score, the critic's one-paragraph summary; or, after 3
unfavorable rounds, the top 3 gaps.

## Heartbeat
- 23:xx plan written; prototype at c3d4c7700, checks 25/25.
- My play pass (H50 L seed 2): held 0 pulls with one naive placement; all 3 waves on the same roads; ASCII
  `undefined`; a route crosses a non-target intel spot. Designer added: fast Monte Carlo + one UI tester.
- Fix agent BR2 started on FIX_R1.md (8 items incl. mc.js).
