# ONE HAND: one set of buttons, letters and words for the whole game

What two blind critics (6.9 / 7.0) held against the whole: too many button looks, text small and faint, words that
change. Measured on batch 28: the 26 stills of `tools/whole_game/whole_game.py --scan` (every label's size, colour and
contrast), then every place in the code that builds a sticker. All sizes here are pixels at 1920 x 1080.
**Status: a proposal until the orchestrator says yes.** Section 5 lists what goes against an older rule.

## 1. Buttons

| What it is for | Look | Today, and what is wrong |
|---|---|---|
| **The page's act**: at most one per page | pink | right: MOVE IN, TO THE POSTS, START (raid), NEXT, CONTINUE (victory). Wrong: FIGHT stands three times on the street's houses (choosing: yellow); START (first operative) is **yellow**; OVERTHROW is **blue**; RESUME is **yellow**; REPAIR and the HQ leaves' buy stickers are pink though several stand on one page |
| **Choose / take** one of several | yellow | right: PICK, TAKE, PATCH, REROLL, LEVEL UP, BENCH. Wrong: NETWORK, BACK TO HQ (go somewhere), Slap Stack (opens a page), the safe answer in a dialog |
| **Everything else**: go, back, skip, sell, open | white | right: BACK, SKIP, DROP, SELL, OVERVIEW, HQ, MARKET, OPTIONS. Wrong: LEAVE is **rainbow**, the only one in the game |
| **SEND IT** | orange plate | approved; it stays, and nothing else gets the plate |
| **Blue** | a thing, never a button | UPGRADE is a sticker you own or buy, so it stays blue; CLOSE (offer page) is a blue button: white |

- **Three sizes** (letters): **66** the page's act, **45** choosing and going, **27** in a row or on a card. Today there are
  over ten sizes, down to **19.5** (ISSUE, UPGRADE and PATCH in the MAINFRAME). SEND IT and the title's verbs keep theirs.
- **Locked**, one look: the sticker goes grey, its word stays readable, and **a small paper strip under it says why**:
  `$6 SHORT`, `CREW FULL`, `PICK ONE FIRST`, `NOTHING TO MEND`. Today a lock in a **black circle** lies on the last
  letters (PATC, ISSU, REPAI, stills shop and hq_root), and the reason is nowhere. No black circle, no lock.
- **Stamps and callouts are not buttons.** TAKEN, FLASHOVER (and every combo's name), CASE CLOSED, the raid report's
  HOLDS and PRACTICE wear the yellow button's vinyl. They become **print**: one ink, worn edge, no white rim, no shadow,
  tilted 5 degrees or more; like AT LARGE, LOST and INTERCEPTED, which are already right. VICTORY is right as it is.

## 2. Text

**Smallest: 21**; whole sentences **22.5** or more. **Contrast: 4.5 : 1**, and 3 : 1 from 36 up. Colours for faint text
are one per ground: on dark `TEXT_MID`, on paper the pen's cobalt or ink; never grey pencil.
Free of this: the corporation's letterhead and fine print (SOLACE BIOSYSTEMS // INTERNAL), signs in the city.

| Below it today | Size | Contrast | Page |
|---|---|---|---|
| FREE LOSSES | **11** | 5.0 | street, every room, fight, shop, stash, reward |
| ENERGY 2 / 3 | **14** | **3.5** | fight |
| TURN n, ATK, STS, VIR, AMP, THREAT; the key numbers over the hand | about 14 to 17 | good; key numbers faint | fight (drawn, by eye) |
| implants' notes: PYRE, TRASH FILTER, MARKSMAN CHIP | 16.6 | good | first operative |
| implants' notes: ETCHING ACID, AUTOLOADER, CLUSTER PACK | 18 | good | run's reward, shop |
| the clerk's lines, "works for Ozzy", "uncommon", "you 15/15" | 18 | good | shop |
| key hints [Z], [SPACE] | 18 | good, but cyan print beside marker pen | street, overview, shop, stash, reward |
| ISSUE, PATCH, UPGRADE (buttons) | 19.5 | good | shop |
| TIER 1 under a place's name; RAID AT 25 | about 19 | good | city (drawn, by eye) |
| FROM on the intercepted page | 18 | good | raid announced, raid plan |
| "filed by", the report's lines | 18, 19.5 | good | case file |
| version line | 18 | 4.6 | title |
| WEAPONS, TRAITS (grey pencil on paper) | 22.5 | **3.6 to 4.1** | crew |
| WEAPONS on the pink marker | 27 | **3.6** | person's page |
| INCIDENT REPORT // CONFIDENTIAL (cyan on cream) | 24 | **1.3** | run's reward: cannot be read |
| prices $10, $34 (red on cream) | 39 | 2.9 | run's reward; the price tag's red is right |
| +$0, none | 33 | 4.0 | reward |
| CONTINUE while there is no save | 36 | 3.5 | title: right as it is, locked |

Keys: one hint style everywhere, the pause page's (`[ESC]`, the same letters as the button), beside the sticker.

## 3. Words

| For | One word | Today | Work |
|---|---|---|---|
| taking | **TAKE** | TAKE, TAKE IT, PICK, ISSUE, BUY | small. ISSUE and BUY become TAKE: the price tag says that it costs. **PICK stays for people** (you choose who, nothing is handed over) |
| money | **$n**, "credits" only in a sentence without a number | HQ says CREDITS 64, the city $46, first operative a coin and 0 | small: 19 texts in use have the word, few of them next to a number |
| health | a person: **the heart and a number**; in a sentence **INTEGRITY** | HP 15 (crew), heart 15 (street), +3 INTEGRITY (shop) | least of all ways: INTEGRITY is in 29 texts in use, HP in 5. HP goes |
| cards | **STICKERS** | CARD in 27 texts in use, STICKER in 28 | the most work of the table; mostly help texts and the options' key list ("Play a card") |
| all your stickers | **SLAP STACK** | Slap Stack, DECK (10) | small |
| level | a person **LV n**; a place **TIER n**; a sticker **UPGRADED** | the same, and "Rank", "star" in old help texts | almost none: they are three things |
| the shop | **MAINFRAME** in the street; **MARKET** in the city | the same; "Shop", "Armory" in old texts | none: two places. The raid's shop is the third and has no name of its own to the player |
| going on | **NEXT**; leaving a page **BACK**; leaving a room **LEAVE**; taking nothing **SKIP** | CONTINUE on the victory, CLOSE in two places | small. CONTINUE stays the title's word for "my campaign" |

Kept as ruled: TAKEN, DOWN, CAUGHT, LOST; $0, never FREE; RAM as a cobalt number; no words for rarity (the shop's clerk
says "uncommon": it goes). 1501 of the 3604 texts are still named by the code; the others need no hand.

## 4. Who changes what

| Page | Session | Its lines above |
|---|---|---|
| **the kit**: three fills by purpose, three sizes, the locked look, print for stamps, smallest size, key hint | raid package 4 (this one) | all shared parts; no page |
| title, options, new campaign, pause | doors | OVERTHROW, RESUME, version line, "Play a card" |
| first operative | first night | START, implants' notes, the old bar at the top with the coin |
| city, places' names, HQ / MARKET / NETWORK / BACK TO HQ | city | white for the ways, TIER 1 |
| street, overview, rooms' own words, stash, reward | room to room | FIGHT, key hints, TAKE IT, REROLL, +$0 |
| shop | the fight (its shop patch is waiting) | ISSUE, sizes, "uncommon", LEAVE, clerk's lines |
| fight, and the person's plate with FREE LOSSES | the fight | FREE LOSSES, ENERGY, tags round the wheel, CONTINUE to NEXT |
| run's end: TAKEN, incident report | how a run ends | TAKEN as print, INCIDENT REPORT, prices |
| crew, person, HQ books, codex | panels | HP, WEAPONS, TRAITS, Slap Stack, CREDITS 64 |
| HQ's own page with REPAIR | helper 1 (batch 30) | REPAIR, one act per page |
| raid announced, the page's FROM | city and raid | FROM |
| raid: plan, combos' names, report, spoils | raid package 4 | FLASHOVER and the like as print, HOLDS |
| case file | the end | CASE CLOSED as print, report's lines |

## 5. To be said yes to

1. The art bible (two-sticker choice) says **yellow is the safe answer** in a dialog (KEEP, CANCEL). By this table yellow
   takes, so the safe answer turns **white**. Default: white, and the bible's line changes.
2. LEAVE loses its rainbow (stickers never go holo is already a standing rule).
3. ISSUE was the clerk's joke ("the Mainframe issues it"). Default: TAKE.
4. The lock sign goes for the reason in words. Default: yes.
