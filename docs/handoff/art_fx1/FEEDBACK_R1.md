# Designer notes on the motion reel, round 1 (2026-11-28)
Reel: https://claude.ai/artifact/AUcYshqwcMadzWbbyJzt2E (art/fx4 @ d6fdfbf8b; clip numbers = review/index.json order).

## Verbatim
#1 fx_kit/attack: I want the attacking wedge to rotate at the target wedge, like its picked up and then spinning along the wheel and ramming into it
#3 fx_kit/shield: Change shield to be a set of blue/clear bits rising up the wedge from the center and crystalizing into a clear glass with a slight sheen, and then the sheen disappears and the shield/block sticker drops on
#7 sticker_slap/default: ditch the line behind the sticker
#8 sticker_slap/block: Block should accompany the shield effect from #3
#9 sticker_slap/retaken: Why do we have a retaken sticker? We said green grease pen circle outlien of the wedge
#10-#16 sticker_slap/bought, sold, crew, brief_sticker, outcome_sticker, crew_result, go_stay: ditch the line effect
#17 sticker_slap/heat_tag: this should be on the HEAT bar ont he HUD, and let's just make it a +1
#18 stamp_thunk/default: The thinner shadowing like effect isn't working. drop it
#19 stamp_thunk/taken: We dont' need this. Forecast is a red X if ours wedge is taken, and green outline if we take a corporation wedge. For the SEND IT resolve, lets just have player color bits grow outward fromt he center of the wheel on the wedge in the player color and end up with it filled in player color. For the corp taken its the same corp color bits but coming from outside down toward center of the wheel on the wedge
#22 stamp_thunk/target_acquired: Let's shorten to just ACQUIRED
#27 stamp_thunk/saved: Don't think we need this at all.
#29 stamp_thunk/turn: Let's position this over the center of the wheel core
#30 peel_away/default: Peel from the top right corner
#31 peel_away/discard: Real thing will the the sticker shape not rectangle post it right? Otherwise effect good
#33 peel_away/undo: maybe its just the gif, but this reads like the discard. But should function like the discard only in reverse
#34-#37 peel_away/toast_out, overlay_close, sell_tear_out, reward_skip: whats with the odd tear line? Ditch that
#39 refuse/card: Yes, just bigger to cover all of sticker
#40 refuse/wedge: Yes but centered on the wedge
#43 refuse/nothing_picked: Not needed
#44 refuse/disabled_reason: I don't understand what this is or why we need it. What is disabled and what reason is this giving?
#46 pen_draw_on/route: Why around the rim and not just radially along the wheel? apply radially everywhere. Why does it say raid/brief route? this shows wheel
#47 pen_draw_on/threat_route: Why are these all raid but show wheel?
#48 pen_draw_on/ring: this seems to be the same as outline. I would recommend we have an oval circle for this where the circle ensures most of the wedge is within it
#53 pen_draw_on/reach_hatch: not sure I understand this, could you apply this more accurately? I think its meant to indicate the range of an effect or power. Is this meant to be wheel or raid?
#54 pen_draw_on/legal_cells: This also raid? Good with it as wheel if its correct
#55 pen_draw_on/frame_select: except its not around the selected sticker, but the effect is fine if properly positioned
#57 code_bits/card_play: bits should be in player color not player color background with black text
#58 code_bits/gain_ram: Bits are too big, and should be in player color not player color background with black text
#59 code_bits/take_us: envision more of a rising water level with the water line being bits, sot he final state is a filled wedge of player (water) color
#60 code_bits/reward_bits: similar to other comments, no Black on Yellow/Green. Also no circle
#62 code_bits/credits_flight: Same, no Black on White. Also, no circle
#63 number_pop/damage: If this is the resolve for SEND IT, then I think I just want the damage to hit (do the animation effect like normal) and we end up with the new number underneath. No additional effect needed
#64 number_pop/hp_dip: No, same as Damage. How is this different? Also we take damage at the core progress bar, so if its integrity HP then that is the target
#65 number_pop/credits_count: put is on the credit display in the HUD. Says 132 not +12. Make it a sticker that disolves
#66 number_pop/charge_tick: What is this for?
#67 number_pop/hud_tag: I don't know what this is for
#68 number_pop/heat_rail: See other HEAT comment
#69 number_pop/raid_hit: why is this raid, but shows wheel?
#70 number_pop/counter: DOn't like the puff of smoke, prefer its binary bits.
#71 press_in/send_it: Corner peel from top right. I want SEND IT to be a peel of the sticker and slap on the wheel core, with the whole dissolve effect. Then execute the SEND IT sequence of events
#72 press_in/deploy, #75 continue, #76 menu_chip: align with other comments
#73 press_in/verb: We don't need the paper reaction to the slap, just the speed and stop will be enough. No sparks or anything
#74 press_in/chip: Not sure what this is for
#81 impact_punch/attack: Put the die-cut explosion and ink burst on the wedge number
#82 impact_punch/hit: same as #81
#85 holo_glitch/take_corp: Good, but should now be the corporation color wedge underneath
#98 wheel_ratchet/double_activation: this doesn't read at all. When will this run?
#99-#103 place_snap/*: None of these placing pieces are discernable at all. Needs a rework to be more representative
#107 world_kill_burst/crew_death: Change REd X to RIP sticker that dissolves
#108 world_kill_burst/unit_kill: Change red X to DOWN sticker dissolves to bits
#110 world_spawn_tracer/enemy_snipe: bullet line seems to come from the circle point of impact, which is backwards.
#113 world_spawn_tracer/unit_status: Most of these raid effects are near impossible to understand, and everythign is so small its difficult to read it happening. Pause the raid effect work till we can rework Raid visuals at the basic level
#126 notebook_open/page_turn: We should have a page turn left and page turn right. THis is not good for either one. With a splayed page, left turn would see RIGHT page lift and bend and move to the left to land and show the two new splayed pages. Opposite for RIGHT.
#127 notebook_open/archive_tab, #128 sheet_back: See page turn comment
#130 moment_outcome/raid_held: Who is saying this?
#131 moment_outcome/raid_lost: TARGET ACQUIRED here makes no sense. Is it the corp saying it, is it us?

## Rulings drawn from the notes (apply everywhere, not only on the numbered clip)
- No speed / motion lines behind stickers or slaps; no paper reaction, sparks or tear lines on slaps, presses or peels: speed and a hard stop are enough.
- Peels start at the top-right corner and keep the real sticker's die-cut shape.
- Code bits are glyphs IN the owner's colour on transparent: never a coloured box with black text, never a circle.
- Wedge flips on resolve: ours = owner-colour bits rise from the hub outward like a water line until the wedge is filled; corp = corp-colour bits come in from the rim toward the hub (with the approved holo glitch) and leave the corp-colour wedge underneath. Forecast keeps red X (ours will be taken) and green outline (we take a corp wedge). No TAKEN / RETAKEN stickers or stamps for flips; RETAKEN becomes a green grease-pen circle outline of the wedge.
- Damage on resolve: only the hit effect, then the new number underneath; integrity damage targets the core progress bar.
- HUD changes happen on the HUD: Heat shows a "+1" on the HUD HEAT bar; credits show a "+12" sticker on the HUD credit display that dissolves into bits.
- Pen paths on the wheel run radially (hub to rim), never round the rim. Selection rings are ovals that hold most of the wedge.
- Pen marks and stamps sit where they mean: TURN over the wheel core; refuse X covers the whole sticker / is centred on the wedge; impact burst on the wedge number.
- SEND IT: the sticker peels from its top-right corner, slaps onto the wheel core, dissolves into bits, then the SEND IT sequence runs.
- Removed: stamp SAVED, refuse nothing_picked, stamp TAKEN. Loss stamp word: ACQUIRED.
- Raid effect work is PAUSED until the raid visuals are reworked at the basic level (#113); place_snap, kill, spawn, snipe, status stay as they are for now (their notes #99-#110 are kept for that rework).
- Stand-in clips (raid / campaign effects filmed on the fight wheel) confused the review: every re-capture shows the effect on the screen it belongs to, or says plainly which screen it stands in for.

## Orchestrator answers to the designer's questions (defaults applied unless the designer says otherwise)
- #44 disabled_reason: when the player clicks a greyed-out control (e.g. HIRE while short of credits), a pencil note scribbles the reason beside it ("NEED 40 CR"). Default: keep, shown only on that click.
- #66 charge_tick: the countdown on TIME BOMB / LOCK wedges ticking down each turn. Default: keep, drawn on that wedge.
- #67 hud_tag: the HUD numbers (credits, HQ integrity, crew) when they change. Default: replace with the #65 approach (a "+N" sticker on that HUD item that dissolves into bits).
- #74 chip: small glass buttons (UNDO, raid brief chips, workshop tabs). Default: same as verb (speed and stop).
- #53 reach_hatch, #54 legal_cells, #69 raid_hit, #46/#47 routes: raid effects filmed on the wheel as stand-ins: paused with the raid work; the radial-path rule applies to the wheel ones now.
- #55 frame_select: the lime frame round the picked crew card on the map: re-placed round the selected card.
- #98 double_activation: plays when a pointer makes one of our wedges act twice in one SEND IT. Default: the wedge fires visibly twice (two pulses) with an "x2" stamp on the second.
- #130 / #131 voice: open question to the designer (default: HELD is the cell's own stamp in acid; the loss is the corp's stamp ACQUIRED in the corp colour, holo).
