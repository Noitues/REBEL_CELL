# Audit: art kit vs what Godot draws (2026-12-11)

Asked by the designer ("I am worried their are other regressions", DECISIONS 2026-12-11 "SEND IT sticker missing in
Godot; port the stickers and audit kit vs game"). Read-only, port-campaign-b @ 3a1f05f71 era; kit = art-pass
docs/handoff/art_fw1/port. Finding #1 spot-checked by the orchestrator (fw_sendit_player.gd:245-290, fw_wheel_view.gd:46-47).

Already in hand: SEND IT button, OPERATIVE panel, energy pips (flat since FWB7) -> port FWB47.

| screen | kit piece | status | evidence (port-campaign-b) | visibility |
|---|---|---|---|---|
| Fight, SEND IT playback | hit art of refs/wheel/mid_sendit_* (splat clusters, glows, sparks, rings, stamps via placements + atlas; sendit_lighting dim / bloom / white outlines / flash rings; OUTLINES.md) | placeholder: one draw_circle splat + drip line, a white circle flash; FwPlacements / FwSenditFx only run on kit stills (FWB8 123441022) | fw_sendit_player.gd:247-283; fw_wheel_view.gd:46-47 | high |
| Fight, SEND IT playback | BLOCK / PATCH stickers, TAKEN / LOST stamps (slap sticker look, BIO2 red stamp, FwTornRing) | placeholder: draw_rect + Plex Mono text; stamps as font text | fw_sendit_player.gd:286-291, 306-318, 359-366 | high |
| Fight wheel + card faces | f14 spray stencil on numbers / icons (spray_patch / rough / speck, PAINT_RECIPE §4) | never ported: glyphs crisp, textures never loaded | fw_kit.gd:173, 203, 418 | med |
| Fight HAND | hand-card states (wvMute grey, torn edges; vector/wheel/idle/ui.svg) | partial: unplayable = alpha 0.42; picked / hover = StyleBoxFlat border | fw_hand_card.gd:13, 113-136 | med |
| Level-up talent pick | NF32 tray stickers | partial: offer tiles / card = StyleBoxFlat + Label | talent_pick_panel.gd:128-140, ~220, 244 | med |
| Implants | NF13 implant stickers | kit gap: 14 of 64 implants have art; the rest use the letter chip | perk_art.gd:9, notebook_pieces.gd:301 | med |
| Archive WEAPONS | NF34-38 weapon stickers | placeholder: post-its | b_dossier_screen.gd:~559 | low-med |
| Archive TALENTS | talent_wheel fill + drips | partial: kit picto, procedural spray blobs, draw_rect drip | b_dossier_screen.gd:~609-611 | low |

Ported and matching: wheel (paper / ink / hub / needles / tags / stickers / paint / drips / forecast pen), SEND IT
timings + camera, NF28 header + legend, NF41 boss doc, NF5 end stamp, 87 card faces + NF3 tiles, talent wheel kits
(NF19 / 22 / 30 / 32 / 37), workshop weapon stickers (NF34-38). Retired by design: NF14 talent_fill. Unused by design
(baked from vectors / lab only): refs/cards pngs, most refs/pictos, refs/icons pngs, atlas png, wheel stills, proof, bands.

No plate and no kit art (placeholders, nothing to port yet): fight guide overlay + SKIP GUIDE, bench assist panel,
boss wheel marks / BARRIER tags / sealed veil, fight end panel + NEW FIGHT, workshop roster slots / locker.
Not checked: classic (non-wheel2) operatives' old PTT7 talent stickers (talent_wheel_view.gd:531).
