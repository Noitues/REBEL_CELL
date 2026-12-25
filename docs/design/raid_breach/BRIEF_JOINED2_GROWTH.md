# Build brief: joined campaign J2.1 (Heat and tiers, levels, talents, doctrine stickers)

**One sentence:** netruns earn levels and stickers; levels buy one person talents that work in netruns and raids, stickers change the rules for the whole cell.

Builds on J2.0 (`BRIEF_JOINED2_FIGHT.md`), in the same folder `tools/proto_web/joined2/`. The design is `CAMPAIGN_GROWTH_PLAN.md`, sections 3 to 6: build what stands there.
Every number goes into one table of levers (`growth.js`), so the balance can turn it without touching rules.

## Build
0. **The shape.** Section 4: tiers on districts, unlocks, Heat, raids when Heat crosses a line, the corp HQ open after three tier 2, abilities of AUTOCLAVE switched off by tier 3 won, raids after Heat 100. The map shows for each netrun: tier, what it pays, its Heat, and whether it draws a raid and from where. A bar shows Heat with the four lines and the way to the corp HQ (tier 2 won of 3, tier 3 won). Retaking a site you lost is a tier 1 netrun with the highest Heat of all (12), marked as such. Tiers come from the distance to your HQ and the seed; every city must offer at least 3 of tier 2 and 5 of tier 3, or be redrawn. Check that raids still find streets when you hold ten districts or more; measure it over 40 seeds first, before building on it.
1. **Levels.** 1 for each netrun won, spent between raids on anybody (at most level 5). Offers seeded; the four-wedge talent rows and their netrun effects as the engine has them. Offer no talent whose effect does nothing in this campaign.
2. **Raid lines.** Signatures and majors as in section 3, added to the copied raid rules through levers that are off by default. They work in the area of the post only; the map tints each area and shows the person and their lines there, by short name, with the text on hover. Moving a post in the planning shows the change at once.
3. **No side jobs.**
4. **Doctrine stickers.** Section 5: /root drawn as a five-wedge wheel, cracked wedges visible, the pick of 3 with placing on a wedge, moving a sticker between raids.
5. **HQ between raids.** Repair and recruit for credits.
6. **Bots.** The bots spend levels, pick talents and stickers, choose netruns by tier and Heat, post people by their raid lines, decide when to try the corp HQ, repair and recruit sensibly. Every choice is made on what a player can see. The raid bot uses the raid lines.

7. **Levers for the balance pass, all neutral for now.** J2.0 showed that a strong player wins every street and that tier 3 is no harder than tier 1, because four-wedge enemies have no strength by tier. Add to `growth.js`, by tier 1, 2, 3 and corp HQ: enemy health, enemy damage, the turn the enemy speeds up, health at the start of a street, healing on the way, and how often elites come. Add the raid levers too: size and mix of the waves by raid number. Use the engine's own openings (`corpHpBonus`, `enBonus`, `enrageShift`) and change nothing inside `fw.js`; the golden fights stay equal. Add a price lever for everything credits buy (145 were left unspent a campaign).
8. **Speed.** One campaign took 111 s, 80 of them the raid bot, and the new campaign has two to four times the netruns. The balance needs 100 campaigns several times over. Profile first, then make the raid bot and the street bot faster without changing one decision they make (prove it: same moves on the same seeds as J2.0). Goal: 60 s or less for a long campaign on one process. If that cannot be done with equal decisions, offer a cheaper bot beside the strong one and measure how much weaker it is. `bal.js` can also play streets alone and raids alone, so each half can be balanced by itself, and it never uses more than four processes.

## Rules that must hold
- Without talents and stickers every raid equals J2.0 (same seed, same moves, same digest).
- Only the FIXER makes a sprung trap ready again, one a raid. At most one card burned a raid.
- Preview equals result; save and replay equal; content in a fixed order, no dictionary order.
- Every sticker, signature and major has one test that it changes what its text says, and one that it is off when its wedge is cracked, its owner is gone, or the piece stands outside the owner's area.

## Done when
1. `node tools/proto_web/joined2/check.js` passes in about two minutes, parts side by side.
2. `bal.js` plays 40 campaigns without a crash or dead end; the table also says: levels earned and how they were spread, stickers won and cracked, netruns by tier, Heat and tier 3 won at the first try on the corp HQ, credits earned and spent. **Nothing tuned.**
3. Screenshots, each looked at: spending a level, the wheel of a person, the /root wheel with a cracked wedge, the map with tiers and Heat, a raid with the areas and raid lines, the HQ between raids.
4. README up to date, own design calls listed.

Out of scope: tuning, new talents or stickers, HQ rooms, side jobs, Godot.
