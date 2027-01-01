# FWB37: HQ boss AUTOCLAVE and bench assists in four-wedge (engine v26, alpha audit B2)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md and docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE> (after FWB36). NEW branch port-b/fwb37 in NEW worktree D:/rc_tmp/fwb37/wt. Pattern: FWB28 / FWB36.
Export: claude/four-wedge-proto-abf076 @ 7a716157a, tools/proto_web/export_fourwedge (ENGINE_ORDER.md section L,
data/boss.json). Designer ruled the draft "all defaults" (four-wedge DECISIONS 2026-12-10: 4 yours / 8 corp, phase 2 at
6 corp wedges left, phase 3 at 3, assists built with the boss); every number is a placeholder, not played yet.
Engine changes vs v25: enemy `autoclave` (tier BOSS, boss field); newFight inputs `held` (site ids A3..E3 or ability ids
= that ability OFF) and `bench` (classes, one assist each, any fight); board row 26 fields (+ sl sealed turns, ch SAPPER
charge); digest 28 fields (+ assists left, boss state, before the board); new API bars, bossPlan, canAssist, assist,
assists; golden step {"assist":[class,slot]}; goldens gain keys held and bench; 6 boss goldens end in _boss_h<n>.
Items:
1. Sync core + generated content to v26 through the importer (never hand-edit generated content). Golden 97/97 fights,
   1970/1970 steps.
2. HQ boss seam: the HQ boss fight plays four-wedge AUTOCLAVE (Takeover stays behind `--takeover`). `held` comes from the
   port's own held tier 3 sites (the BOSSUI1 boss tapes: the site -> ability map must agree with boss.json; if they
   differ, the export wins and the map stickers follow). Dev toggles (F2 only, BOSSUI1) pass ability ids as OFF.
3. Bench assists in every four-wedge fight (street, guided excluded, HQ boss): `bench` = the classes of the run's
   benched operatives (the 2026-11-30 ruling: one per benched operative, once per fight). Fight view: an assist button
   per class (canAssist gates it, the reason on hover via the rules' words), the slot pick, and the boss's bars / phase
   plan readable (bossPlan). Wedge marks for sealed turns and SAPPER charge. Reuse scripts/ui/kit and the four-wedge
   kit; words through strings.csv; no new art (icons missing -> words).
4. Not in the engine and NOT in this brief: retry raid, buying assists back, the rack.
5. Tests: golden; the HQ boss reached from a campaign plays AUTOCLAVE with held from the map; an assist through BGame
   intents in a street fight and in the boss; save + load mid-boss replays equal; Takeover unchanged.
6. Capture: D:/rc_tmp/fwb37/boss_p1.png, boss_p3.png, assist.png, street_assist.png (tools/run_windowed.py only).
7. DECISIONS "2026-12-10 FWB37".
Owns: scripts/core/four_wedge, fw content import, fw_street_adapter / HQ boss seam, scripts/ui/fw (boss + assist
pieces), strings.csv rows, fwb tests. Not: the raid, the rack, art, other rules.
Done when: `check.py pre --base <BASE>` green (smoke included); golden 97/97; `run_tests --select fwb` and the selected
boss / seam / save tests 0 failing; captures exist.
Stop when: 3 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, golden counts, site -> ability map check, capture paths.
