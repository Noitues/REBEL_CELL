# PHB4: wire the index-tab dock (art/dock1) into BHudBooks on every screen

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: DECISIONS "2026-11-29 Index-tab dock approved", "PHB1", "PHB2" (R ROSTER, V ARCHIVE), "PHB3". Art hand-off: art-pass READY
art/dock1 d86562a08: kit scripts/ui/kit/notebook_art/nb_index_tab.gd (NbIndexTab), nb_tab_slide.gd (NbTabSlide), constants in the kit;
sheet D:/rc_tmp/critic/hq/dock1/dock1_sheet.png; reference wiring in tools/b_capture/dock1_sketch.gd. Art owns the kit (do not edit;
a seam goes back as a patch file). Base: port-campaign-b (sha in the prompt).

Owns: scripts/ui/b/b_hud_books.gd and the screens' avoid-rect lists, the HQ edge choice, tests, captures.
Not:  the kit's look, the open notebook pages (PHB3), rules.

Items
1. Replace the parked closed-notebook dock with the kit's R / V index tabs on every screen (map, HQ, netrun street, fight, reward,
   shop, raid setup, raid playback). Click or R / V opens: the book slides in tab first (NbTabSlide), the tab rides the open book's
   left edge; ESC or the same key / tab closes. Raid playback still pauses while a book is open. Motion off / headless: end state.
2. Each screen passes its avoid rects (HUD strip, panels, buttons) so tab_rect / stack_top pick a free band. Where the right edge has
   none (HQ right panel), use the left edge; reserve the kit's reserve_px() strip only if neither fits. Log what each screen got.
3. The HQ foot ARCHIVE book (PHB3) stays as it is.
4. Old dock code / tests removed or re-pinned; test_dock1_index_tabs green; no tooltips.
5. Fix tools/b_capture/b_hud1_capture.gd (new_campaign is async: wait for game.gs, as dock1_sketch.gd does).
DECISIONS entry "PHB4".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_dock1_index_tabs, test_phb2_keys_pages,
test_phb3_spreads, test_pnc1_notebook_pages, test_pna1_notebooks, test_b_screens_flow, test_s8b_hq_flow, test_sc3_reward_screens,
test_b_raid_flow, test_visual_lint_static, test_js1_jump_starts; no full suite. One windowed Godot at a time.
Done when: 1-5 hold; sheet D:/rc_tmp/port_b/phb4/phb4_sheet.png (tabs parked on each screen; map / fight / HQ: parked, sliding in,
open); commit(s) on port-b/phb4.
Stop when: 2.5 h or low context -> commit, STATE docs/handoff/STATE_screens_phb4.md, HANDOFF.  Report: the RESULT block, <= 12 lines.
