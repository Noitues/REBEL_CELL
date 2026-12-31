# Power Growth Audit v2 (on the tag template), for the designer's review (2026-12-02)

This replaces V58a (game-v2 `docs/design/v2/POWER_GROWTH_AUDIT.md`). The designer stopped reviewing v1 ("We should do
the above effort, then rework the Audit afterwards to design gaps and changes"). Design doc only: no game code, no
content and no numbers have changed.

**Designer rulings (2026-12-02, DECISIONS 2f80e6784):** `3A 4B 5A 6A 7A`. **Q1 and Q2 are open**: the designer reviews them
first, so their defaults are withdrawn and the proposals that depend on them (COMBO, W_RIG, W_TRIGGER, W_RELAY) are on hold.
The template is updated to the rulings as v1.2 (`ADDENDUM_v1_1.md` section 6). The prototype session implements Q3, Q5
and Q7.

**Data:** game-v2 at a9f790849 (page v71-2). That build has these drops in:
- tag drops A, B and A2
- gap drops C1 to C6
- the class-sheet builds G1 to G4

C8 (rarity, events, pools) was still running and is not included.

**Objects:** 335 power growers:
- 160 cards
- 14 uniques
- 54 implants
- 58 talent stickers on wheel2
- 12 cell doctrines
- 4 class assists
- 33 raid weapons

**Every object, one row each:** [`AUDIT_v2_OBJECTS.md`](AUDIT_v2_OBJECTS.md), with columns for builds, role, gap and proposal. The CSV is `data/audit_v2.csv`.

**Rebuilt by:**
- `scripts/audit_v2_dump.js` (reads the prototype's data and its own `tags_derive.readsOf`)
- `scripts/audit_v2_build.py`
- the hand notes in `data/audit_v2_notes.txt`

## 0. The rules this audit judges by (designer, 2026-12-01)

| power source | where it acts (ruling "4. Doctrines and the scope of each power source") | its shape (ruling 2A and round 1) |
|---|---|---|
| cards + upgrades | netrun fights only | build pieces: setup, payoff, scaler, answer |
| implants | netruns: fights, the bench in fights, the netrun's own rules | "single unique triggers"; one carrier |
| talents | the operative: signature ability (netrun form + raid form), raid behavior, netrun behavior, bench | signature = class ability; **majors** change rules ("free text rule changes to the signature ability"); **minors** are "+" (+1 range, +1 damage, +tag), passives or bench effects |
| cell doctrines | campaign rules only (5A) | how the cell operates; no fight or raid effect |
| assists | netrun fights only (ruling 10) | one per class, a free move once per fight |
| weapons | raids | roles on the tag template |

Two more rulings shape every proposal:
- **A1:** "I want each talent, implant, and such to have a unique effect on the game", with no family bonus track anywhere.
- **A5:** "find ways to enhance a tags effect, extends a tags effect, change a tags effect, include more tags, change the way tags interact".

So each proposal starts with one of these patterns:

| pattern | what it does |
|---|---|
| ENHANCE | strengthens a tag's effect |
| EXTEND | stretches the tag: lasts longer or reaches more |
| CHANGE | changes what the object does |
| ADD TAG | gives the object another tag |
| BRIDGE | changes how two tags interact |
| CUT | removes the object |
| DATA | fixes a tag or a mapping; nothing plays differently |
| KEEP | no change |

**A build:** a reference build that lists the object (`builds.json` has 12 netrun builds, `rbuilds.json` has 9 raid builds), or one this audit adds. Talents also count the builds of the signature they modify, and doctrines count a campaign strategy (section 2D).

**Roles:**

| role | what the object does in its build |
|---|---|
| SETUP | makes a state or a position |
| PAYOFF | reads one |
| ENGINE | does both |
| SCALER | grows with a count |
| FINISHER | — |
| ANSWER | beats a counter or a corp attack. Answers need a counter to beat, not a build. |
| UTILITY | — |

## 1. Headline

| type | objects | with a gap | in no build | KEEP | ENHANCE | EXTEND | CHANGE | ADD TAG | BRIDGE | DATA |
|---|---|---|---|---|---|---|---|---|---|---|
| cards | 160 | 33 | 2 | 140 | 1 | 3 | 5 | 0 | 4 | 7 |
| uniques | 14 | 1 | 0 | 13 | 0 | 0 | 0 | 0 | 0 | 1 |
| implants | 54 | 20 | 0 | 36 | 0 | 0 | 11 | 0 | 2 | 5 |
| talents | 58 | 15 | 23 * | 46 | 0 | 0 | 7 | 3 | 2 | 0 |
| cell doctrines | 12 | 3 | 0 | 10 | 0 | 0 | 1 | 0 | 0 | 1 |
| assists | 4 | 4 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 3 |
| weapons | 33 | 13 | 0 | 32 | 0 | 0 | 0 | 0 | 0 | 1 |
| **all** | **335** | **89** | **25** | | | | **25** | **3** | **8** | **18** |

\* The 23 talents with no build of their own are the 18 minors and 11 of the cross-trained majors. They take the build of the signature they sit on, which is how the wheel is meant to work, not a gap.

The 2 cards with no build are the junk answers DEFRAG and SWEEP (role ANSWER).

**What changed since v1 (V58a / GAPS.md):**
- Most of the design is sound. 277 of 335 objects need nothing.
- The gaps cluster in four places:
  1. **The opening-bonus pattern** the designer rejected (A1) is still in 10 objects: 7 implants and 3 minors.
  2. **Payoff-starved families:** JAM, FLOW and RIG in netruns, plus 5 states nobody reads.
  3. **Name reads:** 9 objects find their partners by card name instead of tag, against "combos key on tags, not names".
  4. **Holes on the wheel and in the bench:** 4 class builds have no signature, the assists have no family, and no implant touches the bench or the street.
- 18 of the gaps are census mapping misses. The design is fine; the data reads it wrong, so a family looks reader-less when it is not.
- These v1 counts no longer apply:
  - "talents in both modes 1 of 48": every signature now has two faces.
  - "doctrines in both modes": ruled campaign-only.
  - "implants in raids": ruled netrun-only.
  - "UNANSWERED enemies 4": now 0 after C5 and C6.

## 2. Builds

### 2A. Netrun builds (cards, uniques, implants)

Makers and payoffs are this audit's role counts. Each verdict compares the build's makers to its payoffs.

Makers : payoffs count the cards by this audit's roles **after** the proposals (setup + engine : payoff + finisher +
engine; scalers in brackets). Today's numbers are in the verdict where they differ.

| build (class) | makers : payoffs | unique | signature that serves it | assist | verdict and fix |
|---|---|---|---|---|---|
| BLOCK (FIXER) | 12 : 5 | U_BLOCK | W_FOREMAN | FIXER | OK. PLATING, THORNS, SEALED and WALL are made but never read. FIREBREAK reads PLATING and COUNTERMEASURE reads THORNS. SANCTUARY and BREAKWATER are the answer to AUTOCLAVE (quarantine your own). |
| CHAIN (GUNNER) | 4 : 9 | U_CHAIN | W_DEADSHOT, EXEC | - | OK: the healthiest engine |
| DELAY (SAPPER) | 5 : 3 (+1) | U_DOUBLE | SHRAPNEL | SAPPER | thin. CHARGED counts as an orphan because ACIDCHARGE is not mapped to it (DATA). No payoff grows with the number of charges, so CLUSTER EXTENDs. RUSTBOMB is in FUSE but places no charge, so it BRIDGEs to a real charge. |
| DISABLE (HACKER) | 12 : 4 (today 2) | U_DISABLE | STATIC, W_GHOST | HACKER | **thinnest.** HIJACK becomes the third payoff. SHRED becomes the first WEAKENED reader. DEADLOCK's "switched off" list becomes a state read (DATA). |
| DRAW (HACKER) | 6 : 2 (+1) | U_TWICE | **none** | - | OK in cards. No signature serves it. |
| ENERGY (FIXER) | 6 : 2 (+4) | U_ENERGY | **none** (HAGGLE is street-only) | - | **thin.** BATTERY and BUFFER read leftover energy, which gives the CAPACITOR, LEDGERCHIP and OVERCHARGE implants a card side. |
| FIRE (GUNNER) | 8 : 4 (+1) | U_FIRE | **none** | GUNNER (proposed) | OK in cards. The GUNNER assist becomes "a TURRET or NODE fires twice". PILOTLIGHT is a copy of KILLZONE, so it CHANGEs. |
| MARK (HACKER) | 8 : 9 | U_MARK | SWARMTAC (+ W_GHOST bridge) | - | OK, payoff-rich. W_GHOST's bridge (a disabled wedge counts as MARKED) feeds it from DISABLE. |
| POINTER (GUNNER) | 5 : 8 | U_PTR | RANGEFINDER | - | OK. It looked reader-less because "a pointer will land" is not mapped (DATA). PINCER reads no pointer, so it CHANGEs. |
| POWER (FIXER) | 3 : 8 | U_ECHO | OVERSEER | - | OK once "POWERs in play" counts as a RIG read (DATA). CONVERGENCE, the listed payoff, is capped at +1, so it ENHANCEs. TWIN reads BREACH by name, so it CHANGEs. |
| SPLASH (SAPPER) | 6 : 5 | U_DEAD, U_SPLASH | SHRAPNEL (partly) | - | OK. EXPOSED is a bridge state: it is made here but mapped to CORRODE (DATA). Area cards are found by name, so they need an AREA keyword (DATA, TAG_READS item 5). |
| VIRUS (SAPPER) | 8 : 6 (+3) | U_PLAGUE | **none** | - | OK in cards. W_WRECK's netrun line BRIDGEs to virus. ROOTKIT is a rare with a common's effect, so it BRIDGEs to RIG. |

### 2B. Raid builds (weapons, talents' raid faces)

| build | weapons today | added by this audit | verdict |
|---|---|---|---|
| BANK | SMG, PISTOL, BOUNTYG, LANEG | - | OK |
| BRAWLER | SMG, FLAMER, BLADE, SHOTGUN, PISTOL | - | OK (signature CQB) |
| ENGINEER | PISTOL (devices carry it) | - | OK (signature OVERSEER) |
| FORTRESS | BARRIER, NAIL, CHARGE, WIRE, BULWARK | - | OK (signature W_FOREMAN) |
| KILLZONE | GL, FLAMER, SLICK, CHARGE, MORTAR, FLAK, CROSS | - | OK (signature SHRAPNEL) |
| LOCKDOWN | JAMMER, COIL, LANCE, SLICK, PULSE | CRYO, EMP, WORMP | OK. The new C6 crowd-control weapons were in no build. |
| NEST | RAIL, LONG, MARKS, DRONES, PULSE, CROSS | GAUSS | OK |
| TALL | RAIL, BLADE, LONG, LANCE, FLAK | PRISM | OK |
| WIDE | SMG, PISTOL, DRONES, FLAMER, NAIL, LANEG, BOUNTYG | SONIC, TESLA | OK |
| **TRAPLINE (new)** | - | THERM, WIRE, CHARGE, mines; the W_FUSE raid line | **proposed.** TRAP and DOT weapons had no raid build. The raid FUSE family now has a home. |

Raid family holes that stay: no weapon makes STEER (lures), INTEL (spotting) or RIG (kit) in raids. Devices cover all three: LURE and GATE, BEACON, and the workshop. Q6 ruled A: they stay with devices.

Damage types with one carrier each:
- BURN: THERM (FLAMER becomes the second, DATA)
- CRYO: CRYO
- SONIC: SONIC
- VIRUS: WORMP

### 2C. Signatures by class (designer 3: "Give me all the things organized by Class")

| class | signature | netrun build | raid build | gap → proposal |
|---|---|---|---|---|
| SAPPER | CLOSE QUARTERS (CQB) | any (always on) | BRAWLER | The netrun +2 asks for no choice. CHANGE: +2 to a wedge that touches **two** of yours. |
| SAPPER | SHRAPNEL | DELAY | KILLZONE | - |
| SAPPER | WRECKER (W_WRECK) | none | any | VIRUS has no signature. BRIDGE: the turn-1 copy of a virus payload spreads it. |
| HACKER | STATIC BURST | DISABLE | LOCKDOWN | - |
| HACKER | SWARM TACTICS | MARK | WIDE | - |
| HACKER | GHOST (W_GHOST) | DISABLE (same as STATIC) | LOCKDOWN (same) | It overlaps STATIC. BRIDGE: a disabled wedge counts as MARKED (JAM x HUNT). |
| GUNNER | RANGE FINDER | POINTER, any | NEST | It makes SCOPE and BACKDOOR dead on its runner, so SCOPE CHANGEs. |
| GUNNER | VETERAN HANDS | upgrades | TALL | - |
| GUNNER | DEADSHOT | CHAIN | NEST | - |
| FIXER | HAGGLER | none (street prices) | BANK | Stands (designer 1B). |
| FIXER | OVERSEER | POWER | ENGINEER | The implant OVERSEER shares its name, so it is renamed (DATA). |
| FIXER | FOREMAN (W_FOREMAN) | BLOCK | FORTRESS | - |

Class builds with no signature after the proposals:
- HACKER: DRAW
- GUNNER: FIRE (carried by the GUNNER assist instead)
- FIXER: ENERGY

Q4 ruled B: signatures stay class flavor; cards and assists carry these builds.

### 2D. The wheel (majors and minors) against the ruled shape

**Majors (16 + 12 cross-trained flavors):**
- Only CROSS (12 flavors) and EXEC change the signature itself.
- AP, COMBO, FORT, HOLSTER, OVERRIDE, PIERCE, QUICK, RESON and SCOPE change the operative ("or operative itself", round 1).
- BANK, LEARN, MENDER and TRAINER are bench effects.
- HEAD and PACK are economy.
- COMBO's two faces do different things, so its netrun face becomes "after you take a wedge, the signature acts once more".
- CT_W_WRECK has no netrun face.

Q1 (whether the operative-wide majors should all move onto the signature) is open; the COMBO change waits for it.

**Minors (18):**
- 6 are "+" on the signature: REACH, SHOT, STAR, W_ACID, W_SPIKE, W_TRACER.
- 8 are "+" on the operative: DMG, W_EDGE, SKEET, TANK, SIGNAL, W_FUSE, W_PATCH, W_SANDBAG.
- 1 is economy: W_TILL.
- **3 are the rejected opening bonus:**
  - W_RIG: PLATING 1, which is the PLATED implant
  - W_TRIGGER: +1 energy on turn 1, which is DEEPWELL
  - W_RELAY: draw +1 on turn 1

  They become "+tag" minors that put template damage tags on the signature. Today nothing carries DOT on a signature, and SPLIT and DELAYED have no carrier at all:
  - W_RIG becomes +DOT
  - W_TRIGGER becomes +DELAYED
  - W_RELAY becomes +SPLIT

  Q2 is open: these three changes are on hold until the designer has reviewed them.
- W_FUSE's raid face (splash +1) serves BLAST while its netrun face serves FUSE. Its raid face becomes "traps and delayed hits +1", which fits the new TRAPLINE build.

### 2E. Cell doctrines as campaign strategies

Doctrines are campaign rules only (5A), so a family build makes no sense for them. The census still reports all 12 as "no build", and the campaign tags CREW, INFO and WAR are carried but never read. This audit replaces "build" with a **campaign strategy**:

| strategy | doctrines | talents / assists that pair with it |
|---|---|---|
| BENCH (more and better benched operatives) | DEEP BENCH, CELL DISCIPLINE, SAFEHOUSE | LEARN, TRAINER, MENDER, BANK; every class assist (one more benched operative = one more assist) |
| WAR CHEST (cheaper HQ) | BLACK BUDGET, HARDLINE | HAGGLER, HEAD, BANK; MENDER (with /root sub-wedges, repair is the prize) |
| INTEL (see raids coming) | EARLY WARNING, LEAK | - |
| FRONTLINE (stations and Heat) | ENTRENCH, SCORCHED EARTH, GHOST PROTOCOL, SAFEHOUSE | - |
| DECK (more payload choice) | OPEN SOURCE, SUPPLY LINES | PACK |

Fixes:
- GHOST PROTOCOL is a Heat rule tagged INFO. Its campaign tag becomes WAR (DATA).
- SUPPLY LINES duplicates OPEN SOURCE. It CHANGEs into an implant rule ("the runner picks an implant offer at half price at the start of a netrun"). The G4 counts show the bot buys no implants at 24 to 36 credits, and no doctrine touches implants today.
- The doctrine wedges of the parked /root wheel redesign will be the readers of the campaign tags, once a corrupted sub-wedge switches its doctrine off.

## 3. Cross-cutting gaps, most consequential first

1. **The rejected opening-bonus pattern is still in the data (10 objects plus the levers).**
   - Implants: CORTEX, PLATED, EMITTER, THORNCOAT, DEEPWELL and DOSSIERCHIP each CHANGE or BRIDGE into one trigger. IRONHIDE and HAIRTRIGGER keep their bonus because it has a cost, which makes it a choice.
   - Minors: W_RIG, W_TRIGGER and W_RELAY would become +tag (on hold, Q2 open).
   - The scaffolding levers `talentBoth`, `gapC1` and `implantRaid` hold the pattern the designer rejected (A1). Q7 ruled A: the prototype removes them.
2. **Implants miss two of their three ruled scopes.**
   - All 54 act in fights. None acts on the bench or on the netrun's own rules (street, rewards).
   - Proposals: PLATED moves to the bench (fires when an assist is used). DEEPWELL moves to the street (fires when you skip a reward).
   - Template vocabulary (done in v1.2, Q3 A): ON_ASSIST_USED moves from Campaign to Netrun; new street triggers ON_NODE_ENTER(node kind) and ON_STREET_REWARD(take | skip).
3. **Payoff-starved families and unread states.**
   - JAM has 13 makers to 2 payoffs: HIJACK changes and SHRED extends.
   - FLOW has 9 to 2: BATTERY and BUFFER bridge to leftover energy.
   - Unread states and their new readers:

     | state | new reader |
     |---|---|
     | WEAKENED | SHRED |
     | PLATING | FIREBREAK |
     | THORNS | COUNTERMEASURE, THORNCOAT |
     | CHARGED | ACIDCHARGE (mapping) and CLUSTER (count) |
     | STUN | DEADLOCK (mapping) |

   - SEALED and WALL stay unread. They are answers, not engines.
4. **Census mapping misses (DATA, 18 rows).**
   - STEER: "a pointer will land" is not counted as a read.
   - RIG: "POWERs in play" is not counted.
   - FUSE: "carries a charge" is not counted.
   - BLAST and CORRODE share EXPOSED.
   - Misfamilied rows: LASERSIGHT, ETCHING, SLEEPER, U_KEY, the 4 assists, GHOST PROTOCOL and FLAMER's damage type.
   - The AREA keyword is missing (added to the template in v1.2, Q5 A).

   These change no play, and they make the census tell the truth, so the prototype can run them in one tag drop.
5. **Name reads (9 objects).** TWIN, U_KEY, BACKDOOR, GYROSTAB, LONGNUDGE, SNAPNUDGE, ROOTACCESS, SNARE and SHAPED / CLUSTERPACK (by AREA) each become a tag read, so a new card of the same tag joins its combo with no edit.
6. **Copies across object types.**
   - KILLZONE (card) = PILOTLIGHT (implant)
   - METRONOME (card) = ZERODAY (implant)
   - W_RIG / W_TRIGGER (minors) = PLATED / DEEPWELL (implants)
   - the OVERSEER implant and the OVERSEER signature have the same name

   In each pair one side changes, so every object keeps one unique effect.
7. **Holes on the wheel.**
   - 4 class builds have no signature: SAPPER VIRUS, HACKER DRAW, GUNNER FIRE and FIXER ENERGY.
   - 2 signatures overlap (STATIC and W_GHOST).
   - 1 signature asks for no choice (CQB in netruns).
   - Fixes: W_WRECK, W_GHOST and CQB change, and the GUNNER assist carries FIRE.
   - DRAW and ENERGY stay without a signature (Q4 B).
8. **Raid.**
   - 8 new C6 weapons sat in no build; they are assigned.
   - A TRAPLINE build is proposed.
   - BURN gets a second carrier.
   - Raid STEER, INTEL and RIG stay with devices (Q6 A).

## 4. Questions for the designer

Answered 2026-12-02 (DECISIONS 2f80e6784): **1 open, 2 open, 3A, 4B, 5A, 6A, 7A**. Each ruling is under its question.

1. **Majors and the signature.** Today 9 majors change the operative's own rules (AP, PIERCE, RESON, SCOPE, QUICK, FORT, HOLSTER, OVERRIDE, COMBO) rather than its signature.
   - A: rewrite all 9 as changes to the signature ("the signature ignores shields", "the signature also hits the wedge behind").
   - B: keep them operative-wide, as you approved the lists (7A), and fix only COMBO's mismatched faces.

   **Open.** The designer reviews it first; no default is taken. (Suggested B: you allowed "the signature ability (or operative itself)".)
2. **Opening-bonus minors.** W_RIG, W_TRIGGER and W_RELAY start each fight with a small bonus, which is the pattern you rejected.
   - A: turn them into "+tag" minors that add a damage tag to the signature: +DOT (burns), +DELAYED (leaves a charge), +SPLIT (splits its number between two targets).
   - B: other ideas.

   **Open.** The designer reviews it first; no default is taken. (Suggested A: these are the "+tag" you asked minors to be.)
3. **Opening-bonus implants.** Six implants grant a status at fight start: CORTEX, PLATED, EMITTER, THORNCOAT, DEEPWELL, DOSSIERCHIP.
   - A: each becomes one trigger. Two of them reach the bench and the street, which no implant does today (PLATED: "when a bench assist is used, PLATING 1"; DEEPWELL: "skip a reward, next fight +2 energy").
   - B: keep them.

   **Ruled A** (2026-12-02). IRONHIDE and HAIRTRIGGER stay as they are, because their cost makes them a choice. The bench and street triggers are in template v1.2.
4. **A signature for every class build?** HACKER DRAW, GUNNER FIRE and FIXER ENERGY have none, and SAPPER VIRUS has none today.
   - A: give each one. This needs 3 more reworks on top of W_WRECK, W_GHOST and the GUNNER assist.
   - B: signatures are class flavor; cards and assists carry builds.

   **Ruled B** (2026-12-02), with the three changes above (W_WRECK → VIRUS, W_GHOST → JAM x HUNT, the GUNNER assist → FIRE).
5. **Name reads become tag reads**, including an AREA keyword on area payloads: TWIN, U_KEY, the three NUDGE implants, ROOTACCESS, SNARE, BACKDOOR, SHAPED, CLUSTERPACK. A new card with the tag then joins the combo by itself.
   - A: yes.
   - B: keep the names.

   **Ruled A** (2026-12-02). The AREA keyword is in template v1.2.
6. **Raid lures, spotting and kit.** No weapon makes them; the LURE / GATE and BEACON devices and the workshop do.
   - A: leave them to devices.
   - B: three more hole-filler weapons (a lure launcher, a spotter drone, an armorer kit).

   **Ruled A** (2026-12-02).
7. **The rejected scaffolding.** C2 netrun faces (`talentBoth`), C1/C3 doctrine openings (`gapC1`) and C4 implant raid halves (`implantRaid`) are still in the data behind levers set to 0.
   - A: the prototype removes them in its next drop.
   - B: leave them off.

   **Ruled A** (2026-12-02): the prototype removes them.

Still open: Q1 and Q2 (no default is taken; answer format `1A|1B 2A|2B`, or free text).

## 5. Not in this audit

- Numbers and win rates. Ruling B6 says tuning waits until the content is in.
- C8 (offer table, events, pools).
- The boss-by-build table: the boss rows are not all built, and per the template the gate is equal mean win rate per boss across the reference builds.
- The /root wheel redesign, which is parked.
- Doctrine art, which goes to art-pass through the port.

Every proposal is a sentence of design, not data. The prototype builds the accepted ones as a gap drop behind its own lever, as in TAG_SCHEMA_PLAN.
