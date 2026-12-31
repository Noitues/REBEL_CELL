# The port's panels against ours

Read from `port-campaign-b` at f5b1b990b (2026-12-31), beside `claude/helper-panels` at d8352cb03. Pictures: `port_panels/`, taken from the running port (seed 7; levels, talents and three of the four people were put in by the capture script). Read in code unless it says **seen**.

**In short:** take the port's two books, keep our one mount. CREW opens its ROSTER, HQ opens its ARCHIVE at OUR CELL, PAUSE is a page of the same book (designer, 31 Dec). The port's HQ screen is a place of the city map, not a panel.

## Which page replaces which
| Tab | Ours | The port's | Picture |
|---|---|---|---|
| CREW (C) | `CrewPage` US | `BRosterBook`: everyone, then one person's spread with the talent wheel | 01, 02 |
| CREW | `CrewPage` LOST | **nothing**: the state keeps only the names (`c.lost_ops`) | |
| HQ (H) | `HqPage` OURS | `BDossierScreen` OUR CELL: crew, numbers, small `/root`; read only | 03 |
| HQ | the boss's paper, `PanelMemo` | nothing in a book: tapes on the map's tier 3 sites (`BBossTape`), and the stolen document `FwBossDoc` in the four-wedge boss fight | 16 |
| HQ | `HqPage` FOR THE RAID | nothing in the book; what we own is bought and laid in HQ, the briefing and the raid | 13 |
| HQ | (we have none) | ARCHIVE: FILES (8 kinds) and INCIDENT REPORTS | 05-12, 04 |
| | `PanelOffer`, picking on HQ | doctrine pick on `BHqScreen` (**seen**); talent picks in the raid's plan or aftermath | 13 |
| PAUSE (Esc) | `PausePage` with `PauseMenu` | `BMenuScreen`: **not taken**; its look is a spread of the notebook (`PauseLook`) | |

`BHqScreen` (13) and `BWeaponsScreen` (14) buy and change things. They stay screens opened from the map. `BTalentsScreen` (15) no longer has a tab: leave it out.

## How they are mounted
1. `WorldPanels`, `PanelPlace`, `PanelLayer`, `PanelTabs`, `RaidPanels._hold` stay: one row of tabs, one owner, nothing on the title, the game stands still under an open panel. The port's own closed books: 16 on the map, 17 in a fight. `BHudBooks` is not created; its opening (`NbTabDock.set_pose`, 0 to 1) can become our opening.
2. `CrewPage` and `HqPage` become thin `PanelPage`s around `BRosterBook.setup(session, id)` and `BDossierScreen` (`embedded = true`, `setup(session)`, `show_section("cell")`).
3. A place hands over the session: `PanelPlace.facts` returns the `BCampaignSession` in place of `PanelFacts`. A page's `intent(move)` goes up through `PanelLayer` to the one place that applies moves.
4. Right-click look-up (`ArchiveLookup.tag`, `BHudBooks.lookup`) moves into `PanelLayer`: HQ opens at that entry.
5. Keys stay Esc, H, C. The port uses R and V for its books, and **C in the raid** for HOLO / CITY: that one needs another key.

## What each page needs, by mode
| | Map | Run | Fight | Raid |
|---|---|---|---|---|
| CREW: everyone | `c.crew`, `c.bench`, `roster_cap()`, `station_of()`, `sell_price()`, `crew_why()` | the same + who is out: `c.street.op` | as run | the same + who holds which post |
| CREW: one person | `lv`, `traits`, `starters`, `keep`, `wheel`, `offers`, implants carried | + health now: `c.street.hp / max_hp` | + `ss.fw.state`: `integrity`, `hand`, `draw_pile`, `discard_pile` | + what they brought (`c.rs`) |
| HQ: OUR CELL | `c.heat`, `credits`, `hq_hp / hq_max`, `sites`, `carry`, `doc`, `root_dmg` | the same | the same | + health of the HQ as the raid stands (`c.rs`) |
| HQ: FILES, REPORTS | `gs.archive`, content | the same | the same | the same |

Everything after a "+" is **not shown by the port today**.

## To mend when they go in
- **BENCH and SELL look live where they are refused.** Seen in a fight: `crew_why` has no objection, the move answers `play_refused`. Allowed only on the map, the briefing and the netrun reward: grey them elsewhere.
- Seen in a fight: the person who is out reads AT HQ and HP 36, while the fight shows 5 / 15.
- "Slap Stack" on a person opens only on the map; elsewhere the press does nothing.
- FILES / ENEMIES stays "???" (seen after a whole netrun): `BArchiveLog.sweep` reads `c.fight`, which is empty in the four-wedge fight. `FwFightView` has no `lookup_at` either, so a right-click on a wedge finds nothing.
- Opening a person can write to the state: `op_record` gives an operative without a wheel one. Do that when they join.
- **Against the rulings:** weapon stickers in FILES / WEAPONS (07) and `BWeaponsScreen`: use the post-its of the ROSTER. Dark tape on the photos (`photo_tape`): cream. Prices on HQ in red pencil: red is for warnings. FILES has no rarity halo; `RarityHalo` is there for the loot pages. Weapon names on the post-its are under 15 px.
- `/root` is the slate platter on both, not the painted wheel of `notebook_root_wheel.jpg`. Of that art only the marble is on the branch.
- Text goes through `tr` / `TextDb`: leave it, no new keys.

## What of ours goes
**Goes with the pages:** `notebook_look` (+ `.tres`), `notebook_kit`, `notebook_cover`, `talent_wheel`, `root_wheel`, `root_sign`, `sticker_hand`, `buff_card` (+ look), `panel_sheet`, `panel_lens`, and `panel_facts` once the raid and the labs no longer read it. **Stays for now:** `panel_memo` (until the ARCHIVE has its page from `FwBossDoc`), `panel_offer`, `choice_mark`, and `panel_kit` (the first night draws with it).

**Clashes on the day of the join:** `NotebookLook`, `NotebookCover` and `TalentWheel` are class names on both sides, and `content/config/notebook_look.tres` is the same path with other contents. Two classes of one name do not load: ours are renamed in the join's merge (`PanelNotebookLook`, `PanelNotebookCover`, `PanelTalentWheel`, `panel_notebook_look.tres`).

**Order:** join; session through `PanelPlace`; CREW; HQ; look-up; mend the list; delete ours.

## Ruled (orchestrator, 2026-12-31)
1. The HQ tab opens the ARCHIVE at OUR CELL. The port's HQ and weapons screens are places opened from the city map.
2. The page for lost crew stays; the state must then keep the person, not only the name.
3. The boss's paper becomes a page of the ARCHIVE. PAUSE is a page of the same book since 31 Dec.
4. In a fight or a run CREW shows who is out with their real health, and offers no move the game refuses.
5. ENEMIES fills as they are met. No weapon stickers in the ARCHIVE. Light tape on the photos. Prices on HQ in paper ink.

This is slice 2 of the join plan (`JOIN_PLAN.md` on `claude/helper-fight`) and starts on that merge once it is pushed. The three classes and the `.tres` are renamed in the merge: **not again here**.

## As built (slice 2, 2026-12-31)
- **CREW** is `PanelRosterPage` round `BRosterBook`, **HQ** is `PanelArchivePage` round `BDossierScreen` at OUR CELL. Both read `PanelPlace.session`; a move goes to `PanelPlace.act`. Without a session (raid board, labs) the old pages stand.
- `BGame._tell_panels` says the mode at every refresh. `BHudBooks` and `BMenuScreen` are gone, with their tests.
- Leaving through PAUSE saves first (`PanelPlace.save`); when that fails it says so and asks again, for the title as for the desktop.
- **Mended:** BENCH and SELL are grey where the campaign refuses them (`crew_why`); who is out reads OUT with the fight's own HP; everybody else on the same scale; Slap Stack only on the map; ENEMIES lists the machines of the four-wedge fight and fills as they are met; a right-click on a wedge of theirs opens its page; looking at a person writes nothing to them; post-it words 15 px (one long name 14 in the ROSTER: Micro-Missile Pod); cream tape; no weapon stickers in the ARCHIVE.
- **LOST** is a leaf of the ROSTER once somebody is lost: `BArchiveLog.lost` keeps the person, the street and the machine. It is in the save, not in the digest; an old save's replay finds them again.
- **The boss's paper** is the last entry of INCIDENT REPORTS (`FwBossDoc`): live in the boss's fight, else as that fight would begin with the sites held now.
- **The HQ screen's prices stay red** (`docs/STANDING_RULES.md`, the designer's own rule; ruled again 2026-12-31).
- A locked BENCH or SELL has its padlock on the corner, clear of the word (`VerbSticker.lock_outside`).

## What `art-pass` adds (6f2961bc, its `docs/DECISIONS.md`)
- **HQ is a table of notebooks** (designer, 1 Dec): "HQ direction: the notebook table", in place of the neon HQ. Closed books fanned on a dark desk covered in stickers and graffiti; the picked one slides to the centre and opens. `/root` in front, with ROSTER, ARCHIVE and WAR CHEST (workshop, inventory, depot, vault, repair, deflect heat). No later word on it was found up to 12 Dec. **The port does not have it** (picture 13 is the neon HQ), and only the briefs (`docs/handoff/art_dv5/briefs/DV10` to `DV14`) are on the branch, no pictures. Ruled 2026-12-31: the neon HQ through the join, the table right after it. Plan and still: `HQ_TABLE.md`. The raid's HOLO / CITY gets another free key, shown on its button; C stays CREW.
- **`/root` is newer than our plate:** on that table the title box reads `/root` and the hub of the wheel reads DOCTRINE; the REPAIR sticker lies clear of the wheel. The DV8 paint stays. Its art is not on `art-pass` either: no file there carries it, only the briefs DV7 and DV8.
- **The boss's paper is ready:** `FwBossDoc` (kit `assets/fw/kit/boss_doc/`, icons for the bosses' powers) is in the port and draws the paper with its redaction bars. The ARCHIVE page should use it, so `panel_memo` can go.
- **The safety net** belongs in the ROSTER (designer, 1 Dec).

## The port's HQ screen and the talent wheel, for the answer group (2026-12-31)
Panels owns `BHqScreen` too: a place opened from the city map, until the table of notebooks takes its place. It stays the game's overlay; the row of tabs lies above it.

**`BHqScreen`** (screen px): `root_rect()`, `wedge_middle(w)`, `wedge_outline(w)`; `root_picture(doc)` is the wheel as a plain picture with those stickers; `root_visible(on)` hides the page's own wheel through a redraw, and hidden it takes no press. Signal `picked(n, wedge, from, radius)` comes just before the move is sent, only for a pick the rules will take; then `closed`.

**The talent wheel** is CREW at one person: `WorldPanels.layer().open(&"crew", {"op": id, "pick": true})`. `(layer.page() as PanelRosterPage).photo_rect()` says where their photo stands. The layer's `picked(&"talent", id, move)` comes once the rules took it, before the page is drawn anew; `closed` when the page has gone. `open_pick()` lays the offer open later. It shows what waits in `offers`; a level still in the pool (`gs.levels.offer`) follows once the answer group's branch is in. The pick shows the offer a raid left, else the level of the cell's pool (`gs.levels.offer`); LEVEL UP on the person's page opens the same, grey with the reason of `gs.levels.why`. It works on the map, at the briefing and on the port's aftermath page, and from the ROSTER on the table of HQ.

## Two rows for PAUSE, once the port's campaign is in (agreed with doors, 2026-12-31)
RESTART THIS FIGHT / RAID and RESTART THE CAMPAIGN (SAME SEED), two presses each. `PauseMenu` owns the rows and sends `restart_fight_pressed` and `restart_campaign_pressed`; doors does what follows. A place says through `PanelPlace`, beside `leave`, whether it can start again and which word it is; otherwise there is no row. SAVE and LOAD of the port's menu are not taken.

Built: `PauseMenu.offer_restarts`, keys G and S; the first press shows a red note, the second sends. A place sets `PanelPlace.restart_fight` with `restart_word` ("FIGHT" or "RAID") and `restart_campaign`; the panel is gone before they are called. `BGame` sets neither yet: that is the doors group's, so no row shows in the game.
