# FW2 — four-wedge round 2: our card stickers, grease-pen inner arcs, spray-stencil wedges (concept round)

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 at d48bfb329 (FW1). Round tag: fw2. Read first: FW1 brief
docs/handoff/art_fw1/briefs/FW1.md (in D:/rc_art/art-pass), the request brief it points to (READ-ONLY in
D:/Godot/rebel_cell, never write there), your FW1_NOTES.md and generators tools/art_pipeline/fourwedge/*.
FW1 sheets: D:/rc_tmp/critic/fw1/fw1_cards.png, fw1_wheel.png, fw1_status.png.
Rulings: art-pass DECISIONS "2026-12-04 FW1 review" (designer's words + target), and mailbox A-227 (signature correction).
Owns: tools/art_pipeline/fourwedge/*, FW1_NOTES.md (add an FW2 section), renders in D:/rc_tmp/critic/fw2/.
Not: game code, scenes, content, rules, anything in D:/Godot/rebel_cell.

Items:
1. Cards in OUR card-sticker look. Designer: "make the existing card sticker approach look like the current stickers ...
   keep our punkrock netrunner hacker vibe". First capture or crop the card stickers the game shows today (built from
   CardData: Modem, loot, deck view; see scripts/ui/kit/materials/vinyl_sticker.gd, sticker_art.gd and the card sticker
   scene they feed; any existing capture in D:/rc_tmp/critic/current_caps or a headless render you can make). Put that
   reference at the left of the sheet. Then rebuild the four-wedge faces in that look (same die-cut, print, inks, type,
   grime), carrying the four-wedge info: name, cost, kind band, rarity, and the four cells for buffs. Cards per the
   correction: pool buffs AMP, RANGE, CASCADE (common) / TARGET ALL (uncommon); NOW SPIKE; POWER MOMENTUM (rare); signature
   band on VIRUS, REFLECT, DRAIN (common, one dot). Three states (hand / selected / cannot play). No clean-UI plate.
2. Wheel: keep the prototype mock's inner arcs through the hub (frame 2 routing, the designer finds them clear) but drawn
   as grease pen (waxy, wobbly, amber = you gain, cyan = corp gains, white ring = held card). Drop FW1's ring lanes. Tags,
   statuses, values, health, icons may move or change form freely; every piece of info the mock shows must still be on
   the wheel and recognizable (write a short "info -> where it is now" table in the notes). Sheet: mock | pen on | pen off.
3. Wedges: adapt the NW5 Direction B spray-stencil look (D:/rc_tmp/critic/nw5/nw5_board.png, D:/rc_tmp/critic/nw5/
   nw5_take_retake.png; NW5 notes D:/rc_art/nw5/docs/handoff/art_nw5/NW5_NOTES.md): ours = spray stencil on torn paper with
   acid overspray, corp = clean printed plate. New stencils for the four types ATTACK, DEFEND, HEAL, STATUS (no faces, no
   eyes, no hands). Show the four types x two sides at 3x, then on the wheel.
Fix from FW1 review: hand cards not cut off; HAYWIRE status not hot pink (reads red); calmer wedge fills so pen reads.
Red reserved; stickers never holo; no people; US English; mouse + keyboard.

## Done when
Sheets in D:/rc_tmp/critic/fw2/: fw2_cards.png (reference | ours), fw2_wheel.png (mock | pen on | pen off, plus
1920x1080 frames), fw2_wedges.png. FW1_NOTES "FW2" section: info table, port recipe updates, <= 5 questions with defaults.
`QUICK=1 git commit` on art/fw1. Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
2 h, or 40 min without progress, or a design answer you cannot take from the files -> HANDOFF with the question.
Report: RESULT block <= 15 lines: sheet paths, what changed, questions.
