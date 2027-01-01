# Slay the Spire audit: power growers, tag axes, hooks (designer item A.1, 2026-11-30)

**Reference only.** Nothing here (names, text, numbers) goes into REBEL_CELL content. It shows how a mature deckbuilder
organizes the tags its engine keys on, so our template can copy the *structure*, not the content.

## Source

- Spire Codex bulk export (the designer's link, `spire-codex.com/developers`): the English data ZIP (`/api/exports/eng`,
  16 JSON files) plus `/api/ascensions`, `/api/glossary`, `/api/mechanics/*`. Downloaded to `D:/rc_tmp/sts_codex/`
  (data only; read with `python -I`, nothing in it was run).
- **The export is Slay the Spire 2 only** (5 characters, 595 cards, 298 relics, 22 enchantments, 64 potions, 265 powers,
  10 Ascension levels). No StS1 dataset is offered there. StS1 is covered below at the axis level from the engine's known
  structure (no counts); every count in this file is StS2.
- Scripts (outside the repo): `D:/rc_tmp/sts_codex/scripts/hooks.py`, `sts_census.py`. Tables in the repo:
  `data/sts_axes.csv` (value counts per axis), `data/sts_tag_census.csv` (carriers vs hookers per tag),
  `data/sts_hook_counts.csv` (hook pattern x object type). Per-object rows stay in `D:/rc_tmp` (they hold their ids).
- Hook detection is a regex read of each object's effect text (triggers, scalers, filters). Counts are good to a few
  objects; zero / non-zero and the ranking are reliable.

## 1. Power-grower object types

| object type | count | what it is | how a run gets it | tag axes it carries |
|---|---|---|---|---|
| Card | 595 | the action; the deck is the build | rewards, shop, events, starter deck | type, rarity, color (character), cost (+X, star cost), target, keywords, tags, upgrade |
| Relic | 298 | a passive rule for the whole run | elites, chests, shop, boss/ancient picks, events | rarity (8 tiers incl. starter, shop, event, ancient), pool (character / shared), price |
| Enchantment (StS2) | 22 | a modifier glued onto one card | events, relics | card type it fits, restriction ("Strike / Defend only"), stackable |
| Potion | 64 | a one-use consumable | drops, shop | rarity, pool |
| Power (buff / debuff) | 265 | the in-combat state cards and relics create | played cards, relics, enemies | type (buff / debuff), stack type (counter / single), allow negative |
| Orb (Defect) | 5 | a channelled slot resource with passive + evoke | cards, relics | (its own name is the tag) |
| Character resource | - | stars (Regent), souls / minion (Necrobinder), orbs (Defect) | cards | star cost, spawns |
| Affliction (StS2) | 7 | a negative card modifier from enemies | enemies | stackable |
| Curse / Status cards | 18 / 16 | negative cards in the deck / in combat | events, enemies | type Curse / Status, Unplayable |
| Ancient picks (StS2) | 102 relics | big run-shaping relic choices between acts | ancient events | rarity Ancient |
| Event | 66 | choice rooms that trade resources | map | type (event / shared / ancient), act, preconditions |
| Ascension | 10 levels | stacking difficulty modifiers | unlocks | level |
| Run modifier | 20 | custom-mode rules | custom runs | kind (good / bad), character |

StS1 (axis level): the same core (card type Attack / Skill / Power / Status / Curse; rarity Basic / Common / Uncommon /
Rare / Special; color per character; cost incl. X; keywords Exhaust / Ethereal / Innate / Retain / Unplayable; card tags
STRIKE / STARTER_STRIKE / STARTER_DEFEND / HEALING; relic tiers Starter / Common / Uncommon / Rare / Boss / Shop /
Special; potions; powers; Defect orbs; Watcher stances; Neow bonuses; 20 Ascension levels; keys). StS2 adds enchantments,
afflictions, ancients (replacing the boss-relic tier), star and soul resources, Sly, Eternal, Quest cards.

## 2. Tag axes (StS2 cards)

| axis | values (count of cards) | hooked? |
|---|---|---|
| type | Skill 246, Attack 198, Power 113, Curse 18, Status 16, Quest 4 | **yes, heavily** (Attack named by 120 objects) |
| rarity | Uncommon 230, Rare 160, Common 100, Basic / Ancient / Event 19 each, Curse 18, Status 16 | rarely (reward tables use it; 7 hooks) |
| color (pool) | 5 characters x 90-91, colorless 65, event 28, curse 18 | rarely (colorless 15) |
| cost | 1: 298, 0: 118, 2: 101, 3: 41, X: 10 (+ star cost 22) | yes (0-cost 13, X 22) |
| target | Self 307, AnyEnemy 186, AllEnemies 35, None 35, AnyAlly 15, RandomEnemy 9, AllAllies 8 | through "ALL enemies" text (84) |
| keywords | Exhaust 100, Unplayable 27, Ethereal 18, Retain 12, Innate 9, Sly 7, Eternal 7 (158 cards have one) | yes (Exhaust 41 hookers) |
| tags | Strike 22, Osty attack 13, Defend 7, Minion 3, Shiv 2 (+13 cards spawn Shivs, 11 spawn Souls) | **yes: the tag exists only to be hooked** |
| numbers | damage, block, hit count, draw, energy gain, HP loss, powers applied | through statuses (Strength 74 hookers) |
| upgrade | 558 of 595 have one | 13 hooks ("upgraded") |

Relics: rarity (8) and pool (character / shared). Potions: rarity and pool. Powers: buff / debuff and stack type.
Enchantments: card type and a restriction. Full value counts: `data/sts_axes.csv`.

## 3. Carriers vs hookers (the tag census)

Cards carrying (or producing) a tag vs objects of any type whose effect names it (`data/sts_tag_census.csv`):

| tag | carried / produced by | named by (hook) | reading |
|---|---|---|---|
| type Attack | 198 | 120 | the main hook axis: "whenever you play an Attack", "Attacks deal more" |
| type Skill | 246 | 36 | |
| type Power | 113 | 28 | "whenever you play a Power" |
| Exhaust | 100 | 41 | exhaust engines |
| tag Strike | 22 | 14 | a label made only to be scaled ("for every Strike") |
| tag Shiv | 14 | 20 | token engine: more hookers than carriers |
| tag Minion / Osty | 16 | 27 | companion engine |
| Soul | 11 | 16 | token engine |
| Strength | 13 | 74 | the universal damage scaler |
| Vulnerable / Weak | 20 / 19 | 36 / 28 | debuffs that other cards read |
| Poison / Doom | 12 / 12 | 22 / 23 | damage-over-time archetypes, each with its own payoffs |
| Orbs | 26 channel | 63 | slot resource engine |
| Stars | 22 | 27 | resource engine |
| cost X / 0 | 10 / 118 | 22 / 13 | |
| Innate / Basic rarity | 9 / 19 | 1 / 1 | nearly pure labels |

Pattern: **every archetype has a tag that several objects carry and several objects read, usually at a ratio between
3:1 and 1:2.** Pure labels (rarity, Innate) exist but are few, and they are used by the reward system, not by cards.

## 4. Hook patterns

Counts = objects (of 1,353: cards, relics, powers, potions, enchantments, orbs, afflictions, modifiers, events,
ascensions) whose text matches. Full matrix by object type: `data/sts_hook_counts.csv`.

**Triggers (when it fires)**

| trigger | objects | typical carriers |
|---|---|---|
| turn start | 88 | powers, relics |
| on pickup / obtain | 80 | relics (run-level) |
| on play card *of a tag* | 58 | powers, relics ("whenever you play an Attack / Power / 0-cost") |
| combat start | 52 | relics |
| on upgrade | 50 | cards, relics, events |
| channel / evoke (orbs) | 47 | cards, powers |
| delayed (next turn, in N turns) | 45 | cards, powers |
| turn end | 41 | powers, relics |
| map room (rest site, merchant, elite, chest) | 41 | relics |
| heal | 32 | relics, potions |
| first time / first N per combat | 30 | relics |
| potion use | 28 | relics |
| every Nth (card, attack, turn) | 25 | relics, powers |
| lose HP / take damage | 16 | powers, relics |
| draw, resource threshold, kill, combat end | 11-12 each | |
| apply a debuff, exhaust, gain block, enemy action, shuffle, discard, spend energy | 1-8 each | |

**Scalers (how it grows)**

| scaler | objects | example shape |
|---|---|---|
| multiply / percent / double | 118 | "deals double", "+50%" |
| per count ("for each / every X") | 46 | X = cards in hand, cards exhausted, orbs, Strikes, debuffs on target |
| stacking status | 42 | gain N Strength / Dexterity / Focus |
| permanent growth | 25 | "permanently increase this card's damage" (in-run growth of one object) |
| X cost | 22 | effect x energy spent |
| equal to | 18 | "block equal to", "damage equal to" a number on the board |

**Filters (what it selects)**: block 167, hand 161, HP 126, Attack 125, buffs 124, energy 118, debuffs 104, all
enemies 84, draw pile 57, orbs 57, cost 47, Exhaust 42, gold 39, Skill 38, rarity 34, Power 32, minion 27, stars 27,
random enemy 27, discard pile 25, Shiv 20, Ethereal 17, Soul 17, Strike 16, upgraded 15, Retain 14, 0 / X cost 13,
Defend 12, Status 9, exhaust pile 7, Replay 7, Curse 5, Sly 3, Innate 1.

Most common pairs: stacking x buff (42), channel x orb (41), heal x HP (32), multiply x Attack (24), turn start x hand
(20), multiply x debuff (18), turn start x energy (18), on play x Attack (14), on play x block (13).

## 5. Summary: what makes their template work

1. **Few axes, all hookable.** Type (5), keywords (7), tags (5), cost, target, rarity, pool. Each card carries 3-5 axis
   values; most of those values are read by other objects.
2. **Tags exist to be hooked.** Strike, Shiv, Minion, Soul are labels with a handful of carriers and as many readers.
   Payoffs name a tag, never a specific card.
3. **One universal scaler per mode** (Strength for damage, Dexterity for block, Focus for orbs) plus one per archetype
   (Poison, Doom, Stars, Souls). Every archetype has makers and readers.
4. **A small trigger vocabulary used everywhere**: turn start / end, combat start / end, on play (tag), on pickup,
   first N per combat, every Nth, on lose HP, on draw / exhaust / discard / shuffle.
5. **Object types have clear jobs**: cards act, relics bend run rules (one trigger or one rule each), powers are the
   in-combat state, potions are one-shot, enchantments modify one card, ascension and modifiers tune difficulty.
6. **Zones are hookable** (hand, draw, discard, exhaust piles), so deck manipulation is an archetype too.
7. **Rarity is a reward axis, not a hook axis** (34 mentions, mostly reward rules).
