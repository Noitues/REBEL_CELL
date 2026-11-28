# Family verdicts (critic panels: rules lens /30 + craft lens /40). Both lenses must agree, else the orchestrator decides.

## Batch B (art/fx2-b @ 543cfb325): all four agree on A
| family | final | rules (A/B/C) | craft (A/B/C) | fixes to apply when finalizing |
|---|---|---|---|---|
| pen_draw_on | A wax china-marker | 27/27/21 | 31/29/25 | waxy grain + broken coverage, short drag-skip at start; ring overshoot tail hidden in the held frame; borrow B's X for target marks |
| code_bits | A decompile-and-sink | 24/19/21 | 28/27/26 | grid cells carry the sticker's own colours and die-cut edge; fewer (<12), bigger, even-size glyphs; bits phase inside the 135 ms overlap |
| number_pop | A ink stamp | 26/16/23 | 31/28/22 | final number legible by 130 ms; settle shorter (whole <= 300 ms); bigger delta "-3"; uneven ink + ghost of old number |
| press_in | A sticker slap | 27/20/21 | 32/18/28 | corner peels on spring-back, paper shadow on impact; tape ticks short, flash-only on chips; white outline visible on dark |

## Batch C (art/fx2-c @ 55c85672a): designer notes decide shatter and impact; rules lens wins the other splits
| family | final | rules (A/B/C) | craft (A/B/C) | fixes to apply when finalizing |
|---|---|---|---|---|
| glass_shatter | A designer split (craft C bursts into shards: breaks "split in half") | 27/25/19 | 22/26/29 | frost and crack read a frame sooner (halves clear by ~170 ms), bits tiny and gone by 400 ms; on ours the pieces are paper-torn / tape-edged with ink bits, never glassy holo |
| impact_punch | A designer slam (craft B comic star clutters the number) | 28/23/21 | 22/30/28 | keep flash + magenta spray; the impact burst a hard-edged ink / sticker shape, not a soft glow; pink wash gone by ~400 ms so the wedge colour and number show |
| holo_glitch | A scan wipe (rules 26 vs B 22; craft B 31 vs A 27) | 26/22/24 | 27/31/24 | borrow B's hard-edged block flips riding the wipe front, in the corp colour (not acid, that is ours); vinyl shreds peel off as the wipe passes; clean end state (corp colour + scan lines) held the last 100 ms; tear slices one step |
| wheel_ratchet | A per-slot hop (C winds back: delays the player) | 26/19/20 | 27/28/30 | each slot a visible hard-edged pawl tick; borrow C's ink thunk on the final landing only (no wind-back, no tally); last slot lands exactly on the pawl by 300 ms |

## Batch A (art/fx2-a @ 949a60e0a): three splits, one agreement; rules lens wins splits, craft texture borrowed
| family | final | rules (A/B/C) | craft (A/B/C) | fixes to apply when finalizing |
|---|---|---|---|---|
| sticker_slap | A drop (B unrolls: label unreadable ~200 ms, breaks "final at once") | 27/20/23 | 26/31/27 | back-out drop with hard squash; borrow B's gloss sweep and one tiny corner lift as it presses; impact lines cut to 6 and kept off / under the label |
| stamp_thunk | A thunk (C's permanent ghost clutters the wheel) | 24/18/20 | 30/26/32 | wet-rubber rim speckle squeeze-out; a slight misregistration inside the print itself (no separate permanent ghost); drop block smaller / fainter so it never covers a number; lift-off 1 frame shorter |
| peel_away | A corner-flick (direction to destination reads) | 24/19/20 | 23/34/25 | the lifted corner shows B's torn paper-fibre edge as it flicks; no residue left behind; last frame holds the trajectory; one ghost on the 200 ms expiry |
| refuse | B pen X (agree) | 22/26/21 | 22/34/22 | pink grease-pen X on twos, uneven stroke, holds still; thin strokes offset so the card name and wedge number stay legible; hold ~70 ms then a short smear wipe |

## Batch E (art/fx2-e @ 6b637814c): all three split; orchestrator calls favour the rules lens, borrow the craft winner's texture
| family | final | rules (A/B/C) | craft (A/B/C) | fixes to apply when finalizing |
|---|---|---|---|---|
| panel_drop | A tape drop (rules tie A/B, craft A) | 26/26/18 | 26/20/23 | tape reads as torn masking tape with a ragged edge on a paper / kraft slip frame (no tape floating on CRT glass); no paper flecks on glass panels; glass panels keep today's glass_panel_enter |
| notebook_open | A splay (rules A 26 vs C 21; craft C 32 vs A 30) | 26/20/21 | 30/21/32 | C's bounce and crumbs are busier than a Beat; keep A's clean slide-park-splay, borrow C's spine pink fleck and one small settle on landing (no crumbs, no page fan); spine shadow held one frame before the spread lights; 60 ms park |
| moment_outcome | A ink stamp with B's spray texture (rules A 27 vs B 19: B spells the word in, breaks "final at once") | 27/19/20 | 27/32/28 | the word lands whole at once as a stamp, but its print has B's stencil-spray edge (uneven coverage, cap blobs, drips); owner colour; full-screen wash cut to a thin edge band; everything cleared together so the map is clear after 1.0 s |

## Batch D (art/fx2-d @ ee164fe37)
| family | final | rules (A/B/C) | craft (A/B/C) | fixes to apply when finalizing |
|---|---|---|---|---|
| world_kill_burst | A spark pop (agree) | 24/20/21 | 28/22/25 | bigger, brighter sparks and scorch; warm light kicks across nearby roofs for 2 frames; pen X held ~150 ms longer; C's ground ring faint under the sparks |
| world_spawn_tracer | A drop-in + C's telegraph (split: rules A, craft C) | 22/21/22 | 27/22/29 | orchestrator call: C draws the enemy telegraph in red pen, which breaks two rules (no new red; pen is the player's own mark). Keep A's lit pod drop; add C's pre-shot telegraph as a corp-colour light sight that draws on during the wind-up; wider tracer, hit flash lights the target; corp-colour OmniLight pulse on the roofs at spawn |
| place_snap | A drop + dust, with C's ring (split: rules A, craft tie -> C) | 24/22/21 | 27/27/27 | orchestrator call: placement is the player's own act, so a pen mark is right. Keep A's puck squash + dust (x1.5); replace the yellow tick with C's hand-drawn ring in acid (not the planning yellow) closing with B's acid down-light pulse; no 300 ms wind-up |

## Integration punch list (FX4, after all batches finalize)
- Unify shared family classes: FxFamilyData (B), FxFamilyOptions (A and E, same name), world_fx_* (D), FxFamPrims/FxFamPlayer (B): one set.
- Core hook FxKit.plan_event(e, ctx) (asked by A and B) replaces the use_config swap.
- FxPlayer shake blanking the FX layer for one frame at contact (A): fix, then restore stamp shake.
- B: pen ring overshoot tail must be HIDDEN in the held frame (verdict), FX3-B kept it: fix. Glyphs / marks faint at strip scale: check at real size.
- B: FX3_b_seams.patch only partly applies (card_play hunk missing); FxFightCtx.of_card at = to + poly; hit beats need hp before/after for number_pop.
- D: raid view seam + playback-clock hit-stop. E: PNC1 hook for notebook_open.
- Re-capture the "lab" events on real pieces where a seam makes it possible.
- D (FX3-D done, e30257e02, 14 events): whisper events faint under the board's 2D chips (unit_status, barricade_damage) and lift_piece faint on the blue plan view: raise contrast or draw above the chips. crew_death needs a resolver event (build). Hit-stop not visible in GIFs (no kill in the test round): capture on a round with a kill. Snipe at a decoy draws nothing.
- E (FX3-E done, e9b8d555c, 20 events): adds FxFamilyEvents and FxESeams (book hook for PNC1); 15 of 20 lab stand-ins; toast GIF first frame already at rest (lab artefact).
