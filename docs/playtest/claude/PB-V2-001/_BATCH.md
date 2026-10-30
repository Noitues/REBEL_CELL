# Claude playtest batch PB-V2-001

4 report(s).

| Tester | Persona | Focus | Outcome | Netruns | Deaths | Raids | Min | Enjoy | RNG | Bugs |
|---|---|---|---|---|---|---|---|---|---|---|
| [byte_rat](byte_rat.md) | PB-V2-001 | cards_firmware_daemons | INCOMPLETE | 0 | 2 | 2 | 60 | 2 | 3 | 13 |
| [deadreckon](deadreckon.md) | PB-V2-001 | waves-fights-and-tower | INCOMPLETE | 0 | 0 | 0 | 8 | 3 | 3 | 6 |
| [saltlamp](saltlamp.md) | explorer-completionist | story-writing-tone | INCOMPLETE | 0 | 10 | 3 | 120 | 4 | 4 | 16 |
| [wrenchmouth](wrenchmouth.md) | PB-V2-001 | pacing | ABANDONED | 0 | 3 | 0 | 42 | 2 | 4 | 10 |

**Averages:** enjoyment 2.8 (n=4) · RNG fairness 3.5 (n=4) (1 fair – 5 cheated) · playtime 57.5 (n=4) min · bugs 11.2 (n=4)
**Outcomes:** INCOMPLETE 3, ABANDONED 1
**Netrun length:** too long 3, just right 1
**Campaign length:** too long 3, just right 1
**Called overpowered:** Breaker ×1, Siphon ×1, Stim Patch ×1
**Called weak:** Mirror Flip ×1, Trigger ×1

## Combat skill (from the testers' FIGHT lines)

Difficulty signals only count from testers who play well (designer: Perfects on high slices take almost no damage).

| Tester | Tier | Fights | Won | Avg turns | Avg HP lost | Perfects / turn |
|---|---|---|---|---|---|---|
| byte_rat | novice | 13 | 7 | 9.4 | 35.8 | 0.00 |
| deadreckon | novice | 1 | 1 | 4.0 | 4.0 | 0.00 |
| saltlamp | intermediate | 25 | 13 | 6.3 | 19.9 | 0.00 |
| wrenchmouth | intermediate | 6 | 3 | 4.7 | 8.3 | 0.00 |

## Combat skill, ground truth (fights rebuilt from replays)

| tester | turns | perfect_reachable_pct | tester_perfect_pct | tester_perfect_when_reachable_pct | perfect_with_no_action_pct | turns_with_any_action_pct | dealt_tester | dealt_best | taken_tester | taken_best | taken_no_action |
|---|---|---|---|---|---|---|---|---|---|---|---|
| PB-V2-001/byte_rat | 53 | 94 | 21 | 22 | 21 | 8 | 3.7 | 18.2 | 3.1 | 0.9 | 3.1 |
| PB-V2-001/deadreckon | 4 | 100 | 50 | 50 | 50 | 25 | 10.0 | 21.5 | 7.5 | 1.5 | 6.5 |
| PB-V2-001/saltlamp | 56 | 95 | 29 | 30 | 27 | 21 | 4.9 | 19.2 | 3.9 | 0.7 | 4.3 |

## Top frustrations

- **byte_rat** (PB-V2-001): Dead buttons and the blank grid loop ate most of the hour, with no explanation of the wheel in fights
- **deadreckon** (PB-V2-001): No card would play in the first Router fight and Esc did nothing, so I was stuck on turn 1.
- **saltlamp** (explorer-completionist): Card, target and confirm clicks were ignored in Router fights and on the map, and the previews were misleading
- **wrenchmouth** (PB-V2-001): Blank netrun grid after jack-in cost about 30 minutes, and abandoning it killed an operative.

## One change each

- **byte_rat** (PB-V2-001): Make every button respond on the first click, fix the blank netrun grid and teach the wheel in the first fight
- **deadreckon** (PB-V2-001): Fix card play and the pause menu in the Router fight, and explain the fight jargon.
- **saltlamp** (explorer-completionist): Make card, target and confirm input reliable, and give Router cards real tooltips and fiction
- **wrenchmouth** (PB-V2-001): Fix the blank grid and give a clear message and recovery path at zero living operatives.
