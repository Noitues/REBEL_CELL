# KVG1-KVG6: art port list from the kit-vs-game audit (one agent per item, in order, after FWB47)

Common to all six:
Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/kvg<N> in NEW worktree D:/rc_tmp/kvg<N>/wt.
Source: D:/rc_art/art-pass @ 6201a65e, docs/handoff/art_fw1/AUDIT_KIT_VS_GAME_2026-12-11.md (the item's row) and art-pass
DECISIONS "Orchestrator decisions on the kit-vs-game audit (designer delegated)". Designer: "I want you to make a decision
for each item ... We want a cohesive look but something unique and awesome. Each theme of the corporate and netrunner should
be maintained." Theme rule: the cell / netrunner side is hand-made zine (spray, stencil, stickers, tape, grease pen); the corp
side is clean and printed (crisp vector, flat fills, cyan lines, stamps); shared UI takes the cell's look.
Read art with `git -C D:/rc_art/art-pass show`; never edit or invent art: if the item needs art or a recipe the kit lacks,
STOP that part and list it (the coordinator asks art-pass).
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; a capture at D:/rc_tmp/kvg<N>/ (and a parity sheet
where a kit golden exists), every reported file on disk. DECISIONS "2026-12-11 KVG<N>".
Stop when: 2 h or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture / parity paths, parts needing art.

KVG1 SEND IT hit art, live. Our hits: the kit's spray splat clusters and drips; corp hits: the clean scan / flash arcs and
white outlines; plus dim, glows, sparks and rings. Built from PAINT_RECIPE §3 rules with our own seeds (sendit_lighting /
placements), not the stills. Replaces scripts/ui/fw/fw_sendit_player.gd:247-283. Deterministic per seed (no global RNG);
MotionSkip still lands the end state at once.
KVG2 BLOCK / PATCH as slapped die-cut stickers; TAKEN / LOST as the corp's red stamp (BIO2 stamp + FwTornRing).
fw_sendit_player.gd:286-366.
KVG3 Spray stencil (f14, PAINT_RECIPE §4) on the cell's side only: numbers and icons on OUR wedges and on the player's
cards, overspray at half strength. Corp wedges, corp chips and any number under 24 px stay crisp. Readability first: the
playtest's top complaint was the forecast (PB-B-001 C1); no number may get harder to read (show a before / after crop).
KVG4 Hand cards: unplayable = the kit's wvMute grey (not alpha 0.42), no torn edges; hover / picked = lift + shadow with
NO outline or rim (designer 2026-12-11 "i hate the acid green outline for stickers", standing rule). No StyleBoxFlat. Also
remove the selected acid rim from the workshop weapon stickers (FwWeaponCard, WS1 / WS2): selected = lift + shadow. Grep
for any other #D4FF00 / acid rim on a sticker and remove it (the slot-highlight scribble is not a sticker and stays).
Plus (art-pass answer to KVG2): the slapped BLOCK / PATCH stickers (FwSenditStickerArt) get the wheel's own type icon left
of the word, in the sticker's ink color: BLOCK = refs/icons wedge_DEFEND_ink (shield), PATCH = wedge_HEAL_ink (plus); svg /
png1x / png2x in the kit; one icon language, no new art.
KVG5 Level-up talent pick (scripts/ui/.../talent_pick_panel.gd): offer tiles use the NF32 tray stickers; the card sits on
taped paper.
KVG6 Archive: WEAPONS uses the NF34-38 sticker scaled down and taped on the page, the post-it kept only for the handwritten
note; TALENTS uses the kit fill + drips instead of the procedural blobs.
