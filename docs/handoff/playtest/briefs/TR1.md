# TR1: fast traffic visible at the jack-in zoom on the zoom road (art CY8 NEEDS)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/city.md
Base: port-campaign-b (sha in the launch prompt). Evidence: art CEN3 frames 025 / 070 / 200 and report in
D:/rc_tmp/critic/cen3/ (no fast traffic shows at the jack-in zoom). Targets: docs/APPROVED_PLATES.md city plate row
(plain streets, colored fast traffic); designer rulings "City alive everywhere" (every city screen shows motion, frame-diff
check) and 2026-11-23 (plain streets, colored fast traffic).
Owns: the city traffic systems (scripts/city3d traffic / zoom layers: spawn, LOD, visibility by zoom), their tests,
captures. Not: materials, grade, shaders, asphalt look (art CY8 is changing those on art/cy8-city-look: do not touch),
street colors (streets stay uncolored).

Items:
1. Find why fast traffic is absent at the jack-in zoom (culled by a zoom / LOD band, not spawned on the zoom road, hidden
   by a layer, ...). Make it run there with the same look and density rules as at the map zoom (numbers from config).
2. A frame-diff test (or the existing city-alive check) at the jack-in zoom: motion present.
3. Capture (tools/run_windowed.py, one windowed Godot; art holds the lock until CY8 releases it, so do code + headless
   tests first): the jack-in zoom over 3 frames showing moving fast traffic, beside CEN3's frame for comparison.
Done when: `check.py pre --base <launch sha>` green; the city tests the precommit selects and the new test pass;
sheet at D:/rc_tmp/captures/tr1/sheet.png (or HANDOFF waiting on the lock if art still holds it).
Stop when: 2 h or 150k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.
