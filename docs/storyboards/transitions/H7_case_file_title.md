# H7 Case file to title: THE FILE CLOSES
> **Changed by ruling 4 (no cut anywhere): the shots, the cover and the load of this board are replaced by `doors_takes.md`.** The rest stands.

> **In the game since 2026-12-31** (`CampaignEndView`, `RunBridge.home_from_end`), with the defaults of questions 1 and 2. Film it: `campaign_map_game.tscn -- --edge=LOST|WON|AGAIN|FILE|STOP`.

Sheet: `H7_case_file_title.jpg`. The file itself and how it opens belong to group "end" (H6).

## 1. Idea
**Lost:** they close the file on us; behind it the city still stands, and our light is no longer in it. **Won:** our own sheets slide away and the city behind them is ours, tower and all. That difference is the last sentence of the campaign, and it is said without words.

**Changed 2026-12-30 with group "end" (H3, H6):** after a win there is no folder and nothing goes dark; section 4 has a table of its own. After a loss this board is as approved.

## 2. From and to
- **From, lost:** the case file lies open. **From, won:** H6 at rest: our loose sheets with CASE CLOSED on their report, over the lit city. In both, MAIN MENU or NEW CAMPAIGN can be pressed.
- **To:** title; OVERTHROW has the focus, since there is nothing to go on with. NEW CAMPAIGN leads to A2's page instead.
- **Carries across:** the city behind the paper, from the far pose of H3 and H6. The title stands on the same pose, so nothing jumps under the paper.

## 3. Today
Paper to a plain grey engine frame, to brown, to the title behind a wipe; the city appears about 2 s later. BREACH still has the focus and offers the campaign that has just ended (Heat, runs), so the first press on the title goes back to the end page.

## 4. Shots
**LOST** (1.55 s and the load, which lies under the paper)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.35 | The folder's cover falls shut over the sheets | none | the corp's seal on the cover | paper is the lightest area | small dust line at the edge, cut | buttons peel off first | city |
| 2 | load | The closed folder fills the screen. Nothing moves. **The load is here** | none | the seal | | none | the stamp they gave us stays on it: CASE CLOSED | everything |
| 3 | 0.00-0.45 | The folder is taken away, to the right, by them | none; the city behind is the title pose | with the folder to the edge, then back over the city | city half in haze, dark | haze thins behind it | none | |
| 4 | 0.45-0.95 | Our block's pink goes out, once, for good | drift under 2 % | the block: the only thing that changes | one light less | none | none | the rest |
| 5 | 0.95-1.55 | The sign is on; the three stickers slap on, OVERTHROW last and focused | still | OVERTHROW | calm | none | BREACH grey unless another slot holds a live campaign | |

**WON** (1.25 s and the load)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.20 | The two buttons peel off. The sheets stay | still, far pose | our CASE CLOSED | city lit, paper lightest | last papers fall on, thinly | buttons off | sheets |
| 2 | load | The picture stands still: sheets over the lit city. **The load is here** | none | the sticker | | none | none | everything |
| 3 | 0.00-0.45 | The sheets slide off downwards, our sticker with them. Nobody takes them | none | down with the sheet, then up to the tower in our colours | no light changes: H3 has done that | none | none | city |
| 4 | 0.45-1.05 | The sign is on; the three stickers slap on, OVERTHROW last and focused | still | OVERTHROW | calm | none | BREACH as when lost | city |

**To NEW CAMPAIGN:** beats 1 to 3, then A2's beats 4 and 5 over the city as it now is (lost: dark; won: lit), with the OVERTHROW sticker slapped on as its title.

## 5. Repeats and skips
Once per campaign. A press ends it on the title and does nothing else (`keep_press`): it must not start a campaign. Reduce motion: short fade, the light is already out. Headless: at once.

## 6. Build list
- **Effects:** MUST 1: the edge layer's `PAPER` cover: lost, the closed folder, leaving to the right; won, the sheets on a picture of the lit city, where only the sheets leave, downwards.
- **World:** MUST 2: the title's city takes "whose lights are on" from the last campaign's outcome: lost, without ours; won, all ours with the tower. It stands on the far pose (`poses.md`, from "end").
- **Data:** MUST 3: the title offers BREACH only for a campaign that is still running; an ended one stays in the slots page as a case file. This is a rule of the menu, not of the game.
- **Acting:** none. NICE: beat 1's fall (`AuditDossier` opens the cover; the same backwards).

## 7. Open questions
1. BREACH and ended campaigns, as MUST 3. `latest_slot` counts them today. **Default: only running ones.**
2. Does our light stay on the title after a win, until a new campaign starts? **Default yes**: the reward for winning is a title screen that knows it.

3. On the far pose of the H3 and H6 stills the title's sign hides the top of the tower (sheet, WON 3). **Default: the pose is chosen so that the tower stands right of the sign, about x 60 % of the screen; "end" fixes it in `poses.md` for H3, H6, H7 and the title alike.**

## 8. Checks
1. "Did you win or lose?" answered from the city alone, without the file.
   Won: no jump of the city between beats 2 and 3.
2. No grey or brown frame; the city is there as soon as the paper leaves.
3. The first press on the title does not lead back to the ended campaign.

## 9. Test entry
`doors_lab.tscn -- --edge=H7 --end=lost|won`; `--to=new` for the other button.
