# Playtest feedback — patchwork · PB-B-001 · build 085cfb10fa8e589d1082a17c188352676a747971 · date not recorded

> Written by a Claude playtester that played Campaign B only through the screen and the game's own list of moves
> (docs/process/05_CLAUDE_PLAYTESTER.md; no mouse, no keyboard). Every claim below comes from what was on screen or in the
> move list; screenshot paths and actions.log times back the specific ones. "Not encountered" means exactly that.

## 1. General & session info

- **Playtester handle:** patchwork
- **Persona / focus / quirks:** Casual evening player / Cards, payloads, implants and weapons / Seeks out Elite Routers whenever HP is above half (no elite router was seen)
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, played through game moves. Audio off (the run is muted).
- **Build:** campaign-b @ 085cfb10fa8e589d1082a17c188352676a747971 (the journal's brief names 65c48982; I report the session build)
- **Total playtime:** 8 minutes (53 actions, 1 session)
- **Campaign setup:** seed 2, starting operative GUNNER Tallon (the journal also mentions Hacker and Sapper profiles in the dossier). Crew at the end: none, cell terminated.
- **How far did you get?**
  - [ ] Stopped in the first fight / before the first street run finished (why)
  - [x] Campaign **lost**: the cell fell with no operatives left, after 3 fights (guided fight won, then two defeats), at Heat 26 on the closure gauge. HQ integrity and raids were not encountered.
  - [ ] Campaign **won**
  - [ ] Campaign **abandoned** / could not continue
  - Street runs: 3 fights started (1 guided win, 2 losses). Operatives lost: all of them. One was lost in the Sepsis Cluster fight (turn 4, crew down to 1 of 6), the rest by the Intake Daemon defeat on B1.
  - Highest site tier reached: T1 · Sites claimed at the end: 0 · Crew: 0 active + 0 bench
  - Raids: not encountered · Final Heat: 26 · HQ integrity: not encountered
- **Overall enjoyment (1–10):** 3 — The forecast never clicked, so I was guessing and lost fast.

## 2. Core gameplay & deckbuilding

- **Four-wedge fights (wedges, cards, energy, SEND IT, forecast, undo):**
  - Could you read, from the board alone, what each enemy piece would do to which wedge? No. The wheel was readable enough to point at, but not to trust. I couldn't tell which wedge the LOSE 8 and LOSE 4 numbers hit.
  - Did the forecast ever differ from what happened at SEND IT? I couldn't judge, since I never trusted it. Not confirmed.
  - Did undo feel safe to experiment with? Not encountered.
  - Could you tell what each wedge and each card did, and when it fired? Only partly. I spread Amp, Hot, and Spike around hoping, which says I wasn't sure.
  - Operative integrity in a fight vs the HUD number: the guided fight got me down to 5 HP at turn 3, but I never got a clear read beyond that.
  - The benched operatives' ASSIST: not encountered.
  - The guided first fight: clear enough. The callouts carried me, though it was busy with arrows and forecast colours. I won it in 4 turns losing 10 HP.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: none seen, but my sample was tiny. I only used the starting cards (Overclock, Spike, Amp, Range, Hot).
- **Synergies & archetypes:**
  - Per operative you ran: no build came together. I only ran Tallon, and the deck stayed the starting pile because I never reached a reward.
- **Card text & clarity:** easy to understand at a glance? No — the forecast LOSE numbers and which wedge they hit were confusing.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** a street run was too short to judge (~2–3 min per fight); the whole campaign was too short (~8 min) because I lost so fast.
- **The street & its rooms:** the street offered three fight rooms (11, 12, 13) with no hint of what differed. No MAINFRAME, TERMINAL, or rack seen. I could not tell what a room held before entering.
- **City map & HQ:** the map showed five tier 1 sites and I picked C1 arbitrarily. At HQ I had 0 credits, so I couldn't recruit (slot costs $30), repair, or buy. Weapons were priced $2–$4, but I was broke, so it was window shopping. The dossier shows Gunner, Hacker, Sapper and one ??? slot. The HQ felt empty when broke.
- **Heat:** went to 13 after the first loss and 26 at the end. I couldn't predict or manage it.
- **Raids:** not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 3 — I can't tell whether it was bad luck or my misreading, because the forecast was opaque.
- **Losing an operative & meta-progression:** it didn't feel earned, since I didn't understand why I lost. I'd retry, but only if the forecast were explained better.

## 4. UI & audio

- **Information in a fight:** I could see cards, energy and wedges. The forecast was busy with orange arrows and LOSE numbers, and it was hard to tell which wedge they landed on.
- **Information outside a fight:** I couldn't find what differs between street rooms, or how to earn credits.
- **The move list:** nothing noted.
- **Visual feedback:** the DEFEAT overlay was clear. I didn't note card-play impact.

## 5. Focus questions (Cards, payloads, implants and weapons)

1. List every reward offer you saw and your pick. — None seen. After the guided win I went straight to the street room choice, and I only saw the Weapons shelf at HQ (all $2–$4) with 0 credits. Picks: the operative Gunner Tallon (Marksman Chip sticker).
2. Which pickup changed how you played the most? — None. I only used starting cards.
3. Did any operative feel stronger or weaker than the others you tried? — Not encountered; I only ran Tallon.

## 6. Open feedback

- **Favourite moment or build:** the guided fight win. The callouts made me feel I was getting the wheel.
- **Biggest frustration / moment you wanted to quit:** the Sepsis Cluster turn 4 LOSE 8 / LOSE 4 numbers, where I had no idea what to do.
- **One thing to change or add right now:** explain the forecast better, showing which wedge each threat hits, and keep guidance going past the first fight.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity (crash / blocker / wrong / cosmetic) | Shot |
|---|---|---|---|---|---|---|

No bugs logged.

**Confusion log**
- 4.8m — Sepsis Cluster turn 4 — forecast LOSE 8 and LOSE 4, couldn't tell which wedges — several turns, never resolved (0023.png)
- 3.7m — street room choice — three fight rooms with no hint of differences — picked blindly (0015.png)
- 5.8m — HQ workshop — 0 credits and no idea how to get more — not resolved (0030.png)

## 8. Summary

```
SUMMARY
handle: patchwork
persona: casual-evening-player
focus: cards-payloads-implants-weapons
build: 085cfb10fa8e589d1082a17c188352676a747971
outcome: LOST
netruns_completed: 1
operative_deaths: 2
raids_survived: 0
playtime_min: 8
enjoyment: 3
rng_fairness: 3
netrun_length: too short
campaign_length: too short
text_clear: no
op_picks: Tallon
weak_picks: none
bugs: 0
top_frustration: The forecast LOSE numbers were unreadable, so every fight was a guess.
top_change: Make the forecast show clearly which wedge each threat hits, and extend guidance past the first fight.
```