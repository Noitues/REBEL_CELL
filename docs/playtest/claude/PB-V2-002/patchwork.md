# Playtest feedback — patchwork · PB-V2-002 · build b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** patchwork
- **Persona / focus / quirks:** Roguelite newcomer / Tide raids and cell defense / avoids Elite Routers, never uses undo or rewind
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
- **Total playtime:** 55 minutes wall-clock (573 actions, 364 steps, 1 session)
- **Campaign setup:** corporation Solace, ICE 0, home server Standard, starting roster Breaker 1 and Breaker 2 (the map showed two Breakers), campaign code not shown
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**: home server **BREACHED**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: soft-lock. On Tide raid 1 PLAN the tray cards showed "held for response" and ignored clicks, and the FORECAST stayed LOCKED with 12 of 12 DAMAGED. I was stuck about 15 minutes there.)
  - Netruns: 2 fights started (one won, one lost), 0 netruns completed as far as I could tell, 1 operative death (Router, first room of the netrun route after the Clinic Gate). The campaign menu afterwards showed 1 living operative.
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: 0 survived (CELL HOLDS), 0 nodes lost (the raid never resolved)
  - Final Heat: 11 · Home server integrity: 50/50
- **Overall enjoyment (1–10):** 2 — The look is nice, but I never got an explanation of the core controls, and the raid froze on me.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? No. I could read the "HP -7 next turn" line, but not what caused it.
  - Did the end-turn preview ever differ from what happened? I can't say. I won fight 1 at 1 HP after the preview said -7 at 8 HP (turn 5). The lost fight had every preview at -5 at 1 HP.
  - Did Z / rewind and the SET dial feel safe to experiment with? I never used undo (my quirk). The SET NEXT +0/+1/+2 row never changed the preview and had no tooltip. Codex search for "set next" returned 0 results, so I couldn't experiment with it.
  - Brace and soak, guns and REPAIR: Brace read clearly enough from its card text. I did not understand the slice types beyond that.
  - The Adjuster flag on the map: I saw an ADJ-marked room, but at 1 HP I refused it. The lash: not encountered.
  - Stars (challenges) and the lineup strip: "Break at most 2 slices" was jargon to me. They didn't steer my play.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: none seen.
- **Synergies & archetypes:** No strategy came together. I played a few cards by feel (Nudge, Pull, Brace, Spin) and picked Spin 3 as a reward.
- **Card text & clarity:** No. Card text such as "Turn the tower 2" was fine. The step strip (THIS END / SET NEXT / THEN +1) is not explained anywhere. Tower, slices and Heat were also unclear.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun not measured (~20 min for the first fight, which is mostly my confusion); whole campaign not reached.
- **Netrun map & encounters:** The route legend showed REST, but I couldn't match its icon to a dot until I opened OVERVIEW. Every path to REST ran through a fight, which was bad at 1 HP. The Clinic Gate said it heals nothing.
- **City Grid & HQ:** Not encountered beyond the NETRUN campaign menu (Resume saved game / Start a netrun / Go to HQ).
- **Heat:** The T1 Site card said HEAT +11. I never learned what it meant. In the netrun the HUD showed Heat 0 COOL, while the campaign menu showed Heat 11. I wasn't sure which number to trust.
- **Tide raids:** I got only as far as the PLAN. The DECAY and DRAW panels were readable. The PLAN talked about Known beam, Sealed routes, HOLD odds and a ghost shield for +5 Heat. The FORECAST said LOCKED, with every outcome DAMAGED under HOLD. HOLD, SHIFT and JAM tooltips existed (SHIFT moves a sentry at the RESPONSE, 2 Heat if played then; JAM stands guard or stops the hunter). DOWN vs TAKEN was never explained. The tray cards were "held for response" and ignored clicks. I never reached a resolve or an outcome tier.
- **INFECTED, DOSE and Bug cards:** The INFECTED counter showed 0. DOSE and Bug cards: not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 3 — I can't judge the dice, but I felt cheated by the forecast. Every option read DAMAGED and the screen gave me no lever.
- **Permadeath & meta-progression:** The Router fight shows LOST but still has a CONTINUE button. The campaign menu then showed one living Breaker (HP 60/60, deck 13), which I couldn't reconcile with the death. I did not feel any pull to restart.

## 4. UI, controls & audio

- **Information in combat:** RAM, HP and cards were visible. The SET NEXT and THIS END strip was not understandable. Hand slots sometimes looked empty or greyed out. The bottom bar felt cramped.
- **Information outside combat:** I could not find a TUTORIAL button on the title screen. I checked MORE, Codex, Options and Slots. JACK IN on the map is a small pink sticker that is hard to find. The Codex has 220–228 entries but nothing on SET NEXT, THEN, HOLD, SHIFT, JAM or DOWN vs TAKEN. Searching "raid" returned only unit and node entries. Reaching the Codex takes the pause menu.
- **Controls:** Often unresponsive. Many stretches of clicks, hovers, Esc and Q/E keys produced no visible change, in fights and on the raid PLAN. Esc sometimes needed two presses. Only FORECAST reliably responded on the raid PLAN. The pause menu opened by accident a few times. After a pause-menu trip the raid PLAN responded briefly, but the cards still wouldn't select.
- **Visual feedback:** I got a clear "added to your deck" toast for the card pick. I didn't notice impact feedback from plays.

## 5. Focus questions (Tide raids and cell defense)

1. Did the outcome you expected after PLAN match the resolve? — I can't say, because there was no resolve. The FORECAST said LOCKED: 12 of 12 outcomes DAMAGED under HOLD (HOME takes damage). Lines: the Known beam (K1). Sites: only HOME was named (50/50). I couldn't place any sentry to change it.
2. Did you understand why a Site went DOWN or TAKEN, and what INFECTED and DOSE mean? — No. No Site went DOWN or TAKEN in my session. The game never told me what the two words cost. INFECTED showed as 0 and DOSE never appeared. The Codex has nothing on any of it.
3. Did a raid feel like a puzzle you could solve, or a tax? — Neither: it was a locked door. The forecast told me to change the plan, but the cards in my tray said "held for response" and ignored me. A puzzle needs levers I can pull.

## 6. Open feedback

- **Favourite moment or build:** Reading the FORECAST panel was the first moment the raid told me something real. Getting Spin 3 and the "added to your deck" toast was the only satisfying beat.
- **Biggest frustration / moment you wanted to quit:** About 15 minutes frozen on Tide raid 1 PLAN with no way to place a sentry. Before that, the SET NEXT strip that nothing explained.
- **One thing to change or add right now:** Add a real tutorial and a codex entry (or on-screen tooltip) for SET NEXT / THIS END and for HOLD, SHIFT, JAM, DOWN and TAKEN. Make the raid PLAN accept the tray cards, or say why they can't be used.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity (crash / blocker / wrong / cosmetic) | Shot |
|---|---|---|---|---|---|---|
| 1 | Tide raid 1 PLAN | 40.8m–55.2m: click GUARD, SHIFT and JAM cards, K1 beam, keys | Select card, place sentry, forecast changes | Tray cards "held for response", clicks ignored, FORECAST stays LOCKED 12/12 DAMAGED | blocker | 0334.png, 0365.png |
| 2 | Raid PLAN and Router fights | 17.2m, 35.9m, 40.9m | Esc or gear opens the pause menu | Esc, gear and clicks ignored for many steps; the pause menu opened late or from the MENU button | wrong | 0113.png, 0278.png |
| 3 | Router fight, SET NEXT | 7m–10m, 29m–38m | Preview changes with +0/+1/+2 | Preview identical (HP -7, later -5), no tooltip | wrong | 0043.png, 0230.png |
| 4 | Router fight result | 39.3m | LOST ends the run, or shows the consequence | LOST with CONTINUE button; campaign menu showed Heat 11 and HP 60/60 against my HUD notes of Heat 0 and HP -3 | wrong | 0267.png, 0268.png |
| 5 | Title screen | 1.5m–3.4m | TUTORIAL button | Not found in title, MORE, Codex, Options or Slots | wrong | 0004.png |
| 6 | Map | 4.7m–5.0m | Obvious JACK IN | Small pink sticker; clicks near it showed no response | cosmetic | 0025.png |
| 7 | Codex search box | 49.6m (shot 0324) | Results area clearly scrollable | Tiny results pane and thin scrollbar; tabs unclear during search | cosmetic | 0324.png |

**Confusion log**
- 1.5m — Title — No TUTORIAL button — never resolved, started the campaign blind after about 2 min.
- 6.7m — Router fight turn 1 — SET NEXT +0/+1/+2 and "HP -7 next turn" — never resolved, about 15 min then 30 more at 1 HP.
- 24.0m — Netrun map — which dot is REST — resolved by OVERVIEW after about 2 min.
- 40.1m — Tide raid PLAN — what DOWN vs TAKEN and Heat 11 mean — never resolved.
- 51.0m — Tide raid PLAN — "held for response" tray cards — never resolved, soft-lock.

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: patchwork
persona: PB-V2-002
focus: Tide raids and cell defense
build: b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
outcome: ABANDONED
netruns_completed: 0
operative_deaths: 1
raids_survived: 0
playtime_min: 55
enjoyment: 2
rng_fairness: 3
netrun_length: just right
campaign_length: too short
text_clear: no
op_picks: Breaker
weak_picks: none
bugs: 7
top_frustration: Raid 1 PLAN froze (tray cards "held for response", clicks ignored) and SET NEXT, HOLD/SHIFT/JAM and DOWN vs TAKEN are explained nowhere
top_change: Add a tutorial and codex/tooltips for SET NEXT, THIS END and the raid terms, and fix the raid PLAN input
```