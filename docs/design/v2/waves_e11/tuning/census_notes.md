## Notes
- **Almost all HP is lost to the climax.** On a 4-wave Router (greedy, 40 fights), 3.25 of 4.1 pips per fight come from the climax Payload, and the turn the climax lands
  carries about 80 % of the fight's HP loss (measured at the E10 climax). Lowering every unit's hit by 1 barely moved greedy (5.4 -> 3.5 pips at the E10 climax); shrinking the climax (2 units, width 4,
  no Ring) did (5.4 -> 4.1 pips) and kept the skill spread (lookahead-2 2.25, novice 7.2 pips). So the climax size is the per-fight lever, and the Elite / Rack are the E10 climax.
- **Fight length.** 4 waves = 4.8 turns per Router fight (5 with the climax), 5 waves = 5.8, 6 waves (E10) = 6.6-7. With 5 waves the same climax costs greedy 6.05 pips,
  lookahead-2 2.8 and the novice 15.3 per normal fight: that needs RUN HP about 45-50 to sit in the bands. Recommended: **4 waves with RUN HP 30**.
- **E10's harder opening is off.** With HP carried over it doubled the normal fight's cost (greedy 9.4 vs 5.4 pips at the E10 climax, 4 waves).
- **Elite entry growth does nothing measurable.** Units entering grown +1 changed greedy Elite / Rack losses by less than the noise (r1 vs r3, 40 netruns), so the Elite is
  just the E10 climax and the Rack adds one wave. A milder Rack (normal climax + growth, r2) lifts greedy survival to 85 % with no heal but leaves the novice at 5 %.
- **The heal is what moves the novice.** No heal: greedy 75 %, novice 5 %. A post-fight heal of 1 pip: greedy 83 %, novice 8 %. A REST of 30 % before the Rack:
  greedy 90 %, novice 15 %. The novice dies across fights 2-5 (not only at the Rack), because its normal-fight loss (27 % of RUN HP) is above its band; 1.5 of its 8.1 pips per
  fight are lost to a random soak pick alone (diag2.py). Making the novice's soak "sensible" would be a policy change, not a rule change, so it is reported only.
- **Trace removal.** Same lineup, E10 rules with Trace (before) vs E11 (after): the formerly-Trace cards are played a little more (Pull 15 -> 22 % of greedy turns,
  Firewall 17 -> 21 %, Twist 6 -> 8 %, Trigger 34 -> 35 %), and HP per fight does not change beyond noise. Pull at 1 RAM (`t1_pull1`) halves its use (22 -> 10 %) with no
  HP change; Twist at 1 RAM (`t2_twist1`) kills it (1 %). Pull, Twist and Hold stay at 0 RAM: each is one copy and once per turn, so none is a free repeatable tie-break.
- **The skill ceiling gap is still there.** See the tier table: lookahead-3 and rollouts barely beat lookahead-2 per normal fight (known; not worked on).
- **Missing / partial results.** One `fin_main` launch (inside q2.sh) was killed by hand to switch the Elite default to the no-growth build; that is the `WinError 87` line in
  s4.txt. It was re-run in full as `fin_main` (s_main.txt). The 6-wave fight-mode sweep (`n6`) was stopped for CPU; E10's census already covers 6 waves (6.6-7 turns).
