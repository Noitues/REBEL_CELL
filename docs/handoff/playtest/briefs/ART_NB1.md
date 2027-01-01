# ART-NB1: notebook look kit for ROSTER and ARCHIVE (request from the Campaign B port, 2026-11-25)

Designer, after the first Godot pass (PNA1): "Looks like we might need to design some new looks, fonts, and art to achieve better
results. Our current dripping font is looking very rough against the reference images."
Earlier, with the references: "These are not meant to be taken as gospel, but have a general look that we would like to mimic."

References: D:/Godot/rebel_cell/.claude/worktrees/port-campaign-b/docs/art_review/notebook_refs/ (nb_ref_1..6).
Current Godot result beside them: D:/rc_tmp/port_b/pna1/pna1_sheet.png (first pass; a layout fix round is running).
Target states: DESIGNER_PT_2026-11-24.md rows NB1-NB6 (same folder tree, docs/handoff/playtest/).

What art-pass is asked for: the pieces, as Godot-usable assets plus a lab or capture showing them in place.
1. A graffiti title font (or glyph set) that reads clean at title size: wildstyle-lite letters, a pink -> cyan gradient fill, a white /
   dark outline, controlled drips (not ragged). Used for ROSTER, ARCHIVE, operative names and section headers. Licence-clean (own work or
   OFL).
2. A cover art layer for each notebook (ROSTER, ARCHIVE): a dense sticker-bomb on black (overlapping neon tags in several sizes and angles,
   spray drips, a few bigger die-cut stickers), sized for a portrait composition book with a cloth spine; the label box (white, rounded,
   neon glow edge) left clear for the title.
3. Notebook page pieces: lined paper, cloth spine, tape strips, post-its (4-5 colors), an instant-photo frame, highlighter swipes, pen
   arrow / circle / doodle strokes (or confirm the existing GreasePencilMark covers them).
4. Implant chip art: chips with pins in a few colorways, readable at ~120 px (ref 4).
5. Pen-circuit pieces for the talent tree: chip-shaped nodes with pins and hand-drawn trace styles (ref 6).
No people beyond the existing operative portraits (kept, rulings 2026-11-19). No placeholder words (UNIT_734 etc.).

Landing: the build side has (or will have, end of the PNA1 fix round) one swap slot per piece: title font, cover art layer, chip art,
photo frame. The slot names will be in DECISIONS "PNA1". Build merges the art branch and wires the slots; art does not edit screens.
Review: one comparison sheet (reference | current Godot | new art in place) for the designer.
