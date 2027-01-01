# Art slices NB1k-a..d: the other eight image categories (parallel)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: the commit that adds this brief on art/notebook-nb1. Each slice has its own worktree and branch:
  NB1k-a D:/rc_art/nb1k_a (art/nb1k-a): rebel, gothic
  NB1k-b D:/rc_art/nb1k_b (art/nb1k-b): street, gear_kit
  NB1k-c D:/rc_art/nb1k_c (art/nb1k-c): corporate, space
  NB1k-d D:/rc_art/nb1k_d (art/nb1k-d): nightlife, glitch
Ruling (designer 2026-11-26): "Build the eight. For the no people, replace the wanted poster with anon face, guy fawkes,
bots, robots, skulls, etc. something humanoid". Spec: docs/handoff/art_nb1/CATEGORIES.md (types and words per
category). Framework: NB1j (NbMotifCategory, one file per category under scripts/ui/kit/notebook_art/motifs/).
Rebel change: wanted_poster shows a humanoid non-human face: an original smiling-mask "anon" face (generic: do NOT copy
the Guy Fawkes / V-for-Vendetta mask design exactly), a bot, robot or skull, chosen by seed.
Quality bar: hacking.gd / medical.gd and the NB1i skull / robots (NbPainter: shading, rim light, linework weights,
detail, spray texture). Not flat shapes.
Content: no human faces or body parts (masks and skulls are fine); no real hate / political / religious-org / protected
emblems, no real flags, no franchise marks; no new red (magenta / orange for danger).

## Each slice
- Owns: its two files motifs/<id>.gd (and helper files named motifs/<id>_*.gd if needed). Street adopts
  NbMotifSmall.can (spray_can) by calling it, not by moving it.
- Not: NbMotifCategory, NbMotifs, NotebookCover, NbPainter, other categories, tests/unit/test_nb1_notebook_art.gd,
  CATEGORIES.md, DECISIONS.md. The registry scan and the generic category tests cover new files. If the framework needs
  a change, report it; do not make it.
- Items: (1) both categories, every type at every tier it claims, 3-8 types, 8-15 words; (2) a board sheet
  D:/rc_tmp/critic/ui/nb1k/<slice>_board.png (every type at its biggest tier and small) via
  tools/art_pipeline/notebook_lab/nb1j_motif_board.gd (headless) and one cover led by each category if a windowed
  capture is free (godot_slot3.lock; skip if busy over 20 min and say so).
- Godot budget: tests with `python tools/run_tests.py -j 1 --select test_nb1_notebook_art`; 4 slices run at once, so
  no -j 2, and no more than one headless Godot of yours at a time.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green; schema smoke +
validate_content green; the board exists; tree clean; one commit per category.
Stop when: 2.5 h, or 30 min without progress -> HANDOFF.
Report: RESULT block, 10 lines or fewer, with branch head, board path, types per category, any framework gap.
