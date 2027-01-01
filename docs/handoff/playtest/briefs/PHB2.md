# PHB2: page sizes, stash box, HQ ARCHIVE full size, A key, doctrine slots open (designer review 2026-11-29)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md and rules.md
Record: DECISIONS "2026-11-29 Designer review of the overnight build" (items A, B, D and answers 2, 3, 4), "PHB1", "PCW1".
Kit first: scripts/ui/kit (notebook pieces: NotebookStage, ClosedNotebook / NotebookCover, BRosterBook), BStashLook, BHudBooks.
Art-pass owns the look (art-owned kit files: report, do not restyle). Base: port-campaign-b (sha in the prompt).

Owns: the page size shared by the raid-setup ROSTER and the reward deck page (one named constant / kit value), the reward stash box
      size, the HQ ARCHIVE book (full size, low so only its top shows), BHudBooks keys, the raid view pan keys, KeyBinder reserved
      keys, the doctrine slot rule (campaign state + config), tests, captures.
Not:  the parked dock's design (a new design is coming from art-pass, item C), HQ stickers / circuitry (art-pass, item E), Contacts.

Items
1. A: the raid roster notebook and the reward deck notebook use the same page size and margins (the larger unless it no longer fits
   at 1920x1080 / 1280x720); every screen showing those pages re-laid, no clipped text.
2. B: the reward screen's stash box drawn larger (scale from a named constant; chips, page and tag still placed by it).
3. D + 3: the HQ ARCHIVE book at the HQ foot is the full-size book sitting low, only its top showing (title readable); click opens it
   as today; the map's old ROSTER tab stays hidden.
4. 2: A opens / closes the ARCHIVE on every screen (fight and raid too); Tab and Ctrl+Tab no longer do. In the raid view A leaves the
   camera pan (arrows + W S D keep panning). KeyBinder never auto-binds A or R; pause-menu / confirm-dialog A keys keep working while
   those are open. Key hints / sticker letters updated (strings re-exported).
5. 4: all doctrine slots on /root open from the start; each milestone (same config list) offers the doctrine pick of 3. Old saves
   load (slots opened on load). Goldens / jump starts / bots green.
DECISIONS entry "PHB2".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_pnc1_notebook_pages, test_pna1_notebooks,
test_nb2_notebook_cover, test_b_screens_flow, test_b_campaign_save, test_s8b_hq_flow, test_sc1_hq_screens, test_pth1_hq_look,
test_js1_jump_starts, test_visual_lint_static, test_b_raid_flow, test_campaign_golden, test_street_golden, schema smoke,
validate_content; no full suite. One windowed Godot at a time.
Done when: 1-5 hold; sheet D:/rc_tmp/port_b/phb2/phb2_sheet.png (raid roster vs reward deck page side by side, the stash box before /
after, the HQ foot with the full-size ARCHIVE top, the doctrine wheel at campaign start with all slots open); commit(s) on port-b/phb2.
Stop when: 2.5 h or low context -> commit, STATE docs/handoff/STATE_screens_phb2.md, HANDOFF.  Report: the RESULT block, <= 15 lines.
