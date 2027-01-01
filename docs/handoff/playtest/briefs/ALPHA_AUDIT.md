# ALPHA AUDIT: what stands between port-campaign-b and an alpha-ready Solace vertical slice

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/audit.md
Base: port-campaign-b @ <BASE>. NEW worktree D:/rc_tmp/alpha_audit/wt (detached, read-only on code: no commits except
the report). Designer 2026-12-09: "what else is needed in order to reach our full vertical slice build? Needs to be
polished and ready for alpha-testers." Then: "Yes, run the audit".
Scope: Solace only, text 1.0, mouse and keyboard. Four-wedge street fights are the new combat (`--fw`); HQ / boss
fights are still Takeover (known). Do not judge balance numbers; note them only when something is unwinnable or free.
Items:
1. Play one full campaign start to finish in the game (`--fw`, new campaign), through tools/run_windowed.py, one
   windowed Godot at a time, using the existing playtest / capture harness (tools/playtest, b_capture). Reach the HQ
   boss; if a step blocks, note it, use a dev jump (docs/handoff/playtest/JUMP_STARTS.md) and continue.
2. On every screen (title, city map, netrun street, fight, rewards / shop / stash, roster / talents, raid plan and raid
   resolve, HQ boss, end): crashes, script errors in the log, dead ends, soft-locks, unclear moments for a first-time
   player, placeholder or missing art, leftovers of old rules (Waves, Tide, Takeover where four-wedge is expected),
   text walls, motion missing, and motion / city-alive checks (memory: city alive everywhere).
3. Verify these roadmap items and state each as DONE / PARTIAL / MISSING with evidence (file, test, screenshot):
   a. the 2026-11-24 designer playtest notes (docs/handoff/playtest/DESIGNER_PT_2026-11-24.md): which are built;
   b. raids: playable, readable (PORT_SPEC section 7 checklist);
   c. save / load / restart from a seed, session log a tester could send;
   d. a Windows export preset and a build that starts outside the editor (check export_presets.cfg; do not export);
   e. settings screen; first-time guidance for a new player (the tutorial was dropped);
   f. audio (any sound at all);
   g. the swap leftovers (Waves / Tide code and content still present; PORT_SPEC section 6 S10);
   h. the HQ boss: what the player meets today vs PORT_SPEC section 18.
4. Write docs/handoff/gates/ALPHA_AUDIT.md: (1) a contact sheet path of the screens; (2) the checklist, grouped
   BLOCKER (stops an alpha tester) / MUST (alpha quality) / SHOULD / LATER, each line = what the player sees, where,
   evidence, a size guess (S / M / L) and the owner lane (port / art-pass / prototype / designer); (3) item 3's table;
   (4) a proposed order of slices. Commit only that file on branch port-b/alpha-audit.
Owns: docs/handoff/gates/ALPHA_AUDIT.md and captures under D:/rc_tmp/alpha_audit. Not: any code, content or test.
Done when: the report is committed with every item-3 row filled and every BLOCKER backed by a screenshot or log line.
Stop when: 3 h or 150k context -> commit what you have, mark unvisited screens, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines: head sha, counts per group, the top 5 blockers.
