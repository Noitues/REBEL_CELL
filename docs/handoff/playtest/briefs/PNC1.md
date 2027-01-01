# PNC1: notebook pages, open motion, netrun-complete as stolen corp documents, HQ layout (designer review 2026-11-28)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Record: DECISIONS "2026-11-28 Designer review of the PZ1 zoom and the NB1W notebook sheet" items 2.1, 2.4 (motion only), 2.5-2.9 (the
tag stickers of 2.7 only; the talent view is a separate prototype round). Sheet reviewed: D:/rc_tmp/port_b/nb1w/nb1w_sheet.png.
Kit first: scripts/ui/kit (ClosedNotebook, NotebookPieces, notebook_art kit from ART-NB1: post-it, tape, photo frame; the sticker kit;
tag stickers / KraftTag / masking-tape tags from IM2; PageFlip). Base: port-campaign-b (sha in the prompt).

Owns: the netrun map pen (link lines), the open-notebook spread and its hosts (ROSTER, ARCHIVE, reward / start pages), ClosedNotebook's
      select -> slide up -> park -> flip open motion (not the cover art), BNetrunRewardView, the HQ screen layout, strings, tests, captures.
Not:  scripts/ui/kit/notebook_art/* and the cover composition (art-pass, ART-NB2); rules except removing WEAPON ORDER's entry point;
      the talent view (PTT1); city / netrun 3D (PZ2).

Items
1. (2.1) Netrun pen: dotted link lines end at each room's drawn outline; none crosses a room.
2. (2.4 motion) Every closed notebook: select -> it slides up the screen showing more cover -> parks -> flips open, either two pages
   splayed side by side, or the cover folded back to show one page (the splay's right-hand page). Pick per host; log which.
3. (2.5) Sticker page: both splayed pages the same size; stickers laid out clear of the pink vertical margin lines; fix the ARCHIVE
   sticker drawing (backing shape stretched and offset from its icon and words): it must match the fight hand's sticker exactly.
4. (2.6) Implant page: same page / margin rules; no arrows; larger post-its slightly tucked under the chip with the full description;
   overflow = a stack of post-its with a "1/2" arrow that flips the top one up to show the rest.
5. (2.7 tags) Operative page: tags as TAG stickers (the same tag stickers used elsewhere), not written words.
6. (2.8) Netrun complete becomes the stolen corporation documents (not a composition notebook): left page = the corporation's incident
   report on the incursion (corp letterhead, redactions, the street / site, what was taken, in the corp voice, short); right page = the
   stolen goods list (weapons, upgrades) and "suspected conspirators" (the operatives on offer, with photos). Same moves and rules as now
   (always an operative, sell + confirm, skip).
7. (2.9) HQ: the ARCHIVE book at the bottom of the screen like the other closed notebooks (only its top: title box + ARCHIVE); WORKSHOP
   moves up into the BUILD / DEPOT window's spot; the right side is a stack of panels REPAIR, BUILD, DEPOT, CITY SERVICES; REPAIR shrinks
   to the word REPAIR + its icon; WEAPON ORDER removed (its screen entry; if a rule depends on it, keep the rule unreachable and log it).
DECISIONS entry "PNC1".

Checks: QUICK=1 commits + run_tests --select over every test you touch plus test_pna1_notebooks, test_nb1_notebook_art, test_ptn1_map_pen,
test_pnb1 / street tests you touch, test_prs1_screens, test_prs2_bench_sell, test_pth1_hq_look, test_s8b_hq_flow, test_sc1_hq_screens,
test_b_screens_flow, test_js1_jump_starts, test_visual_lint_static; no full suite. Captures via run_windowed, one windowed Godot at a
time (the art-pass session may have one open: wait with tools/dev/wait_for.py, cap 20 min).
Done when: 1-7 hold; sheet D:/rc_tmp/port_b/pnc1/pnc1_sheet.png (before / after per item, the open motion as a 5-frame strip);
commit(s) on port-b/pnc1.
Stop when: 3 h or low context -> commit + STATE file docs/handoff/STATE_screens_pnc1.md, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
