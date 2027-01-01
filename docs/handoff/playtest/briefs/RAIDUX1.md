# RAIDUX1: raid planner feedback and docking nudge (alpha audit M8)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/raidux1 in NEW worktree D:/rc_tmp/raidux1/wt.
Audit M8 (docs/handoff/gates/ALPHA_AUDIT.md): with MINE picked ("IN HAND") a click on the grid did nothing and nothing
said why (s3/shots/0006, 0007 under D:/rc_tmp/alpha_audit). RAIDCHK (docs/handoff/gates/RAIDCHK.md): runs are lost to
weapons left undocked (an undocked weapon does not fire). Overnight default (DECISIONS "2026-12-10: RAIDCHK answer"):
no rule change; the planner leads the player to dock.
Items:
1. Every refused placement says why, at the cursor, in a few words (wrong cell kind, no supply, out of range, occupied,
   ...): the reason comes from the rules' own refusal (no second copy of the rule in the view). Find why the audit's
   MINE click did nothing; if it is a bug, fix it in the view, and if a rule refused it, show that rule's reason.
2. Each undocked weapon shows a "NOT DOCKED: WILL NOT FIRE" mark (sticker look from the raid kit, no new art); SEND IT
   with any undocked weapon first asks once ("2 weapons will not fire. Send anyway?" SEND / BACK).
3. Legal cells light on pick (the valid set from the rules), so a player sees where the held piece can go.
4. Tests: a refused click returns a reason the view shows; the undocked warning fires iff a weapon is undocked;
   legal-cell set equals the rules' placement check over the grid.
5. A capture of the planner with a held MINE, a refused click and the SEND warning: D:/rc_tmp/raidux1/planner.png
   (tools/run_windowed.py only).
6. DECISIONS "2026-12-10 RAIDUX1".
Owns: scripts/ui/raid/* planner view, its tests. Not: scripts/core raid rules (read their refusal reasons; if a rule
gives none, add the smallest reason return and say so), art files.
Done when: `check.py pre --base <BASE>` green; the raid tests it selects 0 failing; the capture exists.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture path.
