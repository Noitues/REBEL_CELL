# Art slice NB1j: skull teeth + image categories (framework and first two sets)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head 436a2a729 + this brief). Round tag: NB1j
Ruling (designer 2026-11-26, on D:/rc_tmp/critic/ui/nb1i/nb1i_sheet.png), verbatim:
"1. Skull teeth is biggest issue. Give the overall teeth group a C shaped like the reference. Make the teeth go from
bigger to littler from center out. Gove each tooth a tooth shaped instead of sharp box.
2. Are there other images we can do beside the robot and skull. Medical symbols, computer and hacking symbols, rebel
symbols, gothic symbols, etc. i would like roughly 10 different categories of images to choose from for the big,
medium, and small images, and then like minded words. Each category should have 3-8 different types in it. All at the
quality of the robot and skull"
This round builds the framework and the first two categories; the other eight follow in parallel slices (NB1k*) on
top of it, each in its own file. Everything stays procedural (NbPainter quality: shading, rim, linework, detail).
Content rules: no people / human faces or body parts; no real-world hate, extremist, political-party, religious-org
or protected emblems (no Red Cross emblem, no swastika-like or SS-like marks, no real flags); no new red except beacons
(use magenta / orange for "danger"); no franchise marks. Owns / Not: as NB1i.md.

## Items
- NB1j.1 Skull teeth: the teeth row follows a C-shaped arch (curving back at the sides, as nb_ref_2), teeth largest at
  the centre and smaller toward the sides, each tooth tooth-shaped (rounded crown, slight taper to the root, gum line,
  gaps, shading per tooth), upper and lower rows. Hero and small skull. Test: widths decrease from centre out.
- NB1j.2 Category framework: `NbMotifCategory` registry (one file per category under
  scripts/ui/kit/notebook_art/motifs/<cat>.gd): id, display name, 3-8 motif types each with a painter func and the size
  tiers it supports (hero / mid / small), and 8-15 like-minded words for the tags. NotebookCover picks per (book, seed):
  a lead category for the hero and most words, 1-2 support categories for the rest. Existing skull / robot / mech /
  small motifs move into categories ("skulls", "machines", and the small ones where they fit). Tests: every category
  has 3-8 types and >= 8 words; every type renders deterministically at each tier it claims; cover picks are seeded.
- NB1j.3 Two new categories at full quality: "hacking" (e.g. terminal, keycard, USB stick, binary eye, padlock-break,
  wifi skull-free glyph, circuit fist-free glyph...) and "medical" (syringe, pill / capsule, heart monitor trace, DNA
  helix, biohazard, rod-of-asclepius-style staff, implant chip, med-patch with a magenta cross plus, not red).
- NB1j.4 Proposed list of the other 8 categories (with 3-8 types and words each) written to
  docs/handoff/art_nb1/CATEGORIES.md, e.g. rebel, gothic, street, weapons/gear, corporate/dystopia, space, neon
  nightlife, glitch/data. That file is the spec the NB1k slices follow; keep each category self-contained.
- NB1j.5 Sheet D:/rc_tmp/critic/ui/nb1j/nb1j_sheet.png: skull teeth (reference | NB1i | NB1j, 2x); a board per new
  category (every type at hero and small); 2 covers led by hacking and medical. DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green via run_tests -j 2
--select; schema smoke + validate_content green; sheet + CATEGORIES.md exist; tree clean.
Stop when: 3 h, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 12 lines or fewer, with the sheet path, the framework API a category file implements, and the
8 proposed categories in one line each.
