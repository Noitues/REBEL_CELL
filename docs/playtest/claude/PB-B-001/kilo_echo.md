# Playtest feedback — kilo_echo · PB-B-001 · build 085cfb10fa8e589d1082a17c188352676a747971 · date not recorded

> Written by a Claude playtester that played Campaign B only through the screen and the game's own list of moves
> (docs/process/05_CLAUDE_PLAYTESTER.md; no mouse, no keyboard). Every claim below comes from what was on screen or in the
> move list; screenshot paths and actions.log times back the specific ones. "Not encountered" means exactly that.

## 1. General & session info

- **Playtester handle:** kilo_echo
- **Persona / focus / quirks:** Explorer / completionist, intermediate / Pacing and session length / Seek Elite Routers when HP is above half (none encountered); read every move in the list before picking.
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, played through game moves. Audio off (the run is muted).
- **Build:** campaign-b @ 085cfb10fa8e589d1082a17c188352676a747971 (the brief names 65c48982; the journal's build is the one given)
- **Total playtime:** 7 wall-clock minutes (41 actions, 37 steps, 1 session)
- **Campaign setup:** seed not recorded, starting operatives Gunner (Master, SMG, Marksman Chip) as the first pick, then Tallow alone on the second run. Crew at the end: none (0/6).
- **How far did you get?**
  - [ ] Stopped in the first fight / before the first street run finished (why)
  - [x] Campaign **lost**: the cell fell after 2 street runs (the guided fight plus Sepsis Cluster, then Intake Daemon at B1), at Heat 26. The ending was not a raid. HQ integrity was 20/20.
  - [ ] Campaign **won**
  - [ ] Campaign **abandoned** / could not continue
  - Street runs: 2 started, 0 completed, all operatives lost (Sepsis Cluster, room 12, site C1; Intake Daemon, room 11, site B1)
  - Highest site tier reached: T1 · Sites claimed at the end: 0 · Crew: 0 active + 0 bench
  - Raids: 0 survived, 0 HQ integrity lost · Final Heat: 26 · HQ integrity: 20/20
- **Overall enjoyment (1–10):** 4 — The wheel is interesting to read, but I was out in 7 minutes and never saw why I lost.

## 2. Core gameplay & deckbuilding

- **Four-wedge fights (wedges, cards, energy, SEND IT, forecast, undo):**
  - Could you read what each enemy piece would do to which wedge? Partly. The take/gain arrows and the LOSE 8 / LOSE 4 arrows were readable, but the wheel was dense and never said what each hit did.
  - Did the forecast ever differ from what happened at SEND IT? I did not log a mismatch, but I also could not tell how the forecast linked to the defeats.
  - Did undo feel safe to experiment with? Not encountered.
  - Could you tell what each wedge and each card did? Only roughly. I tested AMP, Range and Spike on different wedges to see the forecast move, and I never learned what blocking did.
  - Operative integrity vs the HUD number: confusing. The Operative showed 11/15 on the defeat overlay while crew dropped to 1/6. After the first fight the HUD read 15/15 though the fight ended at 5/15 (perhaps healed). The relation between Operative HP and Crew is unclear.
  - Benched operatives' ASSIST: not encountered.
  - Guided first fight: clear and had a nice VICTORY stamp, but it took a while. I won on turn 4 at 5/15 HP.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: none identified; too little data.
- **Synergies & archetypes:** No build came together. I only had starter cards and spent turns experimenting.
- **Card text & clarity:** No. The Trash Filter card text on the Hacker's side overlaps its own stamp. The wheel's LOSE arrows never say what each hit does.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** a street run was too short (~2 min each, ended by a fight loss); the whole campaign was too short (~7 min).
- **The street & its rooms:** Three fight rooms (11/12/13) were offered with no hint of what differed. MAINFRAME, TERMINAL and the rack were not encountered.
- **City map & HQ:** The map is rich: a Heat track with raid marks at 25/50/75/100, five tier-1 sites A1–E1 and a corp HQ. Site choices had no previews. The HQ WORKSHOP showed REPAIR, BUILD, DEPOT/VAULT and CITY SERVICES, all priced in red, with 0 credits so nothing was affordable. I wanted to see the weapons and dossier tabs.
- **Heat:** Heat rose +13 on extraction after the first loss, and ended at 26. I could see the thresholds but did not manage it.
- **Raids:** not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 3 — Losing at turn 4 with the crew falling from 6 to 1 with no explanation felt unearned.
- **Losing an operative & meta-progression:** It did not feel earned because the cause was opaque. The extraction summary said SAFETY NET USED, and it was clear that banked credits are safe at HQ. I would restart to find out why I lost.

## 4. UI & audio

- **Information in a fight:** Cards, energy and wedges were easy to see. The forecast is busy. The reason for crew loss was missing.
- **Information outside a fight:** The street screen (0014) is mostly blocked by dark building slabs, with a barely visible figure and low-contrast HUD text. The 'TALLOW' label is unexplained. 'HEAT' and '/100' are tiny.
- **The move list:** nothing noted as unexplained or inert.
- **Visual feedback:** The VICTORY and DEFEAT stamps landed. Hit impact was not otherwise judged.

## 5. Focus questions (Pacing and session length)

1. Which part felt too long? Too short? — The guided fight was the longest stretch (about 1.7m to 2.9m). The whole campaign was too short: two fights and two defeats.
2. Which animation or transition did you most want to skip? — None stood out. The tutorial turns were slow, but I was told not to skip them.
3. Would you start another street run right now? — Yes, to learn why the crew drops. But I would want an explanation first.

## 6. Open feedback

- **Favourite moment or build:** The VICTORY stamp on the guided fight, and reading the wheel forecast.
- **Biggest frustration:** Two losses in a row, with the crew falling and nothing explaining why.
- **One thing to change or add right now:** Add a defeat breakdown that says which hits cost crew and why.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Street view | 3.2m | Visible scene and a clear next step | Dark slabs block the view, no prompt | wrong | 0014.png |
| 2 | HUD | 3.2m | Consistent HP | Operative 15/15 after a fight ending at 5/15 | cosmetic | 0014.png |
| 3 | Defeat overlay | 4.5m, 6.8m | Crew loss explained | Crew falls with no reason | wrong | 0023.png |
| 4 | Hacker card | 1.3m | Readable text | Trash Filter text overlaps its stamp | cosmetic | 0004.png |

**Confusion log:**
- 3.2m — street — what differs between rooms 11/12/13 — never resolved.
- 4.5m — defeat overlay — why crew fell from 6 to 1 — never resolved.
- 6.8m — defeat overlay — same crew drop again — never resolved.

## 8. Summary

```
SUMMARY
handle: kilo_echo
persona: PB-B-001
focus: pacing
build: 085cfb10fa8e589d1082a17c188352676a747971
outcome: LOST
netruns_completed: 0
operative_deaths: 2
raids_survived: 0
playtime_min: 7
enjoyment: 4
rng_fairness: 3
netrun_length: too short
campaign_length: too short
text_clear: no
op_picks: Gunner, Tallow
weak_picks: none
bugs: 4
top_frustration: Crew dropped to zero after fight losses and the wheel never explained why
top_change: Add a defeat breakdown explaining crew loss
```