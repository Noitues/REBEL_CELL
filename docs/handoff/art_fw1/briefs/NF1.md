# NF1 — card faces for the v21 cards that have no locked face

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf1. Overnight plan: docs/handoff/OVERNIGHT_2026-12-08_art.md.
Card list + face text (read-only): D:/rc_tmp/fwb14/wt/tools/proto_web/export_fourwedge/data/cards.json (four-wedge export v21, 85 cards,
`face`, `rule_text`, `family`, `kind`, `rarity`). Locked rules: docs/handoff/art_fw1/CARD_LOCK.md (families, eight positions, NE marks,
numbers, titles, colours, pictogram key). Port kit: docs/handoff/art_fw1/port/ (65 cards).

Worktrees in place (no new worktree): D:/rc_art/fw1 (art/fw1 @ b72ec0269), D:/rc_art/art-pass. Owns: new generator files in fw1
tools/art_pipeline/fourwedge/ (e.g. nf1_lib.js, nf1_cards.js, build_nf1.py chained after lock1 like build_lockN), and the new cards'
entries in docs/handoff/art_fw1/port/** (via tools/art_pipeline/port_export/*). Not: any of the 65 locked faces, CARD_LOCK.md,
DECISIONS.md, wv1, D:/Godot/rebel_cell, the fwb14 worktree. No godot, no test suite, no installs, no downloads.

Items:
1. The 20 cards in v21 not in the kit: KINETIC WALL, UNBROKEN LINE, DEAD HAND, DEAD AIR, DOUBLE TAP, ECHO CHAMBER, FIRST STRIKE,
   CROSSFIRE NEXUS, MASTER KEY, SPREADING BRAND, PLAGUE HEART, TARGETING SUITE, WILDFIRE, TWIN SOUL (rarity Q), GLITCH (junk),
   WEAKENED, TOXIN, EXPLOIT, SIDE EFFECT, SHORT CIRCUIT. Pick each card's family by the CARD_LOCK rules (kind POWER -> power ring,
   NOW -> NOW sticker, per-wedge-type split -> clover, same on all types -> unique), using only pictograms from the CARD_LOCK key.
   A new picture (NOW / unique art) is allowed in the locked sticker style; a new pictogram only if no key icon fits, listed as such.
   GLITCH: a junk card that does nothing; keep it plainly "dead" (default: grey sticker, broken-screen picture, NOW mark).
2. AMP, OVERCLOCK, RANGE, SPIKE: compare the kit face with the v21 face text; redraw only if the effect shown no longer matches.
3. Export the new / changed cards into the port kit (export_cards.py, export_vectors.py --only cards --ids ..., merging entries into
   cards_layers.json by hand, as a partial run truncates it; then export_bands_v3.py). Note "nf1, OVERNIGHT default" in port/README.md.
4. Sheet D:/rc_tmp/critic/nf1/sheet.png: every new / changed card at 1x and 2x, labelled with name + rule text; plus
   D:/rc_tmp/critic/nf1/choices.md: one line per card (family, pictograms, any new icon / picture, any rule text that did not fit).

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths) in fw1 and art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
3 h, or 20 min without progress -> HANDOFF. A question you cannot default: pick the simplest option, note it in choices.md, go on.
Report: RESULT block <= 12 lines: shas, sheet path, cards done / skipped, new pictograms.
