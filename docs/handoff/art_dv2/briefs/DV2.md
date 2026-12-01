# DV2 — doctrine visuals, round 2 (art-pass, capture-only mock-ups for designer review)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Round 1 brief (what exists, wheel facts, deliverables): D:/rc_art/dv1a/docs/handoff/art_dv1/briefs/DV1.md — read it; it
still holds except where this file changes it. Round 1 sheets: D:/rc_tmp/critic/dv1/dv1_compare.png (TODAY / A / B / C).
Designer 2026-12-01, verbatim: "Iterate the C zine clipping, ok if instead of a literal tear off its just a deactivated
subwedge dotted lines. Iterate the B patch idea as well but make it more like rebel jacket patches with embroidered outer
line edges. Then consider a couple ideas where we lean into the word Doctrine. LIke Warhammer 40k influence and whatever
else you come up with"

## Directions (one agent each)
- C2 ZINE CLIPPING (worktree D:/rc_art/dv1c, branch art/dv1-c, extend dv1c_sketch.gd): keep xerox black on off-white +
  one spot colour per doctrine, torn outer edge, tape. CHANGE: a corrupted sub-wedge is no longer torn off; it becomes an
  empty slot drawn as a dotted (grease-pen or printed) outline, and the whole doctrine greys/ crosses out as before.
  Make the dotted slot read clearly at 1x on the wheel. Fix round 1 weak points: motifs bold at 1x.
- B2 REBEL JACKET PATCH (worktree D:/rc_art/dv1b, branch art/dv1-b, extend patch_kit.gd): punk / rebel jacket patches,
  not muted military twill: saturated thread colours, bold chain-stitch motif, a thick raised embroidered border line
  (satin-stitch / merrowed outline in a contrast thread) that defines each patch and each sub-wedge panel; sewn-on
  look (visible stitch holes / safety pin optional). Corrupted sub-wedge: its embroidered panel unpicked to loose dotted
  stitch holes; the whole patch reads disabled.
- D WRIT & SEAL (new worktree D:/rc_art/dv2d, branch art/dv2-d): lean into "Doctrine" as dogma / decree, with
  grimdark-liturgical influence (a far-future war-church feel): each doctrine is a wax seal stamped with its motif,
  with parchment strips (purity-seal style streamers) hanging from it; sub-wedges are the strips / parchment panels;
  blackletter-style rules and border filigree. One short blackletter word per doctrine (its name) is ALLOWED as a test
  (talents have no words; list it in NEEDS as a designer question). Corrupted sub-wedge: strip goes blank with a dotted
  outline, seal cracked; doctrine reads disabled. Influence only: no copied faction iconography (no eagles, no skulls,
  no people), no existing game's logos or fonts by name.
- E ROSE WINDOW (new worktree D:/rc_art/dv2e, branch art/dv2-e): the /root wheel becomes a cathedral rose window:
  doctrines are leaded-glass lights, sub-wedges are panes inside a dark lead/stone tracery, motif in painted glass.
  Must still sit in the mixed-media zine: e.g. a printed / sticker rose window with real-feeling glass glow, never holo.
  Corrupted sub-wedge: pane goes dark, outlined by a dotted lead line; doctrine reads disabled. The reward page shows
  three lancet / window panels.

## All directions
- No red anywhere (designer reserved it). Colours must differ from the talent tag colours (pink, purple, teal #00B3A4,
  green #19C43A, ink) so a doctrine never reads as a talent. Reuse the six HqStickerKit doctrine motifs, redrawn in the
  medium. Wedge / sub-wedge counts are constants (6 x 6 main, 8 x 4 inset).
- Deliver the same frames as DV1: wheel healthy, wheel with one corrupted sub-wedge, reward page beside today's talent
  reward page at 1x, close-ups 3x (piece, corrupted sub-wedge, beside a talent sticker). Capture-only code under
  tools/b_capture/dv1/<c|b>/ or tools/b_capture/dv2/<d|e>/; do NOT edit game views, kits or content.

## Done when
- Raw 1280x720 frames + sheet D:/rc_tmp/critic/dv2/<c2|b2|d|e>/dv2<x>_sheet.png. Windowed only via tools/run_windowed.py
  holding D:/rc_tmp/critic/godot_slot3.lock (four agents share one slot: wait for it; never delete a lock you did not
  create). Helpers in D:/rc_tmp/dv2/<x>/.
- Parse-clean: `python tools/dev/check.py pre --base <your branch's base>` (QUICK). Notes
  docs/handoff/art_dv2/DV2<X>_NOTES.md (3 bullets: how it differs from talents; art bible fit; NEEDS). `QUICK=1 git commit`.

## Stop when
90 min, or 1 h without progress → report HANDOFF. Report: RESULT block of common.md, ≤ 10 lines, with PNG paths.
