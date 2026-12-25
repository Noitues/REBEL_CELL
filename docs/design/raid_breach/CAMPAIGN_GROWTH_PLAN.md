# Campaign growth plan (draft 2, 2026-12-25)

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

The **cell** earns levels, you spend them on anybody, and they are gone with that person. A won netrun pays 1 (tier 1),
2 (tier 2), 2 (tier 3), a side job 1: one full wheel, or two halves, or a little more with side jobs. A level does nothing by itself: it buys talents.

**Talents help in raids.** Signatures and majors have a raid line; minors work in netruns only, so a raid never has more than four
lines a person to remember. A raid line works while its owner is in the crew, wherever they are posted, like the traps they bring.
The same line twice counts once. CROSS-TRAINED adds the other signature's raid line.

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
| HAGGLER | FIXER | 3 credits after each raid |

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
| SECOND HOLSTER | brings 1 more trap of a kind you choose before the raid |
| PACK RAT | 1 more card is dealt (still at most one is burned) |
| TRAINER | 1 more upgrade to choose from |
| MENDER | when somebody else ran: 2% HQ health after the raid |
| BANKER | when somebody else ran: 4 credits |
| FAST LEARNER | when somebody else ran the side job: it pays 1 more level |

## 4. Shape of the campaign

Raid 1, netrun, raid 2, netrun, raid 3, netrun, raid 4, corp HQ. After each netrun, won or lost, **somebody else** may do one **side job**: a short street
(4 steps, the tier of that netrun) for cards, credits and 1 level, no ground. The price: the next raid is HARD (if it is HARD already, it brings the evidence and
the units one step up, so the job is never free). Lost: the runner is gone, as in any netrun.

## 5. The cell: doctrine stickers

Won at milestones, 1 of 3 offered each time, stuck on /root, the wheel of the HQ. Five wedges. Every fifth of HQ health lost cracks one wedge;
a sticker on a cracked wedge does nothing until the HQ is healed above that line again. You choose which wedge a sticker goes on, so you choose what you lose first.

Milestones: the first netrun won; the first raid with all evidence burned; the first side job done; 5 levels spent; a tier 3 netrun won.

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
| GHOST PROTOCOL | a side job does not make the next raid harder | first netrun adds no Heat |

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
2. More netruns: A, one plus an optional side job that makes the next raid HARD.
3. HQ upgrades: "We don't have a visual for an HQ room...yet. Let's just do the doctrine stickers, and keep this idea on the maybe list."
4. Levels in raids: "A. Levels buy talents, and talents help in raids."
