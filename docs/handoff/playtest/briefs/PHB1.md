# PHB1: ROSTER + ARCHIVE on the HUD everywhere, right-click look-up, ARCHIVE sections (designer rulings 2026-11-28)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: docs/design/campaign_b/CELL_AND_ARCHIVE_PLAN.md Part 2; DECISIONS "2026-11-28 Designer: cell-wide upgrades ... ARCHIVE accessible
from anywhere" and "2026-11-28 Designer answers: cell-wide layers, ARCHIVE access, PZ2 direction" (three books; R = ROSTER, Tab =
ARCHIVE; RIGHT CLICK on any item opens its entry page; unknown entries "???"; raid playback pauses while a book is open). Kit first:
ClosedNotebook (ART-NB2 parked strip: NotebookCover.parked_visible_h), PNC1 NotebookStage + NotebookOpenMotion, the ROSTER book
(BRosterBook), the ARCHIVE pages (b_dossier_screen), ART-FX1 notebook seams. Concept: D:/rc_tmp/port_b/pcw0/shots/c5_archive_cell.png,
c6_hud_books.png. Base: port-campaign-b (sha in the prompt).

Owns: a HUD notebook dock on every screen, the ARCHIVE book (moved off the HQ door into the dock; HQ keeps it at its foot per 2.9), its
      sections, the right-click look-up, input, tests, captures.
Not:  rules, cell-wide content (PCW1 adds those pages' data later; leave a section with what exists today), art kit files.

Items
1. HUD dock: ROSTER and ARCHIVE closed notebooks parked at a screen corner on every screen (map, HQ, netrun street, fight, reward, shop,
   raid setup, raid playback), each showing its parked strip (title readable). Click or R / Tab opens (slide up, park, open); ESC or the
   same key closes. Raid playback pauses while one is open.
2. ARCHIVE sections as colored tabs: OUR CELL (read-only now: crew active / bench -> opens the ROSTER spread; Slap Stack; armory;
   territory / heat / HQ integrity / credits; a cell-wide slot for PCW1), FILES (today's tabs; each entry owned = full color, seen =
   shown, unknown = "???" silhouette; track seen / owned in campaign state, saved), INCIDENT REPORTS (each netrun-complete stolen
   document in order; store them in campaign state, saved).
3. Right-click on any sticker, implant, weapon, tag, operative, enemy wedge or raid unit opens the ARCHIVE on its entry page.
4. No tooltips (lint stays green); saves round-trip the new state (old saves load).
DECISIONS entry "PHB1".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_pnc1_notebook_pages, test_pna1_notebooks,
test_nb2_notebook_cover, test_b_screens_flow, test_b_campaign_save, test_s8b_hq_flow, test_js1_jump_starts, test_visual_lint_static,
test_b_raid_flow, schema smoke and validate_content; no full suite. One windowed Godot at a time (wait for art-pass's, cap 20 min).
Done when: 1-4 hold; sheet D:/rc_tmp/port_b/phb1/phb1_sheet.png (the dock on each screen, the three ARCHIVE sections, a right-click
look-up before / after); commit(s) on port-b/phb1.
Stop when: 3 h or low context -> commit, STATE docs/handoff/STATE_screens_phb1.md, HANDOFF.  Report: the RESULT block, <= 15 lines.
