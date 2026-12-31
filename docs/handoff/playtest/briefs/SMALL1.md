# SMALL1: small alpha audit items + the four old fast-tier reds

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md (rules.md for item 2)
Base: port-campaign-b @ <BASE>. NEW branch port-b/small1 in NEW worktree D:/rc_tmp/small1/wt.
Audit: docs/handoff/gates/ALPHA_AUDIT.md (S1, S5, L1). One small commit per item.
Items:
1. S1 street map lost its pen: in a four-wedge campaign (now the default) the street showed no room outlines or paths
   ~15 s after landing. Recheck on the current build (capture via tools/run_windowed.py, muted); if it reproduces, fix
   the cause (timing / a layer not rebuilt); if not, record that it does not and add a test that the outlines exist after
   landing.
2. S5 crew cap: HUD and roster say CREW n/6; HQ7 asked for 4 slots; rulings: crew 4 / crewPlaces 4 (DECISIONS 2026-11-14
   stationed cells, v36). Read the rules' real cap. If the rules cap the crew at 4 and the screens say 6, fix the screens
   (read the cap from config, never a literal). If the rules themselves allow 6, change NOTHING and report it with the
   config line (designer question).
3. L1 S10 swap leftovers (audit item 3g): find what 3g lists (docs/handoff/gates or the S10 entries in DECISIONS) and
   remove the dead leftovers; nothing that a test or screen still uses.
4. The four old fast-tier reds (older than 2026-12-10): card_icons (FORM has no icon), pz2c lot framing, pv1 layout w2,
   prp1 digest. Run `python tools/run_tests.py --tier fast -j 4` once at the start to confirm which still fail. For each:
   fix the cause if it is ours (a missing icon mapping, a moved golden), or re-pin a golden only when the change behind it
   is a logged, intended change (cite the DECISIONS entry). No art invented: a missing icon uses an existing kit icon by
   the established fallback.
5. DECISIONS "2026-12-10 SMALL1", one line per item.
Owns: the files each item needs, its tests. Not: four-wedge core, raid rules, art.
Done when: `check.py pre --base <BASE>` green; one fast tier run at the end with those four reds gone (or each remaining
one explained); captures for S1 at D:/rc_tmp/small1/.
Stop when: 2 h or 120k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 10 lines, head sha, per item: fixed / not reproduced / designer question.
