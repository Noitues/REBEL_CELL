# Art slice NB1i: notebook art, ninth round (one hero image, less clutter)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head cadf61629 + this brief). Round tag: NB1i
Ruling (designer 2026-11-26, on D:/rc_tmp/critic/ui/nb1h/nb1h_sheet.png), verbatim:
"Yes another round. Make one extra large image, rest your current size. Then reduce the clutter a little"
(answering "another pass on the skull and image size?"). Drips, marble, words, title, layout: accepted, unchanged.
Everything stays procedural. Owns / Not: as NB1h.md (patches only for build files).

## Items (one commit each where files allow)
- NB1i.1 One hero image per cover: exactly one extra-large painted image at about 40-50 % of cover width (skull,
  robot head or mech mask, chosen by seed), placed in the lower half below the label like nb_ref_2's skull, partly
  overlapped by a few tags / stickers at its edges. Painted at its own size (no upscaling blur: cache at 2x of the hero
  size). All other images keep their NB1h sizes; drop the other big anchors if needed so the hero is the only large one.
  Test over 8 seeds: exactly one image >= 38 %, none other above the NB1h anchor size.
- NB1i.2 Hero detail holds at that size: the skull gets grittier and less cartoon (nb_ref_2): more tonal steps, bone
  texture / pitting, finer crack network, sharper circuit traces, darker sockets with depth; robot / mech heroes get
  extra plate seams, wear and scratches at hero scale.
- NB1i.3 Reduce clutter a little: about 15-20 % fewer pieces than NB1h (words, stickers, small motifs), more marble
  showing, no large empty patch. Retune the density band.
- NB1i.4 Sheet D:/rc_tmp/critic/ui/nb1i/nb1i_sheet.png: reference | NB1h | NB1i for ROSTER and ARCHIVE covers, the hero
  skull and one hero robot at 1x and a 2x crop, and a 4-seed ROSTER strip. In-place capture with patches in a
  throwaway state, reverted. Generate time cold / warm. DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green via run_tests -j 2
--select; schema smoke + validate_content green; sheet exists; tree clean.
Stop when: 2.5 h, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 12 lines or fewer, with the sheet path, piece counts NB1h -> NB1i, times, and the patches in order.
