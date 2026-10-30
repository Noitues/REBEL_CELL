# Playtest findings — PB-V2-002 · build b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768 · 2026-10-30

> Synthesised from 6 Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- **How the sessions ended:** Every tester stayed at Site T1.
  - saltlamp (expert) lost the campaign: home BREACHED after 9 netruns started and 0 completed.
  - Two testers abandoned. patchwork was soft-locked on raid 1 PLAN. deadreckon was looking for a campaign end that never came.
  - Three ran out of time.
  - Average enjoyment rose from 2.8 to 3.2.
- **Fixed or not seen since PB-V2-001:**
  - Testers got into netruns, played cards and resolved raids. deadreckon completed about 5 netruns and static_fox resolved 5 raids.
  - The blank netrun grid (old B1), loot LOOT/CONTINUE (old B3) and the hub Start-netrun row (old B7) were not reported.
  - The loot toast now names the card.
- **Still recurring:**
  - The route map picker (old B4). It now affects 4 testers and ended wrenchmouth's session.
  - Dropped fight input (old B2).
  - HQ DONE and other dead buttons (old B5).
  - Quit not exiting (old B13).
  - Esc and the gear icon in fights (old B9).
  - Blank reward card faces (old B8).
- **Fights are still not being read.** All six testers recorded 0.00 Perfects per turn, the expert included.
  - Soak, the end-turn preview and SET NEXT are taught nowhere, and the codex has no entry for them.
  - Three testers could not find a TUTORIAL entry, although the tutorial was the most praised item last batch.
  - All deaths are tester skill-limited (§4). No replay ground truth was supplied this batch.
- **Raids:** The forecast is honest, but it is locked at 12/12 DAMAGED, and only the ghost on HOME changes it. patchwork lost about 15 minutes on PLAN not knowing how to proceed.
- **Motion:** The motion tester (first in this series) found card plays, Nudge/Spin and end turn show no readable motion.

| Metric | This batch | Previous (PB-V2-001) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 2 / 2 / 1 / 1 (gridlock: intermediate tier, counted as motion) | 2 / 2 / 0 / 0 |
| Furthest progress | Site T1 for all. saltlamp: campaign lost (home BREACHED, 9 netruns, Heat 77). Up to about 5 netruns completed (deadreckon). Up to 5 raids resolved (static_fox, 2 HOLDS) | Site T1, 0 netruns completed; at most 3 raids survived (saltlamp), home 35/50 |
| Avg enjoyment (1–10) | 3.2 | 2.8 |
| Avg RNG fairness (1 fair – 5 cheated) | 3.4 (n=5) | 3.5 |
| Bugs reported (deduplicated) | 14 (67 raw) | 13 (45 raw) |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P1 | combat | Fight input drops intermittently. Number key + Enter, End Turn clicks, SET clicks and Trigger targeting sometimes do nothing. A Trigger once left the hand without playing. Recurring from PB-V2-001 B2. | saltlamp, deadreckon, wrenchmouth, static_fox, patchwork | **Number keys:** saltlamp, number key + Enter, no change (31.4m, 44.4m). deadreckon, number keys and Enter dead for several steps in one fight. **SET:** deadreckon, SET NEXT +0 ignored mouse and Q (75.0–76.1m). **End Turn:** wrenchmouth, click ignored and Space worked (38.8m). **Trigger:** wrenchmouth, click + Enter did nothing and the card vanished from the hand (34–35m). deadreckon, Enter on the Trigger target was silent but clicking the label worked (83.8–86.0m). static_fox, ring clicks never registered but keys worked (51.4–52.5m). **Freeze:** static_fox, soak list frozen for about 4 min, then cleared itself (62.5–66.4m). **General:** patchwork, clicks and Q/E gave no change in Router fights. | saltlamp §7#2 0323, 0453; deadreckon §4, §7#4 0633, §7#5 0707; wrenchmouth §7#3 0234, §7#4 0207; static_fox §7#13 0353, §7#6 0452; patchwork §4 | Number keys: confirmed intermittent (deadreckon's keys worked outside the dead stretch; static_fox's keys worked). End Turn, ring and SET clicks: unconfirmed-input. Card leaving the hand: single. |
| B2 | P1 | city | The route map room picker is unreliable. Clicking a node often does not select it, and CONFIRM stays grey ("pick a node first"). Number keys leave the selection on, or move it to, the Elite. Recurring from PB-V2-001 B4, where key + Enter was the workaround; that workaround now lands on the Elite. | wrenchmouth, deadreckon, static_fox, saltlamp | **wrenchmouth:** click Clinic Gate L1, CONFIRM stays grey (7.0m, 31m, 45–60m, about 13 min, session ended). Room 1 or numbered rooms often worked. **deadreckon:** node clicks ignored (15.2–16.3m, 49.4m). Clicking the lower-left room worked after about 4 min. Number keys gave an Elite (19.1m). **static_fox:** at 2.0x text the picker looped for about 10 min and landed on an avoided Elite (17.4–29.4m). At Final Rack, key 2 left the selection on the Elite and Enter started it (94.7–96.6m). **saltlamp:** Enter on CONFIRM did nothing; the mouse worked (13.3m, 29.4m). | wrenchmouth §5, §7#1 0306; deadreckon §7#3 0145; static_fox §7#2 0161, §7#4 0706; saltlamp §7#1 0121, 0295 | Confirmed. Clicks registered on other rooms and on CONFIRM, so this is not a posted-input limit. Suspect the node hit area or selection state. |
| B3 | P1 | screens | No TUTORIAL entry anywhere testers looked: title, MORE, Codex, Options, Slots. The PB-V2-001 tutorial was praised, so check whether the entry was removed or moved. gridlock's sheet shows a tutorial or dialog panel appearing, so it may only auto-trigger. | deadreckon, patchwork, static_fox | Title screen at 0.5m (deadreckon), 1.5–3.4m (patchwork) and 5.2–6.0m (static_fox). Only BREACH, OVERTHROW and MORE were present. | deadreckon §5, §7#1 0003; patchwork §7#5 0004; static_fox §7#1 0033; gridlock motion/0006_dialog_or_tutorial_text.png | confirmed |
| B4 | P1 | combat | The end-turn preview does not change when the SET step (or Brace/Pull) is changed. It reads a constant HP -7, later -5, whatever is played. Check first whether SET effects are meant to show in this preview; if they are not, this moves to C1. | patchwork, static_fox, deadreckon | **patchwork:** Router fight, SET NEXT +0/+1/+2 gave an identical preview (7–10m, 29–38m). **static_fox:** Brace/Pull/SET left the next-turn numbers unchanged (14.0–15.0m, 32.5–33.4m). **deadreckon:** "every line said the same HP -7 whatever I played" (2.2m onward). | patchwork §7#3 0043, 0230; static_fox §7#5 0209; deadreckon §2 | confirmed (the behaviour); intent unknown |
| B5 | P2 | screens | Other controls ignored input. Recurring from PB-V2-001 B5, B9 and B13. | deadreckon, static_fox, patchwork | **deadreckon:** post-flatline New campaign ignored about 8 clicks and Enter (38.7–39.1m). JACK IN needed several clicks; Enter worked (67.0m, 77.1m). **static_fox:** CREW ignored click and Enter (37.3–39.8m). ROUTE VIEW ignored clicks (71.0–72.9m, 79.7–80.9m). Hire click gave no response (76.1m). The text-scale slider ignored mouse clicks at the 2.0x end (49.0–49.6m). Right-click tooltips often did nothing (46.7m, 58.0m). The quit confirm ignored mouse and A/Enter for about 8 min, and Save & quit on the map worked (106.8–110.9m). **patchwork:** Esc and gear ignored in Router fights and on raid PLAN (17.2m, 35.9m, 40.9m). | deadreckon §7#2 0346, §7#9 0648; static_fox §7#9 0239, §7#3 0516, §7#18 0552, §7#12 0332, §7#17 0310, §7#15 0859; patchwork §7#2 0113, 0278 | unconfirmed-input |
| B6 | P2 | rules | Run HP and fight result disagree across screens. | static_fox, saltlamp, wrenchmouth | **static_fox:** fight banner vs HUD read 12 vs 10 and 4 vs 2 (89.6m, 92.1m). **saltlamp:** map HUD showed HP 4 instead of 14 on the first frame after the kiosk (13.7m). **wrenchmouth:** one fight showed LOST, then WON with 3 HP (3.7m vs 5.5m). | static_fox §7#7 0679; saltlamp §7#6 0124; wrenchmouth §2, §7#8 0032 | single (each on a different screen) |
| B7 | P2 | combat | The pause menu opens when the player meant to cancel or play a card. | deadreckon, static_fox, patchwork | **deadreckon:** Esc with a card picked opens pause instead of returning the card (23.8m, 68.1m). **static_fox:** the Trigger key opened pause (67.1–68.5m). **patchwork:** pause opened