# PCW0: concept captures of the cell-wide views (Contacts, Doctrine, bench talents) before the build

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: docs/design/campaign_b/CELL_AND_ARCHIVE_PLAN.md and DECISIONS "2026-11-28 Designer answers: cell-wide layers, ARCHIVE access,
PZ2 direction". The designer: "when agreed, you will generate a visual for capturing those cell-wide views". Concept only: a lab
scene in tools/ with a fake campaign state; NO rules, NO game screen changes. Kit first: scripts/ui/kit (stickers, polaroid / photo
frame, post-it, tape, grease pen, tag stickers, ClosedNotebook / notebook spread), the HQ screen look (b_hq_screen, /root wheel), the city
map view (b_map_view, site markers), the ROSTER spread (BRosterBook). Base: port-campaign-b (sha in the prompt).

Owns: tools/cell_lab/* (new lab scene + capture), captures. Not: scripts/core, scripts/state, game screens.

Show, each as a capture:
1. HQ view with CONTACTS at a glance: each held contact as a polaroid + one-line bonus in pen on the HQ wall (fence +25 % sell, mechanic
   +1 barricade HP, ...); a lost contact torn / crossed.
2. City map with contacts on claimed sites: a readable node overlay per site (contact polaroid pin + bonus icon), plus one "effect"
   option (e.g. a colored glow ring or pen spoke from HQ to each contact site). Two variants side by side.
3. /root wheel with DOCTRINE: doctrine stickers in wedges (6 slots opened by milestones), two touching stickers that share a tag shown
   combined (a combo mark across them), one damaged wedge with its doctrine grayed and a REPAIR pick hovering it (choosable wedge repair).
4. ROSTER operative spread with a BENCH-tagged talent: the talent sticker with the BENCH tag sticker, and the bench effect line; the
   operative shown benched.
5. ARCHIVE "OUR CELL" spread: crew photos (active / bench), cell-wide section (doctrine wheel thumbnail + contacts).
6. HUD corner: the ROSTER and ARCHIVE closed notebooks parked at a screen corner over a city map frame.
Short real words only (no lorem ipsum); US English.

Checks: one windowed Godot at a time via run_windowed (wait for art-pass's with tools/dev/wait_for.py, cap 20 min); godot_procs
--kill-mine before handing back; QUICK=1 commit of the lab.
Done when: sheet D:/rc_tmp/port_b/pcw0/pcw0_sheet.png with the 6 captures labeled; commit on port-b/pcw0.
Stop when: 2 h -> HANDOFF.  Report: the RESULT block, <= 10 lines.
