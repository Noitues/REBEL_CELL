# Batch C families: final options and history (FX3-C, 2026-11-28)

Captures: D:/rc_tmp/critic/fx/fx3/<family>/<event>.gif, sheets <family>_sheet.png, manifest D:/rc_tmp/critic/fx/fx3/manifest_c.tsv.
FX2 options (history): D:/rc_tmp/critic/fx/fx2/<family>/ (compare sheets, notes). Verdicts: VERDICTS.md "Batch C".

| family | final | removed (ids, code gone in FX3-C) | events configured | kept as is |
|---|---|---|---|---|
| glass_shatter | A FX1b split (kind glass_split) | glass_shatter_b (shear, kind glass_shear), glass_shatter_c (star burst, glass_star) | shatter_plank, shatter_seal, shatter_wall, block_break | barricade_broken (world variant, batch D) |
| impact_punch | A FX1b slam + ink_burst | impact_punch_b (crunch: impact_star, crush), impact_punch_c (splat: paint_splat) | attack, hit, health_change, hq_damage | hq_integrity_damage (raid triage keep) |
| holo_glitch | A scan wipe + B's blocks (kind holo_scan) | holo_glitch_b (block corruption: holo_blocks), holo_glitch_c (wireframe: holo_wire) | take_corp, corp_special_flash, corp_special_other, intent_reveal, shield_wall, corp_plate, screen_enter_raid, screen_leave_raid, hq_open, loading_done | wheel_unfold (good, keep) |
| wheel_ratchet | A per-slot hop (kind ratchet_click) + C's thunk | wheel_ratchet_b (freewheel: ratchet_catch), wheel_ratchet_c (wind-up: ratchet_fling, tally) | spin, spin2, nudge, double_activation | wheel_spin_send_it's old cubic curve (replaced by the seam) |

Tuning lives in content/config/fx/families/<family>.tres (one FxEventData per event, id <family>_<event>).
