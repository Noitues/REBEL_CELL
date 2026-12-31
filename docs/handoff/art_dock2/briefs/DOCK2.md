# DOCK2 — index tabs v2: fixed top-right, two overlapping tabs, notebook drops and rotates in (art-pass, 2026-11-29)

Designer (as logged by build, port-campaign-b DECISIONS "2026-11-29 Designer: index tabs v2"):
1. "Ditch the black marbling addition. Just the cyan and magenta tabs is enough." -> tabs only: a cyan tab and a magenta tab, no
   marbled book edge.
2. "they should be on the same part of the screen at all times. You don't seem to like the side so lets try a top right. Just two
   overlapping tabs like the reference. It would be like the note book is turned sideways and we are only seeing the very bottom right of
   the notebook where the tabs show. Then a click has the notebook drop down and rotate into view" -> the two tabs always at the top
   right of the screen, overlapping like the reference, as if the notebook is off screen turned sideways with only its bottom-right
   corner tabs peeking in; click: the notebook drops down and rotates into view (open).
3. "This way the HUD uses the empty space, and the main screen is untouched." -> no screen re-layout for the dock: the per-screen
   avoid rects / left-edge fallback / HQ and shop pull-in (PHB4, PHB4b) go away once v2 lands.
References: D:/rc_tmp/port_b/dock2_ref/notebook_tabs.jpg (repositionable tabs peeking out of a notebook's edge) and
avery_ultratabs.webp (tab shape: angled shoulders, colored top, pale stem). Use them for the tab shape only; no brand marks.

Base: 3bc15d788 (port-campaign-b, NbIndexTab / NbTabSlide merged from art/dock1). Branch art/dock2, worktree D:/rc_art/dock2.
Rules: docs/process/agent_rules/common.md. STANDING (designer): add nothing that was not approved; existing pieces only.

## Target state
- Two tabs only: cyan ROSTER (R) and magenta ARCHIVE (V). No marbled book edge, no card behind them. Tab shape after the refs
  (colored tab with angled shoulders), the R / V letter big and the word readable; the sticker finish of the kit is fine.
- Fixed anchor at the top right of the screen on every screen (NbTabSlide gives the anchor from screen size; constants in kit).
  The two tabs overlap a little, like the reference, as if the notebook is off screen turned sideways and only its bottom-right
  corner's tabs peek in. Hover: the hovered tab lifts / pulls out a little. Must not cover the HUD's own top-bar content:
  report the rect the tabs take so build can check the top bar.
- Open: the notebook drops down from the top-right corner and rotates upright into the open comp book (the existing opened
  NotebookBook spread, at its current open rect). Close = reverse. NbTabSlide exposes the transform at t in [0,1] and the end
  state when motion is off or headless (t = 1 immediately).
- Remove the left-edge mirrored path's need (keep `mirrored` working but unused) and the avoid-rect stacking from the default path;
  leave the API so build can delete callers in PHB5. Do not edit b_hud_books.gd; if a seam is needed ship a patch under
  docs/handoff/art_dock2/.
## Done when
- D:/rc_tmp/critic/hq/dock2/dock2_sheet.png: rows map / fight / HQ; columns parked / hover / mid-drop / open. Labelled. Update
  tools/b_capture/dock1_sketch.gd (or a dock2_sketch.gd) to capture it.
- Tests: anchor is top-right for 1920x1080 and 1280x720; tabs overlap; transform at t=0 is off screen at the corner and at t=1
  equals the open rect with zero rotation; no marble draw. In the manifest. QUICK `python tools/dev/check.py pre --base 3bc15d788`.
- Committed on art/dock2.
## Stop when
2 h, or 150k context, or 40 min without progress -> HANDOFF.
Report: RESULT block <= 12 lines: sheet path, sha, tab rect at 1920x1080, seam patch (if any).
