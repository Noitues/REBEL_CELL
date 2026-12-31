# Art slice NB1e: notebook art, fifth round (procedural cover)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head 55ca8a569 + this brief). Round tag: NB1e
Ruling (designer 2026-11-26, on D:/rc_tmp/critic/ui/nb1d/nb1d_sheet.png), quoted in DECISIONS "NB1d ruling". In short:
drip beads smaller; drips clump in groups of varying length, and more of them; no stars on ROSTER / ARCHIVE; cover = a
mix of graffiti words (like the title), stickers, coloured letters AND painted art (skulls, gears, chips, lightning
bolts, robot / mech heads and other hacking / cyberpunk images); title box higher on the book; black binding untouched
and a little wider on the left; less busy than NB1d, clutter like the references; "most importantly, I want the entire
look to be procedurally generatable by the code base."
"faces": the standing rule is no people in art. Draw robot / mech / mask heads (as nb_ref_1 shows), no human faces.
Owns / Not: as NB1d.md (no edits to NotebookLook / NotebookPieces / ClosedNotebook / screens; patches only).

## Items (one commit each where files allow)
- NB1e.1 Procedural: the whole cover (and title) is generated at runtime by code from (book, seed); no hand-made images.
  Painted art pieces are drawn by code (polygons, strokes, gradients, shaders) as a small motif library. The baked PNGs
  become an optional cache made by the same generator (bake tool), never the source. Give build a patch so ClosedNotebook
  can use the generator directly (cover_art_path empty -> NotebookCover.generate(book, seed)), or say why a cache is needed.
  Test: same (book, seed) -> same image hash; different seed -> different layout.
- NB1e.2 Motifs: at least 8 painted cyberpunk motifs (skull, gear, chip, lightning bolt, robot head, mech mask, eye /
  visor, circuit glyph, spray can, padlock ...), spray-painted look (soft edge, overspray, drips), several sizes / tints.
  Mix target by area, roughly: graffiti words 35 %, painted motifs 30 %, stickers 15 %, coloured letters / tags 20 %.
- NB1e.3 Clutter like the references: remove the NB1d gap-fill glitch bars and the repeated short words; some dark
  background shows between pieces (like nb_ref_1 / nb_ref_2), still no big empty areas. Retune the density test to a
  band (not "at most 2 % bare").
- NB1e.4 Layout: label box higher (top edge around 12-16 % from the top of the cover, like nb_ref_1). Black cloth
  binding on the left: nothing drawn over it, a little wider (about +25-35 %). If either is build code, give the patch.
- NB1e.5 Title: no stars / sparkles on book titles (keep spikes only if they read as letter form). Drips: smaller beads,
  grouped in clumps (2-4 drips per clump, varied lengths, a few singles), more drips in total than NB1d. Thin, outline
  colour. Test: clumping and count, deterministic.
- NB1e.6 Sheet D:/rc_tmp/critic/ui/nb1e/nb1e_sheet.png: reference | NB1d | NB1e for ROSTER cover, ARCHIVE cover, title
  close-up, plus a strip of 4 ROSTER covers with different seeds (proves it is procedural); in-place capture with the
  patches applied in a throwaway state, then reverted; DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green via run_tests -j 2
--select; schema smoke + validate_content green; the sheet exists; the tree is clean.
Stop when: 2.5 h, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 12 lines or fewer, with the sheet path, the motif list and the patches build must apply in order.
