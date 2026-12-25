# Build brief: joined campaign J2.0 (the real fight, the new rulings, a strong netrun bot)

**One sentence:** the joined campaign plays the four-wedge fight, everything the runner carries is the runner's, and a lost try at the corp HQ draws one more raid.

Read first: `CAMPAIGN_GROWTH_PLAN.md` (sections 1, 2, 7), `BRIEF_JOINED1.md`, `tools/proto_web/joined1/README.md`.
New folder `tools/proto_web/joined2/`, started as a copy of `joined1`. `joined1` and every source prototype stay untouched.

## 1. The fight
- Source: branch `claude/four-wedge-proto-abf076` (sha `1b797efda`), `tools/proto_web/four_wedge.html` (engine v28, block `FW`), its `export_fourwedge/` (README, ENGINE_ORDER.md, goldens). Read with `git show`; copy the engine block by a build script, with the source sha noted and a `--check`.
- The street around it stays Campaign B's (8 steps, branching, shops, events, racks). Where the fight meets the street, follow the port, which has done this: `git show port-campaign-b:scripts/core/fw_street_adapter.gd`, `fw_loot.gd`, `fw_signature_draft.gd`, `street_session.gd`, and `content/fourwedge/fw_campaign_map.tres`. Integrity, loot tables, card offers, elites, the five racks at the end of a street, AUTOCLAVE at the corp HQ (all abilities on, `held` 0), bench assists by the rest of the crew.
- No Takeover word, card, implant or screen may be left. The guided first fight is off.
- The fight page: reuse the four-wedge page's own drawing and controls, in the shadow root as the netrun half is now. Hand and SEND IT stay in view at 1400 x 860.

## 2. The rulings
- Implants belong to the runner: won by the runner, act only in their fights, gone with them. Credits belong to the cell.
- Each operative has `level` 1 and a wheel (core, 3 majors, 6 minors) in the state, passed to the fight as `perks`. Nothing awards levels yet; a test proves a wheel acts in a fight.
- Staying behind burns 10% of the starting evidence, in every raid (was 8% and 4%). `joined2` only.
- A lost try at the corp HQ: a raid follows, then somebody else may try. The raid goes for the places still held (two at most), then the HQ, by the rules of the last raid; with no place left it goes for the HQ alone, with the evidence of the HQ alone. HQ gone or nobody left: lost. No limit on tries. No extra boss strength.

## 3. The netrun bot
- A strong one: the four-wedge bot (plays the position out three turns, no further cards) as the start; improve its choice of cards for the deck, route on the street, shop, events and when to hold powers. It may not see what a player cannot (next spin, hidden seeds).
- Say how strong it is: win rate per tier with starter decks and with reference decks, against the simple bot, same seeds.
- `bal.js`: whole campaigns, 4 processes at most, one process per campaign, a progress line each. Aim for under a minute a campaign; if the bot is slower, say what it costs.

## 4. Done when
1. `node tools/proto_web/joined2/check.js` passes in about two minutes (parts side by side): four-wedge goldens replay equal through the copied engine; version 13's raid digests equal except where staying is involved; save and replay equal; implants and wheel gone with the runner; the raid after a lost HQ try with two, one and no places left; no Takeover words on 40 streets.
2. `bal.js` over 40 campaigns, no crash or dead end; the table in the README; **nothing tuned**.
3. Screenshots (Edge headless, one at a time, `D:/rc_tmp/j2/`), each looked at: street, fight, reward, shop, rack, boss, the raid after a lost try.
4. Every design call of your own in the README under "Design calls".

Out of scope: levels being awarded, HQ upgrades, side jobs, any tuning, Godot.
