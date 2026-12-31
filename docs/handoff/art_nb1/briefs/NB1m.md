# Art slice NB1m: ship blockers (solid rectangles, WANTED header)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head c2894b82e + this brief). Round tag: NB1m
Ruling (designer 2026-11-26), verbatim: "Your second full notebook render had big colored rectangles almost like it didnt
remove something after a cutout. Wanted poster i didnt see a more recent render, but the other one didnt say WANTED, but
some garbled word. Fix those and good to ship over"

## Items
- NB1m.1 Solid rectangles: D:/rc_tmp/critic/ui/nb1l/nb1l_roster_2.png (covers 7-12) shows many tag words as solid
  coloured rectangles and a solid black box under the ROSTER title (the drip layer), while nb1l_roster_1.png (covers 1-6)
  is fine. Find the root cause (likely a cached texture (DripPass / tag texture / motif cache) drawn before its image is
  uploaded, or a cache key / eviction / alpha issue once the cache grows past N entries, or texture first created inside
  _draw). Fix it in the art code so it cannot happen in game, whatever order or how many covers are drawn. Add a
  regression test that draws 12+ covers in one run and checks no tag / drip rect is a solid fill (alpha coverage of each
  cached texture < 0.9, or similar). If the cause is in build code or the capture tool only, say which and fix the tool.
- NB1m.2 WANTED: show the rebel wanted_poster at hero, mid and small (all four faces) as a fresh render and confirm the
  header reads WANTED at hero and mid; at small, either readable or drawn as a plain header bar (no garbled letters).
- NB1m.3 Recapture all 12 covers in ONE run (D:/rc_tmp/critic/ui/nb1m/nb1m_roster_1.png, _2.png) plus
  nb1m_wanted.png. In-place with the four patches applied in a throwaway state, then reverted. DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green (with the new
regression test); schema smoke + validate_content green; the three PNGs exist and you have LOOKED at each (Read the PNG)
and confirm no solid rectangles and WANTED readable; tree clean.
Stop when: 90 min, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 10 lines or fewer, with the root cause in one line.
