# port/ — PK1 port kit data (four-wedge cards FW22 + wheel WV6), 2026-12-06
Contract items 2-5 of docs/process/PORT_CONTRACT.md. All values are read by scripts from the generators (never typed):
fw1 = D:/rc_art/fw1 (art/fw1 @ eaae46e47, FW22 chain), wv1 = D:/rc_art/wv1 (art/wv1 @ 89aca5f49, WV6, THREAT circle removed),
nb1 = D:/rc_art/notebook_nb1 (drip_pass.gd). Sources are read-only; Edge headless + network (Google fonts) + node needed.

## Rerun (from D:/rc_art/art-pass; ~3 min)
    python tools/art_pipeline/port_export/export_cards.py        # cards_layout.json, refs/cards, refs/pictos, work/pk_card_params.json
    python tools/art_pipeline/port_export/export_wheel.py        # refs/wheel (stills, _state.json, _id.png, bands.json), raw wheel dumps
    python tools/art_pipeline/port_export/export_params.py       # port_params.json, sendit_motion.json (needs the two above)
`--only json,cards,pictos,params` / `--only data,masks` pick steps. work/ is scratch (git-ignored). PK_FW1 / PK_WV1 env vars repoint sources.

## Files
- port_params.json    palette, type + family title colours, card size / slots / die-cut / fonts, wheel geometry, needles, SEND IT timings,
                      spin, drip knobs (units, root rule, stop line, pool). Every value has `src` = file:line. `proof_card` = FORTIFY.
- cards_layout.json   65 cards: id, family, title colour, cost, tokens, and per element (art / title / cost / number / picto / leaf / mark /
                      tokrow) slot, centre cx,cy, size, rot_deg, colour, bbox, parent. px at 1x (288 px cell, scale 0.62). Tolerances inside:
                      +-2 px position, +-4 % size, +-2 deg, exact hex fill. The card art itself is one `art` element (bbox only).
- sendit_motion.json  one sample turn (24 steps, 5 camera tracks): per action t0 / contact / end and tracks sampled at 1/60 s (windup, travel,
                      flash, chromatic shake, splat, stickers, number change, push-in, spin rotation, drip grow). Tolerances inside.
- refs/cards/<ID>.png 65 cards, final FW22 look, 288x288 transparent, 1x.   refs/pictos/<KEY>.png + pictos.json: 90 pictograms (all of
                      PIC10; `t`="option" = concept variants not on a card), 160x160 transparent.
- refs/wheel/         5 stills at 1920x1080 (idle, idle_clean = no forecast arches, mid_sendit_corp_attack = contact flash + chromatic
                      shake, mid_sendit_ours_attack, spin_end), each with <still>_state.json (12 wedges in order: type, side, THREAT, buffs,
                      statuses, hp, block, taken; needles; tags; drips; anim time; camera) and <still>_id.png (region ids).
                      bands.json: capture size, wheel box (530,40,860,860), region ids, PROPOSED per-region mean / p99 bands.
- UNREACHABLE.md      what the look uses that Godot 2D may not reach, with a technique each, for the designer to rule.

## Proof card for the Godot lab: FORTIFY (stencil 3, DEFEND leaf pictogram, NOW title colour, NOW mark). No card face has paint drips;
the drip proof is the wheel (drips list in each _state.json, knobs in port_params.json `drips`).
