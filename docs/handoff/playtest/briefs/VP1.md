# VP1: visual pass on the text-heavy panels (designer 3A) + one Scrap Swarm icon (4A)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b after the AV1 merge (sha in the launch prompt). Record: DECISIONS "Designer: 3A visual pass on
text-heavy panels, 4A one Scrap Swarm icon". Pillar: no walls of text, the visuals carry the information.
Reuse first: scripts/ui/kit/hq_stickers/talent_pictograms.gd, the kit stickers / chips / pips, grease pen marks,
TextDb. No new art assets (if a pictogram is missing, reuse the family's and list it for art in the report). Red stays
reserved.
Owns: scripts/ui (fight "Active from talents" plaque, BRaidTalentPanels, the bench assists panel, Boss1Panel, the raid
board unit drawing), TextDb + strings.csv, view tests, captures. Not: scripts/core rules (read only), art assets.

Items:
1. 3A: each row of the fight and raid "Active from talents" lists, the bench assists panel and the Autoclave boss panel
   becomes an icon + ONE short line (<= ~6 words); the full text moves to the hover tooltip. Numbers that change (uses
   left, seal life, phase, barriers) read as pips / counters, not sentences. Same data, same functions.
2. 4A: a Scrap Swarm pack draws as ONE icon at the pack's position, swarm / swarm2 / swarm1 by bodies alive (RU1W's
   RaidLookMarks.unit_icon_type), not one icon per body.
3. A before / after capture sheet (tools/run_windowed.py, one windowed Godot): fight lists, raid panels, assists panel,
   Autoclave panel, a swarm at 3 and at 1. Labelled in plain words.
Done when: `check.py pre --base <launch sha>` green; test_ptt2_wheel2_view, test_bv1_boss_view, test_ru1w_raid_unit_states and
the AV1 / new tests pass (one --select per name); sheet at D:/rc_tmp/captures/vp1/sheet.png.
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines, with the sheet path and any missing pictograms for art.
