# Overnight 2026-11-06: 6 raid and 4 combat prototypes

All ten are built and published as private links. Each was checked with an in-page greedy bot and committed on game-v2 (nothing pushed). The ideas spec is in `docs/design/proto/IDEAS_2026-11-06.md` (c7ea46b1). Bot numbers only show that a preset is neither trivial nor hopeless; your feel is the gate.

## Raids (whole-design alternatives to the lane raid)
| Proto | Link | Bot (Easy / Hard) | What to feel for | Concerns |
|---|---|---|---|---|
| R1 Ambush Route | https://claude.ai/artifact/KaXvuaKvZ8UnEKfisNQZim | 18/20 · 10/20 | Is picking where to hit the corp column on its route to your HQ satisfying? | Forks barely matter (the bot never scouts). MINE dominates. Fights run long (about 11 turns). HP numbers are big. |
| R2 Safehouse Siege | https://claude.ai/artifact/A6LhPqVM4W1hsogwjL2W23 | 18/20 · 12/20 | Does defending rooms and doors inside the safehouse beat lanes for tension? | No dominant card. LOCK and BARRICADE looked neutral to the bot. About 11 ticks. |
| R3 War Room | https://claude.ai/artifact/QwMYWK2oNbpFPxZNoBmgo1 | 18/20 · 9/20 | Does strategic map play (fronts, delays, redirects over nights) feel like a war? | DELAY and REDIRECT are essential: banning both takes the bot to 0/20. MOVE and HIDE look neutral to a short-sighted bot. |
| R4 Telegraphed Tactics | https://claude.ai/artifact/8V72z9nCoMJxeAUcRM4NjK | 15/16 · 11/16 | The corp shows its intents and your operatives answer them on a grid. Does it work as a tactics puzzle? | Ghost SWAP dominates. SHOVE, LINE and HIJACK are weak. I added a momentum rule (+1 action on your first kill). Turn 1 can be brutal. |
| R5 Evacuate and Burn | https://claude.ai/artifact/582ZLBjnHMATgwt3ss9fYU | 9/10 · 5/10 | Losing ground on purpose: save people and assets, burn the rest. Is the retreat dilemma fun? | Every card ban lowers the score, so all cards earn their place. Burning gets used little. Hard's target (13) is below Easy's (15), which reads oddly. |
| R6 Lineup Autobattler | https://claude.ai/artifact/TcMbkJM8qpies9CMJR244u | 90% · 54% | Draft and order operatives, then watch the raid play out (about 12 s). | All four tag builds can win. The exact forecast may make it feel solved rather than played. DEMO is the weakest operative. |

## Combat (new spinner ideas)
| Proto | Link | Bot (Easy / Hard) | What to feel for | Concerns |
|---|---|---|---|---|
| C1 Tumblers | https://claude.ai/artifact/4Dz3gqtgDiwGudehPY1dea | 14/16 · 9/16 | Line up ring gaps into a channel so the payload drops ring by ring. Do lock-picking combos land? | The goal became "steal N data over repeated uploads". HIJACK is strongest. The bot never tested GRIP (building longer channels). |
| C2 Interface | https://claude.ai/artifact/1sd2XNaPuhYHUeeGePZm4j | 34/40 · 24/40 | Install daemons on your ring against the corp's turning port ring. Each hit in a chain from the uplink is stronger. | Every daemon has a chain rule. The bot undervalues the planning cards (SWAP, JAM, RELAY, OVERCLOCK). |
| C3 Gearworks | https://claude.ai/artifact/WMiinafwbaikhFA9wzzJQ5 | 9/10 · 6/10 | Turn only your rig; the meshed corp wheels answer by gear ratio, and momentum builds. | Every turn tends to have a fix, and the rig dial table may make turns feel solved. BOOST is essential on Hard. Firewall labels are small. |
| C4 Sysadmin Duel | https://claude.ai/artifact/FcK7wT3znYZLag1jP2R3nT | 36/40 · 19/40 | Wheel against wheel at one PORT, rock-paper-scissors clashes. Read the sysadmin's habit (HOLDER, COUNTER, LEAPER), SCAN what it can reach, and chain wins before it gets rattled. | SCAN dominates and may feel mandatory. Energy 1 is thin for combos; energy 2 is more fun but too easy (the bot wins Easy every time). The bot is a near-perfect reader, so a human will likely do worse. REWRITE and JAM show little value to the bot. |

## Still on the consideration list
- Clock Cycle v2 (with chains): https://claude.ai/artifact/FyWekquqLJ6mKhA6Z74K2t
- Takeover: https://claude.ai/artifact/HdNMNbk8euWCzkownyvrNr

## Suggested order
1. Raids: R3 War Room and R6 Lineup first. They are the furthest from the lane raid (one strategic, one hands-off).
2. Raids: then R4 Telegraphed Tactics, the most "game" per turn.
3. Combat: C4 Sysadmin Duel and C2 Interface first. Both have the strongest spinner-plus-combo hooks.
4. Combat: then C3 Gearworks, which is closest to Clock's combo goal.
