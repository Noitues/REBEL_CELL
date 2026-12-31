# PHB3: equal splayed pages on the ROSTER and the reward deck book, HQ ARCHIVE lower (designer review of PHB2, 2026-11-29)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: DECISIONS "2026-11-29 Designer review of PHB2 (round phb3)", "PHB2". Sheet the designer judged:
D:/rc_tmp/port_b/phb2/phb2_sheet.png. Kit first: scripts/ui/kit notebook pieces (NotebookStage, NotebookLook.book_rect, the spread
helpers PNC1 uses), BRosterBook, the reward screen's deck book (scripts/ui/b_reward/), the HQ foot ARCHIVE (PHB2). Art-pass owns the
look: reuse kit paper / margins, do not restyle. Base: port-campaign-b (sha in the prompt).

Owns: the ROSTER spread layout, the reward screen's deck book layout, the HQ ARCHIVE book's height, tests, captures.
Not:  the parked dock (index tabs coming from art-pass), HQ stickers / circuitry, rules.

Items
1. ROSTER open spread: left and right pages are the same size (same paper, same margins, mirrored at the spine). Content re-laid to fit;
   no clipped text at 1280x720 and 1920x1080.
2. Reward screen: the deck book is an open spread of two equal pages (same size as the ROSTER spread); remove the loose page laid over
   the notebook; its content goes onto the spread's pages. The stash box (PHB2 size) still clears the book and the HUD.
3. HQ: the foot ARCHIVE book sits lower (a named constant); the bottom of its ARCHIVE title may be cut by the screen edge; click still
   opens it.
4. A test: on both screens the two page rects are equal size and mirror about the spine; nothing overlaps the spread.
DECISIONS entry "PHB3".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_phb2_keys_pages, test_pnc1_notebook_pages,
test_pna1_notebooks, test_nb2_notebook_cover, test_b_screens_flow, test_s8b_hq_flow, test_sc3_reward_screens, test_visual_lint_static;
no full suite. One windowed Godot at a time.
Done when: 1-4 hold; sheet D:/rc_tmp/port_b/phb3/phb3_sheet.png (ROSTER spread, reward screen, HQ foot; PHB2 before | now);
commit(s) on port-b/phb3.
Stop when: 2 h or low context -> commit, STATE docs/handoff/STATE_screens_phb3.md, HANDOFF.  Report: the RESULT block, <= 12 lines.
