# Overnight 2026-12-11 -> 12-12: Breach raid prototype (raid design partner session)

## Morning report (read first)
**Open:** https://claude.ai/artifact/7zk1iv8nfummvHQfkL64dw (v4). Locally: the `breach-proto` preview config, then
`/raid_breach/index.html`. Pick Heat / layout / seed, New raid, click a defender, a lit roof, then lit road cells;
Send wave. Branch claude/recursing-bhabha-971500 at 81c516f6f; checks 47/47; `node tools/proto_web/raid_breach/mc.js`.

**Done vs plan**
- Playtest + fix + balance: done in 4 rounds (BR2 fixes, balance pass 1, BR3 = FIX_R2, BR4 = FIX_R3) plus my own
  rule fix (a wall that holds to the tick limit wins).
- Fast Monte Carlo (your ask): done, 2000 raids in about 25 s, with per-wave pulls and lever sweeps.
- Fun critic rounds (port coordinator's relay): R1 5/10, R2 6/10, R3 7/10 POSITIVE (borderline; the critic opened
  only 5 of 11 screenshots). Port coordinator and art-pass were told; art-pass may start raid art idea rounds.
- Agent playtesters: not run. The playtester agent type only runs the Godot harness and the workaround was refused;
  the UI tester was a read-only judge on my captures instead.

**Balance now (best bot / re-placing bot, clean holds; falls 6-14 %):** Heat 25 67/60, 50 59/48, 75 55/42,
100 48/39 %. Random play about 0 %. Pulls rise wave 1 < 2 < 3 at every Heat.

**Defaults taken (overnight, please confirm; all in DECISIONS):**
1. A broken stack returns at 50 % HP at the next wave break (spec said "out for the raid"). Default A keep / B revert.
2. FIXER level-1 kit is HEAL + ATTACK (DEFEND at level 3), because a FIXER alone could not kill. A keep / B revert.
3. Level-3 defenders start with their kit split into two stacks. A keep / B start merged.
4. From Heat 50 each wave aims at 2+ different intel spots. A keep / B one spot allowed.
5. Units still blocked when a wave times out fall back with no pull. A keep / B count as pulls.

**Open gaps from critic R3 (for a sheet with you):** stakes feel low (5 pulls to fall; try 3-4?); placement is
mostly "cover the threatened roads", rarely a real trade-off; next-wave text is a wall of per-unit stats (icons +
counts, recap pinned beside the board).

**Recommend next:** you play it for 15 minutes at Heat 25 and Heat 50, then a short sheet on stakes (fall
threshold) and one trade-off per wave; the four kit/stack defaults above can ride along.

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
- 03:35 BR2 had stopped at 21:36 uncommitted but complete (checks 36/36, mc 2000 raids 24.5 s); committed, merged,
  precommit ok (base bc75a8571). Varied wave roads made raids far harder (smart 12-20 % at H50+).
- 03:50 balance pass 1 (2c3d3b6df): ATTACK 3, FIXER kit HEAL+ATTACK, H50 softer waves + level-3 crews. Smart clean
  holds H25 85 / H50 55 / H75 53 / H100 40 %, falls 7-14 %; random ~0 %.
- 04:05 published https://claude.ai/artifact/7zk1iv8nfummvHQfkL64dw ; my mouse raid (H25): 1 defender's only stack
  broke in wave 2, wave 3 had nothing to place -> site fell (a dead-raid moment). Fun critic round 1 running
  (screens D:/rc_tmp/brcrit/r1).
- Critic R1: 5/10 NOT YET (dead raid after a break, thin trade-offs, no watch feedback) -> FIX_R2 -> BR3 merged
  (checks 42/42; planner/smart H25 87/87, H50 21/48, H75 46/63, H100 31/49). Republished v2.
- My H50 L mouse raid on v2: held with 3 pulls; hit numbers and HP bars read; my notes: the threat tint is the same
  brown as the central roof; the header shows "RAID OVER: held" while wave 3 is still playing back (spoiler).
  Critic R2 running (screens D:/rc_tmp/brcrit/r2).
