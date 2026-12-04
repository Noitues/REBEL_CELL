# Slay the Spire family pass (designer 2026-12-02, "Start it" 2026-12-04)

Design doc only: no game code, no prototype content, no numbers changed. Read-only on the port and the four-wedge
branch.

**The ask (five steps).**
1. Allocate every Slay the Spire card, relic and power to one of our families.
2. Evaluate the allocation and write an identity for each family.
3. Do a second StS pass that reallocates the outliers.
4. Rework the family concepts once more.
5. Check our content against the reworked families and list everything designed wrong for its family. You review
   that list (section 5) and decide how to solve each item.

**Starting buckets.** The nine four-wedge families:
- SAPPER: VIRUS, DELAY, BLAST
- GUNNER: FOLLOW-UP, HOT, AIM
- HACKER: MARK, JAM
- FIXER: REFLECT

Plus the three paper families: HAYWIRE (HACKER), DRAIN and REWIRE (FIXER).

Rules as of four-wedge `1ba96d40c`: `FOUR_WEDGE_RULES_FREEZE.md`, `FAMILIES.md`, `CORP_AND_GAPS.md`, `SIGNATURES.md`,
`TALENTS_IMPLANTS.md`.

**Data.** The StS 2 codex export in `D:/rc_tmp/sts_codex/eng` holds 1158 objects: 595 cards, 298 relics and 265
powers. In StS, powers are the statuses (Poison, Weak, Strength and so on).

**Files.**

| file | what |
|---|---|
| `STS_FAMILY_MEMBERS.md` | every StS object by family after pass 2, with its pass-1 family where it moved (generated) |
| `data/sts_family_pass.csv` | the same, one row per object: text, family, runner-up family, pass-1 family |
| `scripts/sts_family_pass.js` | text rules for both passes (deterministic): `node scripts/sts_family_pass.js <eng dir> 1\|2 <out.csv>` |
| `scripts/sts_family_members.js` | builds the members file and the CSV from the pass-2 output |
| `data/sts_family_overrides_p1.txt`, `_p2.txt` | my hand calls on top of the rules: 212 in pass 1 and 12 in pass 2, each with a reason |

**Not every StS object is a family.** Six pools take what no build owns:

| pool | what it holds | our counterpart |
|---|---|---|
| BASIC | plain damage, plain block, Strength, Dexterity | AMP, RANGE, OVERCLOCK, SPIKE |
| DRAW | draw and finding cards | the DRAW pool |
| ENERGY | energy and cost cuts | the ENERGY pool |
| JUNK | curses, status cards, exhaust payoffs | junk cards, the self-junk flavor |
| RUN | out-of-fight effects: gold, map, rest, max HP | economy talents, implants, doctrines |
| ENEMY | enemy-only powers | the corp's enemy powers |

## 1. Pass 1: the families as they stand

Text rules gave a first draft. I then read every family's list and every unplaced object, and moved what the rules got
wrong (212 hand calls, each with a reason, in `data/sts_family_overrides_p1.txt`).

One call governs the whole pass: **a status carried to every enemy goes to the status family.** Poison on ALL is
VIRUS, not BLAST, because BLAST is damage reach.

| family | StS objects | where StS keeps it | what StS put there |
|---|---|---|---|
| VIRUS | 42 | Silent (poison), Necrobinder (doom) | apply, apply-on-hit, multiply (tick twice, double if present), cash out now, a kill threshold (doom), block from poison |
| DELAY | 45 | Regent, colorless | "next turn" banks (energy, draw, block next turn), Retain, return-to-hand next turn, end-of-turn bombs |
| BLAST | 58 | everyone | damage to ALL, per-enemy scaling, "whenever you X, damage ALL" engines, random multi-target |
| FOLLOW-UP | 7 | scattered | Fatal rewards (max HP, gold, card), energy on a kill, repeat per kill (Echoing Slash), draw on a death |
| HOT | 37 | Silent (shivs), Ironclad | many hits (N times, X times, shivs), damage that grows each use (Rampage, Kingly Punch), copies of itself |
| AIM | 44 | Regent, colorless | **played an extra time** (Burst, Echo Form, One-Two Punch, Replay, Duplication), copies, turns of double damage, choosing the next draw |
| MARK | 46 | Ironclad (Vulnerable) | the target takes more, pile-ons (Gang Up, Flanking), **payoffs per status on the target** (Rend, Sleight of Flesh, Bully) |
| JAM | 30 | Silent (Weak) | Weak (their attacks −25 %), Strength down, a rare Stun |
| REFLECT | 45 | Ironclad, everyone | Thorns, Plating, block that stays (Barricade, Blur), block into damage (Body Slam, Juggernaut), damage caps, taunts |
| HAYWIRE | **0** | none | StS never turns an enemy against its own side |
| DRAIN | 6 | relics | in-fight healing is almost absent; healing is a run resource in StS |
| REWIRE | 43 | Regent (Forge), Defect | transform, upgrade mid-fight, Forge (grow one card), card generation |
| 3 clusters no family names | 111 | Defect, Necrobinder, Ironclad | **ORB** 58 (slots that act every turn and can be fired now), **BODY** 38 (Osty, a second body that soaks hits and attacks), **HP as a cost** 15 (lose HP for power) |

Pools: BASIC 149, DRAW 106, ENERGY 85, JUNK 97, RUN 155, ENEMY 49, unplaced 3.

## 2. Identities, read from pass 1

What StS teaches each family. Its anchors are the StS objects to look at first.

| family | identity (one line) | what StS says | StS anchors |
|---|---|---|---|
| VIRUS | **counters that ripen on corp wedges** | Two shapes of one idea: a tick (poison) and a threshold (doom: dies when the counter reaches its health). Cash-out and multipliers are the payoffs. Poison also feeds defense (Mirage). | Deadly Poison, Bubble Bubble, Accelerant, Outbreak, Doom, Time's Up, Mirage |
| DELAY | **later and bigger** | StS delay always trades now for more later: energy and draw next turn, a Dark orb that grows, The Bomb. Nothing in StS acts after the enemy; that part is ours. | Dark orb, The Bomb, Stone Calendar, Charge Battery, Retain |
| BLAST | **reach pays** | AoE pays less per target than single hits, and engines ping ALL on a trigger (Gravity, Speedster). | Dagger Spray, Whirlwind, Gravity, Noxious-type engines, Chill (scales on width) |
| FOLLOW-UP | **taking pays** | Thin in StS (7): fights have 1 to 3 enemies, so kills are rare, and kills pay rewards, not actions. Our wheel has 12 takeable wedges, so this family is ours to build. StS has no numbers to borrow. | Echoing Slash, Sunder, Knockout Blow, Feed, Gremlin Horn |
| HOT | **many actions, each better** | Two halves: COUNT (many cheap hits, shivs, multi-hit) and RAMP (grows each use). Both need a count maker. | Blade Dance, Accuracy, Rampage, Kingly Punch, Anger |
| AIM | **choose what counts twice** | StS's biggest power pattern: "your next card is played an extra time". Targeting ("hit the right enemy") barely exists. Our needles ARE Echo Form: a needled wedge acts twice. | Burst, Echo Form, One-Two Punch, Duplication, Replay, Double Damage |
| MARK | **the target takes more, and statuses on it pay** | Half the cluster is Vulnerable, the other half reads statuses on the target ("+5 per unique debuff"). MARK is StS's status hub. | Bash, Cruelty, Rend, Sleight of Flesh, Gang Up |
| JAM | **their action shrinks** | StS reduces enemy output (Weak, −Strength) far more often than it skips it; Stun is rare and costly (Whistle, cost 3). | Neutralize, Malaise, Piercing Wail, Dark Shackles, Whistle |
| REFLECT | **defense that stays and strikes back** | A defense build needs a KEEPER (block stays), a CONVERTER (block into damage) and an ANSWER to piercing damage (caps). | Barricade, Body Slam, Juggernaut, Flame Barrier, Thorns, Plating, Buffer |
| HAYWIRE | **their effects land on whoever is next to them** | No StS precedent. Nearest: Thorns and Flame Barrier (their attack hurts them) and Misery (their debuffs spread). Balance must come from our own runs. | none |
| DRAIN | **health is a weapon** | StS keeps in-fight healing scarce. HP as a COST is a strong Ironclad axis (Hemokinesis, Offering) with payoffs on losing HP (Rupture, Inferno). | Not Yet, Regen, Feed; and the HP-cost cluster |
| REWIRE | **make it something else, for good** | StS's strong form is the permanent change mid-fight: Armaments, Apotheosis, Forge. One-turn changes barely appear; card generation is a draw effect, not a change. | Armaments, Forge (The Smith, Bulwark), Transform cards |

## 3. Pass 2: the outliers reallocated

Rules in `REALLOC` (in `sts_family_pass.js`) plus 12 hand calls (`data/sts_family_overrides_p2.txt`).

| cluster (pass 1) | read as | goes to |
|---|---|---|
| ORB (58): a slot that acts every turn and can be fired now | **our wedges are orbs** | Spread by what the orb does: fire-now and multicast → HOT (= FIRE NOW); Dark (grows, fires later) → DELAY; Frost (block) → REFLECT; Plasma → ENERGY; Lightning and Glass (random and all) → BLAST; Focus and orb slots → BASIC |
| BODY (38): Osty and summons | a body that soaks for you is a guard | soak and summon → REFLECT; attacks that grow per attack → HOT; Souls → DRAW; plain Osty attacks → BASIC |
| HP as a cost (15) | health spent for power | DRAIN (health is its currency both ways) |
| card generation (15) | cards from nowhere | the DRAW pool; REWIRE keeps transform, upgrade, Forge |
| kill rewards (3 more) | a take pays | FOLLOW-UP |

Counts after pass 2:

| family | VIRUS | DELAY | BLAST | FOLLOW-UP | HOT | AIM | MARK | JAM | REFLECT | HAYWIRE | DRAIN | REWIRE |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| StS objects | 42 | 50 | 73 | 10 | 47 | 44 | 46 | 30 | 67 | 0 | 20 | 28 |

All 111 cluster objects found a family or a pool. Three StS objects stay unplaced: Enlightenment, Brilliant Scarf and
Radiant Pearl, all cost tricks.

## 4. The reworked family concepts

One row per family. Each family turns one dial of a wedge's action. Its roles:
- **maker**: puts the family's thing on the wheel
- **payoff**: cashes it in
- **scaler**: makes it grow
- **answer**: what the corp does against it (an enemy-only power, ruled 12-03), drawn from StS's enemy powers

| class | family | promise | dial | maker / payoff / scaler today | answer (from StS enemy powers) | change from today |
|---|---|---|---|---|---|---|
| SAPPER | VIRUS | counters that ripen on corp wedges | what else | VIRUS / PAYLOAD / INCUBATE, CARRIER | STERILE (built); Artifact-like "the first status each turn does not land" | ~~adds a threshold~~ **dropped (Q4, 2026-12-04):** virus n already deals n at the tick, so a wedge whose virus reaches its health is already taken; Doom adds nothing. |
| SAPPER | DELAY | later and bigger | when | DELAY / DETONATE / TIME BOMB, DEADLINE | PREDATOR (built) | Identity sentence only: what waits grows. The late step stays the signature. Nothing changes in play. |
| SAPPER | BLAST | reach pays | who | BLAST / FIRESTORM / TARGET ALL, WIDE BAND | THORN GRID as an enemy power; StS Hardened Shell ("loses at most n a turn") caps wide pings | none |
| GUNNER | FOLLOW-UP | taking pays | on a take | FOLLOW-UP / SPOILS, BREACH / CASCADE, MOMENTUM | BULKHEAD (built); Curl Up ("block on the first hit each turn") | Identity widened from "break, act again" to "every take buys something": an action, energy, a card, a carry. |
| GUNNER | HOT | many actions, each better | how often | HOT / SALVO / BELT FEED, FIRE NOW | TRIPWIRE as an enemy power | none; FIRE NOW is StS's orb "evoke", the right home |
| GUNNER | AIM (POINTER) | **choose what counts twice** | where the doubling lands | AIM / FOCUS / LOCK-ON, NUDGE, ANCHOR | DRIFT; StS Intangible punishes the one big hit | The needle is the doubling, so the family's cards are the ones that move or grant it (LOCK-ON, NUDGE, FOCUS). AIM is targeting. See Q1. |
| HACKER | MARK | the target takes more, and statuses on it pay | who takes more | MARK / KILL LIST / PAINT | DECOY SWARM | **adds the status-hub payoff:** "+1 per different status on the target" (StS Rend). It links VIRUS, JAM and HAYWIRE builds through MARK. |
| HACKER | JAM | their action shrinks | what they lose | JAM / EXPOSED / BLACKOUT, SCRAMBLE | REDUNDANT ARRAY | Identity sentence: StS keeps a full skip rare. Our JAM skips at cost 1. See Q2. |
| HACKER | HAYWIRE | their effects land on whoever is next to them | which side it lands on | HAYWIRE / FEEDBACK / PUPPET, BACKDOOR | "a corp of DEFENDs and HEALs around one ATTACK" (CORP_AND_GAPS) | none; flagged as the family with no outside reference |
| FIXER | REFLECT (BLOCK) | defense that stays and strikes back | what else (on your side) | FORTIFY / REFLECT (converter) / BULWARK (keeper) | SEPSIS CLUSTER (VIRUS ignores block) | none; StS confirms the three parts are all present |
| FIXER | DRAIN | health is a weapon | direction | DRAIN / TRANSFUSION, TOXIN / - | high corp health plus immunity (CORP_AND_GAPS) | **adds the HP-cost half:** a wedge spends its own health for a bigger action and drains it back. FIXER's DRAIN gets an engine, and it gains the scaler it lacks today. Wedge health only, never integrity (no forced health loss). |
| FIXER | REWIRE | make it something else, for good | what the wedge is | TURRET MODE / - / SOLDER | the corp turns your best wedge into a STATUS wedge (CORP_AND_GAPS) | **permanence leads:** StS's strong form is the lasting change. TURRET MODE lasts until the wedge breaks (or SOLDER is the signature). See Q3. |

**What the pass says about the families as a set.**
- **Six families are deep in StS:** BLAST, REFLECT, DELAY, HOT, MARK and AIM each have 44 to 73 objects. Their identities can borrow StS's proven roles.
- **Four are thin or empty:** FOLLOW-UP 10, DRAIN 20, REWIRE 28, HAYWIRE 0. These are ours to invent, and they need our own runs before tuning. FOLLOW-UP gets the most from our board, because a take happens 12 times a fight.
- **No StS object needed a thirteenth family.** ORB, BODY and HP-cost all landed inside the twelve. No new family is proposed.
- **StS's big archetypes the pools carry for us:**
  - exhaust and junk (97), which stays a flavor, as ruled 12-03
  - draw (125) and energy (87), which stay pool cards, as ruled 12-02
- **Corp answers.** StS's 51 enemy powers give each family an answer pattern (column "answer"). Our counter list
  already covers VIRUS, DELAY, BLOCK and CHAIN; the table names one for each of the other eight.

## 5. Our content against the reworked families: what is designed wrong

What I checked:
- every four-wedge card (52 built in `four_wedge.html`, 14 on paper, 6 junk): basics, the nine families' growth cards, the pool cards, junk, and the paper families' cards
- the signature majors (SIGNATURES section 3)
- the talent majors and minors (TALENTS_IMPLANTS sections 3 and 4)
- the 54 implants and 3 pip implants
- the three built counter powers

Items that four-wedge already flags and you already have open are marked (known). One line each. For each item you
decide: change it, move it to the family it fits, or keep it (it is a bridge on purpose).

### 5a. Copies across objects (the rule: one unique effect per object; the card keeps it)

| # | object | family | wrong because | suggested fix |
|---|---|---|---|---|
| M1 | FOLLOW-UP's signature major "+1 energy next turn per wedge it breaks" | FOLLOW-UP | It is the card SPOILS. The implant CHAIN REACTOR was moved off SPOILS for the same reason. | Major: "a take by this wedge also passes its buffs to the taken wedge" (taking pays, new effect) |
| M2 | MARK's signature major "the first hit does not use the mark up" | MARK | It is the card KILL LIST. | Major: "a marked wedge it hits gets +1 of each status already on it" (the status hub) |
| M3 | REFLECT's signature major "its guard lasts through the next turn" | REFLECT | It sits between BULWARK (block does not clear) and FORTIFY (holds through their turn). | Major: "blocked damage returns to the attacker AND its neighbors" (converter widened) |
| M4 | minor FUSE "late actions +1" | DELAY | It is the card DEADLINE. | Minor: "+1 late action value on the signature only" (signature number), or a new line |
| M5 | implant THORN COAT "a hit your block fully stops returns 1" | REFLECT | It is REFLECT on a DEFEND wedge (the signature itself). | New identity: "the first time each turn your block breaks, the attacker gets 1 jam" |
| M6 | implant SHAPED CHARGES "an action reaching 3+ wedges deals +1" | BLAST | It is a fixed slice of the BLAST signature. | New identity: "an action reaching 3+ wedges draws 1" (draw for width) |
| M7 | majors QUICK DRAW (= FOCUS), RESONANCE (= BLAST), LONG SHOT (= WIDE BAND); implants BLAST DOORS (= PATCH), LIVE WIRE (≈ BREACH) | various | copies | (known: TALENTS_IMPLANTS Q3 and section 5) |

### 5b. An effect living in the wrong family

| # | object | in | belongs to | wrong because | suggested fix |
|---|---|---|---|---|---|
| M8 | COUNTERMEASURE (DEFEND only: an attacker that hits a guarded wedge gets 1 jam) | REFLECT growth | JAM | REFLECT strikes back with damage. Jamming the attacker is JAM's effect. | REFLECT form: "the attacker takes the blocked amount". Or move the card to JAM's pool. |
| M9 | EXECUTE ("a marked wedge it breaks arrives at full health") | MARK growth | FOLLOW-UP | It pays on a take, not on the mark. | MARK form: "a marked wedge takes +1 per status on it". Or keep it as a deliberate MARK→FOLLOW-UP bridge. |
| M10 | AP ROUNDS (major: your ATTACK wedges ignore block) | operative-wide | VIRUS | Ignoring block is VIRUS's selling point. In StS only poison and HP loss pass block. | Major: "your ATTACK wedges deal +2 to a wedge with block" (the TANK BUSTER line, raised) |
| M11 | TRACKER (implant: marked corp wedges take 1 at SEND IT) | MARK | VIRUS | It turns marks into a tick. | New identity: "SEND IT shows how many marks each wedge will use" (no tick), or "marks do not fade between turns" |
| M12 | TRIAGE (now 1: heal 3 on your weakest wedge) | DRAIN growth | BASIC (a heal) | A plain heal has no direction swap. StS keeps in-fight heals scarce. | DRAIN form: "your weakest wedge drains 3 from the strongest corp wedge" |
| M13 | LIFELINE (power: once a fight a wedge that would break stays at 1) | DRAIN growth | REFLECT (a damage cap, StS Lizard Tail) | survival is defense, not drain | REFLECT pool; DRAIN's HP-cost card is **OVERDRAW** (Q5 agreed 12-04, being built: buff, cost 0, the wedge pays 2 of its own health for +2; never integrity) |
| M14 | DEEP SCAN (power: always see where the needles land) | DRAW pool | AIM (POINTER) | Choosing the next spin is StS's top-deck control, which sits in AIM. | Move it to POINTER's reward pool |
| M15 | AIM as POINTER's signature | POINTER | MARK / BASIC reach | Reaching the needled wedges is targeting. The family's pull is the doubling (StS Burst / Echo Form). | **Ruled 12-04: AIM stays** (Q1). Closed. |
| M16 | FUSE WIRE (implant: the late step happens before the corp's ATTACK wedges) | DELAY | none | It rewrites DELAY's one rule ("after the corp") from an implant. Implants improve netrun things; rule changes are majors. | New identity: "your late actions cannot be blocked", or move the rule to a DELAY major |
| M17 | SLEEPER CELL (implant: start every fight owning one more wedge) | - | - | It is the opening-bonus pattern you rejected, with no cost (IRON HIDE and HAIR TRIGGER kept theirs because of a cost). | Trigger form: "the first wedge you take each fight arrives with 2 more health" |

### 5c. Holes in a family's roles (no maker, payoff, scaler or answer)

| # | family | missing | suggested fill (from the StS anchors) |
|---|---|---|---|
| M18 | VIRUS | the threshold (a take when virus reaches health) and a defense reader | ~~threshold card~~ dropped (Q4: our tick already does it); still open: a minor or implant "your DEFEND wedges block 1 more per virus on the wedges they face" (Mirage) |
| M19 | FOLLOW-UP | the signature does nothing on 3 of 4 wedge types (known, SIGNATURES Q4) | **Ruled 12-04 (not the shared rule, Q6):** per wedge type; on STATUS "if the target has the same status, repeat the action". The designer asks to keep simplifying. |
| M20 | DRAIN | no scaler | OVERDRAW (M13) is the maker; still open: a payoff "+1 per health your wedges lost this turn" (StS Rupture) |
| M21 | REWIRE | no payoff | "+1 to every converted wedge" (power), or "a converted wedge keeps its new type's buff when it acts" |
| M22 | HAYWIRE | no scaler, no outside reference | "haywire lasts 1 more action per corp wedge it damages" (it grows on its own success); first browser test before numbers |
| M23 | MARK | no payoff that reads other families' statuses | the Rend line in M2 or M9 |
| M24 | JAM | a full skip at cost 1 is the strongest common control in either game | Q2: the designer asked for more explanation (12-04); no change |

### 5d. Names and leftovers

| # | object | wrong because | suggested fix |
|---|---|---|---|
| M25 | BACKDOOR | Two objects carry the name: HAYWIRE's growth card and an implant. | rename the implant (VIRAL ROUTE) |
| M26 | HOLLOW POINT (implant) and HOLLOW POINTS (minor) | near-identical names, different effects | rename the minor (FOLLOW-THROUGH) |
| M27 | SPIKE | the card in every starter and the jam minor share a name (known) | rename the minor (SHORT) |
| M28 | AMPLIFIER (pool power: statuses +1) | It reads every status family, so it is the status hub's card and belongs to MARK's pool. | move it to MARK's reward pool |
| M29 | HARDWIRE (pool power: buffs on one wedge are not used up) | It is REWIRE's "for good" on buffs. | move it to REWIRE's reward pool, or keep it in the pool (it is strong anywhere) |

Nothing else reads against its family: 52 built cards, 14 paper-family cards, 6 junk cards, 9 signatures, 26 majors, 18 minors and 57 implants.

## 6. Questions (answer like `1A 2B 3 default`)

**Designer answers, 2026-12-04** (in the four-wedge session; logged in DECISIONS on `claude/four-wedge-proto-abf076`):

| Q | answer | effect here |
|---|---|---|
| 1 | "AIM" | AIM stays the signature; M15 closed |
| 2 | "explain this more" | the four-wedge session is explaining; no change |
| 3 | "One turn, and another card that enables permanent change of wedges." | built: TURRET MODE one turn, SOLDER a rare power (the next conversion is permanent) |
| 4 | "why do we need a threshold?" | dropped: virus n already deals n at the tick, so a wedge with virus at or above its health is already taken |
| 5 | "agreed" | OVERDRAW being built (buff, cost 0: the wedge pays 2 of its own health for +2; never integrity) |
| 6 | "Don't love this shared approach yet. Keep finding a way to simplify though." | not adopted; FOLLOW-UP is ruled per wedge type (on STATUS: if the target has the same status, repeat the action) |
| 7 | not answered | section 5 waits for the designer item by item |

Also ruled 12-04, relevant to section 5: signatures are common and never offered in rewards; reward rarity 60/37/3; an
operative's pool = its class's growth cards + the shared pool; DRAIN on DEFEND = "restore health equal to the damage
blocked". Spec: `FOUR_WEDGE_SIGNATURES.md` draft 3 on the four-wedge branch.

The questions as asked:


1. **POINTER's signature.** Pass 1 put StS's "played an extra time" cards (Burst, Echo Form, Replay) with POINTER: in
   StS the archetype is choosing which action counts twice, and our needles do exactly that. AIM ("this wedge reaches
   the wedges under the needles") is a targeting card instead.
   A. Keep AIM as the signature (your 12-02 ruling); LOCK-ON stays a growth card.
   B. LOCK-ON ("this wedge counts as under a needle") becomes the signature; AIM becomes a growth card.
   **Default A:** you ruled AIM, and AIM reads on all four wedge types. I list it so you can see what the pass found.
2. **JAM's strength.** StS skips an enemy's action only rarely and at a high cost (Stun on a cost-3 card). It shrinks
   enemy actions often (Weak, Strength down). Our JAM 1 skips a whole action for 1 energy.
   A. Keep JAM as is; the corp's answers (REDUNDANT ARRAY, many small attackers) handle it.
   B. JAM n = the wedge's actions are −n this turn; skipping stays with BLACKOUT.
   **Default A:** your playtests have not shown JAM as too strong.
3. **REWIRE's signature lasts how long.** StS's strong changes are permanent (Armaments, Forge).
   A. TURRET MODE lasts until the wedge breaks.
   B. TURRET MODE stays one turn; SOLDER (make it permanent) is the payoff card.
   **Default B:** one-turn is easier to read on the wheel, and SOLDER keeps a reward to find.
4. **VIRUS threshold (M18).** "A corp wedge whose virus is at least its health is taken at the tick", StS's Doom.
   A. Add it as a VIRUS growth card.
   B. Make it part of the VIRUS rule for every virus.
   **Default A.**
5. **DRAIN's HP-cost half (M13, M20).** Your wedges spend their own health (never integrity) for a bigger action.
   A. Yes: DRAIN = health is a weapon both ways.
   B. No: DRAIN stays the direction swap only.
   **Default A:** it gives DRAIN a scaler, and FIXER an engine.
6. **FOLLOW-UP widened to "taking pays" (M19).** Every take buys something: an action, energy, a card or a carry. The
   signature then reads "a take by any wedge it reaches makes this wedge act again".
   A. Yes. B. Keep "breaks a wedge, acts again" (ATTACK only), and fix the other wedge types as SIGNATURES Q4 proposes.
   **Default A:** it gives the signature a reading on all four wedge types without four special rules.
7. **Section 5 as a whole.** A. Take the suggested fixes, item by item, unless you mark one. B. You go through the list
   and mark each one.
   **Default B:** you asked to decide each one.

No answer: nothing changes in content. The identities in section 4 go to the four-wedge session as the frame for its
signature work.
