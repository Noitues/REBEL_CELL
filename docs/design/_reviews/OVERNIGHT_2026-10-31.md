# Overnight report, 2026-10-31 → 11-01 (game-v2)

Branch `game-v2` only; `main` untouched except mailbox B-084; nothing pushed. Every call below is logged in
`docs/DECISIONS.md`. Coordinator on Opus after the weekly reset; agents on Sonnet (MO1 on Opus, with an OPUS-BECAUSE line).

## Where it stands
- **The motion pass has landed** on game-v2. Fight: card copies fly and slap, there are hit flashes, numbers and kill
  bursts, Nudge/Spin turn the tower, Shove/Pull slide units, the END TURN replay runs about 1.4 s and any press skips it,
  and fights end with VICTORY/DEFEAT plus stars. Screens: route token travel, fight entry under a cover, the loot count
  ticks when the card lands, a loading cover, and event outcome numbers fly into the HUD.
- **Jack-in is about 10 s, down from about 21 s** (art-pass's prewarm, A-114, merged).
- **Click coverage: 0 dead controls** on all 17 screens after fixes (it was 3).
- **Critic round 12 (Sonnet): 35/60**, ceiling about 44. Round 11 scored 33 on Sonnet and round 10 scored 35 on Opus.
- **Playtest PB-V2-004 (5 testers, $3.96): enjoyment 3.0** (PB-V2-002: 3.2). No netrun was completed, but these testers
  played `3517f50c`, before the F1/F2/F3 fixes. Their worst blocker was a regression from tonight's MO2: Continue after
  quitting mid-fight showed a blank page. F2 fixed it.
- **Playtest PB-V2-005 on the final head `50288b46` (3 testers incl. motion, $3.58): enjoyment 3.3.** Still no netrun
  completed (27 operatives lost, two Heat-100 PURGEs, 0.00 Perfects per turn: skill-limited). The END TURN preview (B1)
  is again the top complaint (all 3): F3's "run HP a -> b -> c" path did not make it read. Motion: Strike / Brace /
  Trigger still read as no hit and the END TURN replay as "everything at once". Not re-reported: Continue mid-fight
  (F2's fix, not re-tested), stale title line, JACK IN press, card-key highlight. Findings:
  `docs/playtest/claude/PB-V2-005/_FINDINGS.md`. A B1 investigation (F4) runs on branch `v2-f4`, not merged.

## Merged on game-v2 (in order)
| Merge | What |
|---|---|
| 8ce2fb87 | A1 tools: bridge rename retry (check_all_clicks crashed on Windows) |
| d98dcd78 | art/jackin-prewarm (A-114): sea, land and chunks on workers, netrun scene preloaded |
| 99abaff5 | v2 tester briefs: "this build has no tutorial" |
| ae398bd9 | D1: the 3 dead controls (ICE "-" disabled at its end, bridge sees scrolls, COPIED feedback) |
| 3f4e42d5 | N1: Solace-only names (A-112), Meridian hibernated like Halcyon, guard test; bridge test settle fix |
| 3d799c60 | MO1: fight motion + the "every soak and SET loses" banner |
| f2fcd953 | MO2: screens motion |
| 3517f50c | PB-V2-004a probe findings (1 tester, action mode works end to end) |
| e2d7b05b | Critic round 12 review |
| cebeb3d8 | F1: critic r12 bugs (card stub, waves left, printed SET chip, Mainframe, CLEARED, node type, slices 1-6, +0 HP chip, raid RESPONSE collapse) |
| ed1f5e23 | PB-V2-004 findings |
| b556aa4d | F2: Continue mid-fight (MO2 regression), why a room can't be picked, harness quit, run number, JACKING IN, event keys |
| 50288b46 | F3: tester burst timing (`do_now`), 44 px fight numbers, HP path on END TURN rows, armed lethal button, result words, UNDO/REWIND reasons, banner fit |

## Checks
- Every merge passed its precommit (parse / rules / tests = 0). No full suite was run (designer ruling).
- Two order-dependent failures were fixed at the root. `test_playtest_bridge` now lets its coroutine settle.
  `test_pt_p1_loot_clicks` now clears a stray fight scene.
- Art-pass reported 15 "pre-existing failures" on game-v2. None reproduce: 7 scripts passed in the merge precommits and
  4 passed alone (40 tests). They were load or art's environment; B-084 tells art.
- One test's rule changed on purpose: `test_horizontal_pass23_screens` now expects a full-HP heal to show a grey
  "+0 HP (HP is full)". The fresh critic read the old hidden heal as an option that only costs. Every other zero change
  still shows nothing.

## Not done / not verified
- **B1: F4 done on branch `v2-f4` (95e5a6ae), not merged — your look first.** F4 found no numbers mismatch: the
  preview equals the result. The claims were wording or misreads, plus two real display defects:
  - **Defeat bar:** after a lethal END TURN it read "RUN HP -3 TURN 4". It now clamps at 0 and shows the played turn.
  - **Overkill:** losses read "-13" with 1 HP left. They are now capped at the HP there was.

  **Rows** now read one path: "END TURN after this: HP 19 -> 6 (-13)", then "next turn: HP 6 -> 2". The old
  "HP n (now n) / total / path" triple is gone.

  **Card readouts** add "this play HP a -> b" when a card itself costs HP. That cost was why one tester saw "-1"
  while losing 4.

  **B6 and B10** are not bugs. B6: a second press of the same number key PLAYS the card, so nothing was armed at Esc.
  B10: the no-soak row is in the list but scrolled away.

  **Checks:** precommit passed, 0 dead clicks, no capture.

  **Your call:** testers expect a second number press to toggle the card the way a click does.
- PB-V2-005's next-batch advice: an expert tester told to align for Perfects, a bug-hunt tester for B1 and
  Quit/Continue mid-fight, keep the motion tester, hold the raid tester until testers survive past L3.
- **F3 open items:** END TURN's "outer arc jump" at about 1.4-1.7 s (the next wave slides in while the ring steps; a
  designed entrance or a pop?), and Strike/Nudge readability in a live session was not re-captured.
- F2's B9 (JACK IN press state) and B5 (the harness quit fix) were not checked in a live tester session.
- Housekeeping left for you: the stale worktree `agent-ae6ab55a012d18000` (uncommitted 2026-10-19 edits; removing it was
  denied), the two older undeletable worktrees, and the MO2/F2 agent worktree folders (locked by their processes).
- Machine-rule slips tonight: 3, by the N1, F2 and F3 agents (36 in total). Two of them hung; each agent killed only its
  own PID.

## Questions for you (nothing is blocked on them)
1. **Opening hand.** The critic proposes guaranteeing one damage or Brace card in the opening hand (a gunless T1 hand
   cost it 26/30 HP). Your "no safe first fight" ruling stands, so this was not done. Keep it as is?
2. **Forced Elite / single-path routes** (critic F3; PB-V2-004 D4). Some maps link an Event only to an Elite with the
   Adjuster. Should every layer guarantee two legal next rooms?
3. **Heat spiral (D3), economy (D5), no heal before forced Elite or Adjuster rooms (D2).** Hold until testers survive
   longer, or act now?
4. **N1 wording.** The Hostile Takeover beats now say "a freight carrier" where they said Meridian. Is that OK? Also:
   should the shipped config set `campaign_focus_corp = solace`? Every hibernation gate depends on it, and today the slice
   launches with `--focus-corp`. The drawn "MERIDIAN" sign and the HQ compound in the city are art-pass's.
5. **Still open from before:** the "SET NEXT" wording (F1 now labels the default chip "printed"), hungry routing, a card
   pool of the 10 starting kinds only, and Genome Core / the Solace units.
