# Build brief: joined campaign J2.1 (levels, talents, side jobs, doctrine stickers)

**One sentence:** netruns earn levels and stickers; levels buy one person talents that work in netruns and raids, stickers change the rules for the whole cell.

Builds on J2.0 (`BRIEF_JOINED2_FIGHT.md`), in the same folder `tools/proto_web/joined2/`. The design is `CAMPAIGN_GROWTH_PLAN.md`, sections 3 to 6: build what stands there.
Every number goes into one table of levers (`growth.js`), so the balance can turn it without touching rules.

## Build
1. **Levels.** The cell's level points, earned as in section 3, spent between raids on anybody (at most level 5). Offers seeded; the four-wedge talent rows and their netrun effects as the engine has them. Offer no talent whose effect does nothing in this campaign.
2. **Raid lines.** Signatures and majors as in section 3, added to the copied raid rules through levers that are 0 by default. In the raid, a small row shows the lines that are on, by picture or short name, with the text on hover.
3. **Side jobs.** Section 4: after the netrun, by somebody else, 4 steps, optional; what it does to the next raid is shown before you say yes.
4. **Doctrine stickers.** Section 5: /root drawn as a five-wedge wheel, cracked wedges visible, the pick of 3 with placing on a wedge, moving a sticker between raids.
5. **HQ between raids.** Repair and recruit for credits.
6. **Bots.** The bots spend levels, pick talents and stickers, take side jobs, repair and recruit sensibly. Every choice is made on what a player can see. The raid bot uses the raid lines.

## Rules that must hold
- Without talents and stickers every raid equals J2.0 (same seed, same moves, same digest).
- Only the FIXER makes a sprung trap ready again, one a raid. At most one card burned a raid.
- Preview equals result; save and replay equal; content in a fixed order, no dictionary order.
- Every sticker, signature and major has one test that it changes what its text says, and one that it is off when its wedge is cracked or its owner is gone.

## Done when
1. `node tools/proto_web/joined2/check.js` passes in about two minutes, parts side by side.
2. `bal.js` plays 40 campaigns without a crash or dead end; the table also says: levels earned and how they were spread, stickers won and cracked, side jobs taken and lost, credits earned and spent. **Nothing tuned.**
3. Screenshots, each looked at: spending a level, the wheel of a person, the /root wheel with a cracked wedge, a side job offer, a raid with raid lines, the HQ between raids.
4. README up to date, own design calls listed.

Out of scope: tuning, new talents or stickers, HQ rooms, Godot.
