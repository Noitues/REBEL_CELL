# V51: fight and economy rules parity with the port (VS1 step 0)

Browser prototype task (NOT Godot). Edit `tools/proto_web/campaign_auto.html` in place (build `v50-1` -> `v51-1`).
The Godot port is the truth; read its rule text, never edit it:
`D:/Godot/rebel_cell/.claude/worktrees/port-campaign-b/docs/DECISIONS.md` (grep the headings "PRP2", "CB28", "RW17",
"PTU1"; read ranges only), and for exact behaviour its `scripts/core` resolver (`TakeoverResolver._fire_pointers`,
`_own_acts`) and `content/config/b_pointer_config.tres`. Background: `docs/design/v2/VS1_PARITY.md`,
`tools/proto_web/export/ENGINE_ORDER.md`, `tools/proto_web/balance/README.md` and `BASELINE.md`.

## Items (each behind a lever; old value reproduces v50 exactly)
1. **PRP2** lever `allAct` (1 default; 0 = v50) and `pointedActs` (2): at END TURN every own wedge acts once, a pointed
   wedge acts `pointedActs` times as separate full activations (no number doubled). Follow the port's order of
   activations exactly; state it in ENGINE_ORDER.md. Forecast = real. List every card, implant or talent whose text
   keys on "a pointer fires it" and say what the port does with it; mirror the port, invent nothing.
2. **CB28** lever `drawReshuffle` (1; 0 = v50): a draw reshuffles the discard in every phase.
3. **RW17** no credits for over-cap segments: use the existing lever if there is one (default to off), else add one.
4. **PTU1** no free mainframe move; the stash gives one free UPGRADE instead of "upgrade 2 random": lever, default = port.
Do NOT add content, mechanics or numbers the port does not have. If the port text is unclear, mirror its code and say so.

## Done when
- Before any edit: `node tools/proto_web/export/replay_golden.js` = 0 mismatches (90 files).
- All four levers at their old values: 5 seed campaign fingerprint and the fights fingerprint equal v50.
- New defaults: forecast = real over 200+ fight turns, 0 mismatches; 10 random-move campaigns x 300 moves, 0 throws,
  0 no-legal-move states.
- Parity probe: the port's 63 fixture fights (`tests/fixtures/b_golden_fights/inputs.json` on port-campaign-b) are
  the prototype's goldens; say whether inputs match, and compare the bot's wins with the port's reported 53 of 63
  (legacy 47). Report the numbers; do not tune.
- Export regenerated and goldens re-recorded under the new defaults (list every file that changed and why); replay 0
  mismatches.
- Bench: `node tools/proto_web/balance/bench.js fights` and `campaign` 20 seeds, before (levers old) and after;
  BASELINE.md replaced with header v51-1, raid tables copied and labelled "v50-1 run, unchanged inputs" only if nothing
  that feeds them changed.
- Commits, each on its own: page; `tools/proto_web/export/`; `tools/proto_web/balance/`. Stem: "V51 parity: PRP2 all
  wedges act, CB28 reshuffle, RW17, PTU1 (port rules)".

## Rules
Shell: follow `docs/process/ONBOARDING.md` section 3. No Godot, no solvers. Bench at most `--jobs 4`. Scratch in
`D:/rc_tmp/v51`. Commits with TEMP=TMP=D:/rc_tmp/tmp and QUICK=1. Never push. Do not touch `.claude/HANDOFF.md`.
The page is 1.6 MB: grep and read ranges only.

## Stop when
Done, or 2 h without progress: stop at a committed, consistent point and report what is left.

## Report (under 40 lines)
Rule text per item as built; levers; activation order; cards affected by PRP2; goldens changed; fights and campaign
tables before / after; parity probe numbers; commits; what was not done or not verified.
