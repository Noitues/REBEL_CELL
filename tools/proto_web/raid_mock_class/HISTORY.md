# Raid Mock P: history

What each round changed and its bench tables, newest first. The rules as they stand are in `README.md`; the rulings are in
`docs/DECISIONS.md`, the specs in `docs/design/raid_breach/MOCKS.md`, the critics in `docs/design/raid_breach/CRITICS_P*.md`.

## Round 18: own the streets, act two of the draft (loop round 6, 2026-12-19, CRITICS_P17)

1. **Street work** (`WORK`) replaces wreck moves and wrecks: BLOCK (+60) or BAIT (counts 1) one street at setup and at each pause, 2 standing at most. Routes redraw at once with
   lengths before and after. HUNTERs and HARD entries go for the street that routed most in the last wave.
2. **Dug in** (`DUG`): +8% to an installation's numbers per pause without moving, up to +24%.
3. **Act two** (`ACT_TWO`): after the first capstone a new family comes with two steps in one pick, and one offer always builds on the board. Fusions install a step of their weaker
   family (the half-strength stage is gone) and change who stops, turns or freezes.
4. **Holding** (`HELD_CAP` 0.75, `SHAKE.heldGround`, `HELD_NEEDS_STEP` 0): every class's base hold counts.
5. **Arrivals** (`ARRIVE_MET`) judged from the burn at that moment; shaken units run back from the site and outposts.
6. **Surplus burn** (`SURPLUS`): every 3 units past the need raise the next banked prize one rank.
7. **Riders** on offers show the morale that arrives.
8. **Numbers.** Later waves up to 2.4 times the morale, HARD x2.35 (was 2.1), `BURNED` 6 / 12 (was 12 / 24), `DISC_HELD` 0.8 (was 0.5), `DISC_ARMOR` 0.86 (was 0.81), `TRAP_MORALE` 4 (was 2), `FIX_SLOW` 0.3 (was 0.2),
   stronger DELAY, SIGNAL, MARK, REWIRE, CHILL steps.
9. **Bots** work a street at setup and at every pause (the route set where the board does most), project surplus ranks at the exit, and skip families of a class with no installation. New
   controls: no street work, static boards with and without it, each class taken away, random late picks. Cut: one-street boards, the inner-half, short-wave, half-way-fusion and spread targets.

The levers were set on deals 1-8 and not touched after the tables below.

### Tuning deals 1-24

```
Mock P bench: 24 deals a cell from deal 1, 12 cells (map x commander).
bot         clean  RIVER GRID PLAZA   LOCKDOWN    DECOYOVERWATCH    SIEGE  clean/integrity/elites/health/operative
random         3%     7%   2%   0%         1%       4%       4%       3%    3/ 11/ 18/ 43/ 25  value -13.33  caps 0.2 fused 2%  riders 0.8  moves 2.3  leaks 20%
greedy        72%    70%  78%  67%        61%      74%      75%      76%   72/  4/ 23/  1/  0  value   5.41  caps 2.1 fused 87%  riders 4.1  moves 9.8  leaks 0%
rarity        51%    41%  63%  51%        61%      60%      36%      49%   51/  7/ 40/  1/  0  value   1.04  caps 1.1 fused 64%  riders 2.9  moves 9.9  leaks 0%
deepen        57%    47%  63%  61%        65%      64%      51%      47%   57/  6/ 36/  1/  0  value   2.45  caps 2.7 fused 38%  riders 4.2  moves 9.8  leaks 0%
spread        38%    26%  45%  42%        40%      35%      36%      39%   38/  8/ 44/ 10/  0  value  -2.91  caps 0.0 fused 30%  riders 1.1  moves 9.4  leaks 0%
Labyrinth     68%    69%  63%  72%        78%      67%      61%      65%   68/  7/ 23/  3/  0  value   3.73  caps 2.1 fused 86%  riders 3.3  moves 9.6  leaks 0%
Glacier       65%    64%  76%  55%        68%      71%      61%      60%   65/  4/ 30/  2/  0  value   4.07  caps 2.4 fused 88%  riders 3.9  moves 9.5  leaks 0%
Trapper       57%    57%  64%  51%        58%      60%      60%      51%   57/  4/ 34/  4/  0  value   2.51  caps 2.2 fused 88%  riders 3.6  moves 9.5  leaks 0%
Stasis        64%    61%  70%  61%        68%      65%      63%      61%   64/  6/ 28/  1/  0  value   3.66  caps 2.4 fused 86%  riders 3.8  moves 9.5  leaks 0%
Terror        75%    90%  77%  58%        75%      74%      75%      76%   75/  4/ 19/  1/  0  value   6.07  caps 2.5 fused 86%  riders 3.8  moves 9.4  leaks 0%
no picks       0%     0%   0%   0%         0%       0%       0%       0%    0/  1/ 38/ 60/  1  value -11.99  caps 0.0 fused 0%  riders 0.0  moves 7.7  leaks 0%
how waves end (human bots): inner half 32%, arrivals 9%, 12 ticks or less 10% (from wave 4 on 6%), mean 46.5 ticks, routed on a second street 54%
  RIVER  inner half 25%, arrivals 6%, 12 ticks or less 6% (from wave 4 on 3%), mean 60.3 ticks, routed on a second street 54%; loss by arrival, last 5 waves 1% 1% 8% 13% 24%; ticks by wave 23 22 21 26 25 30 38 67 98 171
  GRID   inner half 30%, arrivals 8%, 12 ticks or less 14% (from wave 4 on 9%), mean 30.8 ticks, routed on a second street 51%; loss by arrival, last 5 waves 7% 5% 7% 11% 12%; ticks by wave 25 18 17 20 24 29 39 51
  PLAZA  inner half 49%, arrivals 13%, 12 ticks or less 11% (from wave 4 on 6%), mean 38.3 ticks, routed on a second street 55%; loss by arrival, last 5 waves 0% 9% 9% 19% 22%; ticks by wave 24 25 19 25 30 51 60
archetypes: mean 66%; first capstone in 94% of raids, at 40% of the waves; first fusion in 87%, at 48%; a fusion by half way 61%; endings 66% / 5% / 27% / 2% / 0%; riders that came 3.65 a raid, routed 3.29
drawn streets that repeat from pause to pause 51% (between waves that march on the site 61%); BLOCK used in 99% of raids, BAIT in 88%; works a raid 6.0; relocations 9.5; dug in at the end 2.3 of 3; prize ranks from surplus 3.43 a raid; fusion triggers a raid that took it BLACKICE 262, COVERFIRE 151, DEADEND 13, LIVEWIRE 152, LOCKJAW 112, TURNCOAT 40
under its counter: Labyrinth 68% -> 34%, Glacier 65% -> 54%, Trapper 57% -> 46%, Stasis 64% -> 60%, Terror 75% -> 66%
no street work: greedy 47% (44%/48%/48%), deepen 49% (41%/55%/51%), Labyrinth 51% (47%/47%/59%), Glacier 51% (58%/54%/40%), Trapper 43% (44%/39%/48%), Stasis 53% (51%/58%/49%), Terror 58% (73%/51%/49%); mean 50% against 65% with it
no relocations, street work: greedy 40% (50%/38%/33%), deepen 34% (27%/33%/43%), Labyrinth 52% (51%/51%/54%), Glacier 42% (47%/42%/39%), Trapper 56% (47%/44%/77%), Stasis 41% (33%/45%/46%), Terror 48% (69%/42%/33%); mean 45%
no relocations, no street work: greedy 24% (28%/22%/22%), deepen 25% (23%/18%/33%), Labyrinth 43% (45%/33%/52%), Glacier 28% (42%/19%/23%), Trapper 30% (29%/20%/42%), Stasis 30% (31%/32%/25%), Terror 34% (52%/25%/24%); mean 30%
a random pick at every pause after the first capstone: greedy 65% (57%/75%/63%), deepen 59% (51%/71%/55%), Labyrinth 54% (48%/49%/66%), Glacier 63% (63%/65%/60%), Trapper 56% (54%/66%/49%), Stasis 59% (45%/72%/59%), Terror 70% (79%/77%/55%); mean 61% against 65%
without both installations of a class (points lost, Labyrinth / Glacier / Trapper / Stasis / Terror): SAPPER 7 / -4 / 1 / 4 / 0, GUNNER 23 / 17 / 22 / 29 / 30, HACKER 25 / 9 / 5 / 19 / 20, FIXER 7 / 16 / 2 / 9 / 3
riders refused / weighed / all taken (archetypes): clean 62% / 66% / 55%, value 2.96 / 4.01 / 1.76, riders 0.2 / 3.7 / 6.2
best of LEAVE / PLAIN / HARD at an exit pause (each replayed from the same pause): 12% / 40% / 47% of 3550; by waves to go 3: 14% / 35% / 51% of 1284, 2: 12% / 31% / 57% of 1195, 1: 11% / 57% / 32% of 1071; clean 12% / 39% / 48% of 2929; short 13% / 44% / 43% of 621; LEAVE while short is best at 2% of all exit pauses
the bots chose: hard 45%, leave clean 5%, leave short 0%, plain 50%; held waves lost 11%
targets: archetypes within 20 points MET; archetypes about 50-75% MET; archetypes level with or above deepen (within 5) MET; no archetype differs by more than 25 points between maps MISSED; LOCKDOWN at least 45% for every archetype MET; 55%+ of drawn streets repeat from pause to pause MISSED; BLOCK and BAIT each used in a third of raids MET; random under 10% MET; no picks under 10% MET; each archetype drops over 20 under its counter MISSED; street work worth 10+ points MET; no relocations but street work: under 50% clean MISSED; a late pick worth 8+ points over a random one MISSED; losing any class costs every plan 10+ points MISSED; weighing riders beats refusing all and taking all MET; LEAVE, PLAIN and HARD each best at 20%+ of exit pauses MISSED; 526 s
targets NOT met
```

### Unseen deals 25-48

```
Mock P bench: 24 deals a cell from deal 25, 12 cells (map x commander).
bot         clean  RIVER GRID PLAZA   LOCKDOWN    DECOYOVERWATCH    SIEGE  clean/integrity/elites/health/operative
random         2%     5%   0%   1%         3%       4%       1%       0%    2/  9/ 16/ 40/ 33  value -14.27  caps 0.2 fused 3%  riders 0.8  moves 1.8  leaks 25%
greedy        76%    74%  83%  71%        76%      76%      78%      74%   76/  2/ 22/  0/  0  value   6.60  caps 2.2 fused 91%  riders 4.4  moves 10.0  leaks 0%
rarity        50%    50%  57%  44%        65%      54%      36%      46%   50/  9/ 40/  1/  0  value   1.03  caps 1.1 fused 61%  riders 2.8  moves 9.7  leaks 0%
deepen        58%    53%  70%  52%        61%      63%      51%      58%   58/  6/ 35/  0/  0  value   3.07  caps 2.8 fused 41%  riders 4.4  moves 9.8  leaks 0%
spread        45%    39%  54%  44%        50%      47%      39%      46%   45/  8/ 40/  7/  0  value  -1.48  caps 0.0 fused 37%  riders 1.1  moves 9.6  leaks 0%
Labyrinth     66%    67%  55%  76%        75%      53%      68%      68%   66/  6/ 27/  1/  0  value   3.35  caps 2.2 fused 89%  riders 3.1  moves 9.5  leaks 0%
Glacier       68%    68%  74%  64%        71%      71%      63%      69%   68/  6/ 25/  1/  0  value   4.61  caps 2.4 fused 92%  riders 3.7  moves 9.2  leaks 0%
Trapper       61%    57%  59%  67%        60%      64%      56%      65%   61/  5/ 33/  1/  0  value   3.45  caps 2.3 fused 94%  riders 3.6  moves 9.7  leaks 0%
Stasis        61%    52%  69%  61%        63%      67%      64%      50%   61/  5/ 34/  0/  0  value   2.95  caps 2.4 fused 88%  riders 3.7  moves 9.3  leaks 0%
Terror        82%    99%  81%  66%        81%      90%      81%      76%   82/  3/ 15/  0/  0  value   7.56  caps 2.6 fused 88%  riders 3.7  moves 9.4  leaks 0%
no picks       0%     0%   0%   0%         0%       0%       0%       0%    0/  0/ 36/ 64/  0  value -12.09  caps 0.0 fused 0%  riders 0.0  moves 7.7  leaks 0%
how waves end (human bots): inner half 31%, arrivals 8%, 12 ticks or less 11% (from wave 4 on 7%), mean 45.1 ticks, routed on a second street 55%
  RIVER  inner half 24%, arrivals 6%, 12 ticks or less 6% (from wave 4 on 4%), mean 57.6 ticks, routed on a second street 55%; loss by arrival, last 5 waves 1% 1% 6% 10% 24%; ticks by wave 22 22 21 23 23 29 36 67 95 153
  GRID   inner half 31%, arrivals 8%, 12 ticks or less 15% (from wave 4 on 11%), mean 31.9 ticks, routed on a second street 53%; loss by arrival, last 5 waves 3% 7% 8% 9% 15%; ticks by wave 22 19 18 18 22 30 45 57
  PLAZA  inner half 43%, arrivals 12%, 12 ticks or less 13% (from wave 4 on 7%), mean 36.5 ticks, routed on a second street 56%; loss by arrival, last 5 waves 0% 5% 7% 20% 23%; ticks by wave 23 23 19 23 31 45 58
archetypes: mean 68%; first capstone in 95% of raids, at 41% of the waves; first fusion in 90%, at 48%; a fusion by half way 62%; endings 68% / 5% / 27% / 1% / 0%; riders that came 3.57 a raid, routed 3.22
drawn streets that repeat from pause to pause 51% (between waves that march on the site 61%); BLOCK used in 99% of raids, BAIT in 87%; works a raid 6.1; relocations 9.4; dug in at the end 2.3 of 3; prize ranks from surplus 3.53 a raid; fusion triggers a raid that took it BLACKICE 254, COVERFIRE 181, DEADEND 13, LIVEWIRE 143, LOCKJAW 109, TURNCOAT 34
under its counter: Labyrinth 66% -> 40%, Glacier 68% -> 54%, Trapper 61% -> 55%, Stasis 61% -> 57%, Terror 82% -> 69%
no street work: greedy 65% (55%/71%/69%), deepen 46% (41%/55%/43%), Labyrinth 52% (54%/39%/63%), Glacier 56% (47%/61%/58%), Trapper 37% (31%/26%/53%), Stasis 49% (45%/50%/51%), Terror 61% (77%/50%/56%); mean 52% against 68% with it
no relocations, street work: greedy 51% (57%/50%/47%), deepen 35% (43%/40%/24%), Labyrinth 56% (64%/46%/58%), Glacier 44% (48%/46%/39%), Trapper 47% (49%/40%/52%), Stasis 38% (38%/40%/38%), Terror 51% (83%/32%/36%); mean 46%
no relocations, no street work: greedy 29% (33%/23%/30%), deepen 24% (34%/13%/25%), Labyrinth 41% (47%/30%/47%), Glacier 28% (41%/20%/25%), Trapper 28% (25%/16%/45%), Stasis 22% (28%/19%/20%), Terror 23% (38%/7%/25%); mean 28%
a random pick at every pause after the first capstone: greedy 69% (66%/74%/67%), deepen 64% (53%/71%/68%), Labyrinth 59% (56%/54%/67%), Glacier 56% (52%/61%/55%), Trapper 56% (48%/50%/71%), Stasis 60% (51%/65%/64%), Terror 75% (79%/79%/66%); mean 63% against 68%
without both installations of a class (points lost, Labyrinth / Glacier / Trapper / Stasis / Terror): SAPPER 7 / -3 / 0 / 1 / 5, GUNNER 21 / 21 / 21 / 20 / 26, HACKER 22 / 9 / 3 / 12 / 25, FIXER 5 / 7 / 3 / 1 / 8
riders refused / weighed / all taken (archetypes): clean 64% / 68% / 57%, value 3.63 / 4.38 / 1.99, riders 0.1 / 3.6 / 6.3
best of LEAVE / PLAIN / HARD at an exit pause (each replayed from the same pause): 15% / 38% / 47% of 3681; by waves to go 3: 15% / 33% / 52% of 1316, 2: 14% / 31% / 55% of 1242, 1: 14% / 53% / 32% of 1123; clean 15% / 38% / 47% of 3034; short 14% / 40% / 46% of 647; LEAVE while short is best at 2% of all exit pauses
the bots chose: hard 44%, leave clean 6%, leave short 0%, plain 50%; held waves lost 11%
targets: archetypes within 20 points MISSED; archetypes about 50-75% MISSED; archetypes level with or above deepen (within 5) MET; no archetype differs by more than 25 points between maps MISSED; LOCKDOWN at least 45% for every archetype MET; 55%+ of drawn streets repeat from pause to pause MISSED; BLOCK and BAIT each used in a third of raids MET; random under 10% MET; no picks under 10% MET; each archetype drops over 20 under its counter MISSED; street work worth 10+ points MET; no relocations but street work: under 50% clean MISSED; a late pick worth 8+ points over a random one MISSED; losing any class costs every plan 10+ points MISSED; weighing riders beats refusing all and taking all MET; LEAVE, PLAIN and HARD each best at 20%+ of exit pauses MISSED; 527 s
targets NOT met
```

## Round 17: a fight with a middle, a build from setup (loop round 5, 2026-12-19, CRITICS_P16)

1. **Two-stage fights** (`SHAKE`, `HIT_CAP`). A unit at half morale is shaken, runs to the next junction, goes to ground 6 ticks or until another
   joins it, then comes on. One hit takes at most half of a unit's full morale and spills the rest to the next unit on the street.
   AIM TALL now finishes shaken or held units (its own overkill rule is the general one), HOT TALL's panic jumps when its unit is shaken.
2. **Setup family** (`SETUP_FAMS` 4): one per class from the seed, step 1 installed. Fusions unlock at step 2 + step 1 at half strength (`FUSION.half`), full
   at step 2 + 2 without a second pick. A fusion partner of a family you own is as likely in the offers as that family.
3. **Riders** burn 1 as a bonus (`RIDER.burn`), come 1 at a time (2 on a capstone, was 2 / 3), with half their kind's morale.
4. **Exit.** LEAVE one tier milder (`LEAVE_STEP`, `LEAVE_HALF`), HARD routs burn 1.5. Arrivals as before.
5. **Cut:** the barricade, the kept offer, the guaranteed capstone, their levers, moves, checks and bots, and the bench reports on them, on signs off, outposts off,
   heat, shields, wrecks, levels, the gate and the fixed move.
6. **Curve.** Morale and speed climb in steps from wave 4; PLAIN is the map's own curve (was x2 on a flat one), HARD x2.1 (was x2.8). `BURN_BASE_CUT` .14 -> .20.
7. **First steps.** A held unit loses half of DISCIPLINED's resistance (`DISC_HELD`), HAYWIRE walks DISCIPLINED back at half length (`DISC_BACK`), DELAY takes morale from
   a unit its trap turns back, HAYWIRE, MARK, REWIRE and BLAST start stronger, SIGNAL starts weaker and grows more, the STOP families grow a little less.
8. **Offer facts** (`offerNote`): a locked class, the commander's rule, the counters and the morale of the next wave's units; a rider names its morale.
9. **Bots.** Every bot picks the setup family by its own draft value. `RISK` refit on held waves. Riders are weighed by their morale against the build.
   New controls: both GUNNERs on one street against two; riders refused / weighed / all taken.

Both tables below are on the final levers. An earlier full table on deals 1-24 led to three small changes (STOP morale per step down, SIGNAL and DELAY morale per step up);
nothing changed after the table on deals 25-48.

### Tuning deals 1-24

```
Mock P bench: 24 deals a cell from deal 1, 12 cells (map x commander).
bot         clean  RIVER GRID PLAZA   LOCKDOWN    DECOYOVERWATCH    SIEGE  clean/integrity/elites/health/operative
random         1%     2%   1%   0%         0%       3%       1%       0%    1/  7/ 12/ 41/ 39  value -15.27  caps 0.1 fused 1%  riders 0.7  moves 2.1  leaks 25%
greedy        65%    69%  55%  71%        56%      61%      74%      69%   65/  6/ 22/  7/  0  value  -1.63  caps 1.0 fused 76%  riders 3.1  moves 8.9  leaks 0%
rarity        55%    55%  53%  57%        56%      60%      50%      56%   55/  8/ 30/  7/  0  value  -2.55  caps 0.5 fused 45%  riders 2.0  moves 9.2  leaks 0%
deepen        75%    73%  70%  81%        72%      75%      72%      79%   75/  7/ 17/  1/  0  value  -0.11  caps 1.6 fused 24%  riders 2.9  moves 9.4  leaks 0%
spread        37%    54%  20%  36%        32%      35%      32%      49%   37/ 17/ 30/ 15/  1  value  -4.56  caps 0.0 fused 19%  riders 0.9  moves 9.0  leaks 0%
Labyrinth     53%    57%  44%  58%        64%      39%      43%      67%   53/ 13/ 22/ 11/  0  value  -2.78  caps 1.1 fused 76%  riders 2.2  moves 8.6  leaks 0%
Glacier       61%    83%  47%  52%        64%      74%      49%      57%   61/  9/ 22/  8/  0  value  -1.90  caps 1.2 fused 79%  riders 2.5  moves 8.7  leaks 0%
Trapper       58%    63%  51%  59%        46%      60%      61%      64%   58/  5/ 30/  8/  0  value  -2.57  caps 1.2 fused 81%  riders 2.5  moves 9.0  leaks 0%
Stasis        70%    66%  66%  78%        69%      75%      69%      65%   70/  5/ 23/  3/  0  value  -0.94  caps 1.4 fused 80%  riders 2.8  moves 9.4  leaks 0%
Terror        61%    84%  45%  55%        63%      58%      60%      65%   61/  8/ 24/  6/  0  value  -1.53  caps 1.3 fused 69%  riders 2.7  moves 8.8  leaks 0%
no picks       0%     0%   0%   0%         0%       0%       0%       0%    0/ 11/ 31/ 56/  2  value -11.55  caps 0.0 fused 0%  riders 0.0  moves 7.6  leaks 0%
how waves end (human bots): inner half 50%, arrivals 11%, 12 ticks or less 8% (from wave 4 on 4%), mean 31.0 ticks, routed on a second street 57%
  RIVER  inner half 47%, arrivals 7%, 12 ticks or less 4% (from wave 4 on 2%), mean 34.0 ticks, routed on a second street 59%; loss by arrival, last 5 waves 4% 9% 7% 9% 28%; ticks by wave 26 24 24 29 28 31 35 34 41 63
  GRID   inner half 54%, arrivals 15%, 12 ticks or less 11% (from wave 4 on 5%), mean 27.7 ticks, routed on a second street 55%; loss by arrival, last 5 waves 11% 22% 10% 17% 19%; ticks by wave 27 18 18 25 29 27 29 42
  PLAZA  inner half 54%, arrivals 13%, 12 ticks or less 9% (from wave 4 on 6%), mean 28.2 ticks, routed on a second street 54%; loss by arrival, last 5 waves 0% 12% 10% 19% 23%; ticks by wave 26 23 20 27 27 31 42
archetypes: mean 61%; first capstone in 84% of raids, at 38% of the waves; first fusion in 77%, at 47%; a fusion by half way 56%; endings 61% / 8% / 24% / 7% / 0%; riders that came 2.50 a raid, routed 2.02
under its counter: Labyrinth 53% -> 5%, Glacier 61% -> 23%, Trapper 58% -> 30%, Stasis 70% -> 23%, Terror 61% -> 24%
static boards (never relocating), RIVER / GRID / PLAZA: greedy 15% (20% / 5% / 21%), deepen 20% (17% / 14% / 31%), Labyrinth 23% (30% / 17% / 23%), Glacier 23% (36% / 14% / 19%), Trapper 30% (36% / 26% / 28%), Stasis 33% (41% / 23% / 36%), Terror 24% (34% / 11% / 25%), fixed 19% (15% / 17% / 26%)
both GUNNERs on one street -> on two: greedy 33% -> 42%, deepen 36% -> 50%, Labyrinth 35% -> 39%, Glacier 36% -> 44%, Trapper 45% -> 43%, Stasis 41% -> 51%, Terror 43% -> 51%; mean 39% -> 46%
riders refused / weighed / all taken (archetypes): clean 56% / 61% / 59%, value -1.88 / -1.95 / -2.55, riders 0.0 / 2.5 / 3.7
best of LEAVE / PLAIN / HARD at an exit pause (each replayed from the same pause): 20% / 42% / 38% of 2838; by waves to go 3: 17% / 49% / 34% of 1088, 2: 19% / 44% / 37% of 962, 1: 26% / 30% / 44% of 788; clean 22% / 37% / 41% of 1988; short 16% / 53% / 31% of 850; LEAVE while short is best at 5% of all exit pauses
the bots chose: hard 9%, leave clean 26%, leave short 2%, plain 63%; held waves lost 12%
targets: 40%+ of waves from wave 4 on reach the inner half without an arrival MET; under 15% of waves last 12 ticks or less MET; archetypes within 20 points MET; archetypes about 50-75% MET; archetypes within 8 points of the best-offer drafter (greedy) MISSED; every archetype 5+ over spread MET; LOCKDOWN at least 45% for every archetype MET; a fusion live by 50% of the raid in half of archetype raids MET; INTEGRITY LOSS at 15%+ of archetype endings MISSED; random under 10% MET; no picks under 10% MET; each archetype drops over 20 under its counter MET; no static board over 50% clean on any map MET; one-street boards 15+ points worse than spread ones MISSED; weighing riders beats refusing all and taking all MISSED; LEAVE, PLAIN and HARD each best at 20%+ of exit pauses MET; LEAVE while short right at 10%+ of exit pauses MISSED; 265 s
targets NOT met
```

### Unseen deals 25-48

```
Mock P bench: 24 deals a cell from deal 25, 12 cells (map x commander).
bot         clean  RIVER GRID PLAZA   LOCKDOWN    DECOYOVERWATCH    SIEGE  clean/integrity/elites/health/operative
random         1%     0%   0%   3%         1%       0%       1%       1%    1/  7/  8/ 43/ 41  value -15.77  caps 0.1 fused 2%  riders 0.6  moves 1.7  leaks 28%
greedy        62%    68%  48%  71%        61%      57%      65%      65%   62/  9/ 24/  5/  0  value  -1.77  caps 1.0 fused 76%  riders 3.1  moves 9.2  leaks 0%
rarity        53%    53%  47%  60%        47%      56%      61%      50%   53/ 10/ 29/  8/  0  value  -2.69  caps 0.5 fused 44%  riders 2.0  moves 9.3  leaks 0%
deepen        68%    69%  58%  76%        74%      64%      68%      65%   68/  8/ 22/  2/  0  value  -1.06  caps 1.5 fused 24%  riders 2.9  moves 9.4  leaks 0%
spread        41%    55%  22%  45%        46%      43%      33%      40%   41/ 13/ 31/ 15/  0  value  -4.34  caps 0.0 fused 24%  riders 0.9  moves 9.2  leaks 0%
Labyrinth     56%    65%  41%  63%        63%      51%      42%      68%   56/ 14/ 24/  6/  0  value  -2.36  caps 1.1 fused 78%  riders 2.1  moves 8.6  leaks 0%
Glacier       56%    70%  43%  54%        60%      63%      49%      51%   56/ 10/ 26/  8/  0  value  -2.51  caps 1.2 fused 80%  riders 2.5  moves 8.6  leaks 0%
Trapper       56%    68%  41%  60%        40%      64%      64%      57%   56/  7/ 28/  9/  0  value  -2.37  caps 1.2 fused 80%  riders 2.4  moves 8.9  leaks 0%
Stasis        68%    73%  61%  70%        58%      74%      67%      74%   68/  8/ 20/  3/  0  value  -0.78  caps 1.4 fused 77%  riders 2.7  moves 9.5  leaks 0%
Terror        63%    85%  39%  64%        61%      61%      67%      61%   63/  9/ 24/  5/  0  value  -1.24  caps 1.3 fused 75%  riders 2.9  moves 9.0  leaks 0%
no picks       0%     0%   0%   0%         0%       0%       0%       0%    0/ 10/ 24/ 64/  2  value -11.81  caps 0.0 fused 0%  riders 0.0  moves 7.8  leaks 0%
how waves end (human bots): inner half 47%, arrivals 11%, 12 ticks or less 9% (from wave 4 on 4%), mean 30.3 ticks, routed on a second street 55%
  RIVER  inner half 45%, arrivals 8%, 12 ticks or less 5% (from wave 4 on 3%), mean 33.5 ticks, routed on a second street 59%; loss by arrival, last 5 waves 7% 7% 9% 8% 25%; ticks by wave 25 24 24 27 26 32 35 36 40 64
  GRID   inner half 45%, arrivals 17%, 12 ticks or less 10% (from wave 4 on 6%), mean 26.4 ticks, routed on a second street 53%; loss by arrival, last 5 waves 5% 30% 17% 9% 24%; ticks by wave 24 19 20 23 26 28 30 37
  PLAZA  inner half 54%, arrivals 12%, 12 ticks or less 12% (from wave 4 on 6%), mean 28.0 ticks, routed on a second street 52%; loss by arrival, last 5 waves 0% 7% 13% 20% 25%; ticks by wave 25 21 19 26 26 31 45
archetypes: mean 60%; first capstone in 83% of raids, at 38% of the waves; first fusion in 78%, at 46%; a fusion by half way 59%; endings 60% / 10% / 24% / 6% / 0%; riders that came 2.48 a raid, routed 2.05
under its counter: Labyrinth 56% -> 7%, Glacier 56% -> 19%, Trapper 56% -> 33%, Stasis 68% -> 22%, Terror 63% -> 26%
static boards (never relocating), RIVER / GRID / PLAZA: greedy 12% (15% / 5% / 16%), deepen 16% (16% / 3% / 28%), Labyrinth 24% (33% / 14% / 24%), Glacier 15% (19% / 6% / 20%), Trapper 24% (29% / 11% / 32%), Stasis 30% (36% / 22% / 31%), Terror 18% (25% / 6% / 23%), fixed 23% (11% / 18% / 39%)
both GUNNERs on one street -> on two: greedy 31% -> 41%, deepen 34% -> 45%, Labyrinth 41% -> 48%, Glacier 39% -> 43%, Trapper 39% -> 40%, Stasis 42% -> 49%, Terror 44% -> 49%; mean 39% -> 45%
riders refused / weighed / all taken (archetypes): clean 56% / 60% / 57%, value -1.95 / -1.85 / -2.53, riders 0.0 / 2.5 / 3.7
best of LEAVE / PLAIN / HARD at an exit pause (each replayed from the same pause): 20% / 42% / 39% of 2853; by waves to go 3: 17% / 48% / 35% of 1106, 2: 18% / 45% / 37% of 946, 1: 25% / 30% / 45% of 801; clean 20% / 39% / 41% of 1983; short 19% / 49% / 32% of 870; LEAVE while short is best at 6% of all exit pauses
the bots chose: hard 9%, leave clean 25%, leave short 3%, plain 63%; held waves lost 13%
targets: 40%+ of waves from wave 4 on reach the inner half without an arrival MET; under 15% of waves last 12 ticks or less MET; archetypes within 20 points MET; archetypes about 50-75% MET; archetypes within 8 points of the best-offer drafter (greedy) MET; every archetype 5+ over spread MET; LOCKDOWN at least 45% for every archetype MISSED; a fusion live by 50% of the raid in half of archetype raids MET; INTEGRITY LOSS at 15%+ of archetype endings MISSED; random under 10% MET; no picks under 10% MET; each archetype drops over 20 under its counter MET; no static board over 50% clean on any map MET; one-street boards 15+ points worse than spread ones MISSED; weighing riders beats refusing all and taking all MET; LEAVE, PLAIN and HARD each best at 20%+ of exit pauses MISSED; LEAVE while short right at 10%+ of exit pauses MISSED; 267 s
targets NOT met
```

## Round 16: choose the wave, fusions, the barricade (loop round 4, 2026-12-18, CRITICS_P15)

1. **The wave you hold.** HOLD offers two real waves (`CHOICE`): PLAIN (one entry, morale x2) and HARD (two other entries, more counters,
   a hunter, morale x2.8), the same number of units, from the seed, the map and the commander only. `PRIZES` are now [PLAIN, HARD]: INTEL or BIG
   SALVAGE, SALVAGE or CARD PICK, REPAIR or RARE CARD.
2. **Fusions** (`FUSION`) replace the automatic combos: DEAD END (DELAY + SIGNAL), BLACK ICE (VIRUS + CHILL), LIVE WIRE (BLAST + REWIRE), LOCKJAW
   (FOLLOW-UP + JAM), TURNCOAT (AIM + HAYWIRE), COVER FIRE (HOT + MARK). Both families at step 2, a slot of its own at the next pause, up to 2.
   KILL BOX, CHAIN PIN, GHOST TRAP, REGROW and FIREWALL are gone.
3. **The barricade** (`BARRICADE` len 80, 1 relocation at a pause). Route lengths now and after for it and for wreck moves.
4. **The final push** comes in two beats (`PUSH`), the second by the approach with the fewest routs; its morale a unit is never under the wave before it.
5. **TALL** capstones (`CAP2`): flat hits 10-14, a verb each (wall, jumping panic, overkill spill, whole rank turned back, self-arming trap,
   carried dose, followers on a sign, hopping jam, dragging, freeze on first step, street shaken by a rout, act again on a rout).
   WIDE: AIM +1 shot (was 2), DELAY +6 traps (2), SIGNAL +8 signs (6), MARK +2 streets (1).
6. **Outposts** pay a rarity step each from the pause after wave 3, wave 1 takes none, units that stop at a fallen one stay in the total.
7. **Leaks.** The burn is counted in units, a pick can meet the bar, a kept family is not dealt twice, riders only come in waves every raid plays or the
   next one, GRID has three approaches (no street on more than 4 of 9 routes).
8. **Balance.** Base cut 10% -> 14%, `OWN_TILT` 1.5 -> 4.5, doctrines halved again, late `LAYOUTS` morale redrawn (RIVER 1.2 / 1.9 / 3.1 / 5.2, GRID 0.6 / 0.75 /
   1.1 / 1.7, PLAZA 0.6 / 0.9 / 1.3 / 2.2, times the PLAIN or HARD factor), DELAY, SIGNAL, BLAST and HAYWIRE a little stronger per step.
9. **Bots.** They choose between LEAVE, PLAIN and HARD (`choiceValues`), take every fusion, place the barricade first (the street that bunches the map's
   routes most) and move it only for a clear gain in cover, keep only a rare offer, push a fusion pair to step 2. `RISK` refit on deals 1-8. New in
   the bench: the three-way paired replay, PLAIN / HARD policies, fusion, barricade, outpost, pick-ending and final-push reports.

### Tuning deals 1-24 (288 raids per bot)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % |
|---|---|---|---|---|---|---|
| random | 0% (0/288) | - | - | 0% / 0% / 0% | 7.15 | 0/0/14/49/37 |
| greedy | 73% (210/288) | - | - | 72% / 67% / 80% | 1.15 | 73/1/22/4/0 |
| rarity | 57% (163/288) | - | - | 53% / 59% / 57% | 2.10 | 57/1/28/13/2 |
| deepen | 67% (193/288) | - | - | 68% / 70% / 64% | 1.39 | 67/2/24/7/0 |
| spread | 47% (134/288) | - | - | 44% / 39% / 57% | 2.47 | 47/8/23/21/1 |
| Labyrinth | 64% (183/288) | 7% (NAV) | 57 | 70% / 58% / 63% | 1.65 | 64/4/23/10/0 |
| Glacier | 66% (191/288) | 12% (SPRIN) | 54 | 88% / 58% / 53% | 1.73 | 66/0/19/13/1 |
| Trapper | 67% (193/288) | 43% (SWEEP) | 24 | 82% / 54% / 65% | 1.60 | 67/1/20/11/0 |
| Stasis | 62% (178/288) | 15% (HARDE) | 47 | 61% / 58% / 66% | 1.86 | 62/0/24/14/0 |
| Terror | 59% (170/288) | 4% (DISCI) | 55 | 60% / 58% / 58% | 1.92 | 59/4/22/14/0 |
| no picks | 0% (1/288) | - | - | 0% / 0% / 1% | 5.73 | 0/6/24/59/11 |
| signs off | 69% (198/288) | - | - | 68% / 59% / 79% | 1.39 | 69/1/24/6/0 |
| outposts off | 75% (215/288) | - | - | 74% / 70% / 80% | 1.13 | 75/1/19/4/1 |

```
build x commander clean rate (favored mixes: LOCKDOWN HARDENED+DISCIPLINED, DECOY NAV+FORENSICS, OVERWATCH SPRINTER+NAV, SIEGE SWEEPER+SPRINTER):
  build         LOCKDOWN      DECOY  OVERWATCH      SIEGE   counter
  greedy             64%        78%        69%        81%
  Labyrinth          69%        56%        57%        72%   NAV
  Glacier            61%        69%        60%        75%   SPRINTER
  Trapper            57%        75%        61%        75%   SWEEPER
  Stasis             60%        63%        53%        72%   HARDENED
  Terror             60%        63%        54%        60%   DISCIPLINED
loss by arrival per wave (share of the raids that played it):
                               5th last       4th last       3rd last       2nd last     final push
  archetypes, hold all     1% (17/1440)   5% (78/1423) 15% (200/1344) 16% (188/1144)  22% (209/956)
  archetypes, judge        1% (17/1440)   5% (78/1423) 15% (197/1340) 16% (171/1065)   11% (59/524)
  greedy, hold all           0% (0/288)    5% (13/288)    5% (14/275)   13% (35/261)   17% (38/226)
    RIVER, hold all          1% (5/480)    7% (32/475)   12% (53/442)   11% (44/389)   14% (50/345)
    GRID, hold all          3% (12/480)    9% (43/468)   16% (70/425)   17% (59/355)   25% (74/296)
    PLAZA, hold all          0% (0/480)     1% (3/480)   16% (77/477)   21% (85/400)   27% (85/315)
  archetypes, all PLAIN    1% (17/1440)   5% (78/1423) 14% (185/1344) 16% (180/1159)  22% (212/979)
  archetypes, all HARD     1% (17/1440)   5% (78/1423) 37% (498/1344)  38% (323/846)  40% (207/523)
best choice, LEAVE / PLAIN / HARD (paired replay from the same open pause, archetypes): 17% / 36% / 47% of 3444; by waves to go 3: 18% / 43% / 39% of 1344, 2: 16% / 39% / 46% of 1144, 1: 18% / 22% / 60% of 956; when LEAVE was clean 16% / 26% / 58% of 1460, not clean 18% / 43% / 39% of 1984
the judge took LEAVE / PLAIN / HARD: 13% / 65% / 22%
fixed exit policies, mean value a raid (-1 a point of integrity; tier CLEAN -0, INTEGRITY -3, ELITES -5, HEALTH -7, OPERATIVE -12; prizes PLAIN / HARD by waves to go REPAIR +3 / RARE CARD +5, SALVAGE +1.5 / CARD PICK +3, INTEL +1 / BIG SALVAGE +2):
  build                   leave first            always PLAIN             always HARD       hold, better look                   judge
  greedy          -8.25 (1%, 0% lost)    0.92 (69%, 10% lost)   -4.91 (28%, 32% lost)    0.93 (65%, 11% lost)    0.86 (73%, 10% lost)
  Labyrinth       -7.99 (0%, 0% lost)   -2.27 (48%, 18% lost)   -6.14 (20%, 38% lost)   -1.16 (50%, 17% lost)   -0.48 (64%, 13% lost)
  Glacier         -7.69 (3%, 0% lost)   -1.82 (53%, 17% lost)   -6.88 (19%, 39% lost)   -1.53 (51%, 18% lost)   -0.71 (66%, 14% lost)
  Trapper         -7.94 (2%, 0% lost)   -0.41 (63%, 13% lost)   -2.52 (42%, 25% lost)    0.07 (61%, 13% lost)    0.18 (67%, 12% lost)
  Stasis          -7.81 (2%, 0% lost)   -1.25 (56%, 17% lost)   -7.79 (14%, 45% lost)   -2.18 (48%, 21% lost)   -1.30 (62%, 18% lost)
  Terror          -7.70 (6%, 0% lost)   -2.60 (47%, 19% lost)   -7.47 (15%, 44% lost)   -1.78 (50%, 18% lost)   -1.52 (59%, 16% lost)
  archetypes      -7.83 (3%, 0% lost)   -1.67 (53%, 17% lost)   -6.16 (22%, 38% lost)   -1.31 (52%, 17% lost)   -0.77 (64%, 15% lost)
riders weighed (taken) -> ignored: greedy 73% (1.1) -> 56%, Labyrinth 64% (2.7) -> 57%, Glacier 66% (2.9) -> 63%, Trapper 67% (3.7) -> 63%, Stasis 62% (2.6) -> 60%, Terror 59% (1.8) -> 43%; archetype mean worth 6.3 points, value 0.86; greedy 17.0 points, value 2.58
wrecks used (wrecks, blocked, cleared a raid) -> left alone: greedy 73% (5.4, 0.2, 1.2) -> 72%, Labyrinth 64% (5.2, 0.2, 1.2) -> 55%, Glacier 66% (5.3, 0.2, 1.1) -> 59%, Trapper 67% (5.5, 0.2, 1.5) -> 55%, Stasis 62% (5.5, 0.1, 1.1) -> 60%, Terror 59% (4.9, 0.2, 0.9) -> 54%; archetype mean worth 7.1 points, value 1.04; greedy 1.0 points, value 0.22
an offer kept (kept, then taken a raid) -> never: greedy 73% (5.3, 0.7) -> 76%, Labyrinth 64% (5.4, 0.8) -> 65%, Glacier 66% (5.5, 0.6) -> 66%, Trapper 67% (5.6, 0.7) -> 67%, Stasis 62% (5.5, 0.8) -> 63%, Terror 59% (5.4, 0.6) -> 63%; archetype mean worth -1.3 points, value -0.20; greedy -3.5 points, value -0.45
fusions (raids with one, with their own pair's, with two) -> none offered: greedy 73% (37%, 0%, 0%) -> 72%, Labyrinth 64% (52%, 52%, 0%) -> 55%, Glacier 66% (50%, 50%, 0%) -> 55%, Trapper 67% (56%, 56%, 0%) -> 58%, Stasis 62% (59%, 59%, 0%) -> 49%, Terror 59% (43%, 43%, 0%) -> 57%; archetype mean worth 8.7 points, value 1.04; greedy 0.7 points, value -0.24
  fusion reach, archetypes 52%; on the same raids that took one: clean 80% with, 60% without (20.2 points, 751 raids); taken after 66% of the waves
  DEAD END 151, BLACK ICE 143, LIVE WIRE 161, LOCKJAW 170, TURNCOAT 123, COVER FIRE 3 raids
barricade (moved 0.19 times a raid): greedy 73% -> without it 72% (1.0 points); outposts defended: 73% -> left to fall 43% (29.9 points; taken 1.23 -> 1.86, offers raised 9.7 -> 5.8)
the pick changes the ending at 59% of 1009 late pauses
final push in clean raids that played it (1212): 34.4 ticks, the wave before 23.5; swept in under 20 ticks 17%; morale a unit, the wave before -> the final push: RIVER 15.8 -> 26.8 / 30.3 -> 49.8, GRID 5.5 -> 9.0 / 10.9 -> 16.2, PLAZA 6.5 -> 11.8 / 12.8 -> 22.2 (PLAIN / HARD)
SHIELD under LOCKDOWN (used per raid; clean with it -> never used): greedy 3.00 64% -> 42%, Labyrinth 3.39 69% -> 56%, Glacier 3.18 61% -> 38%, Trapper 3.21 57% -> 43%, Stasis 2.78 60% -> 32%, Terror 2.78 60% -> 32%
AIM-first 77% clean, value 1.89 (held bonus on 35% of its AIM shots with an upgraded holder); plans without AIM: first-CHILL 74% (1.20), first-SIGNAL 73% (1.50), first-FOLLOW-UP 72% (1.05), first-HOT 69% (0.41), first-VIRUS 68% (0.47), first-JAM 67% (0.19), Glacier-noAim 66% (-0.73), Trapper-noAim 66% (0.05), first-BLAST 65% (0.01), Labyrinth-noAim 63% (-0.48), noAim 63% (-0.22), Stasis-noAim 62% (-1.31), first-DELAY 54% (-2.09), first-HAYWIRE 47% (-2.48), first-MARK 47% (-2.99), first-REWIRE 47% (-2.88), Terror-noAim 45% (-3.47); AIM-first leads the best by 3.1
capstone swap, the plan that leads with the family (paired raids that took its capstone): the ending's worth changes; mean value WIDE / TALL; clean WIDE / TALL; better WIDE / TALL:
  FOLLOW-UP   29% of 255      0.37 /   1.39    69% /  73%    11% /  18%
  HOT         45% of 248      1.08 /  -0.26    72% /  64%    30% /  15%
  AIM         41% of 239      2.57 /   1.18    79% /  73%    30% /  11%
  DELAY       31% of 244     -2.58 /  -2.10    50% /  53%    12% /  19%
  BLAST       25% of 235      0.18 /   0.79    64% /  68%     8% /  17%
  VIRUS       46% of 244      1.11 /   1.08    71% /  70%    23% /  23%
  SIGNAL      45% of 247      1.65 /   1.97    72% /  75%    21% /  24%
  JAM         48% of 248      0.90 /   0.10    70% /  66%    29% /  19%
  HAYWIRE     34% of 250     -1.94 /  -3.57    50% /  41%    27% /   7%
  CHILL       42% of 248      1.95 /   1.19    77% /  74%    26% /  16%
  MARK        40% of 240     -2.19 /  -2.74    50% /  46%    23% /  18%
  REWIRE      36% of 257     -1.57 /  -2.63    53% /  47%    24% /  12%
deepen vs the best named build: LOCKDOWN 68% vs Labyrinth 69%, DECOY 65% vs Trapper 75%, OVERWATCH 57% vs Trapper 61%, SIEGE 78% vs Glacier 75%
archetype mean 64%, spread 8 points; 1500 s
targets: waves 2-3 take an outpost from a no-picks board in 40%+ of raids MET; archetypes within 20 points MET; each archetype drops more than 20 vs its counter MET; every archetype beats spread by 5+ MET; every archetype within 12 points of deepen MET; random under 10% MET; no-picks greedy under 10% MET; loss by arrival rises over the last four waves MET; LEAVE, the PLAIN wave and the HARD wave are each the best choice at 20%+ of open pauses MISSED; the judge beats every always-hold policy clearly (0.5+ mean value) and leaving at the first chance MET; a fusion in 50%+ of archetype raids MET; fusions are worth 8+ points to the archetypes MET; the barricade is worth 5+ points to greedy MISSED; defending the outposts is worth 8+ points to greedy MET; the pick changes the ending at 45%+ of late pauses MET; under a quarter of clean raids sweep the final push in under 20 ticks MET; the final push lasts at least as long as the wave before it MET; keeping an offer is worth something MISSED; AIM-first beats the best plan without AIM by under 8 points MET; WIDE and TALL within 8 points of each other for every family MISSED; every archetype about 50-75% clean MET; every archetype at least 45% under LOCKDOWN MET
```

### Unseen deals 25-48 (288 raids per bot; nothing was tuned on them)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % |
|---|---|---|---|---|---|---|
| random | 0% (0/288) | - | - | 0% / 0% / 0% | 7.17 | 0/1/14/50/35 |
| greedy | 73% (209/288) | - | - | 75% / 74% / 69% | 1.28 | 73/1/18/7/1 |
| rarity | 52% (151/288) | - | - | 56% / 49% / 52% | 2.32 | 52/1/28/16/1 |
| deepen | 61% (177/288) | - | - | 66% / 56% / 63% | 1.64 | 61/1/29/8/0 |
| spread | 41% (119/288) | - | - | 47% / 30% / 47% | 2.55 | 41/10/28/19/1 |
| Labyrinth | 64% (185/288) | 9% (NAV) | 56 | 71% / 55% / 67% | 1.62 | 64/2/25/9/0 |
| Glacier | 62% (179/288) | 10% (SPRIN) | 52 | 92% / 54% / 41% | 2.02 | 62/1/19/17/1 |
| Trapper | 65% (188/288) | 33% (SWEEP) | 33 | 78% / 50% / 68% | 1.67 | 65/1/23/10/1 |
| Stasis | 65% (187/288) | 16% (HARDE) | 49 | 67% / 68% / 60% | 1.60 | 65/0/25/9/1 |
| Terror | 56% (162/288) | 4% (DISCI) | 52 | 59% / 54% / 55% | 2.05 | 56/2/29/13/0 |
| no picks | 0% (1/288) | - | - | 0% / 0% / 1% | 5.73 | 0/5/24/60/11 |
| signs off | 66% (191/288) | - | - | 64% / 69% / 67% | 1.56 | 66/1/22/9/1 |
| outposts off | 68% (195/288) | - | - | 80% / 51% / 72% | 1.63 | 68/1/18/11/2 |

```
build x commander clean rate (favored mixes: LOCKDOWN HARDENED+DISCIPLINED, DECOY NAV+FORENSICS, OVERWATCH SPRINTER+NAV, SIEGE SWEEPER+SPRINTER):
  build         LOCKDOWN      DECOY  OVERWATCH      SIEGE   counter
  greedy             68%        72%        68%        82%
  Labyrinth          71%        57%        58%        71%   NAV
  Glacier            60%        72%        58%        58%   SPRINTER
  Trapper            60%        67%        78%        57%   SWEEPER
  Stasis             58%        68%        68%        65%   HARDENED
  Terror             58%        53%        51%        63%   DISCIPLINED
loss by arrival per wave (share of the raids that played it):
                               5th last       4th last       3rd last       2nd last     final push
  archetypes, hold all      0% (5/1440)  7% (100/1435) 14% (183/1334) 16% (189/1151)  24% (227/962)
  archetypes, judge         0% (5/1440)  7% (100/1435) 14% (183/1334) 16% (177/1092)   13% (74/549)
  greedy, hold all           0% (0/288)     3% (9/288)    8% (21/279)   16% (40/258)   15% (33/218)
    RIVER, hold all          1% (4/480)    5% (25/476)    9% (41/450)   10% (41/409)   15% (56/368)
    GRID, hold all           0% (1/480)   15% (73/479)   19% (77/406)   10% (34/329)   28% (82/295)
    PLAZA, hold all          0% (0/480)     0% (2/480)   14% (65/478)  28% (114/413)   30% (89/299)
  archetypes, all PLAIN     0% (5/1440)  7% (100/1435) 14% (186/1334) 15% (174/1148)  22% (213/974)
  archetypes, all HARD      0% (5/1440)  7% (100/1435) 34% (448/1334)  39% (346/886)  39% (213/540)
best choice, LEAVE / PLAIN / HARD (paired replay from the same open pause, archetypes): 18% / 35% / 47% of 3447; by waves to go 3: 18% / 40% / 41% of 1334, 2: 16% / 39% / 45% of 1151, 1: 19% / 23% / 58% of 962; when LEAVE was clean 17% / 27% / 56% of 1439, not clean 19% / 41% / 40% of 2008
the judge took LEAVE / PLAIN / HARD: 13% / 66% / 21%
fixed exit policies, mean value a raid (-1 a point of integrity; tier CLEAN -0, INTEGRITY -3, ELITES -5, HEALTH -7, OPERATIVE -12; prizes PLAIN / HARD by waves to go REPAIR +3 / RARE CARD +5, SALVAGE +1.5 / CARD PICK +3, INTEL +1 / BIG SALVAGE +2):
  build                   leave first            always PLAIN             always HARD       hold, better look                   judge
  greedy          -8.23 (1%, 0% lost)    0.17 (65%, 12% lost)   -6.05 (23%, 36% lost)    0.59 (64%, 12% lost)    0.59 (73%, 11% lost)
  Labyrinth       -7.94 (1%, 0% lost)   -2.58 (46%, 19% lost)   -6.97 (16%, 41% lost)   -1.62 (47%, 18% lost)   -0.43 (64%, 13% lost)
  Glacier         -7.83 (1%, 0% lost)   -1.75 (55%, 16% lost)   -6.29 (23%, 37% lost)   -1.77 (51%, 18% lost)   -1.13 (62%, 16% lost)
  Trapper         -8.19 (1%, 0% lost)   -0.82 (60%, 12% lost)   -2.53 (41%, 24% lost)   -0.24 (60%, 12% lost)   -0.47 (65%, 11% lost)
  Stasis          -7.76 (1%, 0% lost)   -0.83 (58%, 15% lost)   -7.38 (14%, 42% lost)   -1.04 (53%, 18% lost)   -0.34 (65%, 15% lost)
  Terror          -7.76 (3%, 0% lost)   -2.95 (45%, 20% lost)   -6.66 (19%, 40% lost)   -2.69 (44%, 21% lost)   -1.92 (56%, 18% lost)
  archetypes      -7.90 (2%, 0% lost)   -1.79 (53%, 17% lost)   -5.96 (23%, 36% lost)   -1.47 (51%, 17% lost)   -0.86 (63%, 15% lost)
riders weighed (taken) -> ignored: greedy 73% (0.9) -> 55%, Labyrinth 64% (2.6) -> 58%, Glacier 62% (2.9) -> 63%, Trapper 65% (3.5) -> 61%, Stasis 65% (2.6) -> 59%, Terror 56% (1.9) -> 43%; archetype mean worth 5.6 points, value 0.73; greedy 17.4 points, value 2.29
wrecks used (wrecks, blocked, cleared a raid) -> left alone: greedy 73% (5.4, 0.2, 1.3) -> 66%, Labyrinth 64% (5.3, 0.2, 1.2) -> 57%, Glacier 62% (5.2, 0.2, 1.2) -> 59%, Trapper 65% (5.4, 0.2, 1.3) -> 58%, Stasis 65% (5.7, 0.1, 1.1) -> 63%, Terror 56% (5.1, 0.1, 1.0) -> 55%; archetype mean worth 4.4 points, value 0.67; greedy 6.3 points, value 0.88
an offer kept (kept, then taken a raid) -> never: greedy 73% (5.3, 0.8) -> 77%, Labyrinth 64% (5.4, 0.8) -> 62%, Glacier 62% (5.5, 0.7) -> 63%, Trapper 65% (5.4, 0.7) -> 66%, Stasis 65% (5.6, 0.9) -> 68%, Terror 56% (5.4, 0.7) -> 57%; archetype mean worth -0.5 points, value 0.04; greedy -4.9 points, value -0.62
fusions (raids with one, with their own pair's, with two) -> none offered: greedy 73% (41%, 0%, 0%) -> 70%, Labyrinth 64% (50%, 50%, 0%) -> 53%, Glacier 62% (54%, 54%, 0%) -> 53%, Trapper 65% (57%, 57%, 0%) -> 59%, Stasis 65% (57%, 57%, 0%) -> 51%, Terror 56% (42%, 41%, 0%) -> 55%; archetype mean worth 8.3 points, value 0.94; greedy 2.1 points, value 0.02
  fusion reach, archetypes 52%; on the same raids that took one: clean 80% with, 62% without (18.9 points, 746 raids); taken after 65% of the waves
  DEAD END 144, BLACK ICE 155, LIVE WIRE 164, LOCKJAW 163, TURNCOAT 119, COVER FIRE 1 raids
barricade (moved 0.27 times a raid): greedy 73% -> without it 68% (4.5 points); outposts defended: 73% -> left to fall 39% (33.7 points; taken 1.22 -> 1.88, offers raised 9.7 -> 5.7)
the pick changes the ending at 57% of 1056 late pauses
final push in clean raids that played it (1210): 35.6 ticks, the wave before 23.3; swept in under 20 ticks 14%; morale a unit, the wave before -> the final push: RIVER 15.8 -> 26.8 / 30.3 -> 49.8, GRID 5.5 -> 9.0 / 10.9 -> 16.2, PLAZA 6.5 -> 11.8 / 12.8 -> 22.2 (PLAIN / HARD)
SHIELD under LOCKDOWN (used per raid; clean with it -> never used): greedy 3.06 68% -> 54%, Labyrinth 3.24 71% -> 49%, Glacier 3.49 60% -> 33%, Trapper 3.00 60% -> 51%, Stasis 2.71 58% -> 29%, Terror 2.64 58% -> 33%
AIM-first 75% clean, value 1.46 (held bonus on 39% of its AIM shots with an upgraded holder); plans without AIM: first-CHILL 78% (2.00), first-SIGNAL 73% (1.59), first-FOLLOW-UP 72% (1.21), first-HOT 71% (0.85), first-BLAST 70% (0.62), first-JAM 66% (-0.02), first-VIRUS 66% (0.05), Trapper-noAim 65% (-0.51), Labyrinth-noAim 64% (-0.53), Stasis-noAim 63% (-0.55), Glacier-noAim 62% (-1.12), noAim 59% (-0.96), Terror-noAim 51% (-2.72), first-DELAY 51% (-2.82), first-REWIRE 49% (-2.75), first-MARK 48% (-2.71), first-HAYWIRE 46% (-2.99); AIM-first leads the best by -3.1
capstone swap, the plan that leads with the family (paired raids that took its capstone): the ending's worth changes; mean value WIDE / TALL; clean WIDE / TALL; better WIDE / TALL:
  FOLLOW-UP   25% of 255      0.70 /   1.86    68% /  75%     7% /  18%
  HOT         46% of 254      1.10 /  -0.27    72% /  64%    32% /  15%
  AIM         33% of 248      1.92 /   1.23    77% /  73%    21% /  13%
  DELAY       33% of 245     -2.73 /  -2.48    50% /  51%    16% /  18%
  BLAST       25% of 242      0.69 /   1.57    69% /  74%     7% /  17%
  VIRUS       52% of 244      0.67 /   1.43    68% /  73%    24% /  28%
  SIGNAL      40% of 241      2.20 /   2.43    75% /  76%    19% /  21%
  JAM         50% of 250      0.43 /  -1.33    69% /  58%    34% /  16%
  HAYWIRE     36% of 245     -2.31 /  -3.82    49% /  40%    26% /  10%
  CHILL       42% of 250      2.92 /   1.99    83% /  78%    25% /  18%
  MARK        38% of 253     -2.49 /  -2.53    49% /  48%    19% /  19%
  REWIRE      39% of 242     -2.20 /  -2.42    51% /  50%    21% /  18%
deepen vs the best named build: LOCKDOWN 49% vs Labyrinth 71%, DECOY 72% vs Glacier 72%, OVERWATCH 54% vs Trapper 78%, SIEGE 71% vs Labyrinth 71%
archetype mean 63%, spread 9 points; 1506 s
targets: waves 2-3 take an outpost from a no-picks board in 40%+ of raids MET; archetypes within 20 points MET; each archetype drops more than 20 vs its counter MET; every archetype beats spread by 5+ MET; every archetype within 12 points of deepen MET; random under 10% MET; no-picks greedy under 10% MET; loss by arrival rises over the last four waves MET; LEAVE, the PLAIN wave and the HARD wave are each the best choice at 20%+ of open pauses MISSED; the judge beats every always-hold policy clearly (0.5+ mean value) and leaving at the first chance MET; a fusion in 50%+ of archetype raids MET; fusions are worth 8+ points to the archetypes MET; the barricade is worth 5+ points to greedy MISSED; defending the outposts is worth 8+ points to greedy MET; the pick changes the ending at 45%+ of late pauses MET; under a quarter of clean raids sweep the final push in under 20 ticks MET; the final push lasts at least as long as the wave before it MET; keeping an offer is worth something MISSED; AIM-first beats the best plan without AIM by under 8 points MET; WIDE and TALL within 8 points of each other for every family MISSED; every archetype about 50-75% clean MET; every archetype at least 45% under LOCKDOWN MET
```


## Round 15: wrecks, held-first gunners, a rising climax (loop round 3, 2026-12-18, CRITICS_P14)

1. **Wrecks.** `BURNED` len 12, cap 24 (was 8 and 24): a street at the cap is a WRECK for good. One relocation BLOCKS it (+60 route length,
   `WRECK.block`) or CLEARS it (its burned length and block to 0). Two waves of routs on one street are enough.
2. **Gunners** shoot held units first, then the one nearest the site, ties by id. AIM's flat morale [0.35, 0.36] -> [0.25, 0.22] plus a
   HELD piece [0.3, 0.3]; a unit counts as held for 2 more ticks (`HELD_LINGER`).
3. **The exit ladder** opens for the last three pauses (`EXIT_LAST` 3; was from the halfway pause). Each held wave offers two prizes of
   equal value. `ARRIVE_CLEAN` 0.2 -> 0.25: an arrival in a wave held after a clean LEAVE costs ELITES. Late wave morale curves rise.
4. **The opening.** Waves 2 and 3 march on the outpost the map rings (`OPENING`); once it has fallen the rest of that wave that reach it
   leave the raid and its unit total. Their morale is up (`EARLY.morale` 0.12 / 1.2 / 1.3).
5. **Keep one offer** (`KEEP` 1), rider and all, as the next pause's fifth offer, once.
6. **Families.** `STACK_CURVE` [0.3, 1.8, 7] -> [0.35, 1.7, 4.2]: step 1 has the verb, step 3's numbers moved into the capstones, all redone as
   one WIDE (`CAP`) and one TALL (`CAP2`) effect. HAYWIRE deals morale from step 1. Both capstones keep the 9% cut.
7. **A fully burned raid** ends CLEAN at once with its prizes. Arrival texts name the tier, never a share.
8. **Balance.** `WAVE.difficulty` 0.255 -> 0.215, `TRAP_CD` 6 -> 5, `DISC_ARMOR` 0.8 -> 0.81, SPRINTER 25, SWEEPER 24, `CMD_MORALE` LOCKDOWN 0.75, the doctrines
   of STOP, BREAK, SLOW and SUPPORT halved again, BLAST freeze [0.8, 2.6] / traps [0.4, 0.8] / morale [0.5, 3], REWIRE rate [1, 2.1].
9. **Bots.** They block and clear wrecks (`wreckScore`), keep the best untaken offer (`keepBest`), pick the better prize, aim the first trap
   at the busiest drawn street; the judge's weights are refit (`RISK`), capstone picks by family (`CAP_ALT`). New in the bench: `--from N`,
   loss by arrival per wave, the paired LEAVE / HOLD replay, the paired capstone swap, wreck and kept-offer controls.

### Tuning deals 1-24 (288 raids per bot)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % |
|---|---|---|---|---|---|---|
| random | 0% (0/288) | - | - | 0% / 0% / 0% | 7.17 | 0/1/11/55/33 |
| greedy | 71% (204/288) | - | - | 83% / 68% / 61% | 1.46 | 71/3/13/14/0 |
| rarity | 55% (157/288) | - | - | 66% / 49% / 49% | 2.14 | 55/7/19/19/0 |
| deepen | 68% (195/288) | - | - | 71% / 66% / 67% | 1.49 | 68/2/20/10/0 |
| spread | 48% (137/288) | - | - | 38% / 57% / 48% | 2.46 | 48/13/17/20/3 |
| Labyrinth | 57% (165/288) | 30% (NAV) | 28 | 61% / 52% / 58% | 2.01 | 57/6/22/14/1 |
| Glacier | 54% (155/288) | 31% (SPRIN) | 23 | 55% / 54% / 52% | 2.14 | 54/5/26/13/2 |
| Trapper | 50% (144/288) | 25% (SWEEP) | 25 | 58% / 50% / 42% | 2.42 | 50/3/31/15/1 |
| Stasis | 66% (190/288) | 40% (HARDE) | 26 | 68% / 67% / 64% | 1.54 | 66/3/20/11/0 |
| Terror | 60% (173/288) | 13% (DISCI) | 47 | 72% / 60% / 48% | 1.98 | 60/4/20/15/1 |
| no picks | 1% (4/288) | - | - | 0% / 0% / 4% | 6.27 | 1/2/22/57/17 |
| signs off | 66% (191/288) | - | - | 75% / 65% / 59% | 1.59 | 66/2/18/13/1 |
| outposts off | 68% (196/288) | - | - | 74% / 57% / 73% | 1.64 | 68/2/19/9/1 |
| gate | 34% (98/288) | - | - | 41% / 26% / 35% | 3.64 | 34/3/27/32/3 |
| fixed | 36% (105/288) | - | - | 19% / 36% / 54% | 3.80 | 36/3/22/27/11 |
| fixedmove | 67% (193/288) | - | - | 72% / 69% / 60% | 1.68 | 67/4/14/11/3 |

```
waves 2-3 take an outpost: no picks 48% of raids, random 84%, greedy 28%, rarity 31%, deepen 33%, spread 29%, Labyrinth 32%, Glacier 39%, Trapper 37%, Stasis 32%, Terror 30%, deepenCounter 46%, spreadCounter 45%
build x commander clean rate (favored mixes: LOCKDOWN HARDENED+DISCIPLINED, DECOY NAV+FORENSICS, OVERWATCH SPRINTER+NAV, SIEGE SWEEPER+SPRINTER):
  build         LOCKDOWN      DECOY  OVERWATCH      SIEGE   counter
  greedy             75%        69%        67%        72%   
  Labyrinth          67%        40%        56%        67%   NAV
  Glacier            57%        69%        40%        49%   SPRINTER
  Trapper            43%        61%        49%        47%   SWEEPER
  Stasis             63%        65%        60%        76%   HARDENED
  Terror             53%        54%        58%        75%   DISCIPLINED
loss by arrival per wave (share of the raids that played it):
                               5th last       4th last       3rd last       2nd last     final push
  archetypes, hold all     1% (15/1436)   5% (76/1421) 14% (195/1345) 21% (238/1150)  30% (274/912)
  archetypes, judge        1% (15/1436)   5% (76/1421) 14% (184/1331) 17% (185/1067)  18% (102/574)
  greedy, hold all           0% (1/288)     3% (9/287)   10% (27/278)   10% (24/251)   13% (29/227)
    RIVER, hold all         3% (14/480)    9% (44/466)   14% (61/422)   17% (62/361)   27% (82/299)
    GRID, hold all           0% (1/480)    6% (29/479)   15% (69/450)   20% (75/381)   29% (88/306)
    PLAZA, hold all          0% (0/476)     1% (3/476)   14% (65/473)  25% (101/408)  34% (104/307)
LEAVE was the better choice (paired replay from the same open pause, archetypes): 27% of 3407; by waves to go 3: 21% of 1345, 2: 30% of 1150, 1: 30% of 912; when LEAVE was clean 29% of 1187, not clean 25% of 2220; against holding to the end 34%
three fixed exit policies, mean value a raid (-1 a point of integrity; tier CLEAN -0, INTEGRITY -3, ELITES -5, HEALTH -7, OPERATIVE -12; prizes RARE CARD +5 / REPAIR +5, CARD PICK +3 / BIG SALVAGE +3, SALVAGE +1.5 / INTEL +1.5):
  build      leave at the first      always hold (clean, held waves lost)        judge (clean, held waves lost)
  greedy       -8.95            3.11 (69%, 11%)                   2.74 (71%, 10%)
  Labyrinth    -8.44           -1.97 (41%, 22%)                  -0.42 (57%, 16%)
  Glacier      -8.52           -2.32 (40%, 23%)                  -0.87 (54%, 17%)
  Trapper      -8.50           -1.57 (44%, 21%)                  -1.11 (50%, 19%)
  Stasis       -8.21           -0.47 (48%, 19%)                   0.97 (66%, 13%)
  Terror       -8.50           -0.56 (49%, 19%)                   0.23 (60%, 15%)
  archetypes   -8.44           -1.38 (44%, 21%)                  -0.24 (57%, 16%)
exit ladder, judge (greedy and the archetypes), by pause:
  3 waves to go   LEAVE   1% (14, 3 of them clean)   HOLD  99% (1609, 13% of them lost)
  2 waves to go   LEAVE   6% (85, 60 of them clean)   HOLD  94% (1313, 16% of them lost)
  1 waves to go   LEAVE  33% (361, 343 of them clean)   HOLD  67% (745, 16% of them lost)
riders weighed (taken) -> ignored: greedy 71% (1.9) -> 64%, Labyrinth 57% (2.7) -> 47%, Glacier 54% (2.7) -> 49%, Trapper 50% (3.7) -> 48%, Stasis 66% (2.8) -> 59%, Terror 60% (1.5) -> 52%; archetype mean worth 6.3 points, value 1.25; greedy 6.9 points, value 1.99
wrecks used (wrecks, blocked, cleared a raid) -> left alone: greedy 71% (4.8, 0.3, 1.1) -> 65%, Labyrinth 57% (4.4, 0.2, 0.8) -> 55%, Glacier 54% (4.4, 0.3, 0.7) -> 47%, Trapper 50% (4.5, 0.4, 0.9) -> 45%, Stasis 66% (4.8, 0.3, 1.0) -> 60%, Terror 60% (4.4, 0.4, 0.9) -> 50%; archetype mean worth 6.0 points, value 0.87; greedy 5.9 points, value 1.06
an offer kept (kept, then taken a raid) -> never: greedy 71% (6.1, 1.1) -> 69%, Labyrinth 57% (5.9, 0.9) -> 52%, Glacier 54% (5.9, 0.6) -> 53%, Trapper 50% (5.9, 0.8) -> 49%, Stasis 66% (6.1, 0.8) -> 67%, Terror 60% (6.0, 0.7) -> 63%; archetype mean worth 0.5 points, value 0.08; greedy 1.7 points, value 0.18
SHIELD under LOCKDOWN (used per raid; clean with it -> never used): greedy 2.89 75% -> 53%, Labyrinth 3.06 67% -> 56%, Glacier 3.31 57% -> 44%, Trapper 3.00 43% -> 39%, Stasis 2.53 63% -> 35%, Terror 2.40 53% -> 31%
AIM-first 75% clean, value 3.47 (held bonus on 32% of its AIM shots with an upgraded holder); plans without AIM: first-FOLLOW-UP 73% (2.95), first-CHILL 68% (1.78), first-HOT 68% (1.56), first-JAM 68% (1.64), first-VIRUS 67% (1.70), Stasis-noAim 67% (1.13), noAim 65% (1.30), first-BLAST 59% (0.09), first-DELAY 58% (-0.08), Labyrinth-noAim 57% (-0.48), first-SIGNAL 57% (-0.19), first-MARK 55% (-0.02), Glacier-noAim 54% (-0.87), first-REWIRE 50% (-1.09), Trapper-noAim 50% (-1.27), Terror-noAim 48% (-2.13), first-HAYWIRE 45% (-2.45); AIM-first leads the best by 1.7
capstone swap, the plan that leads with the family (paired raids that took its capstone): the ending's worth changes; mean value WIDE / TALL; clean WIDE / TALL; better WIDE / TALL:
  FOLLOW-UP   20% of 239      2.76 /   3.31    71% /  75%     9% /  11%
  HOT         31% of 225      2.56 /   0.54    72% /  61%    22% /   8%
  AIM         34% of 223      5.24 /   1.96    84% /  67%    28% /   6%
  DELAY       27% of 225     -1.60 /   0.15    49% /  58%     8% /  19%
  BLAST       11% of 223      1.15 /   0.80    64% /  62%     8% /   4%
  VIRUS       35% of 227      3.21 /   2.44    74% /  70%    19% /  16%
  SIGNAL      26% of 227      0.30 /   0.46    58% /  59%    12% /  14%
  JAM         36% of 234      2.05 /  -0.25    69% /  56%    25% /  11%
  HAYWIRE     28% of 219     -1.44 /  -2.76    50% /  42%    20% /   9%
  CHILL       33% of 225      3.32 /   1.75    76% /  67%    22% /  11%
  MARK        31% of 234     -0.49 /   0.61    51% /  57%    12% /  19%
  REWIRE      31% of 236     -0.52 /  -0.70    53% /  51%    16% /  15%
archetype mean 57%, spread 16 points; 677 s
targets: waves 2-3 take an outpost from a no-picks board in 40%+ of raids MET; archetypes within 20 points MET; each archetype drops more than 20 vs its counter MET; every archetype beats spread by 5+ MISSED; random under 10% MET; no-picks greedy under 10% MET; loss by arrival rises over the last four waves (about 8 / 14 / 20 / 28%) MET; leaving is the better choice at 25-45% of open pauses MET; judge beats always-hold clearly (0.5+ mean value) and leaving at the first chance MET; wreck moves are worth 5+ points to greedy MET; keeping an offer is worth something MET; AIM-first beats the best plan without AIM by under 8 points MET; the held bonus on 25%+ of AIM shots with an upgraded holder MET; swapping a capstone effect changes the ending in 30%+ of paired raids for every family MISSED; every archetype about 50-75% clean MET; every archetype at least 45% under LOCKDOWN MISSED
```

### Unseen deals 25-48 (288 raids per bot; nothing was tuned on them)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % |
|---|---|---|---|---|---|---|
| random | 0% (0/288) | - | - | 0% / 0% / 0% | 7.16 | 0/1/14/53/32 |
| greedy | 72% (208/288) | - | - | 77% / 74% / 66% | 1.31 | 72/2/16/9/1 |
| rarity | 51% (148/288) | - | - | 64% / 49% / 42% | 2.27 | 51/7/20/19/2 |
| deepen | 64% (183/288) | - | - | 72% / 56% / 63% | 1.68 | 64/6/19/11/1 |
| spread | 47% (135/288) | - | - | 33% / 54% / 53% | 2.31 | 47/17/16/17/3 |
| Labyrinth | 52% (150/288) | 27% (NAV) | 25 | 55% / 51% / 50% | 2.09 | 52/9/26/13/0 |
| Glacier | 58% (166/288) | 20% (SPRIN) | 37 | 58% / 59% / 55% | 2.01 | 58/5/23/13/2 |
| Trapper | 51% (148/288) | 25% (SWEEP) | 26 | 50% / 49% / 55% | 2.29 | 51/2/32/13/1 |
| Stasis | 66% (189/288) | 40% (HARDE) | 25 | 72% / 61% / 64% | 1.47 | 66/5/20/9/0 |
| Terror | 58% (168/288) | 18% (DISCI) | 40 | 68% / 64% / 44% | 2.00 | 58/5/23/14/0 |
| no picks | 2% (5/288) | - | - | 0% / 0% / 5% | 6.19 | 2/2/22/60/14 |
| signs off | 68% (195/288) | - | - | 68% / 72% / 64% | 1.52 | 68/2/19/11/1 |
| outposts off | 59% (170/288) | - | - | 60% / 59% / 57% | 2.17 | 59/2/21/13/5 |
| gate | 31% (88/288) | - | - | 36% / 24% / 31% | 3.82 | 31/3/33/30/5 |
| fixed | 33% (95/288) | - | - | 14% / 42% / 44% | 3.85 | 33/2/28/29/8 |
| fixedmove | 63% (180/288) | - | - | 70% / 64% / 54% | 1.90 | 63/5/17/12/3 |

```
waves 2-3 take an outpost: no picks 51% of raids, random 82%, greedy 32%, rarity 31%, deepen 31%, spread 31%, Labyrinth 41%, Glacier 41%, Trapper 47%, Stasis 35%, Terror 30%, deepenCounter 51%, spreadCounter 49%
build x commander clean rate (favored mixes: LOCKDOWN HARDENED+DISCIPLINED, DECOY NAV+FORENSICS, OVERWATCH SPRINTER+NAV, SIEGE SWEEPER+SPRINTER):
  build         LOCKDOWN      DECOY  OVERWATCH      SIEGE   counter
  greedy             69%        75%        65%        79%   
  Labyrinth          65%        51%        47%        44%   NAV
  Glacier            65%        71%        44%        50%   SPRINTER
  Trapper            47%        56%        60%        43%   SWEEPER
  Stasis             58%        69%        58%        76%   HARDENED
  Terror             46%        64%        47%        76%   DISCIPLINED
loss by arrival per wave (share of the raids that played it):
                               5th last       4th last       3rd last       2nd last     final push
  archetypes, hold all     2% (23/1440)   6% (85/1417) 14% (185/1332) 21% (240/1147)  28% (251/907)
  archetypes, judge        2% (23/1440)   6% (85/1417) 13% (172/1315) 17% (174/1051)  17% (100/602)
  greedy, hold all           1% (2/288)    5% (13/286)    8% (22/273)    8% (21/251)   14% (32/230)
    RIVER, hold all         4% (21/480)   11% (50/459)   14% (57/409)   18% (65/352)   21% (61/287)
    GRID, hold all           0% (0/480)    7% (35/480)   15% (67/445)   19% (72/378)   26% (80/306)
    PLAZA, hold all          0% (2/480)     0% (0/478)   13% (61/478)  25% (103/417)  35% (110/314)
LEAVE was the better choice (paired replay from the same open pause, archetypes): 26% of 3386; by waves to go 3: 21% of 1332, 2: 30% of 1147, 1: 28% of 907; when LEAVE was clean 27% of 1203, not clean 25% of 2183; against holding to the end 32%
three fixed exit policies, mean value a raid (-1 a point of integrity; tier CLEAN -0, INTEGRITY -3, ELITES -5, HEALTH -7, OPERATIVE -12; prizes RARE CARD +5 / REPAIR +5, CARD PICK +3 / BIG SALVAGE +3, SALVAGE +1.5 / INTEL +1.5):
  build      leave at the first      always hold (clean, held waves lost)        judge (clean, held waves lost)
  greedy       -8.90            3.30 (69%, 10%)                   3.21 (72%, 9%)
  Labyrinth    -8.31           -2.06 (40%, 23%)                  -0.95 (52%, 17%)
  Glacier      -8.32           -2.15 (40%, 22%)                  -0.48 (58%, 16%)
  Trapper      -8.61           -1.32 (45%, 20%)                  -0.76 (51%, 18%)
  Stasis       -8.33            0.19 (51%, 18%)                   1.67 (66%, 11%)
  Terror       -8.52           -0.13 (52%, 17%)                   0.26 (58%, 14%)
  archetypes   -8.42           -1.10 (46%, 20%)                  -0.05 (57%, 15%)
exit ladder, judge (greedy and the archetypes), by pause:
  3 waves to go   LEAVE   1% (17, 2 of them clean)   HOLD  99% (1588, 12% of them lost)
  2 waves to go   LEAVE   7% (97, 60 of them clean)   HOLD  93% (1297, 15% of them lost)
  1 waves to go   LEAVE  29% (315, 299 of them clean)   HOLD  71% (789, 15% of them lost)
riders weighed (taken) -> ignored: greedy 72% (1.5) -> 64%, Labyrinth 52% (2.5) -> 49%, Glacier 58% (3.0) -> 55%, Trapper 51% (3.3) -> 50%, Stasis 66% (2.8) -> 63%, Terror 58% (1.5) -> 51%; archetype mean worth 3.5 points, value 0.95; greedy 8.7 points, value 2.00
wrecks used (wrecks, blocked, cleared a raid) -> left alone: greedy 72% (4.8, 0.4, 1.1) -> 66%, Labyrinth 52% (4.4, 0.3, 0.8) -> 47%, Glacier 58% (4.2, 0.4, 0.8) -> 54%, Trapper 51% (4.5, 0.3, 1.0) -> 49%, Stasis 66% (4.8, 0.4, 1.1) -> 59%, Terror 58% (4.3, 0.3, 1.0) -> 58%; archetype mean worth 3.7 points, value 0.64; greedy 6.6 points, value 1.27
an offer kept (kept, then taken a raid) -> never: greedy 72% (6.1, 1.1) -> 69%, Labyrinth 52% (5.9, 0.8) -> 54%, Glacier 58% (5.9, 0.6) -> 55%, Trapper 51% (6.0, 0.7) -> 52%, Stasis 66% (6.1, 0.9) -> 67%, Terror 58% (6.0, 0.8) -> 62%; archetype mean worth -1.0 points, value -0.15; greedy 2.8 points, value 0.76
SHIELD under LOCKDOWN (used per raid; clean with it -> never used): greedy 2.74 69% -> 47%, Labyrinth 3.19 65% -> 49%, Glacier 3.42 65% -> 28%, Trapper 3.08 47% -> 39%, Stasis 2.58 58% -> 32%, Terror 2.28 46% -> 22%
AIM-first 78% clean, value 3.95 (held bonus on 29% of its AIM shots with an upgraded holder); plans without AIM: first-VIRUS 73% (2.83), first-CHILL 70% (2.21), first-FOLLOW-UP 70% (2.77), first-HOT 67% (1.73), first-MARK 67% (2.34), Stasis-noAim 65% (1.50), first-BLAST 65% (1.02), first-JAM 64% (1.12), noAim 61% (0.84), first-SIGNAL 60% (0.54), first-DELAY 59% (0.16), Glacier-noAim 58% (-0.48), first-REWIRE 57% (0.28), Labyrinth-noAim 52% (-0.92), first-HAYWIRE 52% (-1.24), Trapper-noAim 51% (-0.82), Terror-noAim 48% (-2.05); AIM-first leads the best by 5.2
capstone swap, the plan that leads with the family (paired raids that took its capstone): the ending's worth changes; mean value WIDE / TALL; clean WIDE / TALL; better WIDE / TALL:
  FOLLOW-UP   21% of 241      3.25 /   3.67    73% /  74%     9% /  12%
  HOT         26% of 234      2.16 /   0.69    68% /  60%    18% /   8%
  AIM         32% of 219      5.71 /   2.46    87% /  70%    27% /   4%
  DELAY       24% of 230     -1.49 /   0.46    49% /  60%     6% /  18%
  BLAST       13% of 229      1.98 /   1.27    68% /  65%     8% /   5%
  VIRUS       34% of 229      3.66 /   2.79    77% /  73%    18% /  16%
  SIGNAL      32% of 221      0.50 /   0.71    58% /  60%    17% /  15%
  JAM         39% of 225      1.54 /  -0.26    66% /  56%    27% /  12%
  HAYWIRE     33% of 229     -0.95 /  -1.94    53% /  48%    20% /  13%
  CHILL       32% of 233      2.91 /   1.43    75% /  67%    22% /   9%
  MARK        29% of 244      1.48 /   3.15    61% /  70%     8% /  20%
  REWIRE      28% of 219      1.55 /   0.75    62% /  58%    17% /  11%
archetype mean 57%, spread 14 points; 688 s
targets: waves 2-3 take an outpost from a no-picks board in 40%+ of raids MET; archetypes within 20 points MET; each archetype drops more than 20 vs its counter MET; every archetype beats spread by 5+ MISSED; random under 10% MET; no-picks greedy under 10% MET; loss by arrival rises over the last four waves (about 8 / 14 / 20 / 28%) MET; leaving is the better choice at 25-45% of open pauses MET; judge beats always-hold clearly (0.5+ mean value) and leaving at the first chance MET; wreck moves are worth 5+ points to greedy MET; keeping an offer is worth something MISSED; AIM-first beats the best plan without AIM by under 8 points MET; the held bonus on 25%+ of AIM shots with an upgraded holder MET; swapping a capstone effect changes the ending in 30%+ of paired raids for every family MISSED; every archetype about 50-75% clean MET; every archetype at least 45% under LOCKDOWN MET
```

**Why the capstone swap stays short for the trap, sign and pin families.** The capstone comes with 1-4 waves left, and a trap freezes about one
unit a wave. Sizes up to about 2.5 times the numbers above, faster re-arming and extra base traps left BLAST at 16-21%, DELAY at 16-24%,
SIGNAL at 24-28% and FOLLOW-UP at 22-24% (16 deals a probe): most raids end at the same tier with the same prizes either way.

## Round 14: the exit ladder, fair gunners, priced riders (loop round 2, 2026-12-18, CRITICS_P13)

1. **The exit ladder.** From the halfway pause on (`EXIT_FROM` 0.5 of the waves, rounded up) every pause offers LEAVE (the tier of
   the share still to go now; clean once a wave's routs met the bar; banked prizes kept) or HOLD (the next wave for its prize). A
   unit at the site in a held wave counts as the share LEAVE had plus `ARRIVE_STEP` 0.25, one tier, or `ARRIVE_CLEAN` 0.2 when LEAVE
   was clean, and the banked prizes are lost. `HELD_SHARE` is gone. The last wave played out keeps every prize. The choice comes
   before the pick.
2. **AIM.** Reach +2 -> +1 at steps 1-2 (+1 more at the capstone, either effect: `CAP.AIM_AREA`); morale [0.5, 0.85] -> [0.35, 0.36] (a 58% lower slope; the spec asked for about 25%), crit
   slope 1.2 -> 0.8. A hold counts for AIM and HOT only from a class with `HELD_NEEDS_STEP` 1 pick.
3. **LOCKDOWN.** SHIELD: `SHIELD_COST` 1 relocation keeps one installation of the locked class on for the next wave, one a wave. No
   hunter in a wave that locks GUNNERs.
4. **Riders** are the counter of the offer's own axis (`RIDER.kind`), 2 units (3 on a capstone; was 1 and 2), outside the unit total;
   their routs burn nothing.
5. **Draft.** `OWN_TILT` 4 -> 1.5. Every capstone is a choice of two effects (`CAP2` holds the second ones); both carry the 9%
   cut. First picks show (10%+ of a base number): HOT OVER [0, 0.12] -> [0.3, 0.13], VIRUS / CHILL SLOW 0.2 -> 0.7, HAYWIRE REVERSE
   [0, 0.5] -> [0.9, 0.6], MARK VULN [0.9, 0.55], REWIRE RATE [1, 1.3].
6. **Outposts.** `OUTPOST_MORALE` 1.2 on a unit that enters at a taken outpost.
7. **Docs.** This file split off from the README.
8. **Balance.** Layout curves flatter from the halfway pause on, so each held wave is a risk and not only the final push.
   `WAVE.difficulty` 0.38 -> 0.255, `BURN_BASE_CUT` 0.04 -> 0.1, `TRAP_N` 1 -> 2, `STACK_CURVE` [0.3, 1.6, 6] -> [0.3, 1.8, 7], unit
   morale NAV 28, SPRINTER 24, SWEEPER 21, HARDENED 18.5, `CMD_MORALE` LOCKDOWN 0.85 and OVERWATCH 0.94, early waves of 3 units, the
   doctrines halved, SIGNAL morale [4, 1.3], DELAY traps [2, 1.4], BLAST morale [0, 1] and traps [0, 1.1].
9. **Bots.** `judge` (every human bot): the odds of losing each coming wave from what the screen shows (its morale, the cover of the
   weakest drawn route, how many of its units counter the build, the last wave's nearest unit, a hunter, the build's strength, how
   late), weights fitted on logged raids (`RISK`), times `VALUE`. SHIELD is weighed against a relocation. Capstone effect by family
   (`CAP_ALT`). `first-FAM` and `noAim` plans measure AIM. `holder` is gone.

## Round 14 bench (`node bal.js 24`, HEAT 2, 288 raids per bot; log D:/rc_tmp/p14/bal24b.log)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % |
|---|---|---|---|---|---|---|
| random | 0% (0/288) | - | - | 0% / 0% / 0% | 7.35 | 0/1/10/58/32 |
| greedy | 67% (192/288) | - | - | 76% / 59% / 65% | 1.55 | 67/10/10/10/3 |
| rarity | 47% (135/288) | - | - | 61% / 38% / 42% | 2.52 | 47/17/12/18/6 |
| deepen | 68% (197/288) | - | - | 77% / 57% / 71% | 1.65 | 68/9/7/11/5 |
| spread | 38% (109/288) | - | - | 33% / 38% / 43% | 2.63 | 38/28/11/14/9 |
| Labyrinth | 48% (139/288) | 25% (NAV) | 23 | 56% / 42% / 47% | 2.56 | 48/15/15/15/7 |
| Glacier | 51% (147/288) | 31% (SPRIN) | 20 | 59% / 44% / 50% | 2.34 | 51/16/11/15/6 |
| Trapper | 55% (159/288) | 34% (SWEEP) | 21 | 68% / 50% / 48% | 2.23 | 55/13/12/15/5 |
| Stasis | 65% (187/288) | 43% (HARDE) | 22 | 71% / 60% / 64% | 1.52 | 65/14/9/10/2 |
| Terror | 63% (180/288) | 25% (DISCI) | 38 | 90% / 51% / 47% | 1.76 | 63/11/10/12/4 |
| no picks | 0% (0/288) | - | - | 0% / 0% / 0% | 7.16 | 0/3/11/41/45 |
| signs off | 65% (188/288) | - | - | 78% / 56% / 61% | 1.60 | 65/11/8/12/3 |
| outposts off | 61% (175/288) | - | - | 68% / 46% / 69% | 2.33 | 61/5/11/16/7 |
| gate | 36% (103/288) | - | - | 56% / 21% / 30% | 3.73 | 36/11/14/26/12E/M/L |
| fixed | 39% (112/288) | - | - | 15% / 40% / 63% | 4.15 | 39/6/9/24/23 |
| fixedmove | 67% (194/288) | - | - | 76% / 60% / 66% | 1.79 | 67/7/8/10/7 |

```
under the deepen bot's counter majority (per deal): deepen 48% (138/288), spread 18% (52/288); neutral: deepen 68%, spread 38%
frozen board (no relocations after setup) vs 2 a pause:
  greedy       67% -> frozen   22% (45 points the moves are worth; 9.9 relocations a raid)
  Labyrinth    48% -> frozen   23% (26 points the moves are worth; 8.7 relocations a raid)
  Glacier      51% -> frozen   20% (31 points the moves are worth; 8.7 relocations a raid)
  Trapper      55% -> frozen   18% (37 points the moves are worth; 9.6 relocations a raid)
  Stasis       65% -> frozen   28% (36 points the moves are worth; 9.8 relocations a raid)
  Terror       63% -> frozen   31% (32 points the moves are worth; 9.2 relocations a raid)
build x commander clean rate (favored mixes: LOCKDOWN HARDENED+DISCIPLINED, DECOY NAV+FORENSICS, OVERWATCH SPRINTER+NAV, SIEGE SWEEPER+SPRINTER):
  build         LOCKDOWN      DECOY  OVERWATCH      SIEGE   counter
  greedy             63%        67%        64%        74%   
  Labyrinth          54%        38%        39%        63%   NAV
  Glacier            53%        57%        46%        49%   SPRINTER
  Trapper            49%        71%        50%        51%   SWEEPER
  Stasis             54%        63%        67%        76%   HARDENED
  Terror             57%        57%        67%        69%   DISCIPLINED
  LOCKDOWN   favors HARDENED+DISCIPLINED  hits Stasis, Terror    :  -4 points below its other builds; residual -5 (build strength and commander difficulty taken out)
  DECOY      favors NAV+FORENSICS         hits Labyrinth         :  24 points below its other builds; residual -11 (build strength and commander difficulty taken out)
  OVERWATCH  favors SPRINTER+NAV          hits Labyrinth, Glacier:  19 points below its other builds; residual -5 (build strength and commander difficulty taken out)
  SIEGE      favors SWEEPER+SPRINTER      hits Glacier, Trapper  :  19 points below its other builds; residual -8 (build strength and commander difficulty taken out)
exit ladder, judge (greedy and the archetypes), by pause:
  5 waves to go   LEAVE   0% (0, 0 of them clean)   HOLD 100% (576, 3% of them lost)
  4 waves to go   LEAVE   0% (4, 0 of them clean)   HOLD 100% (1131, 7% of them lost)
  3 waves to go   LEAVE   1% (10, 1 of them clean)   HOLD  99% (1607, 8% of them lost)
  2 waves to go   LEAVE   6% (83, 36 of them clean)   HOLD  94% (1390, 15% of them lost)
  1 waves to go   LEAVE  29% (337, 285 of them clean)   HOLD  71% (841, 19% of them lost)
  by the burn share still to go:
  0 (clean)       LEAVE  24% (322)   HOLD  76% (1043, 13% of them lost)
  up to 10%       LEAVE  11% (55)   HOLD  89% (448, 14% of them lost)
  11-25%          LEAVE   4% (36)   HOLD  96% (787, 15% of them lost)
  26-50%          LEAVE   1% (21)   HOLD  99% (1998, 11% of them lost)
  over 50%        LEAVE   0% (0)   HOLD 100% (1269, 6% of them lost)
three fixed exit policies, mean value a raid (-1 a point of integrity; tier CLEAN -0, INTEGRITY -3, ELITES -5, HEALTH -7, OPERATIVE -12; prizes RARE CARD +5, CARD PICK +3, INTEL +2, SALVAGE +1):
  build      leave at halfway      always hold (clean, held waves lost)        judge (clean, held waves lost)
  greedy      -12.80            3.63 (66%, 9%)                   3.52 (67%, 8%)
  Labyrinth   -12.47           -2.72 (35%, 20%)                  -1.06 (48%, 14%)
  Glacier     -12.43           -2.26 (36%, 19%)                  -0.36 (51%, 13%)
  Trapper     -12.45            0.23 (49%, 15%)                   0.73 (55%, 13%)
  Stasis      -12.40            2.00 (55%, 13%)                   2.71 (65%, 9%)
  Terror      -12.60            2.19 (58%, 11%)                   2.28 (63%, 9%)
  archetypes  -12.47           -0.11 (47%, 15%)                   0.86 (56%, 12%)
riders weighed -> ignored (clean; riders taken): greedy 67% (1.8) -> 59% (5.0), Labyrinth 48% (2.7) -> 39% (4.4), Glacier 51% (3.1) -> 44% (4.6), Trapper 55% (3.7) -> 50% (4.7), Stasis 65% (2.9) -> 58% (4.4), Terror 63% (1.7) -> 56% (4.4)
  archetype mean: weighing riders is worth 6.8 points
SHIELD under LOCKDOWN (used per raid; clean with it -> never used): greedy 3.28 63% -> 47%, Labyrinth 3.65 54% -> 47%, Glacier 3.56 53% -> 33%, Trapper 3.49 49% -> 31%, Stasis 3.24 54% -> 43%, Terror 2.86 57% -> 26%
AIM-first 79% clean, value 5.58 (held-unit bonus on 6% of its shots); plans without AIM: first-HOT 73% (3.98), first-FOLLOW-UP 72% (4.06), first-VIRUS 71% (3.49), first-CHILL 66% (2.36), noAim 66% (2.27), Stasis-noAim 65% (2.74), first-MARK 61% (2.05), first-BLAST 60% (1.05), Trapper-noAim 55% (0.74), first-JAM 55% (-0.19), first-REWIRE 55% (0.96), first-SIGNAL 55% (0.10), Glacier-noAim 51% (-0.36), Terror-noAim 49% (-1.25), first-DELAY 49% (-1.11), Labyrinth-noAim 48% (-1.10), first-HAYWIRE 39% (-3.89); AIM-first leads the best by 5.9
capstone effect (1) / (2), clean (value) of the plan that leads with the family:
  FOLLOW-UP  67% (2.91)  /   72% (4.28)
  HOT        60% (1.28)  /   73% (4.22)
  AIM        78% (5.01)  /   81% (5.44)
  DELAY      49% (-0.95)  /   51% (-0.25)
  BLAST      59% (1.06)  /   63% (1.58)
  VIRUS      71% (3.67)  /   74% (4.39)
  SIGNAL     55% (-0.08)  /   56% (0.03)
  JAM        56% (0.11)  /   63% (1.42)
  HAYWIRE    38% (-4.23)  /   40% (-3.90)
  CHILL      68% (2.98)  /   67% (2.79)
  MARK       60% (2.08)  /   65% (3.11)
  REWIRE     53% (0.37)  /   52% (0.17)
archetype mean 56%, spread 17 points; 440 s
reported (targets of earlier rounds): deepen beats spread by 10+ (neutral) yes; deepen loses to spread under its counter no; a third of greedy losses from outpost spawns no; outposts on vs off: 10+ points no; archetype integrity lost about 1.0 or less (<= 1.05) no; operative lost to a wave 1-3 leak under 1% of raids yes; deepen never beats the best named build of a commander no; the fixed board loses 10+ points to the same board with relocations yes; GUNNERs on the entrances 10+ points below greedy yes; half of greedy losses in the last third yes; under each commander the builds its mix counters do 5+ points worse than its other builds (and worse than their own norm) no
targets: archetypes within 20 points MET; each archetype drops more than 20 vs its counter MET; every archetype beats spread by 5+ MET; random under 10% MET; no-picks greedy under 10% MET; judge is the best of the three fixed exit policies by mean value (archetype mean) MET; held waves lost 15-40% (archetypes that hold every wave) MET; avoiding riders that counter the build beats ignoring them by 5+ (archetype mean) MET; AIM-first beats the best plan without AIM by under 8 points MET; every archetype about 50-75% clean MET; every archetype at least 45% under LOCKDOWN MET
```

### Checked on 24 deals the tuning never saw (deals 25-48, 288 raids per bot)

Every lever, the bots' risk weights and their capstone picks were set on deals 1-24, the same deals as the table above, so this is
the fairer reading.

| build | clean | vs counter | drop | LOCKDOWN / DECOY / OVERWATCH / SIEGE | held waves lost, judge / always hold |
|---|---|---|---|---|---|
| Labyrinth | 48% | 24% | 24 | 67 / 39 / 31 / 57 | 15% / 20% |
| Glacier | 54% | 27% | 27 | 53 / 57 / 50 / 56 | 13% / 20% |
| Trapper | 52% | 28% | 23 | **36** / 58 / 54 / 58 | 15% / 17% |
| Stasis | 62% | 40% | 22 | 49 / 67 / 58 / 74 | 10% / 13% |
| Terror | 64% | 20% | 44 | 60 / 62 / 60 / 74 | 10% / 12% |

Greedy 56% (67% on the tuning deals), spread 38%, random and no picks 0.3%. AIM-first 76% vs the best plan without AIM 70% (HOT-first).
Weighing riders is worth 7.5 points. Mean value: judge 0.13, always hold -0.86, leave at halfway -12.46.

- **Missed: LOCKDOWN at least 45% for every archetype.** Trapper is at 36% here and 49% on the tuning deals (72 raids each).
- **Missed for the bots that play as intended: held waves lost 15-40% of the time.** The judge loses 12-13%, because it leaves before
  the bad ones. The target line in `bal.js` reads the always-hold bots (15-16.5%), which only just reach it.
- **LEAVE is rarely right before the last pause.** The judge leaves at 0-1% of the pauses with 3 or more waves to go, 6% with 2, 29% with 1.
- **The exit comparison rests on `VALUE`,** a table the agent chose and the judge maximizes; the leave-at-halfway bot is far behind because
  the bar is hardly ever met by then.
  With milder penalties the order is the same (tuning deals; judge / hold / leave): tiers 1/2/4/8 give 2.07 / 1.34 / -9.47, tiers
  2/4/6/12 give 1.19 / 0.38 / -11.47.

## Round 13: burned streets, the exit and the prize, riders (designer 2026-12-18, DECISIONS "Mock P round 12b sheet (CRITICS_P12)")

1. **Burned streets (1 A).** Each street a corp unit routs on counts `BURNED.len` 8 longer for corp routing from the next wave,
   stacking to `BURNED.cap` 24 (`BURNED.fade` 0 = no fade). Units still walk the real length. Ghosts burn nothing. It reads
   where routs happened, never the build. Drawn on the map as a dashed street with +N. The critic's 14 (cap 42) was measured:
   greedy -9 and entrance camping only 3-4 points behind greedy (8 deals, before the bot change in 9); 8 / 24 now gives 16.
2. **The exit and the prize (2 A).** Routs that meet the bar no longer end the raid: the wave plays out, then the pause offers
   LEAVE CLEAN or HOLD ONE MORE WAVE for that wave's prize (`PRIZES`: the final push a RARE CARD, then CARD PICK, INTEL, and
   SALVAGE in every earlier wave). A unit at the site in a held wave counts as `HELD_SHARE` 50% still to go (WOUNDED) and
   forfeits the banked prizes. Holding the final push banks everything. A pick can lower the bar, but only routs in a wave open
   the exit. Run with no choice made leaves clean in bots and `finish()`; the page makes you choose (L / H).
3. **Riders (3 A).** An offer at step 2 or deeper, or rare, carries a rider with chance `RIDER.share` 0.5: "+1 SPRINTER in wave
   7", from the deal's seed and the commander's mix, never the build. A capstone's rider brings 2 (`RIDER.capN`). Riders join
   their wave and the raid's unit total.
4. **LOCKDOWN (4 A)** shows the coming lock and the next `LOCK_SHOW` 2.
5. **AIM (5 A).** Its crit chance stops at `AIM_FREE_CRIT` 0.5 on a unit no other class is holding.
6. **Loopholes.** Undo never refunds a Reroll. Under DECOY the node state and the page list every drawn entry, ghosts unmarked,
   and unit numbers follow the junctions.
7. **`bal.js --jobs N`** (default and most 4): child processes, the same table as `--jobs 1`.
8. **Balance.** `WAVE.difficulty` 0.45 -> 0.38, `UNIT.HARDENED` 11 -> 12.5, `UNIT.SPRINTER` 14 -> 15.5, `UNIT.DISCIPLINED` 11 -> 12,
   `FAM.AIM.MORALE` slope 1.0 -> 0.85, `FAM.CHILL.OVER` / `FAM.VIRUS.OVER` 0.08 -> 0.1.
9. **Bots (these move the numbers as well as the rules do).** Relocations: every human bot now makes the move that most raises
   its cover of the drawn routes (at least 8%, `coverScore`; a route no GUNNER covers costs 6); this replaces the style rules of
   rounds 10-12b, which fell behind once the routes shift. An archetype deepens what it holds outside its axis (was: near
   indifferent) and rerolls when its only family offer carries its counter as a rider. Greedy and the archetypes weigh riders;
   deepen, rarity and spread ignore them. New: `gate`, `fixed`, `fixedmove`, `holder`; `smart` holds by the holder's rule (the last
   wave took no outpost and came no closer than 3 streets).

## Round 13 bench (`node bal.js 24 --smart 8`, HEAT 2, 288 raids per bot, smart 96; log D:/rc_tmp/p13/bal24_final.log)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % | burned share R / G / P | burn needed | depth cuts | no-cut clean | push | clean before the last wave starts |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| random | 7% |  |  | 16 / 4 / 2 | 5.67 | 7/13/21/40/19 | 25/40/34 | 41 / 46 / 40 | 88% | 1.4 | 0% (85) | +1.48 | 14% |
| greedy | 71% |  |  | 80 / 73 / 59 | 0.88 | 71/16/11/3/0 | 0/14/86 | 71 / 84 / 83 | 74% | 3.6 | 0% (1) | +1.60 | 36% |
| rarity-only | 61% |  |  | 71 / 68 / 46 | 1.17 | 61/20/14/4/0 | 0/11/89 | 82 / 85 / 80 | 80% | 2.7 | 0% (3) | +1.62 | 11% |
| deepen | 79% |  |  | 91 / 80 / 66 | 0.70 | 79/8/10/3/0 | 0/21/79 | 72 / 83 / 81 | 70% | 4.0 | 0% (0) | +1.53 | 41% |
| spread | 55% |  |  | 65 / 57 / 42 | 1.35 | 55/26/17/2/0 | 0/5/95 | 87 / 87 / 83 | 90% | 1.1 | 36% (83) | +1.64 | 0% |
| Labyrinth | 65% | 42% (NAV) | 23 | 68 / 68 / 59 | 0.89 | 65/24/10/0/0 | 1/6/93 | 68 / 82 / 80 | 72% | 3.9 | 0% (1) | +1.67 | 37% |
| Glacier | 62% | 32% (SPRINTER) | 31 | 75 / 63 / 49 | 1.00 | 62/25/12/1/0 | 1/13/86 | 69 / 77 / 75 | 71% | 4.0 | 0% (1) | +1.57 | 41% |
| Trapper | 61% | 38% (SWEEPER) | 23 | 78 / 63 / 44 | 0.99 | 61/26/10/2/0 | 0/12/88 | 69 / 79 / 75 | 71% | 3.9 | 0% (0) | +1.76 | 44% |
| Stasis | 68% | 45% (HARDENED) | 22 | 81 / 72 / 50 | 0.97 | 68/17/11/3/0 | 0/18/82 | 72 / 81 / 76 | 72% | 3.9 | 0% (0) | +1.64 | 41% |
| Terror | 72% | 49% (DISCIPLINED) | 24 | 78 / 76 / 63 | 0.94 | 72/11/13/3/0 | 1/25/74 | 70 / 81 / 81 | 70% | 4.0 | 0% (2) | +1.50 | 42% |
| smart | 89% |  |  | 100 / 84 / 81 | 0.30 | 89/8/2/1/0 | 0/18/82 | 93 / 91 / 90 | 77% | 2.9 | 0% (0) | +1.27 | 5% |
| no picks | 0% |  |  | 0 / 0 / 0 | 4.47 | 0/8/76/16/0 | 0/12/88 | 54 / 58 / 61 | 96% | 0.0 | 0% (288) | +1.82 | 0% |
| gate | 55% |  |  | 72 / 49 / 43 | 1.44 | 55/23/17/5/0 | 3/23/74 | 69 / 74 / 73 | 74% | 3.4 | 0% (4) | +1.13 | 43% |
| fixed | 55% |  |  | 39 / 64 / 63 | 2.16 | 55/9/19/11/6 | 13/32/55 | 49 / 78 / 80 | 74% | 3.5 | 0% (2) | +1.93 | 23% |
| fixedmove | 76% |  |  | 84 / 76 / 67 | 0.75 | 76/12/10/2/0 | 0/13/87 | 70 / 84 / 82 | 70% | 4.0 | 0% (0) | +1.89 | 37% |
| holder | 68% |  |  | 74 / 72 / 59 | 1.00 | 68/16/11/5/0 | 0/13/87 | 82 / 85 / 83 | 73% | 3.7 | 0% (1) | +1.60 | 15% |

Controls: signs off 67% (signs worth 4 points to greedy), outposts off 69% (outposts cost greedy -2 points).

**Build x commander** (clean %, 72 raids a cell):

| build | LOCKDOWN (HARDENED + DISCIPLINED) | DECOY (NAV + FORENSICS) | OVERWATCH (SPRINTER + NAV) | SIEGE (SWEEPER + SPRINTER) |
|---|---|---|---|---|
| greedy | 57% | 72% | 74% | 81% |
| Labyrinth | 63% | 58% | 50% | 89% |
| Glacier | 65% | 78% | 39% | 67% |
| Trapper | 54% | 69% | 67% | 56% |
| Stasis | 39% | 78% | 68% | 86% |
| Terror | 40% | 82% | 78% | 89% |

**Round 13 per raid:**

| bot | riders taken | riders that came on | burned streets at the end | added length | exits opened | clean exits in the final push |
|---|---|---|---|---|---|---|
| greedy | 1.65 | 1.39 | 11.9 | 140 | 71% | 64% |
| deepen | 3.34 | 2.76 | 12.2 | 147 | 79% | 59% |
| spread | 1.34 | 1.30 | 12.6 | 149 | 55% | 100% |
| Labyrinth | 2.70 | 2.26 | 12.5 | 143 | 65% | 63% |
| Glacier | 2.87 | 2.35 | 11.5 | 133 | 62% | 59% |
| Trapper | 2.81 | 2.38 | 11.9 | 135 | 61% | 56% |
| Stasis | 2.72 | 2.29 | 11.3 | 137 | 68% | 59% |
| Terror | 2.73 | 2.21 | 12.0 | 144 | 72% | 58% |
| smart | 1.95 | 1.89 | 13.3 | 164 | 89% | 95% |
| holder | 1.71 | 1.55 | 12.3 | 145 | 71% | 85% |

- Entrance camping (`gate`) 55% vs greedy 71%. One good board never moved 55%, with relocations 76%.
- Holding: `holder` holds 0.16 waves a raid (about 46 in all) and loses 16% of them; `smart` 0.17 (about 16) and loses none.
- Deepen vs the best named build: LOCKDOWN 63 vs 65 (Glacier), DECOY 85 vs 82 (Terror), OVERWATCH 83 vs 78 (Terror), SIEGE 85 vs
  89 (Labyrinth).
- **Missed:** smart's held-wave loss rate (0%, target 10-40%): its rule only holds after a wave that never came near, and most
  exits open in the final push, so few waves are ever held. Deepen still tops the named builds under DECOY (+3) and OVERWATCH
  (+5); a cell of 72 raids carries about 4-5 points of noise. Every other target is met.

## Round 12b: balance pass (designer 2026-12-18, DECISIONS "Round 12 questions: designer answers": 1-4 A)

1. **Targets (1 A).** The "every archetype beats rarity-only" target is dropped; every archetype must beat the spread bot by
   5+ points. `bal.js` also checks archetype integrity lost (about 1.0 or less, read as <= 1.05) and the operative lost to a
   wave 1-3 leak (under 1% of raids, all human bots).
2. **Early waves weaker (4 A; a wave 1-3 leak still sets every penalty).** Early units already sit on the morale floor of 1,
   and a slower early speed (0.3-0.4 probed) did not stop a leak: every early leak traced was a squad on a street no stopper
   covered. Two causes, two levers: `EARLY.hunters` false (no HUNTER in waves 1-3: the wave 3 hunter spawned beside the
   GUNNER it switched off) and `EARLY.lock` false (LOCKDOWN locks no class before wave 4; its rule text says so). `HUNTER.from`
   3 was probed and dropped (it shifts every later hunter a wave; NAV / SPRINTER drops fell to 0 / 2 at 8 deals).
3. **Bot fixes (human proxy, what the screen shows).** `botMove`: a bot never moves an installation back to the rooftop it
   left this pause (round 12's cover rules could spend both relocations on a move and its undo, GUNNER 16 -> 4 -> 16, and
   leave a wave 2 route bare). The gunfire and stopper cover rules skip installations the screen shows switched off
   (LOCKDOWN's lock, a hunter). With 2: an operative is lost to a wave 1-3 leak in 0.4% of raids (round 12: 2-5%).
4. **Counters (2 A, 3 A).** `UNIT.SPRINTER` 11 -> 14 (SPRINT_RES 0.05 and HELD_MORALE 0.05 kept; SPRINT_RES 0 measured no
   better), `FAM.VIRUS.OVER` / `FAM.CHILL.OVER` 0.065 -> 0.08 (the slow fields' morale, which a SPRINTER takes at 5%): Glacier
   drops 22. `UNIT.DISCIPLINED` 10 -> 11: Terror drops 23. `UNIT.NAV` 15 -> 18 with `FAM.DELAY.COUNT` [1, 0.3] -> [2, 0.5]
   (more detour traps; signs untouched): Labyrinth drops 22. Synergy stays on the AIM / HOT capstones.
5. **Depth over spread.** `STACK_CURVE` capstone step 5 -> 6 ([0.3, 1.6, 6, 11.5, 17.5]; entries past FAM_CAP 3 are unused):
   deep builds +4-7 points, spread unchanged. `BURN_BASE_CUT` 0.05 / 0.06 probed: within noise, kept 0.04.
6. **Fix:** `price.js` prices the SIGN piece per pick (each pick adds its own, at most SIGN_CAP: C x1-3 = 2 / 4 / 6 signs).
7. **check.js** adds R12b.1-R12b.6 (no early hunters, no early lock, the fixed levers held, the counter levers, no undone
   moves, SIGN priced per pick).

## Round 12b bench (`node bal.js 24`, HEAT 2, 288 raids per bot; log D:/rc_tmp/r12b/bal24_final.log)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % | burned share R / G / P | burn needed | depth cuts | no-cut clean | push | clean before the last wave starts |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| random | 8% |  |  | 15 / 4 / 4 | 5.76 | 8/10/23/38/22 | 26/40/34 | 37 / 44 / 41 | 89% | 1.3 | 0% (87) | +1.41 | 27% |
| greedy | 73% |  |  | 79 / 74 / 65 | 0.97 | 73/13/11/4/0 | 4/23/73 | 66 / 73 / 70 | 73% | 3.7 | 0% (1) | +1.56 | 35% |
| rarity-only | 64% |  |  | 72 / 72 / 49 | 1.18 | 64/20/11/4/0 | 3/15/83 | 72 / 79 / 75 | 80% | 2.7 | 0% (8) | +1.63 | 14% |
| deepen | 78% |  |  | 85 / 80 / 68 | 0.69 | 78/12/8/2/0 | 5/17/78 | 66 / 73 / 71 | 72% | 4.0 | 0% (1) | +1.52 | 42% |
| spread | 50% |  |  | 63 / 53 / 34 | 1.62 | 50/25/20/5/0 | 2/9/89 | 79 / 82 / 78 | 91% | 1.0 | 32% (95) | +1.68 | 0% |
| Labyrinth | 61% | 39% (NAV) | 22 | 66 / 65 / 54 | 1.20 | 61/23/10/3/2 | 7/10/83 | 60 / 72 / 70 | 73% | 3.7 | 0% (5) | +1.58 | 41% |
| Glacier | 63% | 42% (SPRINTER) | 22 | 78 / 56 / 55 | 1.05 | 63/24/9/3/1 | 5/11/84 | 64 / 70 / 67 | 71% | 4.0 | 0% (2) | +1.63 | 46% |
| Trapper | 69% | 41% (SWEEPER) | 28 | 86 / 59 / 60 | 0.89 | 69/20/8/3/0 | 2/12/86 | 66 / 71 / 70 | 72% | 3.8 | 0% (1) | +1.73 | 43% |
| Stasis | 72% | 41% (HARDENED) | 31 | 85 / 74 / 56 | 0.82 | 72/17/9/2/0 | 1/17/81 | 67 / 74 / 70 | 73% | 3.8 | 0% (1) | +1.73 | 35% |
| Terror | 74% | 51% (DISCIPLINED) | 23 | 82 / 75 / 65 | 0.89 | 74/13/10/3/0 | 3/24/73 | 66 / 72 / 71 | 72% | 4.0 | 0% (1) | +1.47 | 45% |
| no picks | 0% |  |  | 0 / 0 / 0 | 4.68 | 0/8/72/20/1 | 2/16/83 | 51 / 57 / 59 | 96% | 0.0 | 0% (288) | +1.78 | 0% |

Controls: signs off 71% (signs worth 2 points to greedy), outposts off 74% (outposts cost greedy 1 point).

**Build x commander** (clean %, 72 raids a cell):

| build | LOCKDOWN (HARDENED + DISCIPLINED) | DECOY (NAV + FORENSICS) | OVERWATCH (SPRINTER + NAV) | SIEGE (SWEEPER + SPRINTER) |
|---|---|---|---|---|
| greedy | 49 | 78 | 74 | 90 |
| Labyrinth (NAV) | 58 | **57** | **43** | 88 |
| Glacier (SPRINTER) | 50 | 75 | **51** | **76** |
| Trapper (SWEEPER) | 56 | 69 | 71 | **79** |
| Stasis (HARDENED) | **44** | 83 | 76 | 83 |
| Terror (DISCIPLINED) | **40** | 79 | 86 | 90 |

Bold = the builds its mix counters: below its other builds by LOCKDOWN 12 points, DECOY 20, OVERWATCH 31, SIEGE 9
(residuals -12, -9, -13, -4). LOCKDOWN stays the hardest commander (greedy 49%).

**Early leaks** (human bots, neutral corp): a unit got in during waves 1-3 in 1.0% of raids; an operative lost to one in 0.4%
(greedy 0.0, rarity 0.3, deepen 0.0, spread 0.3, Labyrinth 1.4, Glacier 0.7, Trapper 0.0, Stasis 0.3, Terror 0.3).
Frozen board vs 2 relocations a pause: greedy 73 -> 52, Labyrinth 61 -> 51, Glacier 63 -> 43, Trapper 69 -> 41, Stasis
72 -> 44, Terror 74 -> 56. Gunner share of routs: Labyrinth 41%, Glacier 45%, Trapper 49%, Stasis 44%, greedy 64%, Terror 79%.

Targets: archetypes within 20 points MET (61-74, spread 13; roughly 55-75%); each drops more than 20 vs its counter MET
(22-31); every archetype beats spread (50%) by 5+ MET (Labyrinth +11); random 8% and no-picks 0% MET; greedy losses 73% in
the last third MET; each commander's mix hurts its builds MET; early-leak operative loss 0.4% MET. **MISSED:** archetype
integrity about 1.0 or less: Trapper 0.89, Stasis 0.82, Terror 0.89, Glacier 1.05, **Labyrinth 1.20** (round 12: 1.31-1.66).
Cause: Labyrinth is the build two commander mixes counter (NAV in DECOY and OVERWATCH: 57% / 43% there), and its axis cannot
grow with depth under the fixed levers: signs are capped (SIGN_CAP 6) and untouched, so the deeper capstone step lifted every
other archetype 4-7 points and Labyrinth none; its placement-style variants measured 50-58%. Open question in DECISIONS
2026-12-18 "Mock P round 12b".

## Round 12: synergy capstones, committed placement, rout cascade (designer 2026-12-18, DECISIONS "Mock P round 11b sheet (CRITICS_P11): designer answers")

1. **Synergy capstones (1 A).** `SYNERGY_CAPS` ['AIM', 'HOT']: the AIM capstone's crit and the HOT capstone's PANIC land only
   on a unit another class is holding: stopped or slowed by another class (this tick or the last), frozen by a trap, or it
   took a false sign this wave (a pin by another GUNNER does not count). The other capstones are not pure damage and stay.
2. **Committed placement (2 A).** Setup is free; each pause relocates at most `MOVES_PER_PAUSE` 2 installations (Undo gives
   one back; aims and signs stay free). The page shows "RELOCATIONS: n of 2 left"; node state `relocations {left, perPause}`;
   `legal()` drops moves at 0; the bots go gunfire-cover first, then their placement style. No pick adds an installation
   in this mock, so "new installations are placed free" has nothing to act on.
3. **Offer tilt (3 A).** `OWN_TILT` 4 (was `DUP_TILT` 0): a family you own weighs 5x in its class's draw. **The archetype bots
   now draft from the real pool** (default decks; they reroll a pause with none of their families): every archetype number
   below is on a new basis and does not compare with rounds 6-11b (`bal.js` keeps the old decks behind `archDecks`).
4. **Escaped hunters leave the unit total (4 A)** (logged; `s.unitsTotal` drops by one).
5. **Early waves (5 A).** `EARLY` {waves 3, n [2, 2, 3], morale [0.12, 0.15, 0.18]}: more, weaker units (morale 1). Measured:
   n [3, 3, 4] handed out ~8 free routs a raid (random 10%, 20% of greedy's losses in waves 1-3, counter drops 0-19).
6. **Persistent signs (6 A).** Each SIGNAL pick adds its SIGN piece at its own strength (`FAM.SIGNAL.SIGN` [2, 0.5]: C +2,
   U/R +3) to every HACKER's signs, at most `SIGN_CAP` 6; placed signs stay up. A NAV strips the sign at each junction it
   reaches (logged; a red STRIPPED cross; that sign is gone for the raid).
7. **Rout cascade (idea a).** `CASCADE_MORALE` 1.5: a routed unit running home takes 1.5 morale (no armor) once from each
   corp unit it passes (same street, same junction, or a junction its street ends at); DISCIPLINED immune; a unit it routs
   is a CASCADE ROUT (logged, the street flashes CASCADE x n, credited to no class) and runs home too.
8. **Fix:** an offer that completes a family shows "; CAPSTONE adds: ..." (AIM step 3 hid "always crits").
9. **Rebalance (levers, `node bal.js 8` probes, D:/rc_tmp/r12/p_*.log):** `BURN_BASE_CUT` 0.08 -> 0.04 (96% with no picks;
   two capped families 66%); `SPRINT_RES` 0.15 -> 0.05; `DISC_ARMOR` 0.7 -> 0.8 with `UNIT.DISCIPLINED` 11 -> 10; `UNIT.NAV`
   13 -> 15, `SWEEPER` 12 -> 13, `SPRINTER` 9 -> 11. `BURN_MIN` 0.5 and `DEPTH_CUT` 0.06 / 0.09 kept (designer). With the real
   pool the archetypes are less pure, so each counter had to bite harder.
10. **check.js** adds R12.1-R12.8 (242 checks). Page fix: a page-title rename had overwritten the unit and outpost tooltips.

## Round 12 bench (`node bal.js 24`, HEAT 2, 288 raids per bot, real-pool archetypes; log D:/rc_tmp/r12/bal24_final.log)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % | burned share R / G / P | burn needed | depth cuts | no-cut clean | push | clean before the last wave starts |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| random | 7% | | | 14 / 5 / 3 | 6.14 | 7/9/19/35/30 | 28/42/30 | 35 / 41 / 38 | 89% | 1.2 | 0% (97) | +1.44 | 29% |
| greedy | 65% | | | 81 / 63 / 50 | 1.51 | 65/14/11/7/3 | 15/24/62 | 66 / 70 / 62 | 74% | 3.6 | 0% (13) | +1.52 | 37% |
| rarity-only | 63% | | | 75 / 69 / 45 | 1.65 | 63/13/12/9/3 | 15/23/62 | 73 / 76 / 66 | 81% | 2.6 | 0% (22) | +1.55 | 13% |
| deepen | 73% | | | 86 / 75 / 58 | 1.27 | 73/8/8/7/3 | 19/27/53 | 65 / 71 / 63 | 73% | 3.8 | 0% (11) | +1.48 | 42% |
| spread | 52% | | | 61 / 57 / 36 | 2.04 | 52/18/17/9/3 | 12/16/73 | 78 / 80 / 70 | 91% | 1.0 | 25% (102) | +1.60 | 0% |
| Labyrinth | 56% | 32% (NAV) | 24 | 67 / 61 / 41 | 1.66 | 56/18/17/6/3 | 13/13/73 | 62 / 71 / 60 | 74% | 3.6 | (none) | +1.55 | 40% |
| Glacier | 59% | 42% (SPRINTER) | 17 | 74 / 55 / 49 | 1.60 | 59/19/13/5/5 | 17/10/73 | 63 / 69 / 61 | 73% | 3.8 | (none) | +1.65 | 42% |
| Trapper | 61% | 30% (SWEEPER) | 31 | 83 / 60 / 39 | 1.49 | 61/20/10/7/3 | 13/17/70 | 67 / 69 / 59 | 74% | 3.7 | (none) | +1.68 | 42% |
| Stasis | 61% | 34% (HARDENED) | 27 | 71 / 64 / 50 | 1.31 | 61/20/13/4/2 | 4/22/75 | 63 / 72 / 68 | 74% | 3.7 | (none) | +1.75 | 33% |
| Terror | 68% | 48% (DISCIPLINED) | 20 | 81 / 72 / 52 | 1.52 | 68/8/11/8/5 | 20/27/53 | 65 / 71 / 60 | 73% | 3.8 | (none) | +1.50 | 44% |
| no picks | 0% | | | 0 / 0 / 0 | 5.07 | 0/5/66/24/5 | 8/15/77 | 52 / 55 / 51 | 96% | 0.0 | 0% (288) | +1.69 | 0% |

Controls: signs off 62% (signs worth 2 points to greedy), outposts off 61% (outposts cost greedy -3 points).

**Build x commander** (clean %, 72 raids a cell):

| build | LOCKDOWN (HARDENED + DISCIPLINED) | DECOY (NAV + FORENSICS) | OVERWATCH (SPRINTER + NAV) | SIEGE (SWEEPER + SPRINTER) |
|---|---|---|---|---|
| greedy | 46 | 69 | 65 | 78 |
| Labyrinth (NAV) | 49 | **51** | **46** | 79 |
| Glacier (SPRINTER) | 50 | 69 | **46** | **72** |
| Trapper (SWEEPER) | 44 | 72 | 65 | **61** |
| Stasis (HARDENED) | **31** | 79 | 64 | 72 |
| Terror (DISCIPLINED) | **29** | 76 | 85 | 83 |

Bold = the builds its mix counters: below its other builds by LOCKDOWN 18 points, DECOY 23, OVERWATCH 25, SIEGE 12
(residuals -14, -13, -12, -6). LOCKDOWN stays the hardest commander (greedy 46%).

**Round 12 reports** (per raid): gunner share of routs / cascade routs / sign-follows / signs stripped / routs in waves 1-3:

| bot | gunner routs | cascade | sign-follows | stripped | early routs |
|---|---|---|---|---|---|
| greedy | 65% | 0.50 | 0.5 | 0.2 | 5.5 |
| rarity-only | 68% | 0.58 | 0.9 | 0.2 | 5.5 |
| deepen | 65% | 0.50 | 0.4 | 0.1 | 5.5 |
| Labyrinth | 41% | 0.51 | 4.5 | 1.2 | 5.4 |
| Glacier | 49% | 0.67 | 0.0 | 0.0 | 5.2 |
| Trapper | 50% | 0.51 | 0.1 | 0.0 | 5.3 |
| Stasis | 45% | 1.01 | 0.1 | 0.0 | 5.2 |
| Terror | 79% | 0.34 | 0.0 | 0.0 | 5.5 |

Frozen board (no relocation after setup) vs 2 a pause: greedy 65 -> 47 (17 points), Labyrinth 56 -> 41 (15), Glacier
59 -> 30 (30), Trapper 61 -> 35 (25), Stasis 61 -> 40 (22), Terror 68 -> 56 (12); the bots use 10-12 relocations a raid.
Synergy capstone shots that landed on a held unit: greedy 10%, Terror 8%.

Targets: archetypes within 20 points MET (56-68, spread 12) and in 55-75% MET; random 7% and no-picks 0% MET; greedy losses
62% in the last third MET; each commander's mix hurts its builds MET. **MISSED:** counter drops over 20 (Labyrinth 24,
Trapper 31, Stasis 27 met; Terror 20, Glacier 17 not); every archetype beats rarity-only (63%: only Terror does);
archetype integrity under about 1.0 (1.31-1.66). Causes: with real-pool drafting and OWN_TILT the rarity bot also goes deep
(2.6 depth cuts), and the generic engine (depth cuts, base shots, placement) carries most of every build's clean rate, so
the build-specific axis (Glacier's slows above all) is worth few points and its counter takes few away; losses now run to
deeper tiers (wave 1-3 losses are OPERATIVE LOST, 2-5% of raids). The gunner's share fell for the trap, slow and stop
builds (41-50%, round 11b 56-88%) but not for greedy (65%) or Terror (79%). Open questions in DECISIONS 2026-12-18
"Mock P round 12".

## Round 11b: the designer's lower floor, rebalanced (designer 2026-12-18, DECISIONS "Round 11 questions: designer answers")

1. **Fixed by the designer (1 A):** `BURN_MIN` 0.5, `DEPTH_CUT` step 2 0.06 / capstone 0.09, so a second deep family
   still lowers the bar. LOCKDOWN stays the hard commander (2 B); signs are left as they are (3 B).
2. **Why a rebalance:** with those values alone (`node bal.js 24 --smart 8`) archetypes ran 81-86% clean (mean 84), 51-61%
   of their clean exits came before the last wave started, and the counters collapsed (Labyrinth vs NAV drop 2, Glacier vs
   SPRINTER 19).
3. **Two levers.** `BURN_BASE_CUT` 0.15 -> 0.08: a board with no picks needs 92%, one capped family 77%, two 62% (above
   the 50% floor; three capped families reach it). `UNIT.NAV` 10 -> 13: the NAV only ignores signs and detour turns, and
   Labyrinth's routs come from its traps, gunners and held morale, so on a lower bar a NAV-heavy wave barely hurt it; a
   sturdier NAV restores the counter (NAV 12 measured a 19-point drop, 13 a 22-23 point drop). Probes: base cut 0.05 /
   0.10 with NAV 10 left the NAV drop at 17 / 5; SIGNAL morale up instead of NAV moved it 3 points.
4. **check.js** adds R11b (the designer's values, one capped family 77% -> two 62% above the floor, the base cut and NAV
   levers).

## Round 11b bench (`node bal.js 24 --smart 8`, HEAT 2, 288 raids per bot; smart 96; log D:/rc_tmp/r11/bal24c.log)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % | burned share R / G / P | burn needed | depth cuts | no-cut clean | push | clean before the last wave starts |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| random | 4% | | | 10 / 1 / 1 | 6.90 | 4/6/13/35/41 | 18/43/39 | 29 / 34 / 29 | 88% | 0.8 | 1% (128) | +1.43 | 8% |
| greedy | 47% | | | 61 / 51 / 28 | 1.73 | 47/25/23/6/0 | 0/8/92 | 63 / 66 / 64 | 74% | 3.0 | 0% (9) | +1.40 | 17% |
| rarity-only | 46% | | | 61 / 52 / 24 | 1.79 | 46/27/20/6/0 | 0/8/92 | 72 / 72 / 68 | 82% | 1.9 | 4% (24) | +1.37 | 3% |
| deepen | 59% | | | 72 / 61 / 45 | 1.37 | 59/17/18/5/0 | 0/10/90 | 62 / 67 / 66 | 71% | 3.4 | 0% (2) | +1.34 | 21% |
| spread | 26% | | | 41 / 33 / 4 | 2.11 | 26/41/28/5/0 | 0/3/97 | 77 / 81 / 71 | 91% | 0.1 | 22% (256) | +1.45 | 0% |
| Labyrinth | 66% | 43% (NAV) | 23 | 61 / 75 / 61 | 0.98 | 66/19/14/0/0 | 0/6/94 | 58 / 70 / 63 | 66% | 4.1 | (none) | +1.49 | 16% |
| Glacier | 73% | 47% (SPRINTER) | 27 | 80 / 78 / 61 | 0.72 | 73/16/9/1/0 | 0/6/94 | 63 / 70 / 63 | 66% | 4.1 | (none) | +1.32 | 25% |
| Trapper | 73% | 32% (SWEEPER) | 41 | 81 / 75 / 64 | 0.72 | 73/17/8/2/0 | 0/8/92 | 63 / 69 / 64 | 65% | 4.1 | (none) | +1.41 | 21% |
| Stasis | 73% | 28% (HARDENED) | 45 | 79 / 68 / 73 | 0.87 | 73/13/11/2/1 | 0/12/88 | 62 / 67 / 65 | 66% | 4.0 | (none) | +1.69 | 24% |
| Terror | 76% | 46% (DISCIPLINED) | 30 | 89 / 79 / 59 | 0.78 | 76/11/10/3/0 | 0/16/84 | 61 / 69 / 64 | 65% | 4.1 | (none) | +1.25 | 39% |
| smart (oracle) | 81% | | | 94 / 81 / 69 | 0.55 | 81/11/4/3/0 | 0/11/89 | 72 / 77 / 78 | 77% | 2.3 | 25% (4) | +1.30 | 10% |
| no picks | 0% | | | 0 / 0 / 0 | 5.40 | 0/0/58/41/1 | 0/13/88 | 45 / 49 / 46 | 92% | 0 | 0% (288) | +1.62 | 0% |

Controls: signs off 42% (signs worth 5 points to greedy), outposts off 55% (outposts cost greedy 8 points).

**Build x commander** (clean %, 72 raids a cell):

| build | LOCKDOWN (HARDENED + DISCIPLINED) | DECOY (NAV + FORENSICS) | OVERWATCH (SPRINTER + NAV) | SIEGE (SWEEPER + SPRINTER) |
|---|---|---|---|---|
| greedy | 35 | 53 | 44 | 56 |
| Labyrinth (NAV) | 57 | **49** | **67** | 92 |
| Glacier (SPRINTER) | 69 | 85 | **57** | **82** |
| Trapper (SWEEPER) | 65 | 74 | 81 | **74** |
| Stasis (HARDENED) | **38** | 83 | 82 | 90 |
| Terror (DISCIPLINED) | **49** | 83 | 83 | 88 |

Bold = the builds that commander's mix counters: they run below its other builds by LOCKDOWN 21 points, DECOY 33,
OVERWATCH 20, SIEGE 12 (two-way residuals -15, -20, -9, -8). LOCKDOWN stays the hardest commander (greedy 35%).

Targets: archetypes within 20 points MET (66-76, spread 10, mean 72); every counter drop over 20 MET (23-45); every
archetype beats rarity-only (46) MET; random 4% and no-picks 0% MET; greedy losses 92% in the last third MET; archetype
integrity lost 0.72-0.98, all under 1.0 MET; each commander's mix hurts the builds it counters MET; clean exits before
the last wave starts: archetypes 16-39% (round 11b before the rebalance: 45-61%), greedy 17%, so most clean exits come
in the final push again. Smart 81% / 0.55 (reported only).

## Round 11: burn on depth, commander mixes, outposts feed the push (designer 2026-12-17, DECISIONS "Mock P round 10d sheet (CRITICS_P10): designer answers")

1. **Burn on depth (answer 1 A).** The SMOKE / THERMITE / WIPE / SCORCH families (their levers, cards, capstones, the BURN
   piece and the BURN doctrine) are gone; every class now has three families. Every family's step 2 adds "-8% burn needed"
   (`DEPTH_CUT.step2`) and its capstone "-12%" more (`DEPTH_CUT.cap`), on top of its own effect; the offer text says so
   ("adds: ..., -8% burn needed"). The base cut (85% needed) stays. FORENSICS still trims only the upgrade cuts, so it
   counters any deep build. **Pyre retires**: going deep in any family is the burn build now (the deepen bot stands in
   for it); the step1burn probe retires with the burn families.
2. **Hunters count only when routed (answer 2 A).** A HUNTER that finishes its hunt escapes uncounted (logged; `huntEscapes`).
3. **Outpost takers rejoin the last wave (answer 3 A).** A unit that takes an outpost leaves and comes back in the FINAL
   PUSH at that outpost (drawn there at the last pause; it stays one of the raid's units, so routing it there burns its
   share). In the final push itself a taker takes the outpost and walks on. The wave track's last cell reads
   "W10 PUSH 7 +2"; the node state has `finalPush {size, rejoin, text}`.
4. **Commander mixes (answer 4 A).** `CMD_MIX`: LOCKDOWN HARDENED + DISCIPLINED, DECOY NAV + FORENSICS, OVERWATCH
   SPRINTER + NAV, SIEGE SWEEPER + SPRINTER. With chance `CMD_LEAN` 0.85 a squad's majority is one of them (in turn), at
   `CMD_SHARE` 0.6 of the squad; else the seeded rotation of the other counters. Fixed per commander, never the build.
   Shown with the commander at setup (card and chip tooltips), in the tray and in the legend; `state().commander.favoredMix`.
5. **Held units lose a little morale (answer 5 A, "make it very low").** `HELD_MORALE` 0.05 per tick a unit is stopped
   or slowed (no armor, no doctrine; MARK / OVERWATCH scale it; a slowed SPRINTER loses 15% of it; DISCIPLINED ignores its
   share). Per raid that is 1-6 morale over ~25 units: time builds still want an attacker.
6. **Free moves stay (answer 6 B).** Fixes: `state().pause` now equals the log's PAUSE n; picked offers leave the table
   (page and node state).
7. **Rebalance (levers).** `BURN_MIN` 0.5 -> 0.65 (with four depth cuts an archetype reached the 50% floor: archetypes ran
   76-94% clean, most of it before the last wave, and NAV / SPRINTER / SWEEPER barely bit); `DISC_ARMOR` 0.75 -> 0.7
   (LOCKDOWN leans on DISCIPLINED); `FAM.SIGNAL.MORALE` [2, 1] -> [2.5, 1.2] (Labyrinth); `FAM.BLAST.MORALE` [0, 0.4] ->
   [0, 0.3] (Trapper); `FAM.FOLLOW-UP / JAM.MORALE` [0.4, 0.2] -> [0.35, 0.17] (Stasis, which gained most from held morale).
8. **check.js** adds R11.1 (families gone, depth cuts per family, offer text, BURN_MIN, retired bots), R11.2 (finished
   hunters escape), R11.3 (rejoin, unit total, final-push takers walk on, drawn routes, node state), R11.4 (mix lean
   82% of led squads, fixed per commander, never the build, page and node state), R11.5 (held morale, DISCIPLINED, seeded
   replay, lever off) and R11.6 (pause number, offers clear).

## Round 11 bench (`node bal.js 24 --smart 8`, HEAT 2, 288 raids per bot; smart 96)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % | burned share R / G / P | burn needed | depth cuts | no-cut clean | push | clean before the last wave starts |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| random | 5% | | | 11 / 2 / 2 | 6.41 | 5/7/21/28/38 | 17/41/41 | 30 / 35 / 30 | 80% | 0.8 | 1% (127) | +1.43 | 7% |
| greedy | 55% | | | 63 / 58 / 45 | 1.33 | 55/24/16/4/0 | 0/9/91 | 63 / 64 / 63 | 69% | 3.0 | 0% (9) | +1.39 | 17% |
| rarity-only | 58% | | | 73 / 60 / 41 | 1.33 | 58/22/14/5/0 | 0/11/89 | 69 / 68 / 66 | 74% | 1.9 | 17% (24) | +1.33 | 11% |
| deepen | 63% | | | 69 / 66 / 54 | 1.14 | 63/19/15/3/0 | 0/12/88 | 64 / 65 / 64 | 68% | 3.4 | 0% (2) | +1.34 | 21% |
| spread | 50% | | | 60 / 65 / 25 | 1.52 | 50/28/18/4/0 | 0/5/95 | 75 / 78 / 72 | 84% | 0.1 | 48% (256) | +1.44 | 0% |
| Labyrinth | 69% | 48% (NAV) | 21 | 64 / 81 / 63 | 0.75 | 69/20/9/1/0 | 0/4/96 | 64 / 70 / 67 | 67% | 4.2 | (none) | +1.48 | 4% |
| Glacier | 71% | 35% (SPRINTER) | 35 | 69 / 81 / 63 | 0.65 | 71/21/7/1/0 | 0/6/94 | 66 / 69 / 66 | 67% | 4.2 | (none) | +1.32 | 12% |
| Trapper | 74% | 28% (SWEEPER) | 46 | 80 / 76 / 66 | 0.63 | 74/18/6/1/0 | 0/8/92 | 66 / 68 / 66 | 67% | 4.2 | (none) | +1.40 | 7% |
| Stasis | 72% | 18% (HARDENED) | 54 | 75 / 69 / 72 | 0.88 | 72/15/10/1/1 | 0/11/89 | 65 / 66 / 67 | 67% | 4.1 | (none) | +1.69 | 13% |
| Terror | 74% | 45% (DISCIPLINED) | 30 | 83 / 78 / 61 | 0.72 | 74/16/7/2/0 | 0/15/85 | 66 / 68 / 64 | 67% | 4.2 | (none) | +1.26 | 25% |
| smart (oracle) | 91% | | | 94 / 91 / 88 | 0.29 | 91/6/1/2/0 | 0/22/78 | 69 / 73 / 73 | 70% | 2.1 | 33% (3) | +1.22 | 21% |
| no picks | 0% | | | 0 / 0 / 0 | 4.93 | 0/2/65/32/1 | 0/11/89 | 45 / 49 / 47 | 85% | 0 | 0% (288) | +1.61 | 0% |

"depth cuts" = family steps that cut the burn needed (a step 2 or a capstone; four = two families at their capstones);
"push" = units that took an outpost and rejoined the final push, per raid. Controls: signs off 52% (signs worth 3 points
to greedy), outposts off 63% (outposts cost greedy 7 points).

**Build x commander** (clean %, neutral rows by commander; 72 raids a cell):

| build | LOCKDOWN (HARDENED + DISCIPLINED) | DECOY (NAV + FORENSICS) | OVERWATCH (SPRINTER + NAV) | SIEGE (SWEEPER + SPRINTER) |
|---|---|---|---|---|
| greedy | 36 | 58 | 64 | 63 |
| Labyrinth (NAV) | 54 | **65** | **67** | 90 |
| Glacier (SPRINTER) | 67 | 86 | **53** | **78** |
| Trapper (SWEEPER) | 63 | 78 | 82 | **74** |
| Stasis (HARDENED) | **35** | 82 | 81 | 90 |
| Terror (DISCIPLINED) | **40** | 85 | 85 | 88 |

Bold = the builds that commander's mix counters. Under each commander they do worse than its other builds: LOCKDOWN 24
points, DECOY 17, OVERWATCH 23, SIEGE 14 (two-way residuals, build strength and commander difficulty taken out: -15,
-11, -12, -9). LOCKDOWN is the hardest commander for every build (greedy 36%): DISCIPLINED hits every build, since routs
are the only burn.

Targets: archetypes within 20 points MET (69-74, spread 5); every counter drop over 20 MET (21-54); every archetype beats
rarity-only (58) MET; random 5% and no-picks 0% MET; greedy losses 91% in the last third MET; archetype integrity lost
0.63-0.88, all under 1.0 MET; each commander's mix hurts the builds it counters MET (above). Smart 91% / 0.29 (reported
only). Outpost push: +1.3-1.7 units per raid rejoin the final push. Every clean exit comes in the middle of a wave;
before the last wave even starts: greedy 17%, archetypes 4-25% (Labyrinth 4, Trapper 7, Glacier 12, Stasis 13, Terror
25), so most clean exits still come in the final push.

## Round 10e: the burn pick stays optional (designer 2026-12-17, DECISIONS "Burn pick stays optional: base cut")

Designer: "Raids should be punishing, but I guess forcing a choice isn't a choice."

1. **A base cut on every board.** New lever `BURN_BASE_CUT` 0.15: a board with no burn picks needs 85% (`BURN_TARGET`
   1.0 - 0.15) of the raid's units routed or hunted out. FORENSICS never trims the base cut; it trims only the upgrade cuts
   (burn families, capstones, doctrine). The page shows it plainly: the bar mark reads "BURN NEEDED 85%" at start, the setup
   banner says "burn needed 85% (no burn pick needed: burn upgrades lower it more)", and the help and the legend give the
   start share and the base cut. The node state adds `burn.baseNeeded` and `burn.baseCut`.
2. **No forced burn pick in the bench bots.** The round 10d `ARCH_BURN` / `GREEDY_BURN` / `BURN_WANT` flags are gone. The
   archetype and greedy bots value a burn offer only as their own weights say (Pyre's families are all burn, so Pyre still
   takes them; the other archetypes still score an off-family burn pick 3 below their other off-family picks).
3. **Flatter burn steps (critic round 10d: four step-1 burns were near a lock).** Burn families `FAM.SMOKE / THERMITE /
   WIPE / SCORCH.BURN` [15, 0.5] -> [1.5, 2.4]: at C a first pick is -2.2%, the second adds -3.1%, the third -8.2% (plus
   the -4% capstone). One family to its capstone (-17.5%) beats four first picks across the families (-8.9%). New probe bot
   **step1burn** takes the first pick of every burn family it is offered, else plays greedy: 33% clean vs greedy 52%.
4. **Rebalance (levers).** `FORENSICS_CUT` 0.2 -> 0.6 and `FORENSICS_MIN` 0.2 -> 0.1. The base cut is never trimmed and
   the burn cuts come later in a stack, so at 0.2 Pyre lost nothing to FORENSICS (-4); 0.5 gave 18 and 0.6 gives 32.
   `FAM.FOLLOW-UP / JAM.MORALE` [0.3, 0.14] -> [0.4, 0.2]: Stasis was the weakest build and had the worst integrity
   (1.28) once the forced burn pick was gone. `FAM.CHILL / VIRUS.OVER` 0.075 -> 0.065: Glacier led at 78%.
5. **Base cut value.** Measured at 12 deals per cell: 10% gave archetypes 37-65% (Stasis 37%, integrity 1.65); 20% gave
   archetypes 63-83% with Pyre's counter drop only 13 and rarity-only 55%. 15% is the one value where every target can be
   met with small family trims, and where most clean exits still come in the last wave (punishing raids).
6. **check.js** adds R10e.1 (85% with no picks; FORENSICS trims only the upgrade cuts; the page shows the base cut),
   R10e.2 (no bench bot is forced to a burn pick) and R10e.3 (burn steps rise; depth beats four first picks). R10.1 now
   accepts a routed unit that is still walking home when the raid ends mid-wave (clean exits mid-wave are common now).

## Round 10e bench (`node bal.js 24 --smart 8`, HEAT 2, 288 raids per bot; smart 96)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % | burned share R / G / P | burn needed | burn picks | no-burn-pick clean |
|---|---|---|---|---|---|---|---|---|---|---|---|
| random | 1% | | | 1 / 1 / 1 | 6.52 | 1/6/27/31/34 | 20/47/33 | 27 / 39 / 31 | 82% | 1.1 | 0% (80) |
| greedy | 52% | | | 47 / 60 / 49 | 1.50 | 52/28/16/4/0 | 1/13/86 | 68 / 72 / 70 | 78% | 1.5 | 52% (95) |
| rarity-only | 47% | | | 46 / 49 / 45 | 1.58 | 47/31/18/4/0 | 1/10/90 | 69 / 70 / 70 | 79% | 1.8 | 31% (29) |
| step1burn | 33% | | | 34 / 31 / 32 | 2.03 | 33/37/25/5/0 | 1/13/86 | 58 / 62 / 61 | 72% | 4.1 | 0% (1) |
| Labyrinth | 67% | 36% (NAV) | 31 | 64 / 78 / 58 | 0.85 | 67/22/10/2/0 | 0/5/95 | 80 / 82 / 80 | 84% | 0.2 | 66% (240) |
| Glacier | 66% | 26% (SPRINTER) | 40 | 67 / 77 / 54 | 0.77 | 66/26/6/1/0 | 0/4/96 | 80 / 83 / 81 | 85% | 0.1 | 66% (265) |
| Trapper | 76% | 27% (SWEEPER) | 49 | 84 / 86 / 56 | 0.57 | 76/18/6/1/0 | 0/3/97 | 83 / 84 / 82 | 85% | 0.1 | 75% (265) |
| Stasis | 68% | 7% (HARDENED) | 61 | 55 / 81 / 68 | 0.89 | 68/18/12/2/0 | 0/7/93 | 78 / 82 / 80 | 85% | 0.1 | 67% (265) |
| Terror | 72% | 38% (DISCIPLINED) | 34 | 80 / 75 / 59 | 0.98 | 72/14/10/4/0 | 1/16/83 | 81 / 80 / 77 | 85% | 0.0 | 72% (288) |
| Pyre | 64% | 32% (FORENSICS) | 32 | 43 / 80 / 69 | 0.85 | 64/27/8/1/0 | 1/24/75 | 48 / 53 / 51 | 52% | 5.8 | (none) |
| smart (oracle) | 85% | | | 84 / 91 / 81 | 0.41 | 85/10/2/1/1 | 7/7/86 | 77 / 82 / 78 | 79% | 1.6 | 83% (18) |
| no picks | 0% | | | 0 / 0 / 1 | 3.97 | 0/22/65/12/0 | 0/11/88 | 52 / 57 / 57 | 85% | 0 | 0% (288) |

Targets: archetypes within 20 points MET (64-76, spread 12); every counter drop over 20 MET (31-61); every archetype beats
rarity-only (47) MET; random 1% and no-picks 0% (1 of 288) MET; greedy losses 86% in the last third MET; archetype
integrity lost 0.57-0.98, every one under 1.0 (round 10d max 1.22). **No-burn-pick builds** (greedy, rarity-only, deepen,
spread and the archetypes, neutral corp): 66% clean (1012 of 1538 raids that ended with no burn pick), so a burn pick is
optional. Taking every first burn pick (step1burn) is now 19 points below greedy, not a lock. Smart 85% / 0.41 (reported
only). Every clean exit lands before the last wave wraps up; before the last wave even starts: Pyre 99%, deepen 18%,
greedy 14%, the other archetypes 0-1%.

## Round 10d: hunters burn, no FIXER base cut (designer answers 2026-12-17, DECISIONS "Mock P round 10c questions")

1. **Hunters count as burned (answer 1 B).** A HUNTER that reaches its rooftop, switches the installation off and leaves
   burns 1 / (every unit of the raid), like a rout (logged "it counts as burned"; DECOY ghosts never burn). Only outpost
   takers escape uncounted.
2. **No FIXER base cut (answer 2 B).** `FIX_CUT` and the SCORCH capstone's "x3 on the FIXER base cut" (`CAP.SCORCH_X`)
   are gone; SCORCH's capstone now reads "-4% burn needed more", like the other three burn capstones. A board with no burn
   picks needs 100% (every unit routed or hunted out): only upgrades (burn families, their capstones, the BURN doctrine)
   lower the burn needed.
3. **Rebalance (levers).** Burn families `FAM.SMOKE / THERMITE / WIPE / SCORCH.BURN` [0, 1.6] -> [15, 0.5] (a first pick
   is -15% burn needed: the slack the outposts take); burn capstones `CAP.*_CUT` 0.05 -> 0.04; `DOCTRINE.BURN` 0.04 -> 0.01
   (a doctrine stays weaker than a capstone); `BURN_MIN` 0.4 -> 0.5; `STACK_CURVE` [0.4, 1.6, 4, 8] -> [0.3, 1.6, 5, 9]
   (depth over breadth: rarity-only had caught the archetypes); `FAM.SIGNAL.MORALE` [1.2, 0.7] -> [2, 1] and
   `FAM.DELAY.COUNT` [1, 0.4] -> [1, 0.3] (MISDIRECT leans on its signs, so NAV counters it); `DISC_ARMOR` 0.6 -> 0.75
   (DISCIPLINED counters BREAK); `WAVE.difficulty` 0.5 -> 0.45. **New piece:** `FAM.BLAST.MORALE` [0, 0.4] (each trap
   freeze also takes that much morale: the TRAP build had no way to rout; it only adds to a number).
4. **Bench bots (bal.js).** With no base cut a build that never takes a burn pick cannot leave clean while any outpost is
   taken, so the human-proxy bots now read the NEEDED mark: while it stands above `BURN_WANT` 0.8 the archetype bots
   (`ARCH_BURN` 200) and greedy (`GREEDY_BURN` +10) take a burn offer first; below it they play as before (archetypes
   still avoid burn, -3). rarity-only, deepen, spread, random and smart are unchanged. Bench flags: `--arch-burn N`,
   `--burn-want X`, `--greedy-burn N`.

## Round 10d bench (`node bal.js 24 --smart 8`, HEAT 2, 288 raids per bot; smart 96)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % | burned share R / G / P | burn needed |
|---|---|---|---|---|---|---|---|---|---|
| random | 2% | | | 1 / 2 / 3 | 6.61 | 2/6/24/31/37 | 21/48/32 | 26 / 39 / 31 | 86% |
| greedy | 47% | | | 45 / 49 / 48 | 1.51 | 47/31/18/3/0 | 1/18/82 | 58 / 61 / 60 | 67% |
| rarity-only | 45% | | | 50 / 49 / 36 | 1.60 | 45/30/20/4/0 | 1/10/89 | 68 / 69 / 69 | 78% |
| Labyrinth | 71% | 43% (NAV) | 27 | 65 / 85 / 63 | 0.77 | 71/19/8/2/0 | 0/11/89 | 70 / 76 / 73 | 75% |
| Glacier | 62% | 35% (SPRINTER) | 27 | 65 / 66 / 56 | 0.97 | 62/26/9/3/0 | 1/12/87 | 72 / 73 / 70 | 76% |
| Trapper | 68% | 19% (SWEEPER) | 49 | 72 / 71 / 61 | 0.81 | 68/21/10/1/0 | 0/11/89 | 71 / 74 / 72 | 76% |
| Stasis | 57% | 12% (HARDENED) | 44 | 54 / 55 / 60 | 1.22 | 57/29/10/4/0 | 1/10/90 | 68 / 70 / 72 | 76% |
| Terror | 65% | 24% (DISCIPLINED) | 42 | 67 / 72 / 57 | 1.15 | 65/18/12/4/0 | 1/17/82 | 70 / 74 / 69 | 77% |
| Pyre | 57% | 30% (FORENSICS) | 27 | 45 / 76 / 50 | 1.00 | 57/34/7/2/0 | 1/20/79 | 48 / 54 / 54 | 55% |
| smart (oracle) | 85% | | | 88 / 88 / 81 | 0.43 | 85/8/4/1/1 | 7/21/71 | 62 / 69 / 68 | 66% |
| no picks | 0% | | | 0 / 0 / 0 | 4.95 | 0/5/60/34/1 | 0/11/88 | 52 / 57 / 57 | 100% |

Targets: archetypes within 20 points MET (57-71, spread 14); every counter drop over 20 MET (27-49); every archetype beats
rarity-only (45) MET; random 2% and no-picks 0% MET; greedy losses 82% in the last third MET. Archetype integrity lost
0.77-1.22 (accepted just over 1.0, designer 3A; the round 10c max was 1.31): over 1.0 for Stasis 1.22 and Terror 1.15
only. Smart 0.43 (reported only). Every clean exit lands before the last wave wraps up; before the last wave even starts:
Pyre 95%, greedy 54%, the other archetypes 7-14%.

## Round 10c: the evidence burns by routs (designer 2026-12-17, replaces the round 10b spec)

Designer: "maybe we alter burn to be based on enemy morale. 100 percent is deter all enemies. Upgrades help to reduce
the number needed to repel. That makes more sense than burn per tick rate." and "I dont want to call it deter, but still
evidence burn." Round 10b (1/N per wave) was started and dropped for this.

1. **No time burn.** The clock, `burnX` and every per-tick burn are gone. The EVIDENCE BURN bar rises only when a corp
   unit routs (morale 0): each rout burns 1 / (every real unit of the raid), a total known at raid start from the fixed
   wave rules (hunters included, DECOY ghosts not). Outpost takers and hunters that leave never count.
2. **Burn needed.** `BURN_TARGET` 1.0 (every unit) minus the burn cuts, never under `BURN_MIN` 0.4: each burn family
   (SMOKE, THERMITE, WIPE, SCORCH) reads "-X% burn needed" (`FAM.*.BURN`, 1% a unit), the SMOKE / THERMITE / WIPE
   capstones "-5% burn needed more", SCORCH "x3" on the FIXER base cut, each FIXER installation -15% (`FIX_CUT`), the
   BURN doctrine -4%. Every FORENSICS not routed (on the map, or got away) trims the cuts x0.8 (`FORENSICS_CUT` 0.2, floor
   0.2); routing it lifts its trim. The bar shows the NEEDED mark and the tier marks under it.
3. **Endings.** CLEAN EXIT the moment the burn reaches the share needed (mid-wave or at a wave's end). A unit at the site,
   or the last wave ending short, sets the tier from the share of the needed burn still to go ((needed - burned) /
   needed) on the same ladder; integrity lost = that share x 10, rounded up. A loss in waves 1-2 on 8+ wave maps is an
   operative.
4. **Rebalance (rule changes).** Routs now carry the whole raid, so the axes that only bought time get morale: FOLLOW-UP
   and JAM stops take +morale per stop (`MORALE` [0.3, 0.14]), CHILL and VIRUS +0.075 x strength morale per tick on the
   units they slow (`OVER`; a SPRINTER takes 15% of it, as with slows), a unit that takes a SIGNAL sign loses morale
   (`MORALE` [1.2, 0.7]). Burn families -1.6% x strength, BLAST freeze 2.5 / traps 0.9 x strength, DELAY detour traps
   [1, 0.4], REWIRE rate 0.9, HOT 0.12, `DISC_ARMOR` 0.6, `WAVE.difficulty` 0.5.

## Round 10c bench (`node bal.js 24 --smart 8`, HEAT 2, 288 raids per bot; smart 96)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % | burned share R / G / P | burn needed |
|---|---|---|---|---|---|---|---|---|---|
| random | 3% | | | 3 / 1 / 4 | 6.94 | 3/3/23/33/38 | 21/49/30 | 22 / 30 / 24 | 70% |
| greedy | 49% | | | 43 / 58 / 46 | 1.68 | 49/24/23/5/0 | 0/11/89 | 57 / 62 / 58 | 67% |
| rarity-only | 45% | | | 45 / 51 / 41 | 1.70 | 45/30/20/5/0 | 0/10/90 | 58 / 62 / 58 | 68% |
| Labyrinth | 65% | 37% (NAV) | 28 | 51 / 89 / 55 | 1.09 | 65/19/14/2/1 | 1/4/95 | 64 / 71 / 64 | 71% |
| Glacier | 58% | 25% (SPRINTER) | 32 | 57 / 67 / 49 | 1.12 | 58/27/14/1/0 | 0/4/96 | 66 / 69 / 65 | 72% |
| Trapper | 55% | 15% (SWEEPER) | 40 | 56 / 76 / 33 | 1.31 | 55/25/17/2/0 | 0/2/98 | 65 / 69 / 62 | 72% |
| Stasis | 62% | 9% (HARDENED) | 53 | 51 / 69 / 66 | 1.20 | 62/18/18/2/0 | 0/7/93 | 65 / 67 / 66 | 72% |
| Terror | 72% | 47% (DISCIPLINED) | 26 | 77 / 78 / 61 | 0.96 | 72/14/11/3/1 | 0/13/88 | 69 / 70 / 64 | 72% |
| Pyre | 69% | 38% (FORENSICS) | 32 | 66 / 79 / 64 | 0.80 | 69/22/5/3/0 | 0/30/70 | 39 / 43 / 43 | 43% |
| smart (oracle) | 86% | | | 84 / 91 / 84 | 0.39 | 86/9/3/1/0 | 8/0/92 | 65 / 70 / 69 | 68% |
| no picks | 0% | | | 0 / 0 / 0 | 4.17 | 0/23/61/16/0 | 0/11/89 | 43 / 48 / 46 | 72% |

Targets: archetypes within 20 points MET (55-72, spread 17); every counter drop over 20 MET (26-53); every archetype
beats rarity-only (45) MET; random 3% and no-picks 0% MET; greedy losses 89% in the last third MET. **Archetype
integrity lost under 1.0 (designer 3A): MET for Terror 0.96 and Pyre 0.80, MISSED for Labyrinth 1.09, Glacier 1.12,
Stasis 1.20, Trapper 1.31.** Smart 0.39 (reported only).

When the clean exit comes (`node bal.js 8`): every clean exit lands before the last wave wraps up (the needed share,
about 70%, is reached during the last wave). Before the last wave even starts: Pyre 100% (needed 43%), greedy 14%,
Terror 3%, the other archetypes 0%. Short last waves (every wave held, burn short) are 0-5% of losses; the rest are
arrivals.

## Round 10: what changed (MOCKS.md "Mock P round 10", designer answers DECISIONS 2026-12-17)

Designer: "We should just let each wave fully play out (either return to base due to morale loss or reach the
target/outpost), and only pause between." and "The penalty ladder starts full, meaning a loss in wave 1 should trigger
all the penalties."

1. **Waves play out.** Start runs wave 1 with no pause. A wave lasts until every unit has routed home (morale 0: it
   walks back to its entry at `ROUT_SPEED` and leaves; no rally), taken an outpost (it leaves) or reached the site (the
   raid ends). Waves never overlap; nothing carries over. RIVER 10, GRID 8, PLAZA 7 waves (9 / 7 / 6 pauses). The last
   wave played out with no arrival is a CLEAN EXIT, like the burn finishing. The wave-mark and final-push levers
   (`PUSH_AT`, `WAVE_MARKS`, `MIN_GAP`, `FIRST_ARRIVAL_MIN`, `SCRUB_LAND`, the rally levers, `DEEPEN`) are gone.
2. **Ladder pacing.** Each layout has a bare burn `clock` (ticks for the bare burn of all the evidence: RIVER 480,
   GRID 420, PLAZA 320) and `burnX`, the clock's rate per wave (x1 for the first waves, up to x3.6-4 in the last: a
   flat rate per tick within a wave; FORENSICS does not cut it). On a no-upgrade board 95%+ is unburned after wave 1
   and the median after wave 3 is 5% burned (check.js R10.2), so an early arrival sets every penalty.
3. **No base signs** (`SIGN_N` 0): signs come only from SIGNAL picks. (A lever typo in round 10's first cut had hidden
   `SIGN_ADD_MAX` / `SIGN_SITE_GAP` inside a comment; fixed, checked.)
4. **Offer pool.** One offer per class, drawn from the class pool: every deck family at its next step. Taking an option
   moves that family to its next step, up to its capstone (`FAM_CAP` = `CAP_AT` = 3); a step that adds nothing (capped)
   is never offered. Rarity floor from a seeded deck card of that family; `DUP_TILT` weights the draw. The deepen
   offer is gone. `CAP_GUARANTEE: { half, last }` (default OFF) offers the capstone of the deepest held family at the
   halfway pause and the last pause; `bal.js` reports capstone reach with it off and on.
5. **Tower hunters** (`HUNTER: { from: 2, every: 2, n: 1, waves: 2 }`, `UNIT.HUNTER` morale): in the wave rules from
   wave 3, every second wave, one non-majority slot is a HUNTER (gold, T). It walks to the nearest working
   installation's rooftop junction (Dijkstra from where it stands, ties by installation id), switches it off for that
   wave and 2 more, and leaves. Its route is drawn at the pause; it reads only where installations stand.
6. **Fixes from CRITICS_P9.** Offers say what the pick adds (`adds: ...`, the step, CAPSTONE); never a capped pick;
   HARDENED immunity counts from the start of its stop; the SIEGE note reads "trap freezes on corp units last x0.5" and
   the trap log prints the freeze each victim actually took plus "(SIEGE: x0.5)"; R7.7 repaired; the FOLLOW-UP capstone
   spreads the pin only, as its text says (the shot had been spreading too).
7. **Rule changes for the balance pass.** Every class can rout now (a wave only ends by routs): a trap freeze also takes
   `TRAP_MORALE` 2 morale, a base jam `HACK_MORALE` 1.5; the base shot hits a stopped unit too (the pin lands only on a
   walking one). Base stops lighter (`GUN_PIN` 1, `HACK_JAM` 3 every 6, `STOP_STREET` 12), `GUN_MORALE` 3,
   `DISC_ARMOR` 0.5, `FORENSICS_CUT` 0.3 (a FORENSICS is on the map only in its own wave now), `WAVE.difficulty` 0.6,
   flatter middle waves and a steep last third; family trims (FOLLOW-UP / JAM stop, HOT, AIM, HAYWIRE) and raises
   (CHILL / VIRUS slow, BLAST, SIGNAL area).
8. **Bench proxies.** The human proxy rebuilds its board at each pause (watch a wave, then adjust), puts a GUNNER on
   any drawn route that has none, and seats HACKERs on busy streets (no base signs); Labyrinth uses wall-side hackers.

## Round 10 bench (`node bal.js 24 --smart 8`, HEAT 2, 24 deals x 12 cells = 288 raids per bot; smart 96)

| bot | clean | vs counter | drop | RIVER / GRID / PLAZA | integrity lost | tiers C/I/E/H/O % | losses by wave third E/M/L % |
|---|---|---|---|---|---|---|---|
| random | 0% | | | 0 / 1 / 0 | 7.17 | 0/3/13/43/41 | 23/58/19 |
| greedy | 36% | | | 46 / 40 / 23 | 2.89 | 36/17/25/19/3 | 0/14/86 |
| rarity-only | 33% | | | 44 / 34 / 21 | 2.95 | 33/19/25/20/3 | 0/12/88 |
| Labyrinth | 57% | 20% (NAV) | 37 | 56 / 78 / 38 | 1.77 | 57/13/19/9/2 | 2/14/85 |
| Glacier | 51% | 10% (SPRINTER) | 41 | 65 / 42 / 47 | 1.68 | 51/24/15/9/1 | 0/18/82 |
| Trapper | 53% | 6% (SWEEPER) | 47 | 67 / 54 / 40 | 1.70 | 53/20/14/10/2 | 1/8/91 |
| Stasis | 53% | 4% (HARDENED) | 49 | 50 / 50 / 59 | 1.49 | 53/27/15/4/1 | 0/11/89 |
| Terror | 70% | 47% (DISCIPLINED) | 23 | 75 / 74 / 61 | 1.67 | 70/4/9/13/4 | 0/17/83 |
| Pyre | 68% | 39% (FORENSICS) | 29 | 91 / 54 / 58 | 0.99 | 68/19/8/5/0 | 0/33/67 |
| smart (oracle) | 68% | | | 72 / 72 / 59 | **1.28** | 68/14/10/6/2 | 6/13/81 |
| no picks | 0% | | | 0 / 0 / 1 | 6.13 | 0/1/32/60/7 | 0/16/84 |

Targets: archetypes within 20 points MET (51-70, spread 19); every drop vs its counter over 20 MET (23-49); every
archetype beats rarity-only MET; random and no-picks under 10% MET; half of greedy's losses in the last third MET
(86%); **smart integrity lost under 1.0 MISSED (1.28)**. Integrity lost counts the tier (clean 0 ... operative 4).

Capstone reach (a capstone of the build's own families; greedy: any), pool only -> with `CAP_GUARANTEE` half + last:
greedy 58% (0.7 caps) -> 92% (1.5); every archetype 99-100% either way (1.6-2.0 caps -> 1.7-2.2). Clean exits barely
move with the guarantee (greedy 36 -> 41, archetypes -4 to +4), so the pool alone already delivers capstones to a
committed build; the guarantee mostly helps an uncommitted drafter.

Hunters: about 2 a raid; they cause 58-67% of the installations switched off (the rest is LOCKDOWN), every bot.
Tier spread (greedy): clean 36, integrity 17, elites 25, health 19, operative 3.

Why smart misses: the oracle (lapse 0.25, two-future foresight) is no stronger than the committed archetypes in this
structure (a random pool draw caps what foresight can find; it commits to nothing: cap-reach 25%). Lowering the corp
further lifts every bot together; the archetype spread and counter drops hold, but random and no-picks stay near 0, so
there is room. Left for the designer: tune the corp down for an under-1.0 ceiling, or judge the ceiling on the
archetypes (Pyre 0.99, Stasis 1.49).

## Round 9: what changed (MOCKS.md "Mock P round 9", designer answers DECISIONS 2026-12-17)
Governing rule (designer): "We dont want players to have to open a calculator to understand what each thing is doing.
Either adds to a number, multiplies a number, or adds an effect. That is primarily all anything in the raid should do."
And: "Raids are not won, ever. In that you dont save the site from capture. You are just desperately trying to hold off
the forces till you leave clean."

1. **Simple effects.** Every piece reads "+N x", "xN y" or "adds: z". RAMP (growing per tick) is gone; the burn is a flat
   rate per tick ("Burn is just a value per tick rate. Some upgrade may increase that rate."): each burn family adds a
   flat rate while its class has a working installation; the FIXER scrub is a flat rate per working FIXER; no
   per-unit, per-wall or quiet-street formula is left. Capstones, combos and doctrines are all "adds:" or "xN".
2. **Traps, not walls.** "Walls removed and folded into freeze and slow and never stops": the SAPPER lays TRAPS on
   streets. The first unit to cross an armed trap is FROZEN for TRAP_FREEZE (3) ticks; the trap re-arms after TRAP_CD
   (6). Upgrades add traps (BLAST, DELAY detour traps), freeze time (BLAST) or a slow field round its traps (VIRUS).
   Nothing stops a unit for good, the site is never sealed. BREACHER is now SWEEPER (sets traps off without being
   frozen); the Fortress archetype is now Trapper. SIEGE halves trap freezes; LOCKDOWN traps never re-arm.
3. **Signs are the maze.** ("Signs force reroute giving us the maze effect", "The fun is constructing the maze and free
   movement allows for that.") A sign may stand next to the site; never on the site, the final push's spawn junctions
   (its entries) or the outposts. Only a NAV itself ignores signs (no street shield for its squad mates). Moving a
   HACKER takes its signs down (logged); moves stay free.
4. **Scary outposts.** ("Outpost spawning should scare the player.", "Outpost should always be closer than other entry
   points.") WAVE_ADVANCE is gone: only the front entries and taken outposts spawn. Every outpost is nearer the site
   than any entry (checked on the unhindered walk). The share of a squad that enters at taken outposts rises:
   OUTPOST.share 0.2 + 0.06 per wave, at most 0.6.
5. **Depth beats breadth unless countered.** ("Want depth to pay off more than breadth but only if not countered.")
   STACK_CURVE [0.4, 1.6, 4, 8, 14] for 1..5 picks (steps +1.2, +2.4, +4, +6), FAM_CAP 5, STR_MAX 45, caps enforced
   (STOP_MAX 16, FREEZE_MAX 16, SLOW_FLOOR 0.2, SIGN_ADD_MAX 8) and the stat text shows the capped value. A family at its
   cap is never offered. DOCTRINES: holding a family in all 4 classes unlocks one cross-class doctrine for the axis with
   the most picks (designer: "F isnt bad as our capstone or a sort of capstone for breadth builds"); each is weaker than
   a depth capstone.
6. **Outcome tiers** replace win / loss: 0 evidence unburned when a unit gets in (or the burn finishes first) = CLEAN
   EXIT; under 25% = HQ integrity loss; 25%+ = also the next netrun has more elites; 50%+ = also the next netrun starts
   at 75% health; 75%+ = also an operative is lost ("at 75 percent if the target is reached, we lost that HQ integrity
   but also lose an operative and the other thresholds..."). The burn bar shows the 25 / 50 / 75 marks; the end screen
   names the tier and the penalties; no "won" wording anywhere.
7. **HEAT 1-4** scales the corp curve (squad size x0.75 / 1 / 1.25 / 1.5, morale x0.85 / 1 / 1.15 / 1.3, speed
   x0.95 / 1 / 1.05 / 1.1). The bench reference is HEAT 2 ("one raid of about 4 in the campaign each getting harder").
8. **Node API**: the capstone flag sits at CAP_AT (3); offers carry the card's own stat only (no stack result).

Other levers moved: the wave speed curves are steep (early squads crawl; with WAVE_ADVANCE gone their stake is the
outposts they take; the final push is fast); SCRUB_LAND 0 -> 1.5 (the bare burn ends 1.5 wave gaps after the push
mark's tick, so a board must hold the final push); FORENSICS is one multiplier while any is on the map (cut 0.5), not
per unit; HARD_IMMUNE 12 -> 24; every family's first-pick intercept is small and its slope steep.

### Family effects (one line each, at strength 1; capstone at pick 3)
- **FOLLOW-UP** (GUNNER, STOP): stop +1.4 ticks, +1 unit per use, cooldown 2; capstone (pick 3) adds: the base pin hits every unit on the target's street
- **HOT** (GUNNER, BREAK): +0.35 morale per tick on its streets; capstone (pick 3) adds: the base shot leaves PANIC (0.6 morale per tick for 3 ticks)
- **AIM** (GUNNER, BREAK): +2.5 morale per shot, 12% chance of x2, reach +2, cooldown 2; capstone (pick 3) adds: the base shot always crits (x2 morale)
- **SMOKE** (GUNNER, BURN): +0.003 burn per tick; capstone (pick 3) adds: every base shot burns +0.03 evidence
- **DELAY** (SAPPER, MISDIRECT): +1 detour trap; capstone (pick 3) adds: every trap of this class also turns the frozen unit back (a detour)
- **BLAST** (SAPPER, TRAP): freeze +1.2 ticks, +1 trap; capstone (pick 3) adds: a trap freezes every unit on its street, not just the first
- **VIRUS** (SAPPER, SLOW): slow +9%, lingers +1.2 ticks, reach +1; capstone (pick 3) adds: a unit a trap froze stays slowed 6 ticks after
- **THERMITE** (SAPPER, BURN): +0.003 burn per tick; capstone (pick 3) adds: every trap that fires burns +0.15 evidence
- **SIGNAL** (HACKER, MISDIRECT): a unit that takes a sign is jammed +4 ticks, +1 sign, sign reach +1; capstone (pick 3) adds: a unit that takes a false sign is jammed +4 ticks (lost signal)
- **JAM** (HACKER, STOP): stop +1.6 ticks, +1 unit per use, cooldown 2; capstone (pick 3) adds: the base jam hits two units
- **HAYWIRE** (HACKER, BREAK): +1 unit per use, walk-back +1.4 ticks, cooldown 4; capstone (pick 3) adds: the base jam ends with a walk-back of 3 ticks
- **WIPE** (HACKER, BURN): +0.003 burn per tick; capstone (pick 3) adds: every base jam burns +0.03 evidence
- **CHILL** (FIXER, SLOW): slow +9%, lingers +1 ticks, reach +1; capstone (pick 3) adds: the base slow reaches +1 street
- **MARK** (FIXER, SUPPORT): reach +1, x1.11 from every effect; capstone (pick 3) adds: the marks reach +1 street
- **REWIRE** (FIXER, SUPPORT): reach +1, x1.06 action rate for allies; capstone (pick 3) x3: traps in its reach re-arm 3 times as fast
- **SCORCH** (FIXER, BURN): +0.003 burn per tick; capstone (pick 3) x3: the FIXER base scrub burns 3 times as much
- doctrine STOP: +1 tick on every stop (pin, jam, freeze)
- doctrine BREAK: +1.5 morale on every morale hit
- doctrine SLOW: +10% on every slow
- doctrine BURN: +0.02 burn per tick
- doctrine TRAP: +1 trap for every SAPPER
- doctrine MISDIRECT: +1 sign for every HACKER
- doctrine SUPPORT: x1.1 action rate for every installation

## Round 9 bench (`node bal.js 24`, HEAT 2, 24 deals x 12 cells = 288 raids per bot; smart: `node bal.js 12 --bots smart --smart 12 --no-counter`)
| bot | clean exit | vs counter majority (drop) | integrity lost | tiers C/I/E/H/O % | greedy-style losses E/M/L thirds | losses from outpost spawns |
|---|---|---|---|---|---|---|
| random | 3% | | 2.02 | 3/86/11/0/0 | 1/24/75 | 89% |
| greedy | 73% | | 0.32 | 73/27/0/0/0 | 0/3/97 | 45% |
| rarity only | 67% | | 0.40 | 67/33/0/0/0 | 0/1/99 | 40% |
| deepen | 74% (61% under its counter majority) | | 0.32 | 74/26/0/0/0 | 0/1/99 | 49% |
| spread | 60% (65% under deepen's counter majority) | | 0.49 | 60/40/0/0/0 | 0/0/100 | 53% |
| Labyrinth | 63% | 1% NAV (63) | 0.49 | 63/37/0/0/0 | 0/3/97 | 44% |
| Glacier | 83% | 57% SPRINTER (27) | 0.19 | 83/17/0/0/0 | 2/2/96 | 10% |
| Trapper | 63% | 35% SWEEPER (27) | 0.49 | 63/38/0/0/0 | 0/1/99 | 31% |
| Stasis | 81% | 64% HARDENED (17) | 0.24 | 81/19/0/0/0 | 0/6/94 | 43% |
| Terror | 65% | 41% DISCIPLINED (24) | 0.49 | 65/35/0/0/0 | 0/3/97 | 40% |
| Pyre | 81% | 77% FORENSICS (5) | 0.20 | 81/19/0/0/0 | 0/6/94 | 93% |
| no picks | 0% | | 1.43 | 0/99/0/0/0 | | 65% |
| signs off (greedy) | 44% (signs worth 29 points) | | 0.81 | | | |
| outposts off (greedy) | 81% (outposts cost 8 points, 0.11 integrity) | | 0.21 | | | 0% |
| greedy HEAT 1 / HEAT 4 | 85% / 59% | | 0.16 / 0.55 | 85/15 / 59/41 | | |
| smart (12 deals) | 83% | | 0.22 | 83/17/0/0/0 | 0/0/100 | 54% |

Targets MET: smart integrity under 1.0 (0.22); random 3% and no picks 0% (under 10%); deepen beats spread on neutral
waves by 14 and loses to it under its counter majority (61 vs 65); 97% of greedy losses in the last third; 45% of
greedy losses from outpost-spawned units. Targets MISSED, with causes:
- Archetype spread 21 points (Glacier / Stasis / Pyre 81-83, Labyrinth / Trapper 63): a second run with Glacier's slows
  cut gave Glacier 86 (noise is about 3 points at 288 raids); not closed.
- Counter drops: Stasis 17 (the JAM and FOLLOW-UP capstones stop units before HARDENED's immunity starts; even
  HARD_IMMUNE 40 kept Stasis at 63% countered) and Pyre 5 (FORENSICS is now one multiplier while any is on the map,
  per the simple-effects rule; neutral squads carry a FORENSICS most of the raid, so a FORENSICS majority adds little.
  A per-unit cut, or a FORENSICS effect that scales with how many reach the site, would restore the drop: designer call).
- Archetypes beat rarity-only: Labyrinth 63, Trapper 63, Terror 65 vs rarity 67.
- Outposts on vs off: 8 points (target 10). A faster share step (0.08) gave 6: within noise.
- Tiers: at HEAT 2 nearly every loss is the first tier (integrity only); the Elites tier shows only for random and
  HEAT 4 boards; Health and Operative tiers never occur in the bench.

### Prices (`node bal.js --price 12`, ticks bought per unit at strength 4)
Re-priced to the measured value: STOP 5.14, MORALE 7.89, OVER 50.91, CRIT 2, REVERSE 21.26, SLOW 0.12, LINGER 0.13,
FREEZE 1.34, SIGN 17.59, VULN 0.92, RATE 0.17, BURN 2.33. FLAGGED: CHAIN, AREA, COUNT measure 0 on the no-pick probe
boards (one extra unit, street or trap buys nothing there) and keep their round 8 price; SLOW, LINGER and RATE buy
almost nothing at strength 4 (worth a designer look).

## Round 8: what changed (MOCKS.md "Mock P round 8", designer direction DECISIONS 2026-12-16 "more, shorter waves")
1. **7-10 short waves** (`LAYOUTS`): RIVER 10, GRID 8, PLAZA 7, a pause and four offers after every wave. Each wave is a small
   squad early (1-2 units, slow, low morale) and grows to the final push (8 units, fastest, steadiest). The bare burn clock is
   derived so that it reaches the push mark exactly at the final push's own tick (`SCRUB_LAND` 0: finish = last tick / `PUSH_AT`).
   Rerolls scale with the waves (`REROLLS` 2 + floor(waves x `REROLL_PER_WAVE` 0.1): RIVER 3, GRID and PLAZA 2).
   Builds deepen past the capstone: a family stacks up to `FAM_CAP` 4 picks, the `CAP_AT` 3rd is the capstone, `STACK_CURVE`
   [1, 2.5, 4.5, 6.5], so a good run holds about two capstones by the end (bench: 2.0 per raid, reach 100%).
2. **Tension to the end.** Three new levers carry it:
   - `WAVE_MARKS`: every wave launches at its tick or at its own burn mark (`PUSH_AT` x its tick / the final tick), whichever
     comes first; at least `MIN_GAP` (2) ticks run between waves; the burn waits at the mark of a wave not yet launched (the
     excess is lost). A fast burn brings the waves sooner instead of skipping them: every raid sees all its waves and its
     final push. The marks are thin ticks on the burn bar (static, corp side only).
   - `WAVE_ADVANCE`: a wave whose walk from the front would land after the bare finish (+ `FINAL_SLACK` + the layout `slack`)
     enters at the `NEAR_POOL` nodes (at least `ADV_HOPS` 3 streets from the site) whose walk lands nearest it, as the final
     push always did. Late waves and the final push enter nearer the site.
   - Early waves are slow (speed 0.3-0.5 of a unit's pace) and light, so their long time on the map does not decide the raid;
     the corp curve (count, morale, armor, speed) climbs to the final push.
3. **Outposts** (`OUTPOST.on`, default on; nodes fixed per layout: RIVER 16 / 23 / 26, GRID 10 / 17 / 25, PLAZA 16 / 19).
   A real corp unit walking to the site that reaches an outpost takes it (logged; it keeps walking). From the next wave the last
   round(n x `OUTPOST.share` 0.34) units of each squad of `OUTPOST.minN` (2) or more enter at the taken outposts (in turn, from a
   seeded start). Drawn as diamonds (green held, red taken) with the next squad's outpost routes; in the legend; in the node API
   state (`outposts`, `nextSquadSpawns`). Never reads the build.
4. **Offer odds** `RARITY_TILT` and `DUP_TILT` (both 0 = the round 7 draw exactly; check.js compares 480 draws with a copy of the
   round 7 code): each rarity step weighs (1 + tilt)x more; a deck card of a family already held weighs (1 + tilt)x more.
5. **Walls and the NAV.** `NAV_WALL` 0.1 -> 0.03 (units walk into barricades and must break them: BLOCK is a block) and new
   `NAV_AVOID`: a unit a NAV shields counts a seen barricade at its full break time, so it walks round walls when that is
   shorter (the NAV counters the maze: signs, hidden barricades).
6. **Counters and pieces** (levers): `BREACH_MULT` 9 -> 30 and new `BREACH_WRECK` 0.95 (a barricade a BREACHER breaks comes back
   almost broken; only FIXERs repair it); SIGNAL gains a STOP piece [3, 1.2] (a unit that takes its sign is jammed; capstone
   +`CAP.SIGNAL_STOP` 4), `SIGN_ADD_MAX` 2 -> 4; walls up (BLAST WALL [5, 8], COUNT [1, 0.4]; DELAY WALL [5, 6], COUNT [1, 0.8]);
   REWIRE RATE [3, 2] -> [0.5, 0.4] (support was carrying Fortress); slows up (CHILL [1, 0.3, 0.03], VIRUS [1.2, 0.35, 0.03]);
   break down (HOT OVER [0.22, 0.45], AIM MORALE [1.2, 3.2]); JAM STOP [2.5, 4]; burns rebalanced for the longer raid:
   SMOKE [14, 7], WIPE [5, 3], and the placement-free THERMITE [1, 0.5] and SCORCH [1, 0.8] cut hard (they won raids for the
   random bot); corp: `WAVE.difficulty` 1.45, `WAVE.otherShare` 0.2 -> 0.1, `FINAL_SLACK` 0 with every layout `slack` -4.5.
7. **Prices:** the price bench margin is now per unit (each unit's walk from its own spawn to the site, averaged, minus the burn
   finish; `--mean` gives the round 7 whole-raid margin), so wave timing does not leak into the probes.
Bench additions: wave thirds (early / mid / late) of the squad whose unit came in first, and of the wave running at the loss;
capstones per raid; outposts taken and outpost spawns per raid; a greedy outposts-off control and a greedy small-tilt run.
check.js section 15 covers every item. The bot greedy now also covers every drawn route with a GUNNER or HACKER at each pause
(`coverRoutes`: watch, then adjust).

## Round 8 bench (`node bal.js 24`, 24 deals x 12 cells = 288 raids per bot; smart: `node bal.js 12 --bots smart --smart 12 --no-counter`)
| bot | overall | vs counter majority | drop | integrity lost / raid | capstone reach (caps / raid) | losses by wave thirds E / M / L (squad of the first unit in) |
|---|---|---|---|---|---|---|
| Labyrinth | 40% | 30% (NAV) | 10 | 0.72 | 100% (2.0) | 24 / 38 / 38 |
| Glacier | 61% | 35% (SPRINTER) | 26 | 0.36 | 100% (2.0) | 11 / 29 / 61 |
| Fortress | 65% | 45% (BREACHER) | 20 | 0.37 | 100% (2.0) | 22 / 40 / 38 |
| Stasis | 64% | 18% (HARDENED) | 45 | 0.43 | 100% (2.0) | 17 / 54 / 29 |
| Terror | 60% | 26% (DISCIPLINED) | 34 | 0.40 | 100% (2.0) | 4 / 12 / 83 |
| Pyre | 65% | 14% (FORENSICS) | 51 | 0.28 | 100% (2.0) | 6 / 27 / 67 |
| greedy | 68% | | | 0.34 | 100% (1.9) | 11 / 29 / 60 |
| smart | 98% (141/144) | | | 0.02 | | 33 / 0 / 67 (3 losses) |
| random | 18% | | | 1.99 | 34% (0.4) | 39 / 35 / 27 |
| greedy, no picks | 0% (1/288) | | | 2.33 | | |
| greedy, signs off (control) | 63% | | | 0.39 | | signs worth 6 points to greedy |
| greedy, outposts off | 67% | | | 0.31 | | 11 / 25 / 64; greedy wins 2 points more with outposts on (noise) |
| greedy, tilt RARITY 0.25 / DUP 0.5 | 68% | | | 0.32 | 100% (2.0) | |

By the time of the loss (the wave running when the first unit came in) 98-100% of every archetype's losses fall in the last
third of the waves (random 75%): no raid is decided in the early waves any more (round 7: S1 and S2 decided most raids).

Against the designer targets: smart's integrity lost 0.02 (under 1.0: met); greedy's last-third share 60% (at least half:
met; Glacier 61, Terror 83, Pyre 67, Fortress 38, Labyrinth 38, Stasis 29); Pyre 65% ties Fortress and sits under greedy, not
strictly best but tied for best among the archetypes (borderline); no-picks greedy 0% (met); counter drops Glacier 26,
Stasis 45, Terror 34, Pyre 51 (met), Fortress 20 (exactly at the line: missed, "more than 20"), Labyrinth 10 (missed);
archetype spread 25 points (Labyrinth 40 to Fortress / Pyre 65: missed, target 20); random 18% (missed, target under 10).

Why the misses (traced, not tuned away):
- **Labyrinth** is the weak build and its counter barely bites. Its MISDIRECT pieces add little: on a lattice most streets have
  an equal-length neighbor, so a false sign costs a unit about one street; hidden DELAY barricades now block every unit that
  is not NAV-shielded (NAV_WALL 0), which is BLOCK value the NAV does not counter. The NAV shields only itself and its street
  (designer ruling 6b), so a NAV majority still leaves units unshielded. Raising sign count, the sign jam (SIGNAL STOP) and
  the capstone moved it 38-51% with the NAV drop stuck at 4-17 over eight bench rounds.
- **Fortress vs BREACHER**: a barricade broken by one BREACHER is broken for the whole stack, and the rotating default squads
  already carry BREACHERs, so the forced majority adds less than for other counters. `BREACH_MULT` 9 -> 30 and `BREACH_WRECK`
  0.95 (a wall a BREACHER breaks comes back almost broken) took the drop from 1-10 to 20-23.
- **random**: 10 picks per raid (RIVER) put even random builds at two-plus families each; blocking walls (NAV_WALL 0) on the
  RIVER bridges hold units wherever random puts its SAPPERs. Raising corp morale (`WAVE.difficulty` 1 -> 1.45) moved random
  19 -> 18 while the archetypes fell; morale is not what decides random's raids.
- **Outposts** are taken in most raids (2.0-2.4 of 2-3 per raid, 5.7-8.1 outpost spawns) but change little: from mid-raid on
  `WAVE_ADVANCE` already brings the late waves nearer the site than the outposts, so a unit entering at an outpost is not much
  closer than its squad. A bigger `OUTPOST.share`, outposts nearer the site, or outposts with `WAVE_ADVANCE` off would give
  them weight (not tried: the targets above came first).

Price bench (`node bal.js --price 12`, per-unit margin): PRICE re-calibrated for STOP 1.12, MORALE 3.83, OVER 13.67, RAMP 37.19,
CRIT 3.74, SLOW 1.35, SIGN 12.67, RATE 1.04, BURN 0.75 (each within 15% by construction at 12 seeds). Flagged, kept at design
values (saturated or sign-flipping between 6 and 12 seeds): CHAIN (0.13 vs 2), REVERSE (0.47 vs 5.76), LINGER (0.04 vs 0.49),
AREA (0.41 vs 3), WALL (-0.10 vs 0.4), COUNT (-0.75 vs 3), VULN (0.08 vs 1.36). Units already held behind 50+ HP walls, the
street stop budget and integer floors make these probes measure near zero; a per-wave probe (ticks bought on one squad) is
the next step.

## Round 7: what changed (MOCKS.md "Mock P round 7", designer answers DECISIONS 2026-12-16)
1. **Final push at 85%** (`PUSH_AT` 0.85): its tick or the mark, whichever first.
2. **Signs:** 1 base sign per HACKER (`SIGN_N`); no sign on a junction within `SIGN_SITE_GAP` (1) street of the site (`siteHops`);
   SIGNAL adds at most `SIGN_ADD_MAX` (2) signs. A NAV shields only itself and units on its own street (a unit on a junction is
   on every street there; ghosts shield ghosts): shielded units ignore signs and see hidden barricades. Drawn as a cyan ring
   (dashed on shielded units). Next-squad routes from an entry count as shielded only if a NAV enters there.
3. **Slow:** slows no longer multiply. The strongest slow counts in full, every other source adds `SLOW_STACK` (15%) of its
   depth; `SLOW_FLOOR` 0.1 -> 0.3. Family pieces may take a third coefficient (amount = a + b x + c x^2): CHILL SLOW
   [0.8, 0.15, 0.025], VIRUS SLOW [1, 0.2, 0.025], so a first C pick slows about 10-12% and an R capstone stack reaches the
   70% cap; LINGER grows faster than depth (CHILL LINGER [1, 1]). A SLOW amount never reads past the floor (no "slow 145%").
4. **Deepen offer** (`DEEPEN` 1): once you hold a family, one of the 4 offers is a seeded random held family under
   `FAM_CAP` (any class); the other 3 stay one per class from the remaining classes. Before the first pick: one per class.
5. **LOCKDOWN** stays hidden; a locked SAPPER builds nothing new but its standing barricades stay up as they are.
6. **Counters from squad 1** (`WAVE.counterFrom` 1); **2 rerolls** per raid (`REROLLS` 2).
7. **Burn up:** SMOKE [23, 11.7], THERMITE [4, 2], WIPE [5, 3], SCORCH [5, 3] (were [0, 4.375], [0, 2.5], [0, 4.375], [0, 0.8]).
   One C burn pick now brings the burn finish 6.6 to 8.3 ticks earlier on the bench (`node bal.js --famvalue 6 --first`;
   one pause is about 11 ticks; round 6: 0.9 to 4.9).
8. **Fixes:** a unit on a junction counts as on every street that meets there, so a unit crossing a short street in one
   tick stands at one of its ends at every tick and can be hit (the stop budget at a junction counts on the street it came
   by); every integer piece is at least 1 from strength 1 (SIGNAL C: +1 sign, +1 reach; BLAST COUNT now [0.5, 0.25]);
   trap families: MARK gains AREA [0.5, 0.25] and VULN [2, 1.5], REWIRE RATE [3, 2] with AREA [0.5, 0.25] (reach 1 = sharing
   a junction); wall hit points are whole numbers (never "12 of 11.25"); a tie logs "a tie is a loss" and the evidence left;
   the legend says shots go to the unit nearest the site, explains STOP SPENT (new status), the slow rule, the sign limits
   and the deepen offer; under DECOY every unit reads "unconfirmed" in the unit list until its first junction (real and ghost
   alike, so the list does not give the ghosts away).
Bench additions: `node bal.js` reports capstone reach and losses by squad (FINAL = the final push) per bot, and a greedy
signs-off control; `--famvalue [seeds] [--fams A,B]` measures ticks bought per family pick (C x1 and R x3); `--first`
measures the race on the first arrival instead of the mean arrival (bench and price bench).

## Round 7 bench (`node bal.js 24`): balance NOT tuned this round
The coordinator ruled mid-round that round 8 moves to 7-10 shorter waves, so the rule items were finished and tested and
the numbers below are reported as they stand (targets not met; see the hand-back). PRICE levers were not re-calibrated:
after the junction rule the price bench probes saturate (most pieces measure near 0 or below on either margin), so the
calibration waits for the round 8 wave structure.

| bot | overall | vs counter majority | drop | integrity lost / raid | capstone reach | losses by squad (first unit in) |
|---|---|---|---|---|---|---|
| Labyrinth | 49% | 23% (NAV) | 26 | 1.29 | 85% | S1 39%, S2 37%, S3 23%, final 1% |
| Glacier | 41% | 28% (SPRINTER) | 14 | 1.59 | 84% | S1 43%, S2 40%, S3 16%, final 1% |
| Fortress | 45% | 41% (BREACHER) | 4 | 1.46 | 84% | S1 40%, S2 38%, S3 21%, final 1% |
| Stasis | 64% | 13% (HARDENED) | 51 | 1.01 | 89% | S1 44%, S2 45%, S3 10%, final 1% |
| Terror | 72% | 45% (DISCIPLINED) | 27 | 0.88 | 88% | S1 43%, S2 41%, S3 13%, S4 3%, final 1% |
| Pyre | 72% | 36% (FORENSICS) | 36 | 0.78 | 61% | S1 76%, S2 23%, S3 1% |
| greedy | 64% | | | 0.98 | 73% | S1 46%, S2 35%, S3 19% |
| smart (`--smart 24 --no-counter`) | 91% | | | 0.19 | 7% | S1 62%, S2 35%, final 4% |
| random | 18% | | | 3.25 | 2% | S1 68%, S2 28%, S3 3%, final 1% |
| greedy, no picks | 18% | | | 2.31 | | |
| greedy, signs off (control) | 50% | | | 1.23 | | signs worth 14 points to greedy (6b: 20-25) |

Against the designer targets: archetype spread 31 points (target 20: missed); counter drops 4 to 51 (Glacier 14 and Fortress 4
under 20: missed); random 18% and no-picks greedy 18% (target under 10%: missed); Pyre ties Terror for best at 72% (not
strictly below: borderline); smart under 1.0 integrity lost (met). The junction rule (no blind spots) and the burn rise made
every bot stronger; the final push still causes about 1% of losses (squads 1 and 2 decide raids). These are the inputs for
the round 8 wave structure, not tuned here.

## Round 6: what changed
- Six build axes, all live at once: MISDIRECT (longer road: signs, hidden barricades), SLOW, BLOCK, STOP, BREAK (morale
  damage until a rout), BURN; SUPPORT families multiply the others. Six archetypes: Labyrinth (SIGNAL + DELAY), Glacier
  (CHILL + VIRUS), Fortress (BLAST + REWIRE), Stasis (FOLLOW-UP + JAM), Terror (HOT + AIM + HAYWIRE), Pyre (the four burns).
- Morale replaces will: at 0 a unit ROUTS, walks back toward its entry for `RALLY_TICKS`, then rallies with
  `RALLY_MORALE` (+ `RALLY_GROW` per earlier rally, capped at `RALLY_CAP`) and comes again. HAYWIRE's REVERSE is the
  direct walk-back (folded into the rout walk-back, per the rulings).
- One small shared stat set (16 pieces, `PIECES`): every family is built from it; offers show stats only.
- Hidden pricing: `LEVERS.PRICE` = ticks bought per unit of each piece; `price.js` sums a family's pieces; `node bal.js
  --price [seeds]` re-measures each piece on the bench and flags any piece more than 15% off its lever.
- Spoof is gone: false SIGNS are placed (and taken down) at setup and every pause, never while the corp walks. Each unit
  takes a sign once. NAV squads ignore signs and see hidden DELAY barricades; a squad with a NAV follows it.
- Corp counter kinds (never chosen from the build): NAV (MISDIRECT), SPRINTER (SLOW, slows bite `SPRINT_RES`),
  BREACHER (BLOCK, `BREACH_MULT`x break), HARDENED (STOP, `HARD_IMMUNE` ticks of stop immunity after a stop),
  DISCIPLINED (BREAK, `DISC_ARMOR` morale armor, fast rally, no direct walk-back), FORENSICS (BURN, upgrade burn
  `FORENSICS_CUT` slower per one on the map).
- Wave construction rules (`LEVERS.WAVE`): heat, difficulty, counters from squad `counterFrom` (2: squad 1 is plain
  patrols), at least `minTypes` kinds per squad from squad `fromSquad`, a rotating majority kind at `majShare`, other
  counters at `otherShare`; `majority` forces one kind (bench only) as a strict majority of every squad from squad 1, at
  `forcedShare`.
- Final push: the last squad launches at its tick or when the burn reaches `PUSH_AT` (75%, the static red mark on the
  burn bar), whichever comes first.
- Combos are live where the two installations' zones share a junction. The 3rd pick of a family is a CAPSTONE that
  changes the class's base action (table below).
- Barricade damage carries over between waves; only FIXERs repair; a LOCKDOWN-locked SAPPER's barricades drop.
- DECOY: ghost squads (`DECOY_GHOSTS`) spawn with the real ones, drawn exactly alike, and vanish at their first junction.
- Reroutes are drawn only (no log line); MEND noise trimmed; the LEAD unit and every unit tag rank by walking distance
  ("2 streets, 18 long"); the pause summary lists every live unit by distance. No predictive indicators of our side: no
  projected finish, no ticks-to-break, no upgrade-impact preview (check.js scans the page and the node state).

## Families, pieces, capstones
| class | family | axis | pieces | capstone (3rd pick) |
|---|---|---|---|---|
| GUNNER | FOLLOW-UP | STOP | STOP, CHAIN | the base pin hits every unit on the target's street |
| GUNNER | HOT | BREAK | OVER, RAMP | the base shot leaves PANIC (morale loss per tick for a few ticks) |
| GUNNER | AIM | BREAK | MORALE, CRIT, AREA | the base shot always crits (x2 morale) |
| GUNNER | SMOKE | BURN | BURN | every base shot burns evidence |
| SAPPER | DELAY | MISDIRECT | COUNT, WALL | the base barricade is hidden too |
| SAPPER | BLAST | BLOCK | WALL, COUNT | a broken barricade regrows once at half size |
| SAPPER | VIRUS | SLOW | SLOW, LINGER, AREA | a unit that breaks its barricade stays slowed for 6 ticks |
| SAPPER | THERMITE | BURN | BURN | a broken barricade burns a lump of evidence |
| HACKER | SIGNAL | MISDIRECT | SIGN, AREA | a unit that takes a false sign is jammed 2 ticks |
| HACKER | JAM | STOP | STOP, CHAIN | the base jam hits two units |
| HACKER | HAYWIRE | BREAK | REVERSE, CHAIN | the base jam ends with a walk-back of 3 ticks |
| HACKER | WIPE | BURN | BURN | every base jam burns evidence |
| FIXER | CHILL | SLOW | SLOW, AREA, LINGER | the base slow reaches one street further |
| FIXER | MARK | SUPPORT | VULN | the marks reach one street further |
| FIXER | REWIRE | SUPPORT | RATE | the base repair is x3 and works on barricades being broken |
| FIXER | SCORCH | BURN | BURN | scrubs even while units are on its streets |

A piece's amount = a + b x effective strength (`LEVERS.FAM[family][piece] = [a, b]`); effective strength = the picks'
average strength x `STACK_CURVE` (1 / 2.5 / 4.5 for 1 / 2 / 3 picks), capped at `STR_MAX`. Combos: KILLBOX
(FOLLOW-UP + BLAST), CHAINPIN (AIM + JAM), COVER (HOT + MARK), GHOST (DELAY + SIGNAL), REGROW (VIRUS + CHILL), FIREWALL
(HAYWIRE + REWIRE).

## Round 6 balance pass (designer targets 2026-12-16, DECISIONS "Raid mock P round 6 balance targets")
Targets: smart's mean integrity lost per raid under 1.0 (unburned evidence at the first arrival; a win loses 0); the six
archetypes within 20 points of each other (max minus min; each build a niche); each loses MORE than 20 points when its
counter is the squad majority; random and no-picks greedy under 10%; Pyre not the best; the corp never reads the build;
no predictive indicators.

What the bench showed first (`diag`, 8 deals x 12 cells per archetype): most losses came from squads 1 and 2, not the final
push. Squad 1 had no counter kinds at all, and the bench's "counter majority" started at squad 2 (and was not a majority
in 2- or 4-unit squads), so a counter could not touch the squads that decide the raid. Stops did nothing past the grace
tick: every unit walked a tick after each stop, which at a street's end is a step onto the site, so JAM / FOLLOW-UP
strength and chain measured zero.

Rule changes (all behind levers):
1. **Forced majority from squad 1, strict.** `WAVE.majority` (the bench's "counter is the squad majority") now fills every
   squad from squad 1 with a strict majority (a 2-unit squad that must mix kinds keeps one). Neutral rules unchanged:
   new lever `WAVE.counterFrom` = 2 keeps squad 1 plain patrols.
2. **Per-street stop budget replaces the grace tick.** `STOP_GRACE` 1 -> 0; new `STOP_STREET` = 24: no unit takes more than
   24 stop ticks on one street (the budget resets on its next street). Still no endless stop-lock; HARDENED's immunity
   after a stop is the counter.
3. **Counters bite** (levers): SPRINTER slows bite 15% (`SPRINT_RES` 0.5 -> 0.15); BREACHER x9 (`BREACH_MULT` 3 -> 9);
   HARDENED 12 ticks immune (`HARD_IMMUNE` 4 -> 12); DISCIPLINED ignores 90% of morale damage and rallies at once
   (`DISC_ARMOR` 0.5 -> 0.9, `DISC_RALLY` 0.5 -> 0.1); FORENSICS cuts the upgrade burn 35% each (`FORENSICS_CUT` 0.2 -> 0.35).
4. **Axis strength** (levers): `SLOW_FLOOR` 0.25 -> 0.1 (slows can bite deeper); `RALLY_TICKS` 6 -> 9; JAM and FOLLOW-UP
   cooldown 3 -> 2; HOT OVER [0.15, 0.3] -> [0.4, 0.7], RAMP [0, 0.1] -> [0, 0.2]; AIM MORALE [1, 3.2] -> [2, 4.5];
   `SCRUB_LAND` 0.5 -> 0.35 (the bare burn lands a little earlier).
5. **Bots** (bench only): Stasis places its GUNNERs at the site (all routes meet there), Terror its GUNNERs at barricades.
   `bal.js --style Arch:CLASS=style` overrides a style for experiments.
6. **Price bench:** the STOP probe runs at strength 2 (at 4 a jam is over `STOP_MAX` and buys nothing more); `PRICE`
   re-calibrated to `node bal.js --price 12`.
7. **Page:** units on one spot fan out side by side and their tags alternate rows; an entry label lifts above units
   standing on it (no more "FORENSICS" over "ENTRY NOW").

## Round 6 bench numbers after the balance pass (`node bal.js 24`, 24 deals x 12 cells = 288 raids per bot)
| bot | overall | vs counter majority | drop | integrity lost / raid | raids losing > 1 |
|---|---|---|---|---|---|
| Labyrinth | 46% | 12% (NAV) | 34 | 1.61 | 41% |
| Glacier | 49% | 24% (SPRINTER) | 26 | 1.38 | 32% |
| Fortress | 57% | 31% (BREACHER) | 26 | 1.45 | 34% |
| Stasis | 39% | 13% (HARDENED) | 26 | 1.97 | 48% |
| Terror | 44% | 17% (DISCIPLINED) | 27 | 1.98 | 45% |
| Pyre | 46% | 13% (FORENSICS) | 33 | 1.96 | 45% |
| greedy | 45% | | | 1.82 | 42% |
| smart (foresight, 24 deals x 12 cells, `--smart 24 --no-counter`) | 78% | | | **0.60** | 16% |
| random | 3% | | | 5.24 | 95% |
| greedy, no picks | 9% (25/288) | | | 3.43 | 73% |

All targets met: smart loses 0.60 integrity per raid (under 1.0); spread 17 points (Fortress 57 to Stasis 39); every
archetype loses 26 to 34 points to its counter majority; random 3%, no-picks 9%; Pyre is not the best (Fortress is).
Niches by layout: Stasis and Terror are PLAZA builds (61% / 63%), Pyre and Fortress GRID builds, Labyrinth PLAZA.
Price bench: 12 of 16 pieces calibrated; CHAIN, AREA, WALL, COUNT measure 0 or below and keep design values.
