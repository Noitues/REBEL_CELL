# M4FIX: one health number per mode (alpha audit M4)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/m4fix in NEW worktree D:/rc_tmp/m4fix/wt.
Designer 2026-12-10 (DECISIONS "One health number per mode"): "Operative integrity is the only health in netruns. HQ
integrity is for Raids." Audit M4 (docs/handoff/gates/ALPHA_AUDIT.md): the fight shows OPERATIVE 15 while the HUD shows
INTEGRITY 27/27, and after the loss the HUD reads 14/27.
Items:
1. Read first, report in DECISIONS: where 27 and 15 come from, and why a netrun fight loss moved the HUD number
   (a rule that changes HQ integrity from a netrun, or a HUD that shows the operative's number under the HQ label).
2. Rules: no netrun event (four-wedge fight, guided fight, rack, HQ boss, room traps, a lost netrun) changes HQ integrity.
   If one does today, remove it. A lost netrun keeps its existing consequences for the operative (lost operative + payout,
   2026-11-08). Raids keep changing HQ integrity exactly as today.
3. Screens: on netrun screens (street map, room, every fight view) the HUD shows only the operative's integrity, labeled
   as the operative's, and the same number as the fight's OPERATIVE box. On the campaign map, HQ and raid screens it shows
   HQ integrity (labeled HQ). The two are never on one screen with the same word unless labeled apart.
4. Tests: a netrun fight loss leaves HQ integrity unchanged; the HUD on a street / fight reads the operative's value; a raid
   still changes HQ integrity; seeded replays of existing saves stay equal OR the change is logged as a save-affecting rule
   change.
5. Capture: D:/rc_tmp/m4fix/street.png, fight.png, map.png (tools/run_windowed.py only).
6. DECISIONS "2026-12-10 M4FIX".
Owns: the integrity rule seam, the B HUD, fight view operative box, tests. Not: four-wedge core, raid rules, art.
Done when: `check.py pre --base <BASE>` green; the selected tests 0 failing; captures exist.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, the cause found, capture paths.
