# Prototype consideration list

This is the designer's verdicts on the browser prototypes, kept current. Every prototype lives in `tools/proto_web/`. A link is a private artifact.

## Combat (the spinner is the core)
| Status | Proto | Link | Designer note |
|---|---|---|---|
| Keep | Takeover | https://claude.ai/artifact/HdNMNbk8euWCzkownyvrNr | Interesting, has potential (11-05). |
| Keep | Clock Cycle v2 (chains) | https://claude.ai/artifact/FyWekquqLJ6mKhA6Z74K2t | v1 was hard with no combo momentum; v2 is iterated for combos (11-06). |
| Keep | C1 Tumblers | https://claude.ai/artifact/4Dz3gqtgDiwGudehPY1dea | "Surprisingly decent" (11-06). |
| Maybe | C2 Interface | https://claude.ai/artifact/1sd2XNaPuhYHUeeGePZm4j | Some potential, not fun as it stands (11-06). |
| Maybe | C3 Gearworks | https://claude.ai/artifact/WMiinafwbaikhFA9wzzJQ5 | Fun, but weak growth potential (insertable gears might help) and feels off theme (11-06). |
| No | C4 Sysadmin Duel | https://claude.ai/artifact/FcK7wT3znYZLag1jP2R3nT | Not fun (11-06). |
| No | Revolver | https://claude.ai/artifact/TAcZv3rxQL7vtEmRM5nF96 | Fun, but not for this game (11-05). |
| No | Orbit | https://claude.ai/artifact/6fvBEURYUbs7XZmme7pnd4 | A rehash of the lane wheel (11-05). |
| No | Decrypt Reels | https://claude.ai/artifact/BxPf4TBLaysLxmAsGWgu5i | Too slot machine, wrong vibe (11-06). |

## Raids
The designer is now tempted by several mini-game raid versions rather than one raid mode (11-06).

| Status | Proto | Link | Designer note |
|---|---|---|---|
| Keep | R1 Ambush Route | https://claude.ai/artifact/KaXvuaKvZ8UnEKfisNQZim | "Pretty great actually" (11-06). |
| Keep | R2 Safehouse Siege | https://claude.ai/artifact/A6LhPqVM4W1hsogwjL2W23 | Pretty good. Wants to see the reverse, where we infiltrate (11-06). |
| Keep | R5 Evacuate and Burn | https://claude.ai/artifact/582ZLBjnHMATgwt3ss9fYU | A unique idea; on the mini-game list (11-06). |
| Keep (needs twist) | R4 Telegraphed Tactics | https://claude.ai/artifact/8V72z9nCoMJxeAUcRM4NjK | Fun, but copies Into the Breach. Copying without a significant twist is not interesting (11-06). |
| Maybe+ | R3 War Room | https://claude.ai/artifact/QwMYWK2oNbpFPxZNoBmgo1 | Some potential, but weak growth over a campaign (11-06). |
| Maybe | R7 Infiltration | https://claude.ai/artifact/5Qo2jH5huMrDT1Xz7XGhAD | Siege reversed (hack the tower network). A bit confusing, and not every action is well understood; on the fence (11-06). |
| No | R8 War Lineup | https://claude.ai/artifact/URT4zkv3gBpF4NW8Auwk6v | Wrong way round: it is a map game with autobattles in it. The designer wants an autobattler that plays out ON the map as its grid (11-06). Rebuilt as R9. |
| Keep | R9 Map Autobattle | https://claude.ai/artifact/9SPefUuWYK8ZCPkrGsdkib | Has promise; on the mini-game list. Difficulty ramps too hard in raid 6: smooth the budget curve if iterated (11-06). |
| Rework | R6 Lineup | https://claude.ai/artifact/TcMbkJM8qpies9CMJR244u | A plain autobattler, nothing novel. Suggested a mash-up with War Room (11-06). |

## Open follow-ups the designer floated
- Safehouse Siege reversed: built as R7 Infiltration (maybe).
- Lineup crossed with War Room: built as R8 War Lineup.
- Telegraphed Tactics: needs its own significant twist.
- Gearworks: insertable gears for growth, and a more on-theme skin.

## Refine pass 11-06 (every Keep item, edited in place: same links)
Each page now has a "What changed (refine 11-06)" box, a Medium fight, a Campaign kit (unlockable upgrades), and a built-in bot. Bot wins are out of 20 seeds (Tumblers out of 15), listed as Easy / Medium / Hard. The bot only checks that a fight is not trivial or hopeless. The designer's feel is the gate.

| Proto | Commit | Key changes | Bot E/M/H | Weak spots |
|---|---|---|---|---|
| Takeover | ae6102b6 | Chain rule (a taken segment fires for its new owner, +1 energy per takeover); 0-cost cantrips; fights last 7-9 turns. | 20/17/10 | Hard with the full kit is 20/20 (the kit needs a matching corp scale). |
| Clock Cycle | c1956f2c | The chain carries over between turns; COPY cashes in keys; the sysadmin writes first, and a full ring costs trace; programs run twice then crash; support cards are free. | 19/14/12 | Easy is near the top. |
| Tumblers | 1a6eae10 | A fixed gold line; rings click into place; a free DROP that pays 1+2+..+N only at the core; HIJACK burns out after use. | 13/10/7 (of 15) | None major. |
| Ambush Route | ea925360 | Each fork is a kill zone vs an open road; SCOUT costs 1; Ghost switches a fork once for free; a STASH; MINE nerfed; the convoy moves 2 (about 7 turns). | 18/14/10 | The Hacker kit item is too strong. |
| Safehouse Siege | cb64d8cb | Doorways are kill zones (LOCK and BARRICADE hold units in the doorway); route chevrons; a step-by-step END TURN; energy trickles in; MED heals 2. | 18/14/10 | None major. |
| Evacuate and Burn | e87392e5 | One number per asset (haul if carried, garrison if seized); win on 2 of 3 stars (Haul 12+, Retake garrison 5 or less, Clean); a burn holds the front back a turn; a retake panel. | 19/15/9 | Easy is about 95%. The Hacker kit item (15/20 on Hard) does as much as all five. Banning BURN on Hard barely changes the result. |
| Telegraphed Tactics | ad674666 | **Twist: hack the telegraph.** NET rewrites the corp's shown orders. REROUTE turns a shot onto the corp's own side; HOLD makes it fire a turn late. Rewrites only reach the Hacker's uplink zone, and Netwatch firewalls the units around it. Corp-on-corp kills feed back NET. SHOVE spins an order. Kit: LOOP, SPOOF, relay drone, ICEPICK, Sapper. | 20/14/9 | SPOOF adds little (it could become +1 NET a turn). BOOST is rarely used. With NET banned it drops to 12/5/4, so the twist carries the mode. |
| Map Autobattle | 67690bee | Corp groups either raid a district or strike the Hideout; blockers hold for 4 ticks; a Siege Mech climax; FALL BACK; tag links drawn as road bands. | 17/15/11 | The raid-6 budget ramp was smoothed. Check it by feel. |

## Designer verdicts 11-06 (after the refine pass)
- **Combat: Takeover is chosen.** It goes forward as a more in-depth prototype.
- **Raid: Ambush Route leads, but is "not quite there".** It gets three mash-up variants for a cleaner design (autobattler, tower defense, other inspirations).
- **Telegraphed Tactics:** still too close to Into the Breach, and it does not translate to the full city look. It moves to the netrun event pool.
- **The netrun is a cutaway of a city block, crossed as a Slay the Spire map.** That is the Infiltration idea, so Infiltration lives there.
- **Nothing is tossed:** every mini-game is kept as a candidate netrun event. See COHESION_2026-11-06.md for the event pool and the combat/raid bridges.

## New prototypes 11-06/07 (after the verdicts)
| Kind | Proto | Link | Commit | Bot (E/M/H or run) | Notes |
|---|---|---|---|---|---|
| Raid variant A | Ambush Autobattle | https://claude.ai/artifact/NQHcW6d4ixq5HqaiJ819pD | a4adc563 | 16/14/10 of 20 | Plan crew spots, fade arrows and tag combos, then watch the roll; junction hacks are the only live input. Most build growth. Trade-off: you watch more than you act. |
| Raid variant B | Roadblock Maze | https://claude.ai/artifact/C2GRLtqZzd6FodTkmpxWZz | 65bedf0f | 17/14/9 of 20 | One verb: drop a roadblock, and each corp unit re-routes by its own rule. Best fit for the city look. Trade-off: no return fire, and the maze is shallow. |
| Raid variant C | Hit and Fade | https://claude.ai/artifact/2uomgPSugw2HgmaR8CzrAs | 4fc50f4c | 26/19/13 of 30 | The corp cannot see the Cell, only hear its noise. A strike lures the hunters away from the convoy. Most novel. Weak spot: noise needs a real cost. |
| Combat in depth | Takeover Run | https://claude.ai/artifact/SA93KB9swwz6AEt4pDUEHg | 142017a0 | runs 21/40; elite 36/40; boss 21/39 | A 7-floor block climb: FIREWALL, SWARM and GYRO wheels, the BLOCK SERVER boss, 24 cards in 4 archetypes, 8 implants, operatives as card sources, Cover, a raid-asset tally. |

## Designer verdict 11-07 (raid variants)
- **Roadblock Maze is the chosen raid.** "Much clearer, I think I like it best." It goes forward as v2, then into a blended campaign with the Takeover combat.
- **Ambush Autobattle is second.** "A bit wonky and difficult to understand what will happen."
- **Hit and Fade is third.** It is kept as a netrun event candidate.
- **Next:** blend the raid and combat into a single campaign, then run it and playtest it.

## Roadblock Maze v2 (11-07), commit 28a1e503, same link
- Seeded 9×7 districts (12 named).
- Safehouse integrity 10, graded clean / damaged / overrun.
- Enforcers suppress nests (telegraphed).
- Crew = the four operatives.
- Netrun assets with counts.
- Heat 0-5.
- Campaign API `AMZ.newFight(seed, {...})`.

Bot, 20 seeds:

| Heat | Easy | Medium | Hard |
|---|---|---|---|
| 0 | 18 | 17 | 12 |
| 2 | 18 | 16 | 7 |
| 4 | 10 | 7 | 2 |

Weak spots:
- The Sapper is barely better than the hired Marksman.
- The heat curve is steep at 4 and above.
- Several routes sharing one street read as a rainbow bundle.

## Autobattle Rounds (11-07), commit c4654392, new link
The designer's redesign of Ambush Autobattle: https://claude.ai/artifact/NuSprkEfsjaJFL9C7ZKoJY (`raid_auto_rounds.html`, CODE AMR; v1 is kept at its own link).
- One track, ground 0 (corp entry) to 24 (Safehouse core, 8 hp), one ambush spot beside each node.
- 5 rounds. Each: draft (shop of 5, reroll, 3 copies merge into a ★ upgrade) and set up on one screen; the round auto-plays 6 ticks; operatives come back on their own.
- The front moves to the farthest surviving corp unit and never moves back; a 2-node no-go zone sits ahead of it; survivors carry over.
- Exact forecast: WILL REACH flag, every kill with its tick, one reason per unit, core loss. Preview = result (0 mismatches in the bot).
- Operatives Punk, Gunner, Sapper, Hacker, Fixer (+ Sniper from the kit); traits ARMED (3) and WIRED (2). Netrun assets by count; a 5-item campaign kit.

Bot, 20 seeds (wins, average ground kept):

| Check | Easy | Medium | Hard |
|---|---|---|---|
| Base | 18 (15.4) | 16 (16.1) | 12 (11.7) |
| Never buy Gunner | | 12 | 3 |
| Never buy Sapper | | 13 | 3 |
| Never buy Hacker / Fixer | | 16 | 12 |
| Traits off | | 8 | 0 |

Weak spots:
- ARMED carries the bot (traits off: Hard 0/20).
- Hacker and Fixer are a weak support line; stalling without killing lets survivors snowball.
- Waves are fixed per fight; the seed only changes the shop.
- Honest comparison: clearer than v1 and the forecast is complete, but placement is close to "gunners a few nodes past the no-go zone"; Roadblock Maze is still the deeper per-round puzzle. What AMR adds is the shrinking track and the autobattler build arc.

## Designer verdict 11-07 (Autobattle Rounds)
The "true implementation" is **operator pairings**: operators are recruited and persistent, never upgraded here and downgraded after the raid. The autobattle draft is **weapons**; each operator is paired with a weapon and the pair is dropped on a slot. Operators carry 1-2 **unique traits rolled at recruit** (a separate pool from the weapon tags). Synergies between operator traits and weapon tags are wanted, and so are **broken builds**: "I want broken builds and players to feel overpowered if they get the right pairings." Rebuilt in place as v2 (brief `P_AUTO_pairs.md`, same link).
Addendum: look to **Guildrun** (recruit heroes, buy items and relics between autobattle fights, heroes level up and gain talents) for operatives: persistent levels and talent picks, weapons as the item draft, the campaign kit as relics.

## Blended campaign v1 (11-07), commit adacec63
https://claude.ai/artifact/5M3Dj6crfUPR2v41yQ1bsw (`campaign.html`, CODE CMP). Takeover netruns + Roadblock Maze raids on one city crawl, sharing deck, crew, Cover and Heat.
- Pick 2 of 4 operatives; 3 city steps (quiet vs patrolled district), each a 3-floor block climb (fight, room, fight) then the corp raids that district; recruit after districts 1 and 2; BLOCK SERVER boss at Corp HQ.
- Bridge 1: every segment held when a fight ends is a raid asset for that district, listed fight by fight. Bridge 2: operatives are card sources and nest crew; a hired Marksman fills empty slots.
- JACK OUT from 7 owned: end the fight as a win, keep only what you hold, less Heat (+0 by turn 4, +1 by turn 7, +2 later; lost +2; elite +1).
- Heat-to-wave: the first wave never grows; later waves +1 unit per Heat (max 3); Enforcers from Heat 2, Heavies from 3. Lie low −2 Heat; clean raid −2, damaged −1. Aftermath Cover: clean +2, damaged −3, overrun −6 and no recruit. Siege limit turn 20.
- Game-move API `CMP.state()` / `CMP.move(id)` / `CMP.help()` for testers.

CMP_BOT, 20 seeds: won 9/20 (lost at the boss 8, a raid 2, an elite 1). District raids clean/damaged/overrun: D1 6/7/6 (avg Heat 3.6), D2 5/9/5 (2.7), D3 7/8/3 (3.1). Raids held at Heat 3: 19/27, Heat 4: 11/16. JACK OUT used in 79 of 134 non-boss fights; asset sets differ in 40 of 56 raids. JACK OUT never: 7/20.

Weak spots: the boss decides most campaigns; TURRET and NODE saturate after one full takeover; JACK OUT at 7 is usually the obvious call; events are placeholders; turret roofs can sit far from routes. Playtest and fix round pending.

## Autobattle Rounds v2: operator pairings (11-08), commit ba004205, same link
https://claude.ai/artifact/NuSprkEfsjaJFL9C7ZKoJY. Rebuilt in place to the designer's ruling.
- Operators are persistent: pick 3 of 6 recruits, each with 1-2 traits rolled at recruit (11 traits; the Takeover class biases the first). Never upgraded or downgraded by the raid.
- Weapons are the draft: 13 weapons with 6 tags (AUTO, HEAVY, EXPLOSIVE, TECH, BUILD, SILENT); 3 copies merge into ★. Pair a weapon with an operator, then drop the pair on a spot; re-pairing is free.
- 12 named synergies (trait × tag) that multiply: DEADEYE, KNOCKBACK, DEMOLITION, KILL BOX, AKIMBO, UPLINK, BLACKOUT, BULLET HOSE, PHANTOM, BOUNTY, BREACHER, MORTAR.
- Guildrun-style growth: XP per round and kill; levels at 5/12/22/36 XP, each offering 1 of 3 talents (16), permanent; round 3 auction (2 veterans, a rare weapon); relics as the campaign kit; "Next raid with this crew" carries levels and talents.
- Corp doctrine per seed (Standard, Armored, Swarm, Blitz) so the best build changes.

Bot, 20 seeds (wins / avg ground kept / runs kept 20+):

| Setting | Easy | Medium | Hard |
|---|---|---|---|
| Full | 20 / 22.8 / 18 | 20 / 15.6 / 7 | 17 / 13.5 / 5 |
| Traits off | 11 | 0 | 0 |
| Synergies off | 20 | 7 | 4 |

No single weapon is mandatory (never-draft on Hard: 15-18/20 each). Broken pairings as asked: DEMO + Flamer/Grenade Launcher (DEMOLITION) 100% wins, kept ~20, Hard 9/9; SPOTTER + Drone Swarm (UPLINK) 100%; SCAVENGER + Monoblade (BOUNTY) 100%.

Weak spots: synergies are near-mandatory on Hard; Easy/Medium wins are near-certain so ground kept is the real score; KNOCKBACK and OVERCLOCK + SMG underperform; splash is the usual runaway; operators level fast (level 5 inside one fight). Bot numbers are an upper bound; designer feel is the check.

## Campaign playtest (seed 7) and fix round 1 (11-08), commit cc3fa7e7, same link
Playtest (fresh Sonnet tester, API moves only): lost at the final district-3 fight (a helper ended a LOCKED OUT turn; the 12-Cover cliff did the rest). Blend verdict: netrun-to-raid is readable (jacked out at turn 3 with 3 turrets, a relay and 3 nodes at Heat +0 "felt like a real plan"); damaged raids made the last fight a must-win; Heat changed district and jack-out choices. Clarity 1-5: map 4, fight 3, JACK OUT 4, rewards 4, safehouse 3, raid 3 (roadblocks 2), aftermath 4. Worst: empty hand with 6-10 unused energy; 8 roadblocks with no readable effect; one lost fight costing 12 Cover.

Fix round 1 (Sonnet): END TURN turns red and asks a confirm when the forecast says LOCKED OUT; lost-fight Cover capped (lever `coverLossCap`, default 4); on-route roadblocks listed only when they change the hands-off forecast, with a route-change line; segments lost at END TURN logged with their cause; hand and draw-pile rules shown; asset caps shown everywhere ("TURRET×3 (max)") and JACK OUT names wasted segments; lever `segPerAsset`; safehouse as four tabs; lie-low shows the result; per-crew kills in aftermath. Bot unchanged at 9/20 (display and guard changes).

Open for the designer: energy overflow with an empty hand (candidates: 2 unspent energy = draw 1 at END TURN, or SPAWNER gives a draw instead of energy); NUDGE is a dead card; whether TURRET/NODE should cost 2 held segments per asset; the Cover cap default.

## Campaign variant B: Autobattle Rounds raids (11-08), commits 79ff0985 + a08cb963 (tune)
`campaign_auto.html` (CODE CMA). Same campaign as variant A except the raid: Autobattle Rounds v2 replaces the Roadblock Maze.
- Crew = AMR operators: class gives the Takeover cards; 1-2 traits rolled at recruit and shown before picking; levels, XP and talents persist across raids; a hired gun fills empty places (no traits, no XP).
- Weapons drafted inside each raid; nothing carries unless the Quartermaster relic (or lever) is on.
- Bridge 1 unchanged (same asset keys, tally and cap). Heat 0-1 Easy, 2-4 Medium, 5 Hard; a corp doctrine from Heat 3. Grade A = clean (+ a relic offer), B/C = damaged, core 0 = overrun. 4 rounds per raid.
- Tune by levers only: XP 8/19/35/58 (1.6x slower), corp hp +75% per district, Hard only at Heat 5.

Bot, 20 seeds (campaigns won; raids clean/damaged/overrun per district):

| | Variant A (maze) | Variant B before tune | Variant B after tune |
|---|---|---|---|
| Won | 9/20 | 14/20 | 16/20 |
| Lost at | boss 8, raid 3 | boss 6 | boss 4 |
| D1 | 6/7/7 | 12/5/3 | 13/5/2 |
| D2 | 5/9/6 | 20/0/0 | 11/8/1 |
| D3 | 7/8/3 | 20/0/0 | 12/5/3 |
| Cover left | 6.5 | 12.0 | 9.6 |
| Operator level at HQ | - | 3.2 | 2.9 |

Builder's first comparison: growth clearly better in B (named operators, traits, talents; broken builds happen); clarity better in A (one verb on the district's own streets); the netrun matters less in B after district 1. Both raids' bots differ in strength, so the tables are not equally strict. Head-to-head playtest on seed 7 pending.

## Head-to-head verdict, seed 7 (11-08): comparison page https://claude.ai/artifact/L3QtQKSedX4zjc8wLvrRuv
`docs/design/proto/campaign_compare_2026-11-08.html`. A fresh Sonnet tester played one full campaign of each (B first, then A), API moves only. Both won at the BLOCK SERVER; the netrun halves were near-identical (7/7 and 8/8 fights won, almost all by JACK OUT at 7 owned). The raids decided everything else.

| District | A raid | A Cover/Heat after | B raid | B Cover/Heat after |
|---|---|---|---|---|
| 1 Static Row | Damaged 4/10 | 9 / 0 | Grade A, kept 18/24 | 12 / 0 |
| 2 Sunken Mile | Overrun 0/10 | 3 / 0 | Grade C vs Armored (Heat 3 from a misclicked elite), core untouched | 9 / 2 |
| 3 Glasshouse | Overrun 0/10 | 1 / 0 | Grade A, kept 24/24 | 12 / 0 |

Clarity 1-5 (setup / forecast / result / aftermath): A 3/5/4/3, B 4/5/4/4. Growth: A none (same three nests, bigger waves); B real (Sixer L1->L4 with 3 talents, Rhee 28 kills in D3, DEADEYE + DEMOLITION made D3 trivial). Netrun-to-raid link: A barely (no held asset ever changed a forecast); B through Heat (doctrine forced Pulse Lances) and crew growth, little through assets (cap 3 wastes NODEs).

**Verdict: use Autobattle Rounds (B).** A's raids read well but are decided before wave 1: every roadblock or relocation previews equal or worse, a Heavy always gets through. Keep from A: the nest move + one roadblock that turned a wave from 10->4 into 10->10.

Top fixes B: (1) weapons persist between raids or every operator gets a starter weapon; a 3-copy merge must not move a star weapon off its operator (dropped a forecast 8/9 -> 4/9); (2) difficulty is a wall then a walkover: show the doctrine's counter before shopping, scale the tier with district as well as Heat; (3) shorter setup: keep placement between rounds, pending talent must not block START ROUND, quick-buy for synergy weapons. Bugs: "level up Ursa -> 2" forecast not landing (D1 round 4); displaced operator silently benched; global room ids (`room:3` was the elite).
Top fixes A: (1) a beatable wave 3: relocations back each wave, counterable Heavies; (2) show held assets' numeric effect and make counts bite (2 segments per asset or fewer TURRET wheels); (3) any crew growth. Bug: "raid assets waiting" strip stale until the map screen.

Open for the designer: which raid goes forward (tester: B; bot: B is now the easier campaign; both: the boss decides most lost campaigns); energy overflow + NUDGE; `segPerAsset` 2; `coverLossCap` default; B's raid is an abstract track, not the district's streets, so the city look would need the track dressed as the district.

## Designer rulings and fix round 1 on variant B (11-08), commits f2522af6 + 60252cde + 00727909, same link
Designer: the campaign raid is **B (Autobattle Rounds)**. Combat "doesn't feel good yet" (slice types mean nothing, NUDGE unreadable, over-gain energy, little choice); no JACK OUT; weapons per raid with a persistent starter; inventory with manual merges; tier = district + Heat with the doctrine telegraphed; no hired guns; HQ integrity replaces Cover (0 = lost); you jack in with one runner and a lost netrun loses that runner; a reset payout keeps one loss recoverable; raids punishing at high Heat, boss hard.

Fix 1 (Opus, combat): every corp segment type has an END TURN **protocol** (TURRET volley 3, NODE trace 1 within 2, ICE infects your neighbors with virus that ticks on your side, RELAY repairs, SPAWNER hits then retakes a weak neighbor, CACHE denies a draw, FIREWALL scrubs); a pointer on a corp segment **arms its type**, so NUDGE / REVERSE / JAM change what the corp does and taking the pointed segment defuses it; JAM costs 1; counterattack cut by 1; SWARM brood = regrow. Takeover energy baseline 0, back as the CHAIN REACTOR implant and CHAIN RUNNER talent. JACK OUT removed. Bot fights won: D1 83%, D3 63%, boss 43% (targets met); fights last 7 turns (were 4-5); energy unspent per turn 1.2 -> 0.4.

Fix 2 (Sonnet, raid): one persistent starter weapon per operator (class bias, never sold or merged); shop buys go to an inventory, MERGE is a button (consumes inventory copies first, names any equipped one), equip and sell one click, every weapon move logged; PACK RAT talent and Quartermaster for retention; tier base D1 Easy / D2 Medium / D3 Hard / HQ Hard, Heat 0-1 one step down, 4-5 one step up, doctrine from Medium, the doctrine + counter line shown before the shop and on every round; placement kept across rounds and raids; talent pick shown first and blocking; no hired guns or veteran auction; displaced-operator and room-id bugs fixed (XP-forecast bug not reproduced; forecast now lists XP per operator).

Fix 3 (Sonnet, campaign): HQ 20, raid damage B 3 / C 6 / overrun 10 x tier (1 / 1.5 / 2), permanent; runner screen before every fight (deck = cell cards + the runner's class cards; only the runner's passive, traits and talents apply); lost fight = RUNNER LOST (cards leave the deck), no operative left = cell gone; credits from over-cap segments (2), clean raids (6), skipped recruits (8), reset payout (12); recruits cost 10, free after a loss; `deploy:N` brings credits to the shop; boss levers `bossHpBase` 0, `bossShortHp` 3 per empty place; combat levers moved for the smaller deck (hpDelta -3, lockdown 8).

Bot after the round (20 seeds): campaigns won 6/20 (40 seeds 12/40); lost at boss 10, HQ fell 4; raids clean/B/C/overrun D1 20/0/0/0, D2 16/2/2/0, D3 10/3/4/3; fights D1 100%, D2 98%, D3 70%, boss 43%; operatives lost 0.8 per campaign; HQ left 12.8/20; about 60 credits per campaign dropped unspent. Open: D1-D2 raids too soft for the bot, D3 Hard overrun is the whole HQ bar; one operator carries; credits pile up; the short-handed boss is simulated, not played. **Designer playtest next; feel is the gate.**

## Designer playtest 11-09, fix rounds 2-3 and the overnight run (11-09 night to 11-10)
Campaign B, same link https://claude.ai/artifact/RShW7PB5uKDDg17s6TLrQs (version 5). Commits e8b93ddb, e2246e13, e7d9fea2, 8cd2915d.

Designer notes 11-09: unusable cards must say why; attack sources unclear; limit cascades (player chains go too, maybe back later as an artifact); the reset is a one-time save of the first runner lost in a netrun (restore costs Heat only), not a payout; raid synergy and operator power not apparent (wants an item stat-difference tooltip); later raid path variety and abilities; exact raid forecast is for development only.

Fix round 2 (e8b93ddb): no cascades (a flipped segment acts from the next END TURN, each corp type once per turn, CASCADE cut); safety net (first lost runner survives, restore at a safehouse for Heat +2; payout and free recruit removed); NUDGE bug (buttons jumped away under the cursor) fixed; unplayable cards red with the reason; attack arrows (faint forecast, solid replay); raid POWER line and per-operator stat-difference on weapon hover; "Exact forecast (dev)" toggle.

Three fresh testers overnight (seeds 13 combat, 21 raid, 34 pressure; reports in D:/rc_tmp/nw/test_b_*.md). None reached the district 3 raid or the boss: each lost early fights and spiralled (Heat 4-5, Medium raid with one operator, HQ 5). Judged real and changed: district-1 fights lock down after turn 9 (lever `earlyLock` -1, `earlyHp` 0); raid last stand (always a legal spot); auto-move announced; fight-over screens show what Continue does; itemized END TURN log; fire-card previews; raid headline leads with front and grade; merge hints; stat difference in equip moves; unspent raid credits return to the campaign (`raidCreditsKeep` 1); a recruit offer after every raid while the crew is short (`recruitAfterOverrun` 1). Judged the designer's call, not changed: lockdown / win condition outside district 1, elite loss Heat +3, Heat saturating at 5, REVERSE / BLACKOUT weak, one-operator Medium raid near unwinnable, credits now plentiful (bot ends with about 80).

Bot after fix pass 3 (20 seeds): campaigns 5/20; fights D1 40/40, D2 39/40, D3 23/40, boss 5/18; HQ left 13.5; crew at the end 3.4.

Spike implants (8cd2915d), lever `spikeImplants`, off by default (lever off = identical play, checked). Alone, 300 fights each, baseline 11%: LIVE WIRE 20% (keep), SNAP NUDGE 11% (rework: "different type" is not "safer type"), DEAD MAN'S SWITCH 11% (rework), LONG NUDGE 10%, OVERCHARGE 10%, PRIMED 11% (drop). The bot rarely plays NUDGE: the nudge implants need a hand playtest.

| New page | Link | Commit | Bot | Note |
|---|---|---|---|---|
| Raid Variety (RVA) | https://claude.ai/artifact/1o5mAeBpBFES5ejKGzPF5x | cf0145dd | kept Medium / Hard: LINE 16.4 / 14.6, FORK 16.4 / 13.1, SWITCHBACK 17.7 / 15.4 | Three tracks, six operator abilities. Builder: keep SWITCHBACK, rework FORK (units die before the split), keep FORWARD POST / DEMOLISH / HOLD THE LINE, rework OVERWATCH, drop JUMP and RALLY. |
| Dead Drop Event (EVM) | see morning report | 2b48fffb + title | greedy CLEAN 26 / 15 / 11 of 30 by preset | Roadblock Maze as a two-minute netrun event, not wired into the campaign. Finding: many placements tie for best; the 2-block Checkpoint row preset is the only one with a real decision. |

## 2026-11-10: designer playtest, breadth pass, four critics, critic passes 1-3 (campaign B v6 to v7)

Designer playtest (v5): "pretty miserable"; lost fights on the turn limit; starter did not merge; barricades no choice;
recruit unaffordable after a lost raid; energy readout showed the hovered card's result; too few choices.

Rulings: no turn limit (corp escalation + damage ramp, timing is a lever); starters merge and KEEP their merged star for
the campaign; recruit free while short; energy refund only as a possible talent; runner loss permanent; netrun won only
at all 12; a win is a win (no graded rewards); Heat flat on win / loss (+1 / +2, elite loss +3); no wheel-as-raid-map:
the raid map runs through the city and ground is gained by netruns on the city streets.

Built (commits 40d63308, c8a5d64f, ebf0f068, 099fcad5, 869d293c, bccd82d6):
- Combat: escalation, damage ramp, `escFlip` (closes a 151-turn boss stall), GUARD / BULWARK / COUNTERMEASURE,
  SCRAMBLE / DISARM / STALL, hand 5, RETAKE on FIREWALL and GYRO wheels, 2 free cards a turn, GUARD refund, second
  class passives, shorter boss.
- Raid: devices (6 kinds, signature per class), DUG IN, LINKS, Siege / Shelling doctrines, lanes from district 2,
  reach bands, Flankers, closed entrance camp, second slot at Lv 3, kept merges, shop interest, device combos.
- Campaign: partial forecast by default (exact = dev toggle), safehouse credit shop, HQ loss capped at 60 % a raid.

Four critics on v6 (reports D:/rc_tmp/nw/critic_b_*.md): depth of choice 3-5 / 10. Exact forecasts solved both halves;
the raid was an entrance camp; credits were dead; Heat punished slow wins. Passes 1-3 answer these.

Open after v7 (bot only, exact forecast; designer feel decides): campaigns won 10 / 20, every loss at the boss; TAR,
SHOCK FENCE and DECOY are still barely used; barricades are rarely reached; district 1 (one lane) is still the old
damage race; partial forecast has not been played by a person; class passives change numbers, not choices.

## 2026-12-25: HQ rooms bought with credits (on hold, designer: "keep this idea on the maybe list")

Why on hold: there is no picture of an HQ room yet. The doctrine stickers are the cell-wide growth for now.
Idea: six rooms, two ranks each, so that "repair or grow" is a choice for the cell's credits.

| Room | Rank I | Rank II |
|---|---|---|
| WORKBENCH | before each netrun, upgrade 1 card of the runner | and remove 1 |
| BUNK ROOM | recruits arrive at level 2 | at level 3 |
| STASH | 1 implant of a lost runner comes home | 2 |
| ANTENNA | the map shows who you will fight | one more netrun to choose from |
| SCRAP YARD | 1 more roadblock in round 1 of a raid | and 1 more trap a raid |
| PANIC ROOM | the HQ loses a tenth less in a raid | a fifth less |

## 2026-12-25: side jobs (paused, designer: "Not sure we need it")

After a netrun somebody else may do one short street (4 steps) for cards, credits and a level, no ground; the next raid gets HARD.
Why paused: with about three netruns between raids there is already room to grow a second and a third operative.
