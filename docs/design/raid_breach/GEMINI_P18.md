# Raid Prototype Review

*Tags: **[Hand]** = experienced in my 3 hand-played raids; **[Bot]** = measured by my bots (with raid counts `n`); **[Guess]** = untested judgment.*

## 1. Raids Played [Hand]
- **Raid 1** (`RIVER`, `LOCKDOWN`, seed 101): `MARK WIDE + HOT TALL + COVER FIRE + REWIRE TALL + CHILL WIDE`. **CLEAN EXIT** mid-W10 (`46.5/18` burned, 0 outposts lost, held W8 HARD, W9 HARD, W10 PLAIN -> **3x RARE CARD**).
- **Raid 2** (`GRID`, `OVERWATCH`, seed 202): `BLAST WIDE + REWIRE TALL + LIVE WIRE + SIGNAL R + MARK WIDE`. **CLEAN EXIT** mid-W8 (`37/15` burned, 0 outposts lost, held W6 HARD, W7 HARD, W8 PLAIN -> **3x RARE CARD**).
- **Raid 3** (`PLAZA`, `DECOY`, seed 303): `JAM TALL + FOLLOW-UP WIDE + LOCKJAW + MARK U`. **CLEAN EXIT** via **LEAVE** at Pause 6 (`25/12` burned, 0 outposts lost, held W5 PLAIN, W6 PLAIN -> **BIG SALVAGE, CARD PICK**).

## 2. Three Best & Three Dullest Moments [Hand]
**Best:**
- **Raid 3, Pause 6 (before W7):** First real push-your-luck gut check. `LOCKJAW` was stalling on the 16-tick stop cap and `DECOY` hid where a 128.8-morale NAV (or two 111.5 FORENSICS + HUNTER) would spawn, so taking `LEAVE` to bank `BIG SALVAGE + CARD PICK` felt earned and tense.
- **Raid 2, Pause 4 (before W5):** Baiting `h1_1` steered Route 1 cleanly past Outpost 10 into my `LIVE WIRE` trap web, while moving `G1` to `b16` shared junction 25 with `F2` (`REWIRE TALL`) to snipe the HUNTER before Outpost 17.
- **Raid 1, Pause 7 (before W8 HARD):** Picking `CHILL R` and shielding `F2` so every unit stayed HELD—piercing three 70.9-morale DISCIPLINEDs' 86% resistance and triggering `HOT TALL` PANIC—turned a terrifying HARD wave into a clean RARE CARD.

**Dullest:**
- **Raid 1, Waves 5–7:** Once `COVER FIRE + MARK WIDE + REWIRE` came online, waves ended in 3–9 ticks on spawn junctions; routing, traps, burned streets, and street work stopped existing.
- **Raid 1 Pause 9 & Raid 2 Pause 7 (Final Push):** Surplus burn had already upgraded the **PLAIN** final push to `RARE CARD` (the cap), making the HARD final push a strictly worse trap with zero extra reward.
- **Raid 2, Waves 1–5 vs `OVERWATCH`:** The helicopter square missed every active installation for five straight waves; the commander might as well have been blank text.

## 3. Scores (5 = average released genre game, 8 = recommend to a friend)
- **Decisions: 6/10** — Early outpost routing, street work, and `LEAVE/HOLD` are sharp, but Act Two power spikes turn late pauses into auto-clicks.
- **Build variety: 4/10** — Two Gunner fusion lines crush everything while `LOCKJAW`, `BLACK ICE`, `DEAD END`, and `DOCTRINE` collapse on HARD **[Bot]**.
- **Counterplay: 5/10** — Outpost marches, `SHIELD`, and `DECOY` split-pressure work well, but `STOP SPENT` and NAV immunities hard-brick whole builds instead of prompting pivots.
- **Growth in power: 6/10** — Act Two's 2-steps-in-1-pick + Fusions feel huge, arguably too huge: scaling jumps straight from tactical puzzle to 3-tick spawn-camping.
- **Clarity: 5/10** — Offers are clear, but `RULES.md` leaves critical edge cases (mid-wave exit, `STOP SPENT`, fusion radius) ambiguous **[Hand]**.
- **Tension: 6/10** — Brilliant when your build is honest (Raid 3); dead flat once you hit the burn floor before the exit ladder even opens (Raid 1 & `RIVER`) **[Hand][Bot]**.
- **Fun: 6/10** — Strong core fantasy and spatial-puzzle bones; currently undermined by wild archetype imbalance and broken late-wave pacing.

## 4. Five Biggest Problems
1. **Massive archetype gap + dead `DOCTRINE` & `LOCKJAW`:** **[Bot]** Across `n=48` raids each (HARD exit), `TURNCOAT` (`81%` clean, `10.67` avg prize) and `COVER FIRE` (`77%`, `10.31`) crush `LIVE WIRE` (`48%`, `5.85`), `BLACK ICE` (`27%`, `3.58`), `DEAD END` (`25%`, `2.81`), `DOCTRINE` 4-class spread (`25%`, `3.35`), and `LOCKJAW` (`15%`, `1.75`; even on PLAIN, `LOCKJAW` is `44%`). **[Hand]** `JAM` step 2 C added only `+0.21` ticks / `+0.17` morale. **Change:** Raise `STOP`/`SLOW`/`MISDIRECT` late scaling, remove or soften the 16-tick `STOP SPENT` hard wall against `LOCKJAW` damage, make `DOCTRINE` unlock at 3 classes or give a multiplicative payoff. **Improves:** Build variety and draft tension.
2. **Exit ladder breaks on `RIVER` and caps out on the Final Push:** **[Hand]** In Raids 1 & 2, surplus burn promoted the PLAIN Final Push to `RARE CARD`, leaving zero reason to pick HARD. **[Bot]** On `RIVER` (`n=60` across 5 strats), `100%` met the burn floor *before* Pause 7 opened, and `72%` (`88%` for `COVER FIRE`, `n=40`) had identical PLAIN/HARD final prizes; on `GRID` (`n=60`) only `3%` met burn pre-exit, `PLAZA` `2%`. **Change:** Normalize wave count to 8–9 or raise `RIVER`'s burn floor/wave morale, and add a prize rank above `RARE CARD` (or grant bonus currency/double prize when HARD exceeds cap). **Improves:** Tension and Final Push stakes.
3. **Mid-wave early clean exit skips surviving threats:** **[Hand]** Raids 1 & 2 ended mid-final-wave with full prizes. **[Bot]** Replaying Raid 3 W7 HARD proved routing Beat 2 ended the raid cleanly at tick 215 while a 74.35-morale `DISCIPLINED` rider was still marching—giving a free `RARE CARD`. This triggered in `35%` of `COVER FIRE` raids (`n=48`) and `73%` of `RIVER` raids (`n=60`). **Change:** Never end a held exit wave early on total-routed; require the wave to finish with 0 site arrivals to bank its prize. **Improves:** Tension and fairness.
4. **Global combos erase map geometry:** **[Hand]** `COVER FIRE + MARK WIDE + REWIRE TALL` deleted W5–W9 HARD in 3–10 ticks at spawn junctions, making blocks, baits, traps, and burned streets irrelevant. Even `SIGNAL R` alone wiped W7 HARD (`118.7` SPRINTERs) with 10 signs. **Change:** Cap `COVER FIRE` range (e.g., +2 streets from GUNNER, not map-wide) and add diminishing returns to consecutive sign hits per unit. **Improves:** Spatial decisions and late-game map relevance.
5. **Commanders are lopsided & Fusion offers cannibalize a shop slot:** **[Bot]** Across 5 strats (`n=45`/cmd), `LOCKDOWN` is the *easiest* (`80%` clean, `10.87` avg prize) because `SHIELD` protects your single carry every wave, while `OVERWATCH` averages only `0.92` installations inside its square (`n=30`) yet wins more via `SPRINTER+NAV` (`51%` clean). **[Hand]** Whenever a Fusion (`F1`) appeared (all 3 raids), the weaker family's regular offer sat beside it strictly dominated. **Change:** Make `LOCKDOWN` lock 1 installation per class or prevent shielding the same installation twice in a row; make `OVERWATCH` track your highest-rout rooftop; replace (don't duplicate) the weaker family's offer when its Fusion appears. **Improves:** Counterplay and draft clarity.

## 5. What to Keep No Matter What
- **The "site is always lost" burn premise & `LEAVE / HOLD` ladder** — Best hook in the prototype; genuinely fresh vs Kingdom Rush/BTD6 **[Hand]**.
- **Waves 2–3 outpost marches + standing-outpost rarity boosts** — Forces active early relocation instead of AFK site-camping **[Hand][Bot]**.
- **Street work (`BLOCK` / `BAIT`, max 2) + burned streets** — Manipulating corp pathing around `PLAZA` and `RIVER` was the most rewarding spatial puzzle **[Hand]**.
- **Shared-junction Fusion bonuses** — Gives rooftop adjacency real spatial meaning beyond raw street coverage **[Hand]**.

## 6. Dominant Strategy
Yes—two Gunner-centric Act Two rush lines dominate **[Bot]**:
- **Primary (`COVER FIRE`):** Place `G1/F1` and `G2/F2` on adjacent rooftops sharing a junction along the main choke (`b7/b8` + `b26/b32` on `RIVER`, `b32/b33` + `b20/b21` on `GRID`). Pick `MARK` or `HOT` at setup, reroll aggressively to hit its step-3 capstone by Pause 2–3 (unlocking Act Two's 2-steps-in-1-pick), grab the partner at step 2, take `COVER FIRE` fusion (`MARK`+`HOT`), then stack `REWIRE` (TALL) and `CHILL` (WIDE). **[Bot]** `73–89%` clean on HARD (`n=120` / `n=36`), `avgVal=9.81–11.78`, `90%` clean / `85%` 3xRARE on `RIVER` (`n=40`).
- **Co-dominant (`TURNCOAT`):** Same Act Two rush with `AIM` (TALL or WIDE) + `HAYWIRE` + `MARK/REWIRE` (`81–83%` clean on HARD, `avgVal=10.67–11.17`, `n=48`). Both crush non-Gunner fusions by 30–65 percentage points **[Bot]**.

## 7. Would You Start Another Raid Right Now?
**Yes, one or two more—not ten.** The spatial routing (`BLOCK`/`BAIT` + outpost defense + `LEAVE/HOLD`) already hooks me **[Hand]**, and I want to see if I can make `BLACK ICE` or `TURNCOAT` work by hand. I wouldn't grind a full campaign yet because once you know the Act Two Gunner-Fusion rush, the second half of `RIVER` and `GRID` solves itself.

## 8. Single Change That Would Make It Most Fun
**Remove map-wide reach from `COVER FIRE` / cap Act Two burst scaling, and tighten late waves so `LEAVE` vs `HOLD PLAIN` vs `HOLD HARD` is a real sweat every raid [Guess].** Raid 3 Pause 6 was electric precisely because my build couldn't vaporize Wave 7 at spawn; if every raid stayed in that knife-edge band instead of snowballing into 5-tick spawn wipes, the exit ladder would shine every single run.

## 9. Bold Ideas [Guess]
1. **Evacuation Clock (Burn vs Escape):** Let the player spend a relocation to *extract* an installation early for bonus campaign loot/salvage—shrinking your defense while you still hold for prizes.
2. **Dynamic Corp Counter-Adapts:** Instead of only aiming HUNTERs at `THE CORP GOES HERE`, let the corp buy 1 visible counter-mod at Pause 4 based on your top damage class (e.g., flak vests vs Gunner, EMP sweep vs Hacker), forcing mid-raid pivots.
3. **Destructible Bridges / Permanent Scars:** Let one street work per raid be a *demolition* (permanently seals a street or collapses an outpost for instant evidence burn), trading map geometry for survival.

## 10. Rules I Could Not Understand (Quoted from `RULES.md`) [Hand]
- `"When every unit of the total is routed the raid ends clean at once."` — Unclear that riders/1.5x HARD burn trigger this mid-wave and still bank the unfinished wave's prize while enemies walk toward the site.
- `"Each FORENSICS not routed trims those cuts by 60%."` — Unclear if multiple FORENSICS stack multiplicatively (`0.4^n`) or additively, and whether rider FORENSICS count.
- `"Steps scale the family: x0.35 / 1.7 / 4.2 of the picks' average strength (common 1, uncommon 2, rare 3)."` — Unclear how Act Two's "steps 1 and 2 in one pick" computes average strength, or why `JAM` step 2 C added smaller numbers than step 1.
- `"The number in brackets counts where rooftops of the two classes share a junction."` — Unclear from rules alone whether the bracketed buff is global or restricted to streets touching that shared junction.
- `"Stops never pile over 16 ticks on a unit, nor over 12 ticks on one street (STOP SPENT)."` — Unclear whether `STOP SPENT` also cancels stop-triggered morale damage (`FOLLOW-UP`, `JAM TALL`, `LOCKJAW`).
