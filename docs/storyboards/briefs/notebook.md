# The panels are the cell's composition notebook

Designer, 2026-12-30: "We changed all the crew, dossier, etc panels to be composite notebook looks. Maybe stuck with the missing art pass commit, but should exist". It exists: built in Godot on the designer's local `port-campaign-b` (`b_dossier_screen.gd`, `notebook_pieces.gd`, `perk_art.gd`, `talent_wheel_view`, `b_weapons_screen`), art kit on local `art-pass`. Pictures taken from the art session's log are in `plates/notebook_*.jpg`.

## What the look is
- **The thing itself:** a black and white marbled composition notebook, open, lying over the darkened world. Cream lined pages, red margin lines, a dark gutter, the marbled cover showing round the edge, clear page corners.
- **Titles:** blue ballpoint capitals on a swipe of highlighter. Notes: handwriting on post-its (yellow, pink, lime, cyan), slightly turned, with cream masking tape. Never the dark tape strip: it reads as a redaction bar, and redaction is theirs.
- **Things are stickers:** implants = green chip with pins and a white picture; weapons = big die-cut stickers.
- **/root = `notebook_root_wheel.jpg`:** the wheel painted on the marbled cover; each filled wedge torn paper with splatter spray and a black stencil; empty wedges show the cover; /ROOT in white graffiti in a black splatter hub. No spiral or perforated edges.
- **Talents = `notebook_talent_wheel.jpg`, LOOK B** (designer: "1B"): a wheel in blue ballpoint on the page; a filled slot is sprayed in its combat family's colour with a black stencil, thin rings carry the name as a graffiti tag; an empty slot is ink only.
- Page-turn words (NEXT, tabs) are the small sticker words of the captures. No rarity word tags; rarity is the halo.

## What it applies to
Every panel that is OURS: CREW, HQ, archive / dossier of our side, combos page, the sticker choice (G2). NOT the pause menu (undecided: keep today's), and not corp documents: theirs stay clean printed paper.

## Until the designer's branches are pushed
Build the layout, the pages, the opening and the turn with simple stand-in art in ONE look file, so the real kit drops in. Do not repaint the kit. The captures' screen frame (top bar, side tabs, ESC) is the old build's: the tabs stay ours (ESC, H, C at the top).
The content is the browser's rules (`tools/fight_lab/fixtures/crew_facts.json`, `tools/fight_lab/RULES.md`).
