| policy | fight | n | mean HP lost | % of run HP 30 | sd (pips) | p80 (pips) | share >= 15 HP | share 0 HP |
|---|---|---|---|---|---|---|---|---|
| lookahead-2 (good) | Router, no Adjuster | 40 | 2.20 | 7.3 % | 2.55 | 3 | 0 % | 32 % |
| lookahead-2 (good) | Router, with Adjuster | 40 | 2.40 | 8.0 % | 2.59 | 4 | 0 % | 28 % |
| lookahead-2 (good) | Elite (Adjuster; also the layer-4 Rack) | 48 | 2.79 | 9.3 % | 3.49 | 5 | 2 % | 33 % |
| lookahead-2 (good) | final Rack (Adjuster) | 60 | 4.93 | 16.4 % | 5.93 | 9 | 10 % | 28 % |
| lookahead-2 (good) | Router, regime mean (1 in 3 with Adjuster) | 80 | 2.27 | 7.6 % | | | | |
| greedy (okay) | Router, no Adjuster | 150 | 2.55 | 8.5 % | 2.38 | 4 | 0 % | 23 % |
| greedy (okay) | Router, with Adjuster | 150 | 3.52 | 11.7 % | 3.39 | 6 | 2 % | 20 % |
| greedy (okay) | Elite (Adjuster; also the layer-4 Rack) | 60 | 5.17 | 17.2 % | 5.40 | 8 | 7 % | 22 % |
| greedy (okay) | final Rack (Adjuster) | 60 | 7.73 | 25.8 % | 7.23 | 14 | 20 % | 15 % |
| greedy (okay) | Router, regime mean (1 in 3 with Adjuster) | 300 | 2.87 | 9.6 % | | | | |
| novice (bad) | Router, no Adjuster | 100 | 6.13 | 20.4 % | 5.00 | 9 | 10 % | 6 % |
| novice (bad) | Router, with Adjuster | 60 | 7.85 | 26.2 % | 5.12 | 12 | 13 % | 2 % |
| novice (bad) | Elite (Adjuster; also the layer-4 Rack) | 60 | 9.80 | 32.7 % | 6.48 | 14 | 17 % | 0 % |
| novice (bad) | final Rack (Adjuster) | 60 | 16.32 | 54.4 % | 8.26 | 24 | 52 % | 0 % |
| novice (bad) | Router, regime mean (1 in 3 with Adjuster) | 160 | 6.70 | 22.3 % | | | | |

Chance to die at the final Rack by HP on arrival (share of Rack pool fights with loss >= HP):
| HP | lookahead-2 (good) | greedy (okay) | novice (bad) |
|---|---|---|---|
| 6 | 33 % | 48 % | 93 % |
| 9 | 22 % | 37 % | 80 % |
| 12 | 13 % | 22 % | 68 % |
| 15 | 10 % | 20 % | 52 % |
| 18 | 3 % | 13 % | 42 % |
| 21 | 2 % | 7 % | 30 % |
| 24 | 2 % | 3 % | 25 % |
| 27 | 0 % | 3 % | 10 % |
| 30 | 0 % | 0 % | 10 % |
