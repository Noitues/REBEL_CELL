# Campaign growth plan (draft 3, 2026-12-25)

Ordered by the designer 2026-12-25: all campaign-level design now (talents, levels, HQ upgrades), then build, then balance.
Browser prototype only. **Status: ruled 2026-12-25 ("1A 2A, 3 doctrine stickers only, 4 A: levels buy talents, and talents help in raids"). The single lines and numbers in sections 3 and 5 are this session's and are placeholders for the balance.**

**One sentence:** netruns earn levels and stickers, levels make one person strong, stickers make the whole cell strong, and every raid and every netrun can take some of it away.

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

The talent wheel as designed (2026-12-01 and four-wedge v20 to v24):

| Level | Gives |
|---|---|
| 1 | starter deck of the class |
| 2 | the core: 1 of the 3 signatures of the class |
| 3, 4, 5 | 1 major (changes a rule) + 2 minors (raise numbers), from 3 offers |

The **cell** earns levels, you spend them on anybody, and they are gone with that person. **Every netrun won pays 1 level, whatever its tier.**
Four levels fill a wheel, so 8 to 15 netruns make two full operatives, three, or nearly four. A level does nothing by itself: it buys talents.

**Talents help in raids, in the area where that person is posted.** An area is the district of the site they are posted at (or of the HQ) and the DMZ beside it.
Only pieces standing there and units walking there are changed, and an extra piece a talent brings can only go there. So where you post somebody is a choice about their talents too.
Lines marked *cell* work everywhere. Signatures and majors have a raid line; minors work in netruns only, so nobody has more than four
raid lines to remember. The same line twice in one area counts once. CROSS-TRAINED adds the other signature's raid line.

| Signature | Class | In a raid |
|---|---|---|
| CLOSE QUARTERS | SAPPER | a roadblock put up beside a unit holds it 1 step |
| SHRAPNEL | SAPPER | CAR FIRE burns 2 steps longer |
| WRECKER | SAPPER | 1 more roadblock in round 1 |
| RANGE FINDER | GUNNER | a standing roadblock moves 2 blocks further |
| DEADSHOT | GUNNER | JAM holds 1 step longer |
| VETERAN HANDS | GUNNER | brings 1 more JAM |
| SWARM TACTICS | HACKER | FALSE ORDERS send 1 block further |
| STATIC BURST | HACKER | BLACKOUT lasts 2 steps longer |
| GHOST | HACKER | 1 more piece in the DMZ |
| FOREMAN | FIXER | a truck needs 2 steps longer for a roadblock |
| OVERSEER | FIXER | brings 1 more copied trap |
| HAGGLER | FIXER | *cell:* 3 credits after each raid |

| Major | In a raid |
|---|---|
| QUICK DRAW | place 1 more roadblock a round while they walk |
| LONG SHOT | place 1 more trap a round while they walk |
| CHAIN RUNNER | whenever a combo takes a unit out, 1 roadblock comes back to your hand |
| EXECUTIONER | the holds of named combos last 1 step longer |
| OVERRIDE | whoever leaves a BLACKOUT that ends is held 1 step |
| OVERPENETRATION | your first FOAM of a raid reaches 1 block further |
| AP ROUNDS | JAM holds a truck 2 steps longer |
| RESONANCE | a trap that catches 3 or more holds them 1 step longer |
| FORTIFIER | a truck needs 1 step longer for a roadblock |
| HEADHUNTER | the first unit taken out in a raid pays 3 credits |
| SECOND HOLSTER | 1 more trap of a kind you choose before the raid |
| PACK RAT | *cell:* 1 more card is dealt (still at most one is burned) |
| TRAINER | *cell:* 1 more upgrade to choose from |
| MENDER | *cell:* when somebody else ran: 2% HQ health after the raid |
| BANKER | *cell:* when somebody else ran: 4 credits |
| FAST LEARNER | not offered: it has no use while every netrun pays exactly 1 level |

## 4. Shape of the campaign

**8 to 15 netruns, about three between two raids.** You choose freely among the netruns next to your ground; Heat decides when they come.

| Tier | Pays | Heat |
|---|---|---|
| 1 | 1 level, ground and site, cards, credits; sometimes a recruit | 7 |
| 2 | the same and a raid upgrade; **three of them open the corp HQ** | 8 |
| 3 | the same and a raid upgrade; **each one switches off one of the five abilities of the boss, for good** | 10 |
| retaking a lost site | as tier 1 | 12 |

- Tier 1 is there for levels and does nothing toward the corp HQ. Two tier 1 open tier 2. Three tier 2 open tier 3 and the corp HQ.
- So the shortest campaign is 2 + 3 + 2 + the corp HQ = 8. The two tier 3 are not forced: the boss at full strength is meant to be out of reach.
- A won tier 3 counts for good, even when its site falls later (a raided site is always lost).
- A site you lost can be won back: a tier 1 netrun that costs more Heat than any other, so it is never a free level (designer).
- The campaign is meant to be long (designer): streets keep their 8 steps, netruns are not cut to save time.
- Heat is added by every netrun, won or lost. The netrun that takes it over 25, 50, 75 or 100 draws that raid, as the map shows before you choose.
- The corp HQ can be tried as soon as it is open. A lost try draws a raid at the present Heat; survive it and somebody may try again.
- **After the raid at Heat 100 every further netrun draws a raid of that kind, each with more evidence than the one before.** This is the upper end: about 15 netruns.
- The first upgrade still comes before the first netrun. Raid 1 now comes after about three netruns, not before the first.

The city has room: 10 to 17 districts besides the HQ, 14 on average (40 seeds), 3 of them yours at the start, and lost sites can be won back.

Side jobs are paused (designer: "Not sure we need it"); see the maybe list.

## 5. The cell: doctrine stickers

Won at milestones, 1 of 3 offered each time, stuck on /root, the wheel of the HQ. Five wedges. Every fifth of HQ health lost cracks one wedge;
a sticker on a cracked wedge does nothing until the HQ is healed above that line again. You choose which wedge a sticker goes on, so you choose what you lose first.

Milestones: the first netrun won; the first raid with all evidence burned; three tier 2 won; 5 levels spent; the first tier 3 won.

| Sticker | What it does here | Was |
|---|---|---|
| OPEN SOURCE | 1 more card to choose from at every reward | same |
| SUPPLY LINES | every runner picks a card before the street | same |
| BLACK BUDGET | everything at the HQ costs 2 credits less (at least 1) | same |
| HARDLINE | HQ repairs cost half | same |
| EARLY WARNING | a raid shows all its groups from the start | one round further ahead |
| LEAK | the map shows which enemies wait in each netrun | where the raid comes from (now always shown) |
| CELL DISCIPLINE | the first level you give a person at level 1 counts as two | bench experience |
| DEEP BENCH | recruits arrive at level 2 | one more on the bench |
| SAFEHOUSE | the crew may be 5 | one more active |
| SCORCHED EARTH | a lost site's ground stays DMZ even if evidence is left | start a netrun from a lost site |
| ENTRENCH | keep 1 more best play after each raid | free stationing |
| GHOST PROTOCOL | the first netrun after a raid adds no Heat | same |

Credits stay with the cell. At the HQ, between raids: **repair** (5% HQ health) and **recruit** (an empty place in the crew), each dearer every time.
HQ rooms are on the maybe list (`docs/design/proto/CONSIDERATION_LIST.md`): there is no picture of an HQ room yet.

## 6. What crosses between the halves

- Netrun to raid: ground, site, raid upgrade, people (as today), levels and their talents, stickers.
- Raid to netrun: people lost, HQ health, credits only through what you did not have to repair.
- Losing somebody costs both halves: their deck, implants and talents in netruns, their traps and raid lines in raids.
- With no talents and no stickers a raid plays exactly as version 13 (tested), so the designer's verdict on version 13 still counts.
## 7. Balance

1. **Fights:** win rate and health lost per tier, for hand-made reference decks with the levels a campaign gives by then.
2. **Streets:** a whole street per tier, strong netrun bot.
3. **Raids:** as in version 13, strong raid bot.
4. **Campaigns:** both bots, at least 100 campaigns; target 25%, accepted from 20 to 30%.

The bots must be strong before anything is tuned to them: the four-wedge bot plays a position out three turns; the raid bot is the best of version 13.
The enemy is the lever (enemy waves in raids; health and enrage in fights), never the player's build. Every class must be able to win a campaign.

## 8. Answers (designer, 2026-12-25)

1. Who earns levels: A, the cell, spent on anybody.
2. More netruns: first A (one plus a side job), then changed the same day: about three between raids, 8 to 15 in all, 1 level each; side jobs paused.
3. HQ upgrades: "We don't have a visual for an HQ room...yet. Let's just do the doctrine stickers, and keep this idea on the maybe list."
4. Levels in raids: "A. Levels buy talents, and talents help in raids." Then: they work "in the area that operative is posted only, unless its a global cell-wide buff."
5. Three tier 2 at least open the boss, each tier 3 weakens it.
