# D4-E12 Shifting Waves, twelfth pass - rules (every number is in sim.py; env knobs E_* override for tuning)

**E12 = E11 plus a rule that makes the third printed turn matter (round-1 full-game critic, change 5 / C12; coordinator brief 2026-10-29, designer asleep: every call
logged below).** Everything in the E11 section below still holds (run HP 30, 4 waves, climax by node, REST 30 %, 0-RAM cards) except where this header replaces it.
Knob: `E_E12` (comma list; default `trig2,set`; `off` = E11 exactly).

## The E12 rule (player-facing)
**Trigger fires a unit on the outer ring (+2) only. Once a wave has dropped to ring +1 it can no longer be fired, so you decide two turns before it lands whether to spend its
hit now, on whatever stands inside it. At END TURN you may also set next turn's wave step (0, +1 or +2; the printed step is the default): the wave on ring +2 lands at its
sector plus this turn's step plus the step you set.** Read it as: the wave you can see on the rim lands at the end of the turn after next, and both of your answers to it
(fire it now, or choose where it comes down) are only open now.

- **Trigger (`trig2`).** Same card, same cost (1 RAM), same path (per covered sector the hit strikes the first inner unit, else the tower slice; the unit is consumed;
  the kill refund stays). Legal targets: units on ring +2 only (E11: ring +1 or +2). The climax Ring stays untargetable.
- **SET (`set`).** An END TURN option next to the soak choice. It never changes this END TURN (checked); it replaces next turn's printed step; the step printed for the turn
  after stays a default you can set next turn. Hold still works (a Hold this turn shifts the schedule first, then the set step is written). Values `E_SETSTEPS` (0, 1, 2).
- **Retune: Router normal climax width cap 3** (`E_NODEN=0,0,10,2,3,0`; E11 4). Firing only from ring +2 costs every policy HP (fight mode: greedy 13.8 -> 18.7 %,
  lookahead-2 8.5 -> 15.3 % at width 4); a 3-wide climax brings the normal fight back into the bands.
- **Not retuned (open):** the Elite and the Server Rack keep the E10 climax. With trig2 the Rack costs greedy 41 % of run HP and greedy netrun survival falls to 60 %
  (target 80-90 %). A width-5 Elite / Rack climax only lifts it to 67 % (census.md); the Rack needs its own lever (fewer climax units or REST 40 %), not measured.

## Prototype (play.py)
The +1 box of the WAVE TURNS strip is the SET dial (cyan, notches above and below; click to cycle printed -> each other step -> printed; filled when set). Cyan ticks past
the rim mark where each ring +2 unit lands with the dial's step (hollow = printed step, filled = set). Trigger targets only appear on ring +2. The BEST LINE label
lists plain lines (a set never changes this END TURN).

## Candidates measured (census.md has the table)
SET alone, RETAIN (unplayed cards stay, the hand refills to 5), TWD (Twist works on ring +2 only and bends that wave's last step, at the end of next turn),
TRIG2 alone, TWL + SET (Twist bends a wave's last step: ring +1 now, ring +2 next turn) and TRIG2 + SET + climax width 3 (chosen). TAG (a unit once hit never grows again)
is implemented (`E_E12=tag`, selftested) but was not measured.

## Planners
Every policy enumerates END TURN with the soak options only; the SET step is chosen at the root by lookahead-3 and rollouts (two-stage: best line first, then each
other step for that line, kept when it scores more than `E_SETEPS` = 0.5 better). Greedy, lookahead-2 and the novice keep the printed step: neither can see a landing two
END TURNs out, so for them the choice is a tie (measured: per-seed results identical with SET on and off, 40 greedy and 20 lookahead-2 fights).

**Selftest:** `python sim.py --selftest` runs E11's full set plus E12: every END TURN option (soak x set) of 60 seeds preview == resolve with the log accounting; a set
option never changes this END TURN (log, HP, slices, rings, tower); next turn's step is the set value and the turn after is the printed one; every ring +2 unit lands at
its sector + this step + the set step; the planner fast path (`set_variants`) equals end_turn; plain options equal E11 (`E12` off); trig2 targets ring +2 only; preview ==
resolve on every END TURN option under trig2 + set and twl + set; and the measured knobs (retain card conservation and refill, twd / twl delayed Twists land where
`arrival_sector` says, ring +1 Twists turn now, tag units never grow again).

## Calls (coordinator, designer asleep)
1. Chosen rule = trig2 + set + Router climax width 3: the only candidate with a lookahead-3 gap above 2 pp (+2.7 pp, se 1.8, 20 paired fights) and normal-fight bands in range.
2. SET kept although alone it is worth +0.5 pp: it costs greedy and lookahead-2 nothing (identical play), gives the third printed box a readable job, and adds to trig2.
3. Router climax width 4 -> 3 instead of raising RUN HP (a bigger RUN HP shrinks every percentage, the gap included).
4. Elite / Rack left at the E10 climax pending a retune (no time in this pass); reported as a MISS on greedy survival.
5. The planners' SET choice is two-stage at the root (cost); the inner turns keep the printed step (a choice there only moves landings past the horizon).
6. TAG not measured (guns almost never reach ring +2, so a hit there is rare; lowest prior).

---
# HISTORY: E11 and older text (superseded where E12 above says so)

# D4-E11 Shifting Waves, eleventh pass - rules (every number is in sim.py; env knobs E_* override for tuning)

**E11 = E10 without Trace, plus the netrun layer (designer rulings 2026-10-28, game-v2).** Everything in the E10 section below still holds (HP-first planner score, the
Trigger-kill refund, Brace, soak at END TURN, the pip economy), except where this header replaces it. E10 and older text is history.

## What changed
- **Trace is gone.** Cards cost RAM only. There is no Trace meter, no lockdown and no Trace-to-Heat conversion (Heat is campaign-wide; a netrun adds it per node, outside combat).
  RAM costs: Nudge 1, Spin2 1, Spin3 1, Strike 1, Trigger 1, Brace 1, Shove 2, Firewall 2, Pull 0, Twist 0, Hold 0 (`E_C*`).
  The three 0-RAM cards stay free because each is already limited: one copy each in the deck, and Twist and Hold work once per turn (Twist turns one ring once, Hold zeroes this
  turn's step once). Pull lost its old Trace 1 price; Pull at 1 RAM and Twist at 1 RAM were measured (census.md, card use) and not adopted.
- **The "heat" star is replaced by CLEAN: take 0 HP this fight** (`E_SCLEAN`; placeholder like the other challenges).
- **HP carries over.** The operative's HP is the **RUN HP: 30 pips** (`E_MAXHP`). HP lost in a fight stays lost for the rest of the netrun. Tower slices reset every fight
  (fight-only), so soaking a hit with a slice is still a real trade against run HP. The wheel draws run HP as pips around the core: green = left, red = lost this fight,
  grey = lost earlier in the netrun.
- **Shorter fights: 4 waves** (`E_NW`; E10 6), so a fight lasts 5 turns (wave k lands at the end of turn k + 1); the climax is still the last wave. 5 and 6 waves were measured.
  E10's harder opening (dense, pre-grown wave 1, a hand of 4 on turns 1-2) is off (`E_EARLYW`, `E_EARLYG`, `E_HANDEARLY` keep it as knobs): with HP carried over it doubled the
  normal fight's cost.
- **Router normal** (`E_NODEN`): the climax is 2 units (a Payload plus one), total width up to 4, never the Ring. Almost all HP is lost to the climax, so its size is the main
  per-fight lever.
- **Elite** (`E_ELITE`): the normal lineup with E10's climax (a Payload plus 2, up to the full ring; 30 % of the time one width-6 Ring instead).
  **Server Rack** (`E_RACK`, the last node): the Elite plus one extra wave (5 waves, 6 turns). The Adjuster is in every fight as before (10 HP). Entry growth on every unit
  (`E_ELITE=0,1,...`) was measured: it adds almost nothing, so it is off.
- **The netrun** (`E_RUN`): Router, Router, Elite, Router, REST, Server Rack (5 fights). A loss ends the run.
- **Healing** (`E_HEAL=rest`): one **REST node before the Rack heals 30 % of RUN HP (9 pips)** (`E_RESTPCT`). Nothing heals after a fight. Other knobs: `none`, `post`
  (`E_POSTHEAL` pips after every won fight), `rest+post`. Heals never go above RUN HP. With no heal, greedy survives 75 % of netruns and the novice 5 %; the REST lifts them to
  90 % and 15 % (census.md).

## Policies over a netrun (tuning/netrun.py)
Greedy, lookahead-2, lookahead-3, rollouts and the sensible novice play every fight of the run with the HP they carry in. Every policy ranks lines HP-first, so HP is valued
across the run; rollouts and lookahead-3 also value a loss (it ends the run) far below any HP total.

**Selftest:** `python sim.py --selftest` runs E10's full set (preview == resolve, Trigger paths, Brace, soak, refund, HP-first order) plus E11: no Trace anywhere (no Trace
state, table or lockdown entry; every card changes RAM by its cost and nothing else), run HP carries over exactly between fights (each fight starts at the HP the last one
ended with, plus heals), heal accounting in all four heal modes (REST amount, post-fight amount, never above RUN HP, the run total), elite and Rack lineups, and preview ==
resolve on elite and Rack fights.

---
# HISTORY: E10 and older text (superseded where E11 above says so)

# (history) D4-E10 Shifting Waves, tenth pass - rules (every number is in sim.py; env knobs E_* override for tuning)

**E10 = E9 plus three changes (designer go-ahead 2026-10-28).** Everything in the E9 section below still holds (Brace, soak at END TURN, the plain 12-HP Ring, E8's pip economy),
except where this header replaces it. E9 and older text is history.

## What changed
- **HP-first planner score** (`E_SCORE=hp`; `old` restores E9). Every policy (greedy, lookahead-2, lookahead-3, rollouts, novice) ranks a line by HP lost first, then slice pips lost,
  then damage dealt and kills as tie-breaks: score = -1000 x HP - 50 x slice pips + 0.25 x (4 x damage + 25 x kills) (`E_HPW`, `E_PIPW`, `E_TIEW`). Rollouts value a fight end in HP
  (a win = 7.5 HP, a loss = -18.75 HP). The prototype's BEST LINE label uses this score, so the label is always a least-HP line.
- **Trigger-kill refund** (`E_REFUND=ram`, `E_REFCAP=1`). When a Trigger hit kills a unit, you gain 1 RAM this turn, at most once per turn. `E_REFUND=draw` draws 1 card instead
  (measured the same). The Trigger preview shows the refund, and the prototype draws it as a gold burst with a RAM pip (a card for the draw option).
- **Harder opening.** Wave 1 is a full ring: 3 units, total width up to 6 (`E_EARLYW=3,6`, `E_EARLYN=1`), and its units enter already grown +1 (`E_EARLYG=1`). The hand is 4 cards on turns 1 and 2 (`E_HANDEARLY=4,4`), then 5.
  RAM stays 4 (`E_RAMEARLY` = RAM 3 on the opening turns, measured, not adopted). No single lever got turn 2 below 72 % of seeds at 0 HP (Brace plus soak absorb the whole first landing), so the opening uses all three.
- **Player HP 15** (E9 12), to pay back the harder opening.

## Prototype (play.py)
BEST LINE label (HP first) at the bottom of the board; the refund pop; one bezel arc per landing unit across its landing sectors, with red diamonds for the HP that gets through;
grown chevrons drawn as hollow pink chevrons; the Adjuster drawn as a gold body on its ring; a shield icon on SHIELD slices.

**Selftest:** `python sim.py --selftest` runs E9's full set plus E10: refund preview == resolve (hand-built; every Trigger and a second Trigger of 60 seeds, both modes, caps 1 and 2:
the RAM / hand change equals the previewed refunds, the cap holds, the end-turn preview still equals the resolve), HP-first ordering (HP lost never decreases down the ranked list, so
no 0-HP line ranks below one that takes HP; slice pips never decrease within one HP value), and the opening (RAM, hand and wave-1 size and growth on turns 1-2, none on wave 3).

---
# HISTORY: E9 and older text (superseded where E10 above says so)

# (history) D4-E9 Shifting Waves, ninth pass - rules (every number is in sim.py; env knobs E_* override for tuning)


**Seal dropped (coordinator, 2026-10-28, delegated by the designer):** the census showed it inert at any Ring HP (guns never reach ring +2 past the inner waves). The climax Ring is now plain (12 HP, hit 2); `E_RINGDEF=sealed` restores it. The E8 selftest still checks the sealed path as a knob.
**E9 = E8 plus skill-ceiling and choice fixes (brief 2026-10-28).** Everything in the E8 section below still holds, including the pending sign-offs
(each landing chips 1 slice pip, Payloads in normal waves, the Ring is never a Trigger target), except where this header replaces it. E8 and older text is history.

## What changed
- **Brace** (new card, 1 RAM / Trace 0, 1 copy, `E_NBRACE`). Pick a tower slice. The next landing on that slice this turn is blocked entirely: no HP, no chip, no Worm wear, no jam.
  A second landing on the same slice that turn (the Adjuster's strike) lands as normal. Wasted if nothing lands there. Drawn as a white bracket over the slice.
- **Soak choice at END TURN** (`E_SOAK=slice`). For each slice you mark, every pip that gets past its block chips that slice instead of costing HP, until the slice breaks.
  Unmarked slices send the overflow to your HP (the E8 rule). You trade HP (it carries through the run) against the slice's ability (this fight).
  The choice is part of END TURN, so the preview, the planners and the selftest all see it. Trigger tower hits (played mid-turn) never soak.
  The per-turn stance toggle ("soak with the tower" / "soak with you", `E_SOAK=stance`) is measured too and played the same; per slice is kept.
  Drawn as orange chevrons in the slice; click a slice to toggle it.
- **Hits below HP, so growth bites on 1-wide units:** Packet 3 HP / hit 2, Jammer 2 HP + 1 shield / hit 1, Payload 4 / 3 (Worm 3 / 2 unchanged). Growth stays +1 per ring traveled unhit,
  and chevrons still never outnumber the HP segments.
- **Ring HP 2 per sector (12).** Hit 2 per slice, sealed on ring +2. **The seal still changes nothing:** the no-seal ablation equals the chosen variant to the last digit, because the guns always shoot the nearer waves first (about 1 shot per fight reaches the sealed Ring). Recommend dropping it (open question).
- **Player HP 12** (E8 13), and **Hold costs Trace 0** (E8 1; it was the least-played card).
- **Tested and not adopted:** a SHIELD slice that blocks one whole landing per turn (`E_SHWHOLE`; too strong next to Brace), a score charge for breaking a slice (`E_BRKW`),
  Trigger overkill carrying inward (`E_OVERKILL`), banking 1 unspent RAM (`E_BANK`), and the Ring's per-sector wound cap (`E_RINGWOUND=capw`). See census.md.

## Policies (tuning/fast.py)
- **Sensible novice** (the "bad" tier): plays a random card among those whose immediate effect on this END TURN beats not playing it, and picks a random soak option. No planning.
- **Lookahead-3** (a "best" tier): top lines now, two draws of next turn, each valued by the best line of the turn after. **Rollouts** (E8 strong) are kept.

**Selftest:** `python sim.py --selftest` runs E8's full set plus E9: Brace (hand-built: blocks one landing entirely, and only one; every Brace of 40 seeds preview == resolve with the log accounting),
whole-landing SHIELD, soak (every END TURN option of 60 seeds: preview == resolve, the log accounts, only marked slices soak), and the seal (a 12-HP Ring lands under idle guns, the seal eats every shot on ring +2).

---
# HISTORY: E8 and older text (superseded where E9 above says so)

# D4-E8 Shifting Waves, eighth pass - rules (every number is in sim.py; env knobs E_* override for tuning)

**E8 = E7 rescaled to small counts that the wheel draws as pips, plus the designer's E7 answers (2026-10-28).** Everything in the E7 section below
still holds (3 rings, one shared printed rotation shown 3 turns ahead, fixed lineup of 6 waves, Trigger, outcome-aware forecast, optional Adjuster with
its ward, spinner only) except where this header replaces it. The E7 text and everything older is history.

## Rulings applied
- **Stars.** The win is its own star with its own reward. Each of the 3 drawn challenges (from scrap / card / daemon / heat, E7 wording, untuned) is +1 star. Max 4.
- **Reverse is dropped.** **Hold replaces Stall** (0 RAM / Trace 1). It puts a 0 into the shared schedule this turn, and the rest of the schedule shifts one turn later.
- **Twist turns one ring (V3, on).** Twist (0 RAM / Trace 0, `E_TTW`; E7 was Trace 1) turns ring +1 or ring +2, your pick, +1 or -1 extra on that ring's step at this END TURN.
  Every other ring follows the printed rotation. This is how you line an outer unit up behind an inner one for next turn's Trigger.
- **Climax Ring, sealed.** On ring +2 the Ring is sealed: nothing damages it (a gun shot at it is wasted on the seal) and no card targets it. From ring +1 inward it is plain.
  It is never a Trigger target (a Trigger would consume the boss, `E_RINGTRIG`), and it does not grow (it can't be hit while sealed, so it always would, `E_RINGGROW`).
  Ring: 1 HP per sector (6 in all), hit 2 on every slice. Idle guns leave it at 1 HP (hit 1, 6 pips onto the tower). A Strike, a Firewall or a gun turned onto it kills it.

## Small-count economy (every count is a pip)
- **Player HP 13** (`E_MAXHP`). **RAM 4** (`E_RAM`; E7 3). Hand 5.
- **Units** (per sector of width: HP segments / hit chevrons; a wide unit lands its hit on every slice it covers):
  Packet 3 / 3 (plain), Worm 3 / 2 (plain, wears 1 extra slice pip), Jammer 2 + 1 shield pip / 2 (shielded, jams), Payload 4 / 4 (armored), Ring 1 / 2 (sealed on +2, then plain).
  Normal waves now draw Payloads too (weight 15 of 115, `E_KY`). Otherwise an armored unit only ever showed up in the climax, with nothing behind it to Trigger.
  The climax still has its Payload.
- **Wounds: hit = HP left, capped** (`E_WOUND=cap`). A unit's hit (per slice) is the lower of its printed hit (base + growth, at most 4) and its HP left.
  Read it as "chevrons never outnumber the HP segments". The designer's first rule, each HP lost lowers the hit by 1 (`E_WOUND=minus`), was too strong:
  wide units were disarmed after 2-3 shots and the Ring after 1. See census.md.
- **Growth: +1 hit per ring traveled unhit** (never above 4 chevrons).
- **Guns:** every gun shot is 1. TURRET fires 1 shot, BURST 2, each at the nearest unit in its sector. **Strike** = 2. A **Trigger** hit = the triggering unit's hit.
  Firewall burns 1 per covered sector (2 units). A Shove bump is 1 to each unit.
- **Tower slices: 2 HP each, so a slice is intact, cracked or broken.** A broken slice loses its ability. Every landing hit cracks the slice it lands on (-1 pip, `E_SLICE=chip`).
  A SHIELD slice blocks up to 2 of that hit (`E_SHB`) and any other slice blocks 1. The rest goes to your HP. Worm wear takes 1 more pip. REPAIR mends 1 pip per turn.
- **Adjuster:** 10 HP, strikes 2 / 3, armored in its strike phase (E7 Block 8), ward 1. Trace lockdown 3 HP. Turn rider 1.

## Defense types (one glyph state each)
- **Plain:** the HP segments drop by the hit.
- **Shield** (Jammer): a separate layer of cyan pips that empties before HP, one pip per hit pip. It does not regenerate (`E_SREGEN=0`).
- **Armor** (Payload; the Adjuster in its strike phase): each incoming hit is 1 less. A gun shot (1) does nothing, a Strike does 1, and a Trigger does its hit minus 1.
  Armor is the reason to Trigger a Payload.
- **Sealed** (Ring on ring +2): immune and untargetable.
- Order for one hit: sealed eats it; armor and ward take theirs off; shield pips; then HP (`absorb()` in sim.py).

**Selftest:** `python sim.py --selftest`. It checks E7's full set: preview == resolve with the log accounting for every change, rim landing, Trigger preview == resolve,
wide landing, lineup spent == win, rotation, Hold, ward, Ring landing, and the outcome forecast. E8 adds the sealed Ring (guns waste a shot, no card targets it,
Strike works from ring +1), armor against a gun shot / Strike / Trigger, shield order, the absorb table, preview == resolve on every V3 Twist (the twisted ring
turns by step + 1 and the others by the printed step), and the pip ranges.

---
# HISTORY (older): E7 and older text (superseded where E8 above says so)

# D4-E7 Shifting Waves, seventh pass - rules (every number is in sim.py; env knobs E_* override for tuning)

**E7 = E5 with the designer's new bones (2026-10-28).** Everything in the E5 section below still holds (3 rings, ONE shared printed rotation shown 3 turns ahead, steps {0,+1,+2},
wounds lower the hit, a shield survives a blocking hit at 1 HP, spinner only) except where this header replaces it. The E5, E4 and E3 text further down is history.

## The fight
- **Fixed lineup.** A fight is 6 printed waves (`NWAVES`, knob `E_NW`). The kinds and widths of every wave are shown from the start (lineup strip); a wave's exact sectors show when it enters ring +2.
  Turn 1 starts with wave 1 on ring +1 and wave 2 on ring +2 (ring NOW is empty, nothing lands on turn 1). At each END TURN the rings step in and the next wave enters ring +2.
  Wave k lands at the end of turn k + 1, so a fight with no Stall runs 7 turns. **You win when the last wave has resolved (landed or destroyed) and you are alive.**
- **Climax.** Wave 6 is bigger: a Payload (width 2) plus two more units, up to the full ring (6 sectors). 30 % of the time (`E_RINGP`) it is instead ONE width-6 Ring.
- **The Adjuster is the optional boss** (60 HP, same 3-turn cycle, Block 8 and its 10 / 16 strike in phase 2). Killing it ends the fight at once (a win, and the daemon star).
  **Boss effect, ward:** while it lives, every unit covering the Adjuster's current sector (any ring) is warded: each gun shot and Strike on it deals 4 less (`WARD`).
  A Trigger hit, a Firewall burn and a Shove bump ignore the ward. The board marks warded units (gold shield) and the Adjuster's sector (gold arc inside ring NOW); the end-turn preview includes it.

## Units: fewer and wider
- 2 units per normal wave (total width at most 4), 3 in the climax: 4-6 units on the board at once. Width 1-6 sectors: Packet 1-3, Worm 2-3, Jammer 1-2, Payload 2, Ring 6 (climax only).
- A wide unit moves as one block and lands its hit on **every** slice it covers. Its HP is base HP x width (`E_HPW` = 1.0). Base numbers: Packet 20 HP / hit 22, Worm 24 / 16 (wears 3),
  Jammer 18 / 10 (jams), Payload 44 / 34, Ring 16 / 14. Growth +4 per ring travelled unhit.
- **Wounds lower the hit**, per slice: hit = base + growth - (1 x HP lost) / width (`V1K = 1`, E5 was 2: with wide units and 3 guns, 2 per HP erased almost every landing).
- Guns, Strike and Trigger reach a wide unit through any sector it covers (a gun shoots the first unit in its sector, ring NOW first, the Adjuster first when it faces it in range).

## Trigger (new card, 1 RAM / Trace 1, 2 copies): forced early resolution
Pick a unit on ring +1 or +2. It resolves NOW: for each sector it covers, in sector order, its hit travels straight inward and strikes the first unit in that sector on an inner ring
(that unit takes the hit as damage, and its own hit then drops by the wound rule). If the path is clear, the hit lands on the tower slice facing that sector now (shield, Worm wear, Jammer jam as at landing).
A unit killed by an earlier sector's hit is gone for the later sectors (that hit travels on). The triggered unit is consumed. Each hit on a unit is one **interference** (the card star).
The preview (`trigger_preview`) draws every sector's path and result before you commit; the selftest checks it equals the resolve on every legal Trigger.
The rotation is shared, so outer and inner waves keep their relative alignment once a wave has entered; alignment changes come from Shove, Pull, and (E7) a Stall:
**a ring queued behind a Stalled ring still turns by the printed step** (`E_QTURN`), so a Stall shifts the rings behind it against the stalled one.

## Outcome-aware forecast (critic fix)
Every unit's print already applies our own guns, REPAIR, ward and Firewall, assuming you play nothing more: "shot dead now / T+k" or "lands T+k: N to HP" (`fate`, `forecast`, `landing` simulate the coming end turns).
The rim numbers (`landing(st, 0)`) are what lands this turn after the guns fire. The selftest checks the printed fate of every unit equals what happens with no more cards.
The printed hit stays base + growth - wounds; the critic's "hit = current HP x k" was not adopted (see open questions).

## Cards (RAM / Trace) and deck
Deck 13: Nudge x2, Spin2 x2, Spin3, Strike, Shove, Pull, Stall, Twist, Firewall, Trigger x2. Stall 2 RAM / Trace 3 (E5: 3 RAM). Shove cannot move a width-6 Ring. Pull needs every covered cell on the inner ring free.
Other costs as E5: Nudge / Spin2 / Spin3 / Strike 1, Shove 2 / +2, Pull 0 / +1, Twist 0 / +1, Firewall 2 / +2 (4 HP to each of the next 2 units through, per covered sector).
Options (off by default, measured in census.md): `E_HOLD=1` Hold (E6, designer-approved 0 RAM / Trace 1: this turn's printed step is 0, the rest of the schedule shifts one turn later) replaces Stall;
`E_V3=1` Twist turns one ring (an alignment lever); `E_REV=1` adds Reverse (2 RAM / Trace 3: this turn ring +1 resolves, every unit Triggers, before ring NOW lands).

## Star challenges (placeholder design)
Three of these four are drawn per fight (seeded) and shown with live met / failed state; stars = 1 for the win + 1 per challenge met (0 on a loss, max 4):
scrap = at most 1 slice broken (`E_SSCRAP`; 0 broken was reached in under 5 % of fights); card = 8+ Trigger hits on units (`E_SCARD`; 3 was met in every won fight);
daemon = kill the Adjuster; heat = end with Trace <= 2 (`E_SHEAT`).

## Turn order (E7)
1) You play cards (a Trigger resolves at once). 2) END TURN: guns fire sector 0..5 (ward applied); REPAIR; (Reverse option: ring +1 Triggers); ring NOW lands on every covered slice
(+ the Adjuster's strike); Trace lockdown check; jams tick; rings step in and turn (stalled ring holds; queued rings hold but turn); growth; Firewall; the next wave enters ring +2.
The fight ends at once when the Adjuster dies, you die, or the lineup is spent.

**Selftest:** `python sim.py --selftest` (PASS: preview == resolve with the log accounting for every change, rim landing == what lands, Trigger preview == resolve on 1280 Triggers,
wide-unit landing covers every sector, lineup spent == win at turn N + 1, shared rotation arrival, Hold schedule shift, ward, Ring landing and Trigger, outcome forecast == outcome). Also PASS with `E_V3=1`, `E_REV=1`, `E_HOLD=1`.

---
# HISTORY: E5 and older text (superseded where E7 above says so)

# D4-E5 Shifting Waves, fifth pass - rules (every number is in sim.py; env knobs E_* override for tuning)

**E5 = E4 plus the critics' rules asks.** Everything in the E4 section below still holds except the five changes here (E3 and E4 text further down is history).
Two fresh critics scored E4 32/50 and agreed that the rules, not the look, now cap it: the 3-turn forecast rarely paid off (fights ran 4.5-5 turns), a shot that did
not kill changed nothing about what the unit landed, the whole wave moved as one rigid body, Pull and Firewall were each played on under 12 % of turns, and slices broke all at once.

1. **V1, wounds lower the hit.** Every HP a unit has lost lowers the hit it lands by 2 (`V1K = 2`, knob `E_V1`): hit = base + growth - 2 x HP lost, never below 0. A Packet (8 HP, hit 16) shot by a
   TURRET (5) lands 6; a Strike (8) kills it. The printed T+n strip, the rim dots and the hover preview all show the wounded number (`sim.unit_hit(u)`). Growth (+4 per ring) still only applies to a unit that was not hit that turn.
2. **V2, longer fights (target 6-9 turns).** (a) A shield that blocks part of a hit and would break survives at 1 HP; a shield already at 1 HP breaks normally and a Worm still wears it (knob `E_V2`).
   (b) Adjuster 33 HP (was 24; 36 gave lookahead 63 %, 33 gives 73 %); each ring holds exactly 3 units (was 3 plus a 4th half the time: `NBASE = 2`, `DENS = 1.0`); unit hits Packet 16 / Worm 12 / Payload 28 (V1 takes the sting out of wounded units, so the base hits went up 3/2/2).
3. **V4, non-negative steps.** The printed wave rotation is drawn from {0, +1, +2} only (list 0, 0, 1, 1, 1, 2; knob `E_V4`): the wave never turns back, Nudge-style reversal is only available through Twist -1.
4. **Card retune** (so that Pull and Firewall are not dead): Pull costs 0 RAM / Trace 1 (was 1 / 0); Firewall burns 4 HP per unit (was 2), still 2 units, still 2 RAM / Trace 2.
5. **Twist** still offers both directions every turn (`("Twist", +1)` and `("Twist", -1)`; with V3 on: `("Twist", (ring, +/-1))` for ring 1 and ring 2, so preview and census see both).

**V3 (OPTION, off by default, needs a designer decision): Twist turns one ring.** `E_V3=1`. Twist (0 RAM / Trace 1) turns ONE ring you choose, ring 1 or ring 2, +1 or -1 extra on that ring's step at this END TURN;
every other ring still follows the printed rotation. This bends the ruling "rings rotate together" for one card only. A unit in ring d lands at sector + (step of this turn + Twist if ring d is the twisted ring) + the printed steps after that.
Printed schedule (`schedule(st)`) is unchanged under V3 (the Twist is shown on the twisted ring only: `step(st, 0, d)`). Numbers with V3 on (census row "E5 + V3", run at Adjuster 36 HP): greedy 63 %, lookahead 77 %, 7.2 / 7.4 turns, Twist in the best line on 18 % (greedy) / 20 % (lookahead) of turns, real choice 50 %, and the plan cap is hit on 15 % of turns (107 of 718: four Twist choices instead of two blow up the plan count), so V3 would need a tighter plan cap or a cost to ship.

**Final constants (defaults in sim.py):** Operative 60 HP, RAM 3, hand 5; Adjuster 33 HP, Block 8, strikes 10 / 16; units Packet 8 HP / hit 16, Worm 11 / 12 (wear 3), Jammer 9 / 6, Payload 22 / 28; growth +4; 3 units per ring;
V1K 2; shield absorb 1.5 raw per HP with the 1-HP floor; steps {0,+1,+2}; Pull 0 RAM / Trace 1; Firewall 2 RAM / Trace 2, 4 HP x 2 units; all other costs as E4.
Everything else (3 rings, shared rotation, Adjuster cycle, Trace, slices, Breaker wheel) is E4.

**Selftest:** `python sim.py --selftest` (PASS: preview == resolve with the log accounting every change, printed forecast == arrival, rim preview == landing, arrival sector == sector + the sum of the next d printed steps with and without Twist,
Pull on the Adjuster, Firewall unit count, shield rounding and floor). Also PASS with `E_V3=1` and with each of `E_V1=0`, `E_V2=0`, `E_V4=0`.

---
# HISTORY: E4 and E3 text (superseded where E5 above says so)

# D4-E4 Shifting Waves, fourth pass - rules (every number is in sim.py; env knobs E_* override for tuning)

**E4 (designer 2026-10-28: "3 rings, and rings rotate together").** Everything below is E3 except:
1. **3 wave rings** (depths 0, 1, 2; `NRING = 3`). Units land from ring 0 and step one ring inward per turn. The forecast is "this turn, next turn, the turn after".
2. **One shared rotation.** There is no per-ring arrow any more. Each turn the whole wave turns by ONE printed step (drawn per seed from {-1, 0, +1, +2}, weights -1 x2, 0, +1 x2, +2). The
   schedule is printed three turns ahead: `[this turn, next turn, the turn after]`. A unit in ring d lands in sector (its sector + the sum of the next d printed steps) mod 6, readable at a glance.
   A ring that is Stalled or queued behind a Stall does not turn that turn (it did not move).
3. **Twist** (0 RAM / Trace 1): the whole wave turns +1 or -1 extra on THIS turn's step (the one at END TURN); once per turn; it changes the arrival sector of every ring behind ring 0.
   The printed schedule shows the twisted first step. Stall still holds one ring.
4. **Adjuster on 3 rings.** Same 3-turn cycle, phase = (turn + 2) mod 3: phase 0 it hangs back on ring 2 (out of gun and Strike range; a Pull drags it to ring 1 for that turn, no Block), phases 1 and 2 it sits on
   ring 1 in range (phase 2: Block 8 and its strike at END TURN). In range 2 turns of 3, as before. The guns and Strike still reach every ring (0-2) for ordinary units.

The text below is the E3 rule set; where it says "4 rings", "its own printed rotation" or "Twist on the ring that arrives next turn", read the three points above instead.


**Idea (unchanged core).** Your code base is a 6-slice wheel (the tower) that never turns on its own. The enemy is a stack of 4 visible concentric
**wave rings**, split into the same 6 sectors. Each end of turn the innermost ring lands on the slice facing each of its sectors; every other ring steps one ring
inward and turns by its own printed rotation (one arrow per ring with its step as pips), so what lands is not what you see now, but it is printed. Two levers, one RAM
pool: **turn the tower** (Nudge, Spin) or **bend the waves** (Shove, Pull, Stall, Twist, Firewall).

**Common fight.** Operative 60 HP, RAM 3 (Breaker wheel). Hand 5 from a 12-card starting deck, drawn at random (seeded), reshuffled when empty:
Nudge x3, Spin2 x2, Spin3, Strike, Shove, Pull, Stall, Twist, Firewall (6 tower cards, 5 wave cards, 1 Strike). Enemy: Claims Adjuster 24 HP (tuned).

## What changed from D3-E (the D4 brief, item by item)
1. **Readability.** Only rotation as ring motion (no shuffle ring; no Reverse card). One yellow arrow per ring with its step as pips. Four unit types, four silhouettes:
   Packet (square), Worm (zigzag), Jammer (circle with slash), Payload (diamond with bars). **Rim landing preview:** around the tower, per sector, red dots =
   raw damage landing there at the end of this turn (filled, 1 dot per 5) and next turn (hollow). The T+0..T+3 strip shows each ring as it will ARRIVE (rotation applied).
2. **Threat.** No x0.3 scaling: slices 6-9 HP, units bigger (E3: Packet 8 HP / hit 16, Worm 11 / 12, Jammer 9 / 6, Payload 22 / 28). **Growth:** a unit that steps one ring inward
   (or waits in a Stalled ring) without losing HP that turn gains +4 hit, printed as pink carets on it and already in the T+n strip.
3. **Wave cards no longer dominate.** Wave cards are LOUD (Trace) and cost 0-3 RAM (see Cards). The cheap tower cards get a **rider**: if you played any tower-turn
   card this turn, the biggest arriving hit (ties: lowest sector) is -5 (once per turn; shown in the f3 log as "turn rider"). Reverse is gone.
4. **Adjuster** (24 HP) stays in the outer rings on a printed cycle: phase = (turn + 2) mod 3. Phase 0: outer ring, out of range. Phase 1: ring 2, in range. Phase 2: ring 1,
   in range, **Block 8 for that turn, and it strikes at the end of the turn** (10, then 16, alternating) on a sector printed 3 turns ahead. In range 2 turns of 3. A gun that
   faces its sector hits it first (nothing screens it). The header says "in range in N turn(s)"; the Adjuster strip shows the next 4 turns.
5. **Code-base cost on the preview.** Every line shows "-N slice HP (repair X)" (net slice HP lost this turn, X = REPAIR ticks of 4 to restore it); the policy score
   subtracts 0.5 per slice HP lost (stated deviation from the common score; the census definitions are otherwise unchanged). Slice HP is not restored between fights.
6. **Plan cap** met by pricing (Stall and Shove cost 3 and 2 RAM; Twist allowed once per ring), by state dedupe (see census.md for
   plans per turn and capped turns; D3: 10.6 % capped).
7. **f3 log** reports every change: each gun shot, REPAIR, each hit with "slice a -> b" (absorb and Worm wear included), each Firewall burn, thorn, Trace lockdown. The
   frame generator asserts that the log reproduces HP, Adjuster HP, every slice bar and total dealt (`frame_resolve` asserts; `sim.log_accounts` is in the selftest).

## Turn order
1) You play cards (RAM 3). 2) END TURN: guns fire sector 0..5 (TURRET 5 dmg, BURST 14, at the Adjuster if it is in range in that sector, else the nearest unit in rings 0-2);
REPAIR mends the most hurt other slice by 4; ring 0 lands sector 0..5 (+ the Adjuster's strike at its sector in phase 2); Trace lockdown check; jams tick; rings advance,
rotate, grow, burn in Firewall sectors; a new outer ring enters (printed from the seed). The preview before END TURN is this exact code (`--selftest`).

## Slices (Breaker order: BURST, SHIELD, TURRET, SHIELD, BURST, REPAIR)
SHIELD 9 HP (E3: absorbs 1.5 raw per slice HP, rounded down: blocks 13; each absorbed point costs the shield 1/1.5 HP, rounded up), TURRET 6, BURST 6, REPAIR 6, DECOY 8, CACHE 6. Non-shield slices absorb 1 raw per HP; the excess goes to your HP.
A broken slice (HP 0) absorbs nothing and does nothing. Jammed slice: disabled for your next turn and the next landing (a jammed SHIELD does not block).
Worm wears the slice it hits by 3 more. Reward pool (not in the census deck): BULWARK 12 HP, THORN 8 HP (5 back), RAILGUN 7 HP / 20 dmg, Swap, Brace, Repair, Overclock.

## Cards (RAM cost / Trace added; wave cards orange, tower cards cyan)
Nudge 1 (turn +-1), Spin2 1 (+-2), Spin3 **1** (half turn), **Strike 1** (8 dmg to any unit in rings 0-2 or the Adjuster in range).
**Shove 2 / +2** (move a unit in ring 0-1 one sector; into an occupied cell both take 4), **Pull 1 / +1** (a unit one ring inward into an empty cell, **or the Adjuster**: in its
out-of-range turn (phase 0) it is dragged one ring inward for this turn only, so it is in range with no Block; its printed cycle is unchanged afterwards. Pulling it in phase 1
or 2 would only move it from depth 2 to 1 and changes nothing mechanically, so it is not offered), **Stall 3 / +3** (a ring in 0-2 does not advance or land this turn; rings
behind it queue; its units grow), **Twist 0 / +1** (replaces Scramble: the ring that arrives next turn (depth 1) turns one extra sector, +1 or -1 as you choose, on its next inward step only; its printed
rotation is unchanged on later steps; a ring holds one Twist; the T+n strip and the rim preview show the twisted arrival), **Firewall 2 / +2** (mark a sector: the next 2 units that
step into it lose 2 HP each, then it ends; it does not expire by time). A cost-0 card still takes its hand slot; Trace is its price.

## Trace (from H1, shown as a meter)
LOUD cards add Trace; it fades 1 per enemy turn; at 6 the core locks down at the end of that turn: 14 HP straight to you and Trace resets to 0. Trace left at the end of a fight
becomes campaign Heat (the census reports it).

## Carry-over
Slice HP lost is the code-base damage that carries past the fight; Trace left is Heat.

## Setup value (the Pareto "real_choice" axis and the planner's tie-break)
RAM left + 0.1 per slice HP - 0.05 per Trace + 0.05 per raw damage the next landing meets a facing shield can soak + 1 if a BURST faces the Adjuster's next in-range sector.

## Tuning (E2)
Adjuster 24 HP; unit hits and slice HP as above; Trace cap 6 so greedy runs into the cap and loses its wave cards while the planner paces them; rider -5 so tower cards
compete; wave cards cost 2-3. Look-ahead candidates (shared harness `_common_K/census.py`) are the top 6 by score, the Pareto front and the top 6 by score + 2 x setup:
rotation-only set-ups score low this turn but matter next turn, and the D3 harness never looked at them.

## E3 changes (designer-approved critic recommendations, 2026-10-27) and final tuning
1. **Pull drags the Adjuster in** (see Cards). 2. **Twist replaces Scramble.** 3. **Shields absorb 1.5 raw per HP; Firewall lasts until it has burned 2 units.**
(E3 history, NOT E4: the E4 sim, README and plates use Packet 13 / Worm 10 / Payload 26.) Final numbers (env knobs in sim.py): unit hits Packet 16 / Worm 12 / Payload 28 (up from 12 / 10 / 26: the weaker shields alone left too little damage to reach 12 % of max HP
taken per enemy turn without the wins collapsing). Twist: cost 0 / Trace 1, depth 1 only (cost 1: 3-8 % of best lines; cost 0 / Trace 0: 40 %, a free tie-break; cost 0 with
rings 1-3 or 1-2 blew the plan cap to 7-30 % of turns). Pull: cost 1 / Trace 1 (free Pull plus free Twist capped 36 % of turns). Spin3 cost 1 (it was 3-4 % of best lines at 2).
Firewall stays cost 2 (cost 1 pushed the plan cap past 15 %). Adjuster HP stays 24: at 30 HP wins fell to 45 % greedy / 55 % lookahead. Fights stay at 4-5 turns: a 7-10 turn
fight at 12 % of max HP taken per turn costs 50-60 of the 60 HP, which cannot coexist with 80 % wins (see README, Tuning).
