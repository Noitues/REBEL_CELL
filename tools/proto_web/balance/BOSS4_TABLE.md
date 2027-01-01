# BOSS4 INFORMED CONSENT bench (build v79-1 (2026-12-02), 5 seeds per cell)

Win % per build, sites held 0 / 3 / 5 (held: 0 = none, 3 = A3 B3 C3, 5 = all). Fight search over the answer vectors (fewest accepted offers first: a win = some line wins); nothing tuned.

## OK deck

| build | held 0 win % | held 3 win % | held 5 win % | turns (held 3) | health lost (held 3) |
|---|---|---|---|---|---|
| MARK | 100 | 100 | 100 | 15.4 | 17.6 |
| CHAIN | 0 | 80 | 100 | 35.2 | 31.6 |
| DELAY | 80 | 100 | 100 | 18.6 | 4.8 |
| BLOCK | 0 | 0 | 0 | 81.4 | 45 |
| VIRUS | 0 | 80 | 80 | 30.2 | 30.2 |
| POWER | 100 | 100 | 100 | 20.6 | 0 |
| POINTER | 0 | 0 | 20 | 49 | 42 |
| ENERGY | 40 | 100 | 100 | 19.6 | 14.6 |
| DISABLE | 0 | 100 | 80 | 26.8 | 5.6 |
| SPLASH | 80 | 100 | 100 | 11.4 | 12.8 |
| DRAW | 80 | 100 | 100 | 10.6 | 12.6 |
| FIRE | 0 | 100 | 100 | 29.4 | 7.8 |
| **all builds** | **40** | **80** | **81.7** | 29 | 18.7 |

## STRONG deck

| build | held 0 win % | held 3 win % | held 5 win % | turns (held 3) | health lost (held 3) |
|---|---|---|---|---|---|
| MARK | 100 | 100 | 100 | 12.6 | 12.4 |
| CHAIN | 20 | 100 | 100 | 23.4 | 17.6 |
| DELAY | 100 | 100 | 100 | 15.8 | 1.4 |
| BLOCK | 0 | 20 | 20 | 73.4 | 36 |
| VIRUS | 100 | 100 | 100 | 19.6 | 16.2 |
| POWER | 100 | 100 | 100 | 14.4 | 0 |
| POINTER | 60 | 100 | 100 | 23.6 | 4.4 |
| ENERGY | 100 | 100 | 100 | 12.8 | 10.2 |
| DISABLE | 100 | 100 | 100 | 16 | 0 |
| SPLASH | 100 | 100 | 100 | 8.6 | 5.6 |
| DRAW | 100 | 100 | 100 | 2 | 0 |
| FIRE | 60 | 100 | 100 | 16.6 | 3.6 |
| **all builds** | **78.3** | **93.3** | **93.3** | 19.9 | 9 |

## Offers accepted by the least-help winning line (share of all searches, a loss = no vector wins)

| band | held | offers made (mean) | accept 0 | accept 1 | accept 2 | accept 3 | no winning line |
|---|---|---|---|---|---|---|---|
| OK | 0 | 3 | 35 | 5 | 0 | 0 | 60 |
| OK | 3 | 3 | 73.3 | 6.7 | 0 | 0 | 20 |
| OK | 5 | 1 | 81.7 | 0 | 0 | 0 | 18.3 |
| STRONG | 0 | 3 | 66.7 | 10 | 1.7 | 0 | 21.7 |
| STRONG | 3 | 3 | 91.7 | 1.7 | 0 | 0 | 6.7 |
| STRONG | 5 | 1 | 91.7 | 1.7 | 0 | 0 | 6.7 |

searches 360, fights played 869, ended 360, longest 111 turns, reached phase 3 310

## Same bench with corpAllAct 0 (3 seeds per cell, held 3 only; `--lever corpAllAct=0`)

See the two tables below: every build wins at 3 held under corpAllAct 0.

# BOSS4 INFORMED CONSENT bench (build v79-1 (2026-12-02), levers {"corpAllAct":0}, 3 seeds per cell)

Win % per build, sites held 0 / 3 / 5 (held: 0 = none, 3 = A3 B3 C3, 5 = all). Fight search over the answer vectors (fewest accepted offers first: a win = some line wins); nothing tuned.

## OK deck

| build | held 3 win % | turns (held 3) | health lost (held 3) |
|---|---|---|---|
| MARK | 100 | 11.7 | 10 |
| CHAIN | 100 | 24 | 14.7 |
| DELAY | 100 | 14.7 | 0 |
| BLOCK | 100 | 23.3 | 0 |
| VIRUS | 100 | 12 | 10.3 |
| POWER | 100 | 17.7 | 0 |
| POINTER | 100 | 22.3 | 4.7 |
| ENERGY | 100 | 12 | 0.7 |
| DISABLE | 100 | 23.3 | 1.7 |
| SPLASH | 100 | 9 | 9 |
| DRAW | 100 | 8 | 0.7 |
| FIRE | 100 | 18 | 3 |
| **all builds** | **100** | 16.3 | 4.6 |

## STRONG deck

| build | held 3 win % | turns (held 3) | health lost (held 3) |
|---|---|---|---|
| MARK | 100 | 9.7 | 5.7 |
| CHAIN | 100 | 16.3 | 3.7 |
| DELAY | 100 | 13 | 0.3 |
| BLOCK | 100 | 22 | 0.3 |
| VIRUS | 100 | 11.3 | 3 |
| POWER | 100 | 13.3 | 0 |
| POINTER | 100 | 16 | 1.3 |
| ENERGY | 100 | 11 | 4.3 |
| DISABLE | 100 | 15.7 | 0 |
| SPLASH | 100 | 7.7 | 6 |
| DRAW | 100 | 2 | 0 |
| FIRE | 100 | 14.7 | 3.7 |
| **all builds** | **100** | 12.7 | 2.4 |

## Offers accepted by the least-help winning line (share of all searches, a loss = no vector wins)

| band | held | offers made (mean) | accept 0 | accept 1 | accept 2 | accept 3 | no winning line |
|---|---|---|---|---|---|---|---|
| OK | 3 | 3 | 97.2 | 2.8 | 0 | 0 | 0 |
| STRONG | 3 | 3 | 100 | 0 | 0 | 0 | 0 |

searches 72, fights played 75, ended 72, longest 28 turns, reached phase 3 72
