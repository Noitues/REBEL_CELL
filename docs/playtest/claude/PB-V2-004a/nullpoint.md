# Playtest feedback — nullpoint · PB-V2-004a · build 8ce2fb879cb0e4bd81e88da4bdf0753ba87ccd07 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** nullpoint
- **Persona / focus / quirks:** Returning after a bad first try (novice) / Pacing and session length / Spends every Cycle at the first shop seen (never reached a shop)
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 8ce2fb879cb0e4bd81e88da4bdf0753ba87ccd07
- **Total playtime:** 10 minutes (107 actions, 2 sessions: I quit to the main menu once and used Continue)
- **Campaign setup:** corporation Solace Biosystems, ICE 0, home server Standard Home Server, starting roster Breaker, campaign code RC1-solace-0-1-home_standard-breaker (shown in the pause menu)
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: soft-lock, or I could not work out the controls; stuck on Router turn 5 of the T1 Clinic Gate netrun)
  - Netruns: 1 started, 0 completed, 0 operative deaths
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: 0
  - Raids: 0 survived, 0 nodes lost
  - Final Heat: 0 (cool) · Home server integrity: not encountered
- **Overall enjoyment (1–10):** 2 — I spent most of the session stuck on one turn where nothing I pressed visibly did anything.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? No. The forecast text is dense and uses terms I don't know (soak, printed, slices).
  - Did the end-turn preview ever differ from what happened? Not established. On turn 5 I never ended the turn.
  - Did Z / rewind and the SET dial feel safe to experiment with? No. The SET NEXT chips (+0/+1/+2) showed no visible change when pressed, apart from +1 staying highlighted. I never learned what SET does.
  - Brace and soak, guns and REPAIR: I didn't understand them. The soak lines were hard to compare, and on turn 5 both ended the fight. I couldn't tell what breaking a slice would cost later.
  - The Adjuster flag on the map: I saw a small ADJ tag on the route map. It didn't change my route and I couldn't read it.
  - Stars (challenges) and the lineup strip: not used. The challenges point at card names I never saw.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen
  - Useless / never worth picking: none seen. I only tried Nudge, Spin and Strike on turn 5, and none changed the "END TURN loses" warning.
- **Synergies & archetypes:** Nothing came together. I never built a deck, and the fight felt like guessing.
- **Card text & clarity:** No. Confusing: SET NEXT, the step strip, the "lands in 2 turns" line, the truncated sector names (REPA, BURS, SHIE, TURR), and "soak".

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too long, because one fight turn ate about 7 of my 10 minutes (the only netrun I started). Whole campaign: not encountered.
- **Netrun map & encounters:** The route map is clear about "pick a room, then CONFIRM", but all nodes look alike and I couldn't tell room types apart. I never reached Terminals, Mainframes or Server Racks.
- **City Grid & HQ:** not encountered beyond the first site screen.
- **Heat:** stayed at 0. There is a "STORY RAID after this netrun" tooltip I didn't understand.
- **Tide raids:** not encountered.
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 3 — By turn 4 every soak line showed HP -13, and by turn 5 I was at 4 HP with the preview saying END TURN loses. I couldn't tell whether I had made a mistake or the fight was simply unfair.
- **Permadeath & meta-progression:** not encountered.

## 4. UI, controls & audio

- **Information in combat:** RAM, HP and the forecast were visible, but the text is small, dim and dense. I didn't look at the piles.
- **Information outside combat:** I could not find a TUTORIAL button on the title screen, though the brief said there would be one. The MORE panel only had Campaign Slots, Codex, Stats, Options and Quit. Map icons have no legend beyond a collapsed key.
- **Controls:** On Router turn 5 the SET NEXT chips and the soak buttons gave no visible response over about 70 presses, including after a pause/resume and a quit and Continue. I tried a few keys (Q and others) with no visible result. This looked like a bug or a mechanic I was missing, and I couldn't tell which.
- **Visual feedback:** There was almost none on turn 5. No click feedback and no change in the preview.

## 5. Focus questions (Pacing and session length)

1. Which part of the loop felt too long? Too short? — The stall on Router turn 5 took about 6 of my 10 minutes (roughly 3.0m to 9.5m). Before that, the first four turns went quickly, about 1 minute in total. Too short: nothing, because I saw so little.
2. Which animation or transition did you most want to skip? — The cityscape intro before the route map. It does have a Space: SKIP prompt, which was the clear way forward, but the tiny text is easy to miss. The boot splash and terminal prompt also felt slow.
3. Would you start another netrun right now? Why or why not? — No. I can't get out of the fight, I don't understand the controls, and the tutorial wasn't reachable. A new campaign might work, but this one feels like punishment.

## 6. Open feedback

- **Favourite moment or build:** The route map's look and the "pick a room, then CONFIRM" instruction. They were clear.
- **Biggest frustration / moment you wanted to quit:** Turn 5 at 4 HP with the red "END TURN loses" warning and controls that did nothing visible. I escalated and went through the pause menu repeatedly.
- **One thing to change or add right now:** Show clear feedback when SET or soak is pressed. Also add a visible TUTORIAL entry and plain-language explanations of soak and SET.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Router fight turn 5, T1 Clinic Gate | 3.0m–9.5m: pressed SET NEXT +0/+1/+2, soak lines, no-soak, END TURN | A visible change, or the turn resolving | No visible change; END TURN still flagged as a loss; the same after pause/resume and Continue | blocker | 0019–0105 |
| 2 | Title screen | 0.8m | A TUTORIAL button, as the brief said | Not in the list (MORE panel has Campaign Slots, Codex, Stats, Options, Quit) | wrong | 0003 |
| 3 | Route map | 1.9m | Room types readable | All nodes look alike; two unnumbered nodes, one with an ADJ tag | cosmetic | 0009, 0010 |

**Confusion log**
- 2.5m — Router fight — what SET NEXT does — never resolved
- 2.6m — Router fight turn 2 — comparing soak lines — never resolved
- 3.0m — Router fight turn 5 — how to avoid the loss warning — not resolved in about 6 minutes
- 1.6m — boot terminal prompt — no controls listed — resolved when the intro skip prompt appeared

## 8. Summary

```
SUMMARY
handle: nullpoint
persona: PB-V2-004a
focus: pacing
build: 8ce2fb879cb0e4bd81e88da4bdf0753ba87ccd07
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 0
raids_survived: 0
playtime_min: 10
enjoyment: 2
rng_fairness: 3
netrun_length: too long
campaign_length: too long
text_clear: no
op_picks: none
weak_picks: none
bugs: 3
top_frustration: Router turn 5 controls (SET NEXT, soak) showed no visible response for about 6 minutes while END TURN was flagged as a loss
top_change: Add visible feedback for SET and soak, a findable tutorial, and plain-language explanations of soak and SET
```