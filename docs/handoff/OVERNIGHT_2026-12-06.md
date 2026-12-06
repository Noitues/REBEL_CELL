# Overnight 2026-12-06 (art pass, four-wedge)

## Morning report (read first)
**Open:**
- Wheel: D:/rc_tmp/critic/wv1/wv1_compare.png (A | B | C, forecast on / off), wv1_A.png (full frame), wv1_crops.png (statuses 2x).
- Cards: D:/rc_tmp/critic/lock1/lock1_changes.png (CASCADE / RANGE / PAYLOAD), lock1_cards_1..8.png (all 65, clean), lock1_pictos.png, lock1_hand.png.
- Rules: docs/handoff/art_fw1/CARD_LOCK.md (every approved card rule with its DECISIONS source).

**Done / not done:**
- (1) CASCADE "1" over the middle domino, dominoes on the title; RANGE, PAYLOAD title touches picture: done.
- (2) Card lock: CARD_LOCK.md (art-pass 343e7175) + final sheets (art/fw1 78c5354fe): done.
- (3) Wheel mockups, three directions + forecast off + crops (art/wv1 056bdcf11): done. Agent's pick A (paint-heavy), with C's big sprayed type icon.
- Not done: no Godot port (out of scope).

**Defaults taken (OVERNIGHT default, designer to confirm):**
1. Wheel direction A (paint-heavy), with C's big sprayed type icon. [A + C icon]
2. Two statuses added to the demo turn so helpful marks show (corp DEFEND block 2, our HEAL immune to VIRUS). [keep]
3. No "-n" damage at each reach-line end (it crowded the hub). [no]
4. Unplayable hand cards dimmed. [yes]
5. Corp wedges keep small type labels (ATK / DEF). [keep]

**Recommend next:** take A, then a WV2 pass on its three weak spots: (a) the hub carries ~20 pen reach lines and reads as a
knot: bundle lines per wedge or show only the needle wedges' reach by default; (b) the grease pen (forecast numbers, struck
health) is low contrast on bright paint, so give pen marks a dark halo or knock out a calm patch of paint under them;
(c) the corp wedges are a bit empty next to ours: make the clinical plate carry the type icon as large as ours. Then a
SEND IT playback strip (3-4 frames) of the same turn.

## Plan
Goal: lock the four-wedge card art and show first wedge-wheel mockups (pillar 1: the spinner is the core of combat).
Deliverable at 08:00: D:/rc_tmp/critic/lock1/ (final 65-card sheets + the locked card rules doc) and D:/rc_tmp/critic/wv1/
(wheel mockup sheets); this file's morning report on top.
In scope: (1) CASCADE number over the middle falling domino, dominoes moved down; RANGE / PAYLOAD picture touches title.
(2) Card lock: docs/handoff/art_fw1/CARD_LOCK.md (every approved card rule) + final sheets. (3) Wedge wheel mockups:
clear wedge identity, clear statuses applied, clear target forecast, strong DV8 splat / spray look.
Out of scope: new card designs, rules changes, Godot port, other corps, city work.
Order: (1) -> (2) in the fw1 worktree; (3) in parallel in its own worktree. If one blocks, the other continues.
Stop rules: wheel round ends after its sheets (no open-ended critic loop); any step stalled 2 h -> report the top 3 gaps
with crops; any limit hit -> stop that lane.
Resources: no Godot, no test suite; concept renders only; D: only.
Decisions: take the default, log it as "OVERNIGHT default, designer to confirm" in DECISIONS.

## Heartbeat
- 00:13: LOCK1 (card fixes + lock) and WV1 (wheel mockups, Opus) started in parallel (worktrees fw1, wv1).
- 00:20: LOCK1 done: lock1 sheets in D:/rc_tmp/critic/lock1/, CARD_LOCK.md 343e7175, generators 78c5354fe. WV1 still running.
- 00:31: WV1 done: wv1 sheets in D:/rc_tmp/critic/wv1/, generator art/wv1 056bdcf11. Morning report written.
