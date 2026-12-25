# Campaign growth plan (draft 1, 2026-12-25)

Ordered by the designer 2026-12-25: all campaign-level design now (talents, levels, HQ upgrades), then build, then balance.
Browser prototype only. **Status: draft. Section 2 is ruled, section 1 is a correction, sections 3 to 6 wait for the sheet (section 8).**

**One sentence:** netruns make one person strong, credits make the HQ strong, and every raid and every netrun can take one of them from you.

## 1. Correction first: the fight

The joined campaign J1.0 plays the old 12-segment Takeover fight. The game itself has used the **four-wedge fight** as its street
fight since 2026-12-10 (port branch, alpha audit). J1.0's netrun win rates say nothing about the real game. So the first step
puts four-wedge into the joined campaign: branch `claude/four-wedge-proto-abf076`, engine v28, 18 enemies (elites,
five racks and the boss AUTOCLAVE among them), 105 talents and implants that already work in its fights. Its street seam (loot, implants, integrity)
is the one the port uses (`fw_street_adapter.gd`, `fw_loot.gd` on `port-campaign-b`).

## 2. Ruled (2026-12-25)

- Staying behind burns 10% of the evidence, in every raid (it was 8% in raids 1 to 3, 4% in the last).
- A lost netrun loses the runner with everything they carry. The raid still comes.
- The runner owns cards, implants, talents and levels. The cell owns credits and HQ upgrades.
- A lost try at the corp HQ draws another raid. Survive it and somebody else may try. The boss gets no extra strength.
- Target: strong netrun bot + strong raid bot win about 25% of campaigns.

## 3. Operative levels and talents

The talent wheel as designed (2026-12-01 and four-wedge v20 to v24), unchanged:

| Level | Gives |
|---|---|
| 1 | starter deck of the class |
| 2 | the core: 1 of the 3 signatures of the class |
| 3, 4, 5 | 1 major (changes a rule) + 2 minors (raise numbers), from 3 offers |

How levels are earned: question 1. Default: the **cell** earns levels, you spend them on anybody, and they are gone with that
person. A won netrun pays 1 (tier 1), 2 (tier 2), 2 (tier 3): one full wheel, or two halves. This is the designer's
idea of 2026-12-11 (sheet 8) and it gives a replacement a chance after a loss.

## 4. Shape of the campaign

Today: raid 1, netrun, raid 2, netrun, raid 3, netrun, raid 4, corp HQ. Three netruns are few to grow in: 5 levels at most and one deck.
Question 2. Default: after the netrun you may send **somebody else** on one **side job**: a short street (4 steps) for cards, credits
and 1 level, no ground. The price: the next raid is HARD.

## 5. HQ upgrades

Two old concepts exist: twelve doctrine stickers won at milestones, and an HQ workshop paid with credits. Question 3. Default: **rooms bought with credits**,
because credits have no other home for the cell and it makes "repair or grow" a choice. Two ranks each; numbers are placeholders for the balance.

| Room | Rank I | Rank II | Helps |
|---|---|---|---|
| WORKBENCH | before each netrun, upgrade 1 card of the runner | and remove 1 | netruns |
| BUNK ROOM | recruits arrive at level 2 | at level 3 | after a loss |
| STASH | 1 implant of a lost runner comes home | 2 | after a loss |
| ANTENNA | the map shows who you will fight | one more netrun to choose from | choices |
| SCRAP YARD | 1 more roadblock in round 1 of a raid | and 1 more trap a raid | raids |
| PANIC ROOM | the HQ loses a tenth less in a raid | a fifth less | raids |

Also for credits at the HQ: **repair** (5% HQ health, dearer each time) and **recruit** (when a place in the crew is empty, dearer each time).

## 6. What crosses between the halves

- Netrun to raid: ground, site, raid upgrade, people (as today), credits for rooms.
- Raid to netrun: people lost, HQ health, credits only through what you did not have to repair.
- Talents and levels do not act in raids (question 4), so the raid rules stay as in version 13 while the designer decides on the lock.

## 7. Balance

1. **Fights:** win rate and health lost per tier, for hand-made reference decks with the levels a campaign gives by then.
2. **Streets:** a whole street per tier, strong netrun bot.
3. **Raids:** as in version 13, strong raid bot.
4. **Campaigns:** both bots, at least 100 campaigns; target 25%, accepted from 20 to 30%.

The bots must be strong before anything is tuned to them: the four-wedge bot plays a position out three turns; the raid bot is the best of version 13.
The enemy is the lever (enemy waves in raids; health and enrage in fights), never the player's build. Every class must be able to win a campaign.

## 8. Questions

1. **Who earns levels?** A. The cell, spent on anybody (default). B. The runner who won the netrun.
2. **More netruns?** A. One, plus an optional side job that makes the next raid HARD (default). B. One, as today. C. Always two.
3. **HQ upgrades?** A. Rooms for credits (default). B. Doctrine stickers at milestones. C. Both.
4. **Do levels help in raids?** A. No (default). B. Yes, one small bonus per signature.
