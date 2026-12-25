# Netrun content plan: more enemies and bosses (2026-12-25)

Designer: "I don't think we have a ton of content for the netruns in terms of enemy variety and boss variety. Likely we could improve that area as well."
Status: **the list of new enemies in section 3 waits for the designer.** The bosses in section 2 were approved on 2026-11-30.

## 1. What a long campaign shows today
200 simulated campaigns of 12 netruns (5 tier 1, 4 tier 2, 3 tier 3), a random way through each street: 81 fights before the corp HQ.

| kind | different ones | fights | each one is met |
| --- | --- | --- | --- |
| normal | 5 | 52 | 7 to 14 times |
| elite (elite rooms and the rack on the way) | 6 | 17 | about 3 times |
| rack at the end of a street | 5 | 12 | 2 to 3 times |
| corp HQ boss | 1 | 1 | the same one every campaign |

The tier changes nothing about who is met. So the hole is the normal enemy, then the boss.

**Aim:** nobody more than 4 times in a campaign of 12; every tier has its own enemies; a boss drawn from five.

## 2. Bosses: the four others already approved
Designs of record: `docs/design/campaign_b/HQ_BOSSES.md`. Three were prototyped on the old 12-segment fight, HELIX never. All four must be made for the four-wedge wheel. Each has five abilities, so a tier 3 win switches one off, as with AUTOCLAVE.

| boss | in one sentence | state |
| --- | --- | --- |
| AUTOCLAVE | Barriers wash your cards off a wedge, seals close wedges for a turn | in the campaign |
| THE BLOOM | One mass that splits, swallows a wedge of yours, then rests and takes extra damage | old prototype |
| TRIAGE | You own nearly every wedge and block the patients that arrive; each block hurts the HQ | old prototype, was far too easy |
| INFORMED CONSENT | You start with handicaps; it offers to lift three of them and gets a stronger last phase for each | old prototype |
| HELIX | Each wedge is bonded to the one opposite; a matching pair acts stronger, for you as well | design only |

The boss is drawn by the seed when the campaign starts and named on the map from the first day, with its five abilities on the tier 3 sites.

## 3. New enemies (waits for the designer)
Every enemy asks one question. Fixed script, exact forecast, nothing random, nothing that reads your deck, no damage you cannot avoid. All of them are Solace.

**Normal, 13 new (18 in all, 6 for each tier)**

| tier | enemy | in one sentence |
| --- | --- | --- |
| 1 | WAITING ROOM | Half its wedges sleep and one wakes each turn, shown ahead: take them before they do |
| 1 | SPECIMEN BELT | The wheel always turns two steps the same way, so you can plan several turns ahead |
| 1 | NIGHT SHIFT | It attacks only every second turn, but twice as hard |
| 2 | TRANSFUSION LINE | Two pairs of wedges share their health at the end of a turn: hurt both or waste it |
| 2 | PILL DISPENSER | Puts a pill in your hand each turn; pay 1 energy to throw it out, or a wedge of yours is weakened |
| 2 | ISOLATION DOOR | A door covers one of its wedges and moves on one step a turn; what is behind it cannot be hit |
| 2 | GRAFT LAB | When you take a wedge, its corp neighbors grow 3 health: the order you take them in matters |
| 3 | CULTURE DISH | Every wedge you did not hurt this turn grows 2 health: spread your damage |
| 3 | CLINICAL TRIAL | Copies the first card you play each turn onto its strongest attacker: choose what you open with |
| 3 | BLOOD BANK | Each hit on you fills a bag; a full bag heals all of it; breaking a HEAL wedge empties it |
| 3 | CENTRIFUGE | The wheel turns one step further every turn, shown three turns ahead |
| 3 | CODE BLUE | A wedge you take is revived next turn unless a wedge beside it is yours |
| 3 | BILLING ENGINE | Every card after your third in a turn adds 1 to its next attack |

The five there are: INTAKE DAEMON, SEPSIS CLUSTER and FIREBREAK for tier 1; PURGE WARD and PREVENTATIVE CARE for tier 2. Enemies of a lower tier can still turn up later, at the strength of that tier.

**Elites, 3 new (9 in all)**

| enemy | in one sentence |
| --- | --- |
| IRON LUNG | Breathes: one turn it takes half damage, the next turn double |
| RAPID RESPONSE | Starts with three very strong wedges and claims one marked wedge of yours each turn unless you defend it |
| NERVE CENTER | One big head wedge makes all others stronger: go for it, or clear the way first |

**Racks, 4 new (9 in all).** Each is a small lesson for one boss, met before that boss.

| rack | in one sentence | teaches |
| --- | --- | --- |
| CULTURE TANK | Splits off a bud each turn; a bud left alone for two turns becomes a full wedge | THE BLOOM |
| OVERFLOW WARD | A patient arrives each turn at a place shown ahead; a defended wedge turns it away | TRIAGE |
| GENE VAULT | Wedges opposite each other act stronger while both are the corp's | HELIX |
| CONSENT DESK | One handicap on you from the start; at half its wedges it offers to lift it for 3 health on all of them | INFORMED CONSENT |

ISOLATION UNIT already teaches AUTOCLAVE. The last rack before the corp HQ is the one that teaches its boss.

## 4. Order
1. J2.1 (running): shape, levels, talents, stickers, enemy strength by tier.
2. **J2.2:** normal enemies, elites and racks.
3. **J2.3:** the four bosses, one at a time, each with its bot numbers.
4. Balance of the whole campaign. After the content, because every new enemy would undo it.
5. Browser check, artifact.
6. **Critics on the balanced campaign** (designer, 2026-12-25), fresh ones, playing the real build.

Every new enemy: golden fights for the old ones stay equal; bots with reference decks of all classes; nobody that one class cannot beat.
The four-wedge engine belongs to the port in the end. New rules go into the copy in `tools/proto_web/joined2/` and are handed over with an export once the designer has played them.
