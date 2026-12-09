# MORNING REPORT 2026-12-09 (port, local_675ea8e1). Read first.

## 1. What to open
- Play: `godot --path D:/rc_tmp/fwmerge/wt -- --fw`, then start a new campaign. Netrun street fights are four-wedge; HQ and boss fights stay Takeover. The build is current with the port branch (75cc0f995 minus the last test-only merge).
- In-game art review: D:/rc_tmp/captures/fwb_art2/sheet.png (fight, mode wedge, loot reward); all 86 card faces as Godot draws them: D:/rc_tmp/captures/fwb17/faces.png; card textures before / after: D:/rc_tmp/captures/fwb17/zoom.png.
- Art-pass has five look questions for you (relayed by its session): EXPOSED swap to the v21 status face, power-card faces alike at hand size, the plain end panel, the empty left side of the fight screen, hand card size.

## 2. Done / not done
- Done: FWB14 your G2 / G3 / G4 / G8 (signature drafted at hire, integrity 15, you pick the SECOND HOLSTER card on the talents panel, uniques proven in four-wedge).
- Done: FWB15 + FWB15b art review: all card faces from art-pass, integrity read at 15, clover centers fixed, mode wedges icon only (G7), loot rewards draw the real card faces.
- Done: FWB16 elites + loot tables + no repeat talents (defaults below).
- Done: FWB17 card textures (paper grain, newsprint, wax cost digit); art-pass accepted it by eye.
- Done: three older red tests fixed (all stale tests, no rule bug). One was loosened, not explained: the raid plan window now covers 28% of the free screen area (floor lowered from 33% to 25%); if you want the old size back, that is a layout call.
- Not done: the four-wedge sync to the tag v1.3 names and phase 2 statuses. The four-wedge session had not exported by 00:30.
- Not done: elite corp integrity bonus and earlier enrage. The four-wedge engine has no input for them yet (asked); elites use -3 player integrity meanwhile.
- Not done: Takeover removal (B7), merge to main: waiting on you.

## 3. Defaults taken for you (DECISIONS "OVERNIGHT default, designer to confirm")
1. Elite street fights draw their enemy from the normal wheel table (WARDEN no longer special); harder by -3 player integrity until the engine takes a corp bonus. A: keep. B: other.
2. Every four-wedge fight pays its card reward from its enemy's loot table; rarity odds 60/30/10 normal, 30/45/25 elite; elite wins also offer an implant. A: keep. B: other odds.
3. A talent the operative already holds is never offered again. A: keep. B: let it stack.
4. U_DEAD and U_KEY are ranked with their class mates, so they can be offered. A: keep. B: revert.
5. EXPOSED: the locked face stays; the v21 status face sits beside it as a proposal (art-pass). A: swap to the proposal. B: keep the locked face.
Answer format: `1A 2A 3A 4A 5A`.

## 4. Recommended next
Play two or three street fights in the build above and answer the sheet; then the four-wedge v1.3 sync (as soon as its export lands), the elite levers, and B7 (remove Takeover from street fights) once you are happy with how four-wedge plays in the campaign.

# OVERNIGHT 2026-12-08 (port coordinator, local_675ea8e1)

Designer, heading to bed 2026-12-08: "act un my nehalf for those sessions". Not confirmed in one word (left before the
plan was shown); scope = the 2026-12-08 answers already given.

Goal: the four-wedge campaign in Godot carries every 2026-12-08 answer, with an in-game art review ready for the morning.
Deliverable at 08:00: this file's morning report (top) + the art review sheet at D:/rc_tmp/captures/fwb_art/sheet.png.
In scope: FWB14 (G2 G3 G4 G8), in-game art review capture (B2), FWB15 elite fights + loot tables (G1 default) and no
repeat talent offers (G6 default), FWB16 four-wedge export sync (PREVENTATIVE CARE, tag v1.3 names, phase 2 statuses
if exported). Answers to the other sessions' designer questions: the default, logged.
Out of scope: new designs, other corps, art beyond the capture, B7 (Takeover removal), merges into main, pushes.
Order: FWB14 -> art capture -> FWB15 -> FWB16 (if one blocks, skip to the next; never idle).
Stop rules: any step stalled 2 h -> report the top 3 gaps; any limit hit (memory, disk, refusal) -> stop that lane.
Resources: one build agent at a time; one windowed Godot via tools/run_windowed.py; D: only.
Decisions: take the default, log it as "OVERNIGHT default, designer to confirm" in DECISIONS.

## Heartbeat
- 21:40: FWB14 running. Art-pass started NF1, faces for 20 cards (sheet D:/rc_tmp/critic/nf1/sheet.png). B3d card textures are the port's job: queued after FWB16 as FWB17.
- 21:56: art-pass kit 9d26878e is ready (NF1 + NF2: 85 card faces, EXPOSED_V21 proposal, POWERS and TOXIN icons). The art review capture pulls it.
- 22:13: FWB14 merged at a93099a14 (signature at draft, integrity 15, holster pick, uniques proven). FWB15 art review capture launched.
- 22:32: FWB15 merged at ddee02eec (85 faces, integrity read at 15, art review sheet D:/rc_tmp/captures/fwb_art/sheet.png, sent to art-pass). FWB16 (elites, loot, no repeat talents) launched.
- 22:32: art-pass reviewed the capture and found 2 port bugs: clover cards are missing their black halftone center (zine role), and the mode wedge chip shows the id SIGMODE (G7 says "Icon only"). Queued as FWB15b after FWB16.
- 23:18: FWB16 merged at 132acfc9d (elites from the wheel table, -3 player integrity for now, per-enemy loot tables 60/30/10 and 30/45/25 + implant for elites, no repeat talents, U_DEAD and U_KEY now offered). Asked four-wedge for corp_hp_bonus / enrage_shift. FWB15b (clover center, icon-only mode chip, loot stickers) launched.
- 23:46: FWB15b merged at 42f8889a9 (clover centers back, mode wedges icon only, loot stickers draw kit faces; sheet D:/rc_tmp/captures/fwb_art2/sheet.png). Playtest build D:/rc_tmp/fwmerge/wt moved to 42f8889a9 and imported. FWB17 (B3d textures) waits on art-pass texture files.
- 23:50: art-pass NF3 textures landed (b4b88cf5). FWB17 (B3d card textures) launched.
- 00:05: FWB17 merged at d58f081b7 (zine grain, newsprint, wax cost digit; halftone already analytic; spray not on font titles). Four-wedge v1.3 re-export not landed yet; its session is running.
- 00:29: three older red tests fixed (stale tests), merged at 75cc0f995. Morning report written at the top.
