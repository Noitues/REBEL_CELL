# DV5 — doctrine wheel on a composition-notebook cover, sticker-bomb art on paper cutouts (art-pass mock-up)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: 432a0c8f9 (origin/port-campaign-b). Worktree D:/rc_art/dv5, branch art/dv5. Capture-only code under
tools/b_capture/dv5/; do NOT edit game views, kits or content.
Designer 2026-12-01, verbatim: "I mocked up some ideas with Gemini. I am likeing the idea of a composition notebook with
the wheel on the front and use the art style of the bottom middle option but on the paper cutouts of the top right
option. Think you could mock that up?"
Reference board (mood only, do not trace): D:/rc_art/art-pass/docs/handoff/art_dv5/ref/designer_gemini_doctrine_concepts.webp
- "bottom middle" = RITUAL STICKER BOMB: saturated neon spray fills, bold graffiti-line icon per wedge, paint drips and
  overspray, small sticker-bomb scraps and tape over the seams, scratched dark metal rim with hand-scrawled marks.
- "top right" = CONCEPT 3: each wedge is a separate cut paper cutout (slightly irregular hand-cut edge, paper thickness,
  a tiny shadow, a strip of tape), laid on a notebook.
- the notebook: a black-and-white marbled composition-notebook cover (cloth spine tape, label box), the wheel on its front.

## Build
1. The HQ /root wheel slot today (same position and size as earlier rounds; see D:/rc_art/dv2d/tools/b_capture/dv2/d/ for
   placement and the clean base D:/rc_tmp/dv2/d/base/hq_base.png): a composition-notebook cover sits behind/under the
   wheel in that slot; the wheel is on its front. Keep the /root hub label (try one inset with a sprayed DOCTRINE hub
   stamp instead, as a designer question).
2. Six doctrines on 8 wedges (2 free = empty marbled cover with a pencil outline), each a paper cutout in the sticker-bomb
   style: one neon spray colour per doctrine + its HqStickerKit motif redrawn as a bold graffiti line icon, drips,
   overspray. Sub-wedges (6 per wedge): strips of the cutout (cut lines across the paper). A lost sub-wedge: that strip is
   torn off (ragged edge, marble shows through) and the whole doctrine greys (designer rule).
3. Reward page, pick 1 of 3: three paper cutouts taped onto an open composition-notebook spread (or the cover), the
   picked one lifted.
Colours: neon and loud is the point, but NO red (designer-reserved) and avoid the exact talent tag fills (pink, purple,
teal #00B3A4, green #19C43A) — e.g. acid, hi-vis orange, yellow, cyan, electric blue, violet-blue; say in NEEDS if the
look suffers. No people, angels, hands, eyes or skulls: our six motifs only. No words on the wedges except tiny scrawl
texture. Parametric wedge/sub-wedge constants (8 x 4 inset).

## Deliver / Done when
Raw 1280x720 frames (f1_wheel_full, f2_wheel_corrupt, f3_page_doctrine, f4_inset_8x4, c1_piece, c2_corrupt,
c3_beside_talent, f5_hub_doctrine_stamp) + sheet D:/rc_tmp/critic/dv5/dv5_sheet.png with a "board vs ours" strip (crop
of the two board options next to our wheel). Windowed only via tools/run_windowed.py holding
D:/rc_tmp/critic/godot_slot3.lock (noclobber, own tag, remove only if yours). Notes docs/handoff/art_dv5/DV5_NOTES.md.
QUICK `python tools/dev/check.py pre --base 432a0c8f9` green; `QUICK=1 git commit`. Never run python with cwd D:/rc_tmp
(a stray inspect.py there breaks imports).

## Stop when
2 h, or 1 h without progress → HANDOFF. Report: RESULT block, ≤ 10 lines, with paths.
