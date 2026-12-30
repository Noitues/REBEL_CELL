# H7 Case file to title: THE FILE CLOSES
Sheet: `H7_case_file_title.jpg`. The file itself and how it opens belong to group "end" (H6).

## 1. Idea
They close the file on us; behind it the city still stands. Lost: our light is no longer in it. Won: it is, and theirs is out. That difference is the last sentence of the campaign, and it is said without words.

## 2. From and to
- **From:** the case file lies open, MAIN MENU or NEW CAMPAIGN can be pressed.
- **To:** title; OVERTHROW has the focus, since there is nothing to go on with. NEW CAMPAIGN leads to A2's page instead.
- **Carries across:** the city behind the paper.

## 3. Today
Paper to a plain grey engine frame, to brown, to the title behind a wipe; the city appears about 2 s later. BREACH still has the focus and offers the campaign that has just ended (Heat, runs), so the first press on the title goes back to the end page.

## 4. Shots (1.9 s; the load lies under the paper)
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.35 | The folder's cover falls shut over the sheets | none | the corp's seal on the cover | paper is the lightest area | small dust line at the edge, cut | buttons peel off first | city |
| 2 | load | The closed folder fills the screen. Nothing moves. **The load is here** | none | the seal | | none | the stamp they gave us stays on it: CASE CLOSED | everything |
| 3 | 0.00-0.45 | The folder is taken away, to the right, by them | none; the city behind is the title pose | with the folder to the edge, then back over the city | city half in haze, dark | haze thins behind it | none | |
| 4 | 0.45-0.95 | **Lost:** our block's pink goes out, once, for good. **Won:** the corp's tower goes dark, our light stays | drift under 2 % | the block (lost) or the tower (won): the only thing that changes | one light less | none | none | the rest |
| 5 | 0.95-1.55 | The sign is on; the three stickers slap on, OVERTHROW last and focused | still | OVERTHROW | calm | none | BREACH grey unless another slot holds a live campaign | |

**To NEW CAMPAIGN:** beats 1 to 3, then A2's beats 4 and 5 over the dark city, with the OVERTHROW sticker slapped on as its title.

## 5. Repeats and skips
Once per campaign. A press ends it on the title and does nothing else (`keep_press`): it must not start a campaign. Reduce motion: short fade, the light is already out. Headless: at once.

## 6. Build list
- **Effects:** MUST 1: the edge layer's `PAPER` cover: a picture of the closed folder that leaves to the side.
- **World:** MUST 2: the title's city takes "whose lights are on" from the last campaign's outcome.
- **Data:** MUST 3: the title offers BREACH only for a campaign that is still running; an ended one stays in the slots page as a case file. This is a rule of the menu, not of the game.
- **Acting:** none. NICE: beat 1's fall (`AuditDossier` opens the cover; the same backwards).

## 7. Open questions
1. BREACH and ended campaigns, as MUST 3. `latest_slot` counts them today. **Default: only running ones.**
2. Does our light stay on the title after a win, until a new campaign starts? **Default yes**: the reward for winning is a title screen that knows it.

## 8. Checks
1. "Did you win or lose?" answered from beat 4 alone, without the file.
2. No grey or brown frame; the city is there as soon as the folder leaves.
3. The first press on the title does not lead back to the ended campaign.

## 9. Test entry
`doors_lab.tscn -- --edge=H7 --end=lost|won`; `--to=new` for the other button.
