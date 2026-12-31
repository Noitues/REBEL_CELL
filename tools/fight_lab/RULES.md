# The four-wedge netrun fight, as the browser build plays it

Read from the browser build (fw.js, street.js, growth.js, fight_ui.js; line numbers are of that copy). Numbers are
the build's. What the build does not have is said so.

## The wheel
- 12 wedges. At the start 6 are yours and 6 the corp's; only one enemy of the game's 18 starts with 4 against 8 (`layout_owner` of its content file; the copy this page was read from had 4 against 8 for all, fw.js:299). A wedge has a side, a kind (ATTACK, DEFEND, HEAL, STATUS), health, block, statuses and buffs.
- Three needles stand at places 0, 4 and 8 (fw.js:5). Wedge i stands at place (i + turns of the wheel) mod 12 (fw.js:856).
- A wedge under a needle acts once more (twice with no other change) (fw.js:942). A corp wedge under a needle is a THREAT; it also puts the enemy's signature status on what it reaches.
- After SEND IT the wheel turns by the enemy's next number in `spins` (negative = the other way), unless ANCHOR holds it (fw.js:863, fw.js:1152).

## A turn
- You get 3 energy and 5 cards (fw.js:7, fw.js:1152). Cards are played before SEND IT; unplayed cards are discarded when the turn ends.
- Turn 1: every corp wedge starts with JAM 1 (2 under a needle), so the corp does not act (fw.js:880).
- From the enemy's `enrageFrom` turn its attacks and status actions get +1 more each turn, up to +3, and reach further (fw.js:1152, fw.js:942).

## The order of SEND IT (fw.js:1117)
1. Start-of-SEND-IT implants (TRACKER, AUTO-DOC).
2. All your wedges act, then all corp wedges. Inside a side: HEAL, DEFEND, STATUS, ATTACK; same kind clockwise from the top needle (fw.js:861, fw.js:862).
3. Your DELAY wedges act again.
4. Virus: each wedge with VIRUS takes that much, block does not stop it, then VIRUS is 1 less. EXPOSED, CORRODE and THORNS fade by 1.
5. End-of-SEND-IT effects, charges of the SAPPER's help, then the enemy's own rule. Then the outcome is read and the wheel turns.

The fight stops early in step 2 if one side has no wedge left.

## Reach (fw.js:918, fw.js:922)
- ATTACK and STATUS reach the nearest 1 wedge of the other side on each side of the wheel; DEFEND and HEAL the nearest 1 of their own side on each side. RANGE adds 1 per side. TARGET ALL reaches the whole side.
- DEFEND and HEAL with no TARGET ALL do not reach the wedge itself.
- AIM reaches the wedges under the needles instead. HAYWIRE reaches the neighbors on both sides, either owner (fw.js:929).

## Block
- A hit takes block first, then health (fw.js:1000). Damage a falling wedge does not need is lost (CASCADE passes it on).
- Block is cleared just before that side acts again, so your block holds through the corp's actions, and corp block holds through your next turn. FORTIFY, BULWARK and a few talents keep it longer (fw.js:1117, fw.js:1152).
- Virus, the SAPPER charge and some card damage ignore block. CORRODE: the wedge gains no block.

## A wedge at 0 health (fw.js:982)
It changes sides with 4 health (max 8 for yours; the enemy's wedge health for the corp) with no block, statuses or buffs, and does not act until the next turn.

## Statuses (fw.js:32; at most 9 of one on a wedge)
| status | what it does |
|---|---|
| VIRUS | damage equal to its number at the end of SEND IT, block does not stop it; then 1 less |
| JAM | the wedge skips one action per JAM |
| MARK | the next hit does +2; 1 MARK is used up per hit |
| HAYWIRE | the wedge's action lands on its neighbors on both sides, either owner; 1 used per action |
| WEAKENED | the next action is 1 smaller |
| TOXIN | the next heal on the wedge is damage instead |
| EXPOSED | every damage it takes is +1; fades by 1 each turn |
| CORRODE | it gains no block; fades by 1 each turn |
| THORNS | helps its wedge: a wedge that hits it takes that much; fades by 1 each turn |

A card that puts a status reads by the wedge it is on: ATTACK adds it, DEFEND makes its ally immune, HEAL cleanses it, STATUS doubles it.

## Cards (fw.js:64; words from fight_ui.js:20)
A buff sits on one of your wedges and is used up when it acts. A now card acts at once. A power lasts the fight.
| name | cost | rarity | kind | words | line |
|---|---|---|---|---|---|
| AMP | 1 | common | buff | (no card words; the card face shows +1) | fw.js:64 |
| RANGE | 1 | common | buff | (no card words; the card face shows 2/side) | fw.js:64 |
| OVERCLOCK | 2 | common | buff | The wedge acts once more. | fw.js:64 |
| TARGET ALL | 2 | uncommon | buff | Reaches its whole side. | fw.js:64 |
| VIRUS | 1 | common | buff | 1 damage at the end of each turn, block does not stop it; then it is 1 less. | fw.js:65 |
| JAM | 1 | common | buff | For your wedges: its action puts JAM on whoever it reaches. A wedge with JAM skips its next action. | fw.js:65 |
| MARK | 1 | common | buff | The next hit on a wedge with MARK does 2 more. | fw.js:65 |
| WEAKENED | 1 | common | buff | The next action of a wedge is 1 smaller. | fw.js:67 |
| TOXIN | 1 | common | buff | The next heal on a wedge is damage instead. | fw.js:67 |
| EXPOSED | 1 | common | buff | A wedge takes +1 from everything. Fades by 1 each turn. | fw.js:67 |
| EXPLOIT | 1 | common | buff | +1 for each different status on the wedge it lands on. | fw.js:67 |
| SIDE EFFECT | 1 | rare | power | Each status you put on a corp wedge also deals 1 to it. | fw.js:67 |
| CORRODE | 1 | common | buff | A wedge gains no block. Fades by 1 each turn. | fw.js:69 |
| THORNS | 1 | common | buff | DEFEND only. Allies it guards get THORNS 1: a wedge that hits them takes 1. Fades by 1 each turn. | fw.js:69 |
| DELAY | 1 | common | buff | Acts again after the corp. | fw.js:70 |
| REFLECT | 1 | common | buff | Defense that hits back. | fw.js:70 |
| CASCADE | 1 | common | buff | +1, and what a target does not need moves to the next one. | fw.js:70 |
| TIME BOMB | 1 | common | buff | Sits out now and is CHARGED: next turn it counts double. | fw.js:71 |
| FOLLOW-UP | 1 | common | buff | If the target already has it, the action repeats once. A second one on the same wedge adds nothing. | fw.js:71 |
| COUNTERMEASURE | 1 | common | buff | DEFEND only. A corp wedge that hits a guarded ally gets 1 jam. | fw.js:71 |
| PAYLOAD | 1 | uncommon | now | All virus on corp wedges ticks now. | fw.js:72 |
| DETONATE | 1 | uncommon | now | Your wedges holding DELAY act now. | fw.js:72 |
| BATTERY | 0 | common | now | +1 energy. | fw.js:72 |
| BOOTSTRAP | 0 | common | now | Draw 2. | fw.js:72 |
| FORTIFY | 1 | common | now | 3 block on one wedge. Holds through their turn. | fw.js:72 |
| INCUBATE | 1 | rare | power | Virus on corp wedges does not fade. | fw.js:73 |
| CARRIER | 1 | rare | power | A corp wedge that breaks passes its virus to its neighbors. | fw.js:73 |
| DEADLINE | 1 | rare | power | What your DELAY wedges do again after the corp is +1. | fw.js:73 |
| BULWARK | 1 | rare | power | Your block no longer clears. | fw.js:73 |
| BREACH | 1 | rare | power | Wedges you take act at once. | fw.js:73 |
| SPOILS | 1 | rare | power | +1 energy next turn per wedge you take. | fw.js:73 |
| AMPLIFIER | 1 | rare | power | Statuses you apply are +1. | fw.js:74 |
| HARDWIRE | 2 | rare | power | Buffs on one wedge are not used up. | fw.js:74 |
| HOT | 1 | common | buff | If the wedge acts more than once this turn (needle, OVERCLOCK, DELAY): 2nd action +2, 3rd +3, 4th +4. | fw.js:76 |
| SALVO | 2 | uncommon | buff | One more action per other buff on the wedge. | fw.js:76 |
| FIRE NOW | 1 | common | now | One of your wedges does its base action now. | fw.js:76 |
| BELT FEED | 1 | rare | power | The first OVERCLOCK each turn costs 0. | fw.js:76 |
| SPIKE | 1 | common | now | 2 damage to a corp wedge now. | fw.js:77 |
| MOMENTUM | 1 | rare | power | FOLLOW-UP gives two more actions instead of one. | fw.js:77 |
| BLAST | 1 | common | buff | +1 for each wedge it reaches beyond the first (max +3). Loves RANGE. | fw.js:78 |
| FIRESTORM | 1 | uncommon | now | 1 damage to every corp wedge now. | fw.js:78 |
| WIDE BAND | 1 | rare | power | All your wedges reach 1 farther. | fw.js:78 |
| KILL LIST | 1 | rare | power | The first hit each turn does not use up a mark. | fw.js:79 |
| PAINT | 1 | common | now | 2 marks on a corp wedge now. | fw.js:79 |
| EXECUTE | 1 | uncommon | now | Take a corp wedge that has less than 3 health. Block does not stop it. | fw.js:79 |
| BROWNOUT | 1 | common | now | A THREAT wedge loses one action. | fw.js:80 |
| SCRAMBLE | 1 | common | now | A corp wedge's jam also lands on the corp wedge on each side of it. | fw.js:80 |
| SHORT CIRCUIT | 1 | rare | power | A jammed wedge takes +1. | fw.js:80 |
| AIM | 1 | common | buff | Reaches the wedges under the needles instead of its neighbors. None there: it does nothing. | fw.js:81 |
| NUDGE | 1 | common | now | Pick a wedge one step from a needle: the wheel turns it under. | fw.js:81 |
| LOCK-ON | 1 | common | buff | Counts as under a needle. | fw.js:81 |
| FOCUS | 1 | rare | power | Under a needle your wedges act three times. | fw.js:81 |
| ANCHOR | 2 | uncommon | now | The wheel does not turn this turn. | fw.js:81 |
| PROBE | 1 | common | buff | Draws cards next turn. | fw.js:82 |
| RECYCLE | 1 | rare | power | The first buff used each turn returns to your hand. | fw.js:82 |
| DEEP SCAN | 1 | rare | power | Dashed blue marks always show where the needles land next turn. | fw.js:82 |
| SURGE X | X | uncommon | buff | Spends all your energy: +1 per energy. | fw.js:82 |
| CAPACITOR | 1 | rare | power | Unspent energy carries over. | fw.js:82 |
| OVERDRIVE | 0 | uncommon | now | +2 energy. Gone for the rest of the fight. | fw.js:82 |
| HAYWIRE | 1 | common | now | A corp wedge's next action lands on both its neighbors, either side. On a THREAT: both actions. | fw.js:84 |
| PUPPET | 1 | uncommon | now | A corp wedge with HAYWIRE acts once now, on both its neighbors, either side. | fw.js:84 |
| FEEDBACK | 1 | rare | power | Corp damage to corp wedges is +1. | fw.js:84 |
| DRAIN | 1 | common | buff | The action goes to the other side. From a HEAL it is damage, and block does not stop it. | fw.js:85 |
| FIRST AID | 1 | common | now | Heal 3 on one of your wedges. | fw.js:85 |
| LIFELINE | 1 | rare | power | One more shield (▮) for this fight. | fw.js:85 |
| TURRET MODE | 1 | common | buff | Any wedge, yours or the corp's, acts as an ATTACK this turn. | fw.js:86 |
| FIELD MEDIC | 1 | common | buff | Your wedge heals now and acts as a HEAL this turn. A corp wedge: it acts as a HEAL this turn. | fw.js:86 |
| WALL MODE | 1 | common | buff | Any wedge, yours or the corp's, acts as a DEFEND this turn. | fw.js:87 |
| SIGNAL MODE | 1 | common | buff | Any wedge, yours or the corp's, acts as a STATUS this turn. | fw.js:87 |
| SOLDER | 2 | rare | power | TURRET MODE, WALL MODE, SIGNAL MODE and FIELD MEDIC on your own wedges stay for the fight. | fw.js:87 |
| OVERDRAW | 0 | common | buff | The wedge pays 2 of its own health now. Its action is +2. | fw.js:87 |
| RAMPAGE | 1 | uncommon | buff | On an ATTACK: acts again for each wedge it breaks. | fw.js:87 |
| KINETIC WALL | 1 | unique | power | Unique: A corp hit that your block stops completely is dealt back in full to the wedge that made it. Cost: A dead card GLITCH (costs 1, does nothing) joins your deck. | fw.js:89 |
| UNBROKEN LINE | 1 | unique | power | Unique: During SEND IT, every wedge you take gives your later actions that turn +1. Cost: At the end of SEND IT, every corp wedge your wedges did not hit this turn heals 1. | fw.js:89 |
| DEAD HAND | 1 | unique | power | Unique: When the corp takes a wedge of yours, the corp wedges on both sides of it take 3 first (block does not stop it). Cost: When played, your weakest wedge loses 2 health (never below 1). | fw.js:89 |
| DEAD AIR | 1 | unique | power | Unique: At the end of SEND IT, every corp wedge that still holds JAM takes 2 (block does not stop it). Cost: Your first implant is off in every fight. | fw.js:89 |
| DOUBLE TAP | 1 | unique | power | Unique: Every late action of yours happens twice. Cost: The corp's enrage starts 1 turn earlier in every fight. | fw.js:90 |
| ECHO CHAMBER | 1 | unique | power | Unique: The numbers on your other powers count double: DEADLINE, AMPLIFIER, WIDE BAND, SPOILS, LIFELINE, SHORT CIRCUIT, FEEDBACK. Cost: Your wedges start every fight with 2 less health. | fw.js:90 |
| FIRST STRIKE | 1 | unique | power | Unique: Starts in your opening hand. +6 energy now; from the next turn on you get 2 energy a turn instead of 3. Cost: Your wedges start every fight with 1 less health. | fw.js:90 |
| CROSSFIRE NEXUS | 1 | unique | power | Unique: An ATTACK wedge of yours that sits beside another ATTACK wedge of yours also hits that neighbor's targets. Cost: The corp's first ATTACK wedge to act each turn hits for 1 more. | fw.js:90 |
| MASTER KEY | 1 | unique | now | Unique: A NOW card: take the corp wedge under a needle, whatever its health. Exhausted. Cost: Wedges you take in the first 2 turns come in at 2 health instead of 4. | fw.js:91 |
| SPREADING BRAND | 1 | unique | power | Unique: MARK is never used up by your hits. At the end of SEND IT every marked corp wedge gives 1 MARK to the corp wedges beside it. Cost: Your wedges are WEAKENED 1 on turn 1. | fw.js:91 |
| PLAGUE HEART | 1 | unique | power | Unique: A virus tick on a corp wedge counts as a hit of yours: MARK adds its bonus (and is used up), SIDE EFFECT adds its damage; EXPOSED already counts. Cost: A dead card GLITCH (costs 1, does nothing) joins your deck. | fw.js:91 |
| TARGETING SUITE | 1 | unique | power | Unique: Each time the wheel turns (also by NUDGE), every corp wedge that lands under a needle takes 2 (block does not stop it). Cost: When played, your weakest wedge loses 2 health (never below 1). | fw.js:91 |
| WILDFIRE | 1 | unique | power | Unique: An action of yours that hits 3 or more wedges leaves EXPOSED 1 and WEAKENED 1 on each corp wedge it hit. Cost: Every corp wedge has 1 more health in every fight. | fw.js:92 |
| TWIN SOUL | 1 | unique | power | Unique: Your hand is 4. The first buff card you play each turn counts as two copies on its wedge. Cost: The first wedge you lose in a fight costs 2 integrity. | fw.js:92 |
| GLITCH | 1 | junk | now | A dead card: does nothing (fw.js comment; no card words). | fw.js:92 |
| PILL | 1 | junk | now | Throws the pill out. Still in your hand at SEND IT: the marked wedge is weakened by 2. | fw.js:92 |
| TURN AWAY | 1 | this fight only | now | The patient coming to this wedge now does not land, and the corp HQ loses 5. Nobody lands: twice that. You always draw one. | fw.js:92 |
| FORM | 0 | this fight only | now | Paperwork. It does nothing but take a place in your hand. | fw.js:92 |
| MUTATE: ATTACK | 1 | this fight only | now | Any wedge, yours or theirs, is an ATTACK for the rest of the fight. Used up. | fw.js:92 |
| MUTATE: STATUS | 1 | this fight only | now | Any wedge, yours or theirs, is a STATUS for the rest of the fight. Used up. | fw.js:92 |
| MUTATE: HEAL | 1 | this fight only | now | Any wedge, yours or theirs, is a HEAL for the rest of the fight. Used up. | fw.js:92 |
| MUTATE: DEFEND | 1 | this fight only | now | Any wedge, yours or theirs, is a DEFEND for the rest of the fight. Used up. | fw.js:92 |

Unique cards take their words from fw.js UNIQUES. Time marks (blue or lime chevrons) are not in the browser build.

## Enemies
| enemy | tier | wedge health | its rule | line |
|---|---|---|---|---|
| AUTOCLAVE (`autoclave`) | BOSS | 9 | A wedge that crosses a barrier loses its statuses and block; most cards on it stay. Outlined wedges are sealed for a turn. | fw.js:301 |
| TRAINING WHEEL (`training`) | GUIDED | 4 | A training wheel. | fw.js:305 |
| INTAKE DAEMON (`intake`) | NORMAL | 8 | No tricks: attackers, and VIRUS under its needles. | fw.js:306 |
| SEPSIS CLUSTER (`sepsis`) | NORMAL | 8 | Its STATUS wedges double the VIRUS on you. Cleanse it, or take them first. | fw.js:308 |
| QUARANTINE WARDEN (`warden`) | ELITE | 9 | JAM under its needles, VIRUS from its STATUS wedge. | fw.js:310 |
| PURGE WARD (`purge`) | COUNTER | 9 | Its HEAL wedges also strip your statuses off its wedges. | fw.js:313 |
| PREVENTATIVE CARE (`strike`) | COUNTER | 8 | Under a needle its attackers aim at your wedge with the most cards. | fw.js:315 |
| FIREBREAK (`firebreak`) | COUNTER | 6 | Three walls with double health. A wedge you take gives block to the next corp wedge on each side. | fw.js:317 |
| CONTRAINDICATION (`contra`) | ELITE | 9 | TOXIN: the next heal on a marked wedge of yours is damage. | fw.js:321 |
| SCAR TISSUE (`scar`) | ELITE | 9 | Its DEFEND wedges give THORNS: whoever hits those wedges is hurt. | fw.js:323 |
| CRASH CART (`crash`) | ELITE | 9 | An attacker sits out a turn, then counts double. | fw.js:326 |
| SEDATION WARD (`sedate`) | ELITE | 9 | WEAKENED on all your wedges, every turn. | fw.js:328 |
| LIFE SUPPORT (`lifesup`) | ELITE | 9 | A wall with double health, two HEAL wedges, and it speeds up early. | fw.js:330 |
| ISOLATION UNIT (`isolation`) | RACK | 10 | Two walls with double health, and JAM under its needles. | fw.js:334 |
| SURGICAL SUITE (`surgical`) | RACK | 13 | MARK on your wedges, and its needles aim at the one with the most cards. | fw.js:337 |
| DIALYSIS LOOP (`dialysis`) | RACK | 11 | TOXIN on you, and it turns one of your ATTACK wedges into a HEAL. | fw.js:340 |
| DEFIB BANK (`defib`) | RACK | 10 | Its attackers charge up in turn: each sits out, then counts double. | fw.js:343 |
| STERILE FIELD (`sterile`) | RACK | 13 | THORNS on its wedges, CORRODE on yours, and one of your ATTACK wedges is switched off each turn. | fw.js:347 |
| WAITING ROOM (`waiting`) | NORMAL | 11 | Three of its wedges sleep. One wakes each turn, in the order shown: take them before they do. | fw.js:355 |
| SPECIMEN BELT (`belt`) | NORMAL | 13 | The wheel always turns two steps the same way. The marks show where the needles land next. | fw.js:357 |
| NIGHT SHIFT (`night`) | NORMAL | 11 | It attacks only every second turn, but twice as hard. Block then, hit it in between. | fw.js:359 |
| TRANSFUSION LINE (`transfusion`) | NORMAL | 10 | Two pairs of wedges share their health when the turn ends: hurt both, or take one at once. | fw.js:362 |
| PILL DISPENSER (`pill`) | NORMAL | 11 | You get a PILL each turn. Pay 1 energy to throw it out, or the marked wedge of yours is weakened by 2. | fw.js:364 |
| ISOLATION DOOR (`door`) | NORMAL | 10 | A door covers one of its wedges: nothing can target or hurt it. Each turn the door moves on to its next wedge. | fw.js:366 |
| GRAFT LAB (`graft`) | NORMAL | 11 | When you take a wedge, the corp wedges right beside it grow 3 health. Mind the order. | fw.js:368 |
| CULTURE DISH (`dish`) | NORMAL | 11 | Every corp wedge you did not hurt this turn grows 2 health. Spread your damage. | fw.js:371 |
| CLINICAL TRIAL (`trial`) | NORMAL | 13 | The first card you play each turn is copied onto the marked attacker, if it is one that sits on a wedge. Choose what you open with. | fw.js:373 |
| BLOOD BANK (`blood`) | NORMAL | 9 | Each hit that hurts you fills the bag. When it is full, all corp wedges heal 3. Taking a HEAL wedge empties it. | fw.js:375 |
| CENTRIFUGE (`centrifuge`) | NORMAL | 10 | The wheel turns one step further every turn. The marks show where the needles land in the next three. | fw.js:377 |
| CODE BLUE (`codeblue`) | NORMAL | 7 | A wedge you take is revived at the end of the next turn, unless a wedge beside it is yours then. | fw.js:379 |
| BILLING ENGINE (`billing`) | NORMAL | 13 | Every card after your third in a turn adds 1 to each hit of its next attack. | fw.js:381 |
| IRON LUNG (`ironlung`) | ELITE | 14 | It breathes: one turn all damage to it is halved (rounded up), the next turn doubled. | fw.js:384 |
| RAPID RESPONSE (`rapid`) | ELITE | 24 | Each turn it claims the marked wedge of yours, unless that wedge has block when your side has acted. | fw.js:386 |
| NERVE CENTER (`nerve`) | ELITE | 9 | While the corp holds its head wedge, all its other wedges act for 1 more. Go for it, or clear the way first. | fw.js:388 |
| CULTURE TANK (`culture`) | RACK | 14 | Each turn it splits off a bud onto the marked wedge of yours. Take the bud within two turns, or it becomes a full wedge. | fw.js:391 |
| OVERFLOW WARD (`overflow`) | RACK | 20 | A patient arrives each turn at the marked place and takes that wedge, unless it has block when your side has acted. | fw.js:393 |
| GENE VAULT (`gene`) | RACK | 9 | Wedges opposite each other act for 1 more while both are the corp's. Take one and the bond is broken. | fw.js:395 |
| CONSENT DESK (`consent`) | RACK | 9 | COPAY: your first card each turn costs 1 more. At half its wedges it offers to lift that, for 3 health on all of them. | fw.js:397 |
| THE BLOOM (`bloom`) | BOSS | 9 | One mass, one health. It divides, consumes, rests. A bud takes its health from the mass; taking the bud costs it no more. Mass 0: all is yours. | fw.js:542 |
| TRIAGE (`triage`) | BOSS | 8 | Its patients land on your wedges. TURN AWAY those on their way: that hurts the corp HQ, twice as much if nobody lands. Heal the wheel of the rest. | fw.js:593 |
| INFORMED CONSENT (`informed`) | BOSS | 14 | It opens with conditions on you. Three times it offers to lift one. Each you accept gives the corp your weakest wedge when phase 3 starts. | fw.js:629 |
| HELIX (`helix`) | BOSS | 17 | ATTACK and STATUS, HEAL and DEFEND straight across pair up, act stronger. Take or MUTATE one to break it, MODE does not. No corp pair: double damage. | fw.js:667 |

The netrun tier and growth.js add health and damage on top of this table (growth.js STREET, BOSS, FOE).

### AUTOCLAVE, the Solace HQ boss (fw.js:811-837)
- Three phases: phase 2 when the corp has 6 wedges or fewer, phase 3 at 3 or fewer.
- Barriers stand between places; a wedge that the turning wheel carries across one is cleared of statuses, block and guards (it also loses TIME BOMB, DELAY and charge, and a corp wedge gains back half its health, unless the sites you hold switched that off).
- Some wedges are outlined; when the turn ends they are SEALED: frozen, nothing targets or changes them, for 1 to 3 turns. From phase 2 sealed corp wedges mend.

## Help from the crew (fw.js:868, fw.js:840; growth.js:44)
Free, not a card, used while planning. Each crew member who is not running helps once a fight, then rests for 2 of the runner's fights.
| class | what | level 1 to 5 |
|---|---|---|
| GUNNER | damage to a corp wedge now, block first | 6, 15, 24, 33, 42 |
| SAPPER | a charge on a corp wedge: damage at the end of SEND IT, block does not stop it | 9, 20, 32, 42, 52 |
| HACKER | JAM on a corp wedge; from level 3 also on the next corp wedge on each side | 3, 5, 6, 8, 9 |
| FIXER | block on a wedge of yours, kept through the corp's turn; from level 3 also on each side | 6, 16, 28, 40, 52 |

## Won and lost (fw.js:1113, fw.js:409)
- Won: every wedge is yours (some bosses have their own end).
- Lost: you have no wedge, or your health is 0.
- A netrun fight counts your health as 0 to 15. Each wedge the corp takes costs one shield, else 2 health (growth.js WEDGE_COST; a netrun begins with no shields unless an implant gives one).
- In a boss fight every turn from turn 40 costs 1 health (fw.js:515).

## The preview (fw.js:1235; fight_ui.js)
The preview runs SEND IT on a copy of the fight with the same rules, so it equals what happens. On each wedge "›" shows its health after, "⇄" that it changes sides, "⇄⇄" that it changes and comes back (health is still paid). Your health shows the value after, or LOST. The turn of the wheel and the next hand are not previewed.
