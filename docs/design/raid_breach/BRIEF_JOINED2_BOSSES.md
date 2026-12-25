# Build brief: joined campaign J2.3 (the four other bosses)

**One sentence:** the corp HQ holds one of five bosses, drawn by the seed and named on the map from the first day.

Builds on J2.2 in `tools/proto_web/joined2/`. Rules of record: `docs/design/campaign_b/HQ_BOSSES.md` sections 2 to 5, approved by the designer on 2026-11-30. The short section of each boss is the design; the "Prototype" paragraphs belong to the old 12-segment fight. Take their answers to open rule questions, not their numbers.

Build them one at a time, in this order, each finished and measured before the next: **THE BLOOM, TRIAGE, INFORMED CONSENT, HELIX.** If time runs out, whole bosses are done and the rest are not begun; the draw takes only finished ones.

## The same for all four
- The wheel of today: 12 wedges, needles as today, wedge types ATTACK, DEFEND, HEAL, STATUS, the deck the runner brought. Three phases by what is left of the corp, as AUTOCLAVE.
- Five abilities; every tier 3 site won switches one off for good. The map, the hover of the site and the boss's step name them in one line each.
- Fixed script, exact forecast, nothing reads the deck, no health loss that cannot be avoided. The player's last wedge is never taken by a boss rule.
- What the boss does next is drawn on the wheel as far ahead as its design says.
- Every boss fight ends. Against AUTOCLAVE 3 of 240 bot fights were not over after 60 turns: find out why the enrage does not end them (rule, or the bot stalling) and give all five the smallest common fix; no old golden fight that ends may change.
- It never gets stronger after a failed try; the same fight again.
- The rack before the HQ teaches it: CULTURE TANK for THE BLOOM, OVERFLOW WARD for TRIAGE, CONSENT DESK for INFORMED CONSENT, GENE VAULT for HELIX.

## Fitting them to the four-wedge wheel
- **THE BLOOM.** The mass is one pool of health over all its wedges, a bud has its own. You start with a small ground, enough to act on the first turn. "Consume" shows its number a turn ahead; health and defense of the wedge together must reach it.
- **TRIAGE.** Old form: every bot won every fight. Do not carry that over: more patients than you can block from phase 2 on, and a landed patient has to hurt. Triage cards join the deck for this fight only. Blocking all of a turn doubles that turn's damage.
- **INFORMED CONSENT.** Old form: the helps were almost never worth taking. An offer must be a real choice: for at least a quarter of the reference decks the strong bot does better by taking one or more. COPAY, SHORT HAND, SEDATION, RINSE, RESTRAINT, PAPERWORK as written; where the four-wedge fight has no such thing (spin or pointer cards), use the nearest and say so.
- **HELIX.** The letters are the wedge types: A = ATTACK, T = STATUS, C = HEAL, G = DEFEND. A fits T, C fits G, straight across. A fitting pair owned by one side acts stronger, for the player as well; a needle still makes it act twice. A mutation card changes one wedge's letter for the fight. The core rule "double damage when the corp has no fitting pair" is replaced by the same for every corp wedge if there is no core.

## Strength
Same measure for all five, strong and simple bot, reference decks of every class, with 0, 3 and 5 abilities switched off, at least 30 fights a cell for the strong bot or say how many. Set health and damage so that each boss sits near AUTOCLAVE in the same cell (within about 10 points for the strong bot over all classes), and no class is shut out: every class wins some fights with 3 switched off. The balance pass sets the final level for all five together; keep one shared lever for boss health and one for boss damage.

## Done when
1. `check.js` passes in about two minutes with, for each boss: each phase, each ability on and off, the forecast equal to the result over random and bot play, a stated rule for every case where a boss rule meets a card or status, golden fights. AUTOCLAVE's golden fights unchanged.
2. The table above for all five, plus turns, health lost, longest fight.
3. Whole campaigns with each boss, at least 8 each: no crash, no dead end, save and replay equal.
4. Screenshots, each looked at: for each boss its first turn, its main rule at work, its last phase, and the map with its five abilities.
5. README up to date, design calls listed, among them every place a rule differs from the document of record, and why.

Out of scope: new cards other than the triage and mutation cards, normal enemies, talents, raids, the balance of the campaign, Godot.
