# V57: gap content and second tuning (VS1 step 4)

Browser prototype task (NOT Godot). Page v56-1 -> `v57-1`. Read `docs/design/v2/VS1_BALANCE.md` (tables, gap
inventory) and `docs/handoff/vs1/GAP_QUEUE.md` first; `docs/handoff/vs1/briefs/COMMON.md` sections "Data", "Each
build", "Rules" apply, except "no invention": designer 2026-11-29: "No need to consult me on new things ... We have a
place for all things so new items should slot right in. If you find you need new things like new animations or
mechanics, implement them but note whats new to me in the AM brief".
Budget: 75 minutes wall. Work in the order below; commit after each item; stop at a consistent point.

## Rules for anything new
- Data only, in an existing slot (an existing table and effect kind); a new effect kind only when no existing one
  fits, and then it is listed as a new mechanic.
- Every new id carries `new_1129: true` in its export row (the port collects them); one master lever `gap1129` (1; 0 =
  v56: nothing new is offered, numbers back to v56; fingerprint equal to v56 at 0).
- Each new item goes in `docs/design/v2/VS1_NEW_TONIGHT.md`: id | name | what the player sees (one plain line) | slot
  (data file) | art needed (sticker / icon / none) | new mechanic? Plain words, US English, Solace only.
- Standing rulings: corp never scales off the player; no forced health loss; raid slots never added; support must not
  guarantee a hold; exact forecast; deterministic; no wall of text.

## Items
1. Doctrine: a 6th offerable sticker so the 6th milestone has an offer (pick an effect in an existing effect kind
   that helps a build the tables show as weak, e.g. the FIRE build or a short crew). Then make SCORCHED EARTH, LEAK
   and the BENCH talents reachable: a bench bot policy variant that benches one operative and that loses a site raid,
   and retune amounts so each forced-first run is within 1 win of the others (10 seeds each).
2. Aimed /root repair: decide by the table (does aiming ever change a campaign result?). If not, drop the choice
   (lever `aimRepair` 0, plain repair mends lowest first) and say so; if yes, keep and show the case.
3. Wheel talents: MINORs for the missing tags ECON, MEND, KIT (one each, existing effect kinds), and signatures for
   any class that has none.
4. Tier-3 fights (OK deck wins 94-95 %, target 80-90; firewall, gyro, bunker, noise never beat it; FIRE build wins
   43 / 56 %; POWER and DISABLE cannot lose): at most 6 number changes on corp plan rows / card numbers, each a lever
   with the old value. Aim: OK 80-90 % on t3a / t3b, FIRE >= 65 %, POWER / DISABLE lose some health at the boss.
5. Raids: SUPPORT alone holds 100 % and the dormant site holds 80 / 38 / 26 / 18 (target <= 50 / 10 / 0 / 0); Heat
   50 / 75 alone above target (80 / 82 vs 65 / 40): at most 4 corp-side number changes, levered.
6. If time: campaign bot raid policy that places more than BARRICADE (bench only, no page rule change) and a v57
   campaign 40-seed table.

## Checks and output
Goldens re-recorded under the new defaults (incl. `campaigns_layout`), `replay_golden.js` 0 mismatches on both;
`golden_port` 0 mismatches at old lever values (add `gap1129:0` and the new number levers' old values to the README
line); fuzz 10 x 300 clean. Append to `docs/design/v2/VS1_BALANCE.md`: section "V57" with each change (lever old ->
new, rows moved), marked "OVERNIGHT default, designer to confirm". BASELINE.md fully replaced at v57-1 (carry
unchanged tables, labelled). Commits: page; export; balance; docs.

## Report (under 40 lines)
New ids (with slot); number changes (lever old -> new, effect); cells still off target; export schema deltas; goldens
changed; commits; what was not done.
