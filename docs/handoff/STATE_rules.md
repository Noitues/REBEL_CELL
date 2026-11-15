# STATE_rules: S0b export gaps (branch port-b/s0b, base port-campaign-b 9d1d0a6e)

Status: HANDOFF at about 60% context. Brief: D:/rc_tmp/port_b/briefs/S0b_export_gaps.md. Committed: item 1 (d39df439). Everything else is in the WIP commit that carries this file; the golden data has NOT been regenerated and replay_golden.js has NOT been re-run since the digest changes.

## Done
- Item 1 (committed d39df439): page hook `AM.__export` (TURRET_SITES, SYS, DOCTRINE_PUN/SYN, RB19, genLayout, genPaths, doctrineWave, wCalc); export reads it via `hook()`; `genLayout` lived inside the AM closure (it was "not found" because srcOf choked on an apostrophe in a comment; now taken from the function). layouts.json got `generator.samples`. replay = 0 mismatches (83 files, 3227 steps, log D:/rc_tmp/port_b/s0b_replay.log).
- Item 6 ENGINE_ORDER.md: header v36-1, new section E1-E8 (hit/hit0, proto/fire, plan steps + v35/v36 variants + junk steps, uniqueRoll, shopWhy/wsWhy, enterNode, rollShop family, merge, genPaths) and the remaining untraced list (mfMove detail, recruit flow, card fns).
- Written but UNTESTED (node --check passes only):
  - page: `__XP={rng,cov}` export-only switch (rnd of TK and AM call `__XP.rng(s)`; giveSt calls `__XP.cov("st",id)`). No behavior change expected: re-run replay_golden to prove it.
  - export_proto.js: new digest (fight digest keeps the last fight in `last_fight` on later screens; `raid` digest has `chains_ready` and `last_round.chains`; screen `after` digest = aftermath + campaign + recruit pool; other screens = campaign digest), same text in replay_golden.js (keep identical). Coverage: `newCov/noteFight/notePlay/finishCov`, tags bossvar:, junk:, applied statuses; `fightUniverse()` (game-wide universe); scripted fights (`golden_sources/scripted_fights.json`, grammar in the comment above `scriptedFight`; file does not exist yet); raid driver continues through the aftermath (relic:first, continue, recruit first or skip) and tags after:*; golden headers carry `rng.streams` and `rng.seeds`; levers: `config` field + 15 filled descriptions + status `levers`; campaign recording (`--record-campaigns 3,2,4` -> golden_sources/campaigns.json) and campaign goldens under golden/campaigns (checkpoints at node end / street end / raid end / campaign end and after each `bot:raid_setup`); replay_golden handles kind "campaign".
  - rng_audit.js (stream + call site per draw, forecast copies excluded) is not wired into `exportRng` yet (call `audit(loadPage, campaigns, campMove)`, write `draw_order` + an `audit` verdict into rng.json, fix streams if UNRESOLVED shows). Also strip `if(__XP.rng)__XP.rng(s);` from the rnd source text exported in rng.json `algorithm.source`.

## Key finding for the campaign goldens
The bot changes the raid directly (AMR_BOT placement / draft / slot kinds are not moves). A plain move list cannot replay a bot campaign. Solution built: pseudo-moves `bot:brief_slots` (runs page `botSlots(C)` before `deploy:`) and `bot:raid_setup` (runs AM.BOT talents / auction / draft / devDraft / talents / setup / late before every `round`); the checkpoint after each `bot:raid_setup` carries the raid digest (placement, holds, devices), so the port can inject that state instead of porting the bot. State this in golden/README.md.
Recorded so far (second recording, with pseudo-moves): seed 3 LOST (hq, 1716 moves), seed 2 WON (3138 moves), seed 4 (won earlier, about 7k moves) was still recording (PID 9132) when handing off; check `golden_sources/campaigns.json` has seeds 2, 3, 4 (re-run `--record-campaigns 4` otherwise, about 2 min). The earlier recording without pseudo-moves was discarded.

## Next steps (in order)
1. `node --check` both scripts; run `node tools/proto_web/export/replay_golden.js` on the OLD goldens is expected to FAIL now (digest format changed): regenerate first.
2. Run `export_proto.js --select` (background, log under D:/rc_tmp/port_b, it takes 30+ min under load; a first attempt was killed) to see `fights_uncovered`; then write `golden_sources/scripted_fights.json` ({fights:[{id,spec,script,purpose}],unreachable:{tag:reason}}); specs: `{kind:"fight",deck:["TAG","TAG+"],arch,build,seed,tier,unique,implants,bossVar}`; re-run --select, then the plain export twice (identical bytes), then replay_golden (log D:/rc_tmp/port_b/s0b_replay.log, must be 0 mismatches including campaigns).
3. Wire the RNG audit (above), add `draw_order`.
4. README.md (build v36-1, counts from export_info.json, page hooks present: AM.__export, __XP, config rule, new files) and golden/README.md (new digest fields, aftermath, campaigns + pseudo-moves, coverage section from index.json).
5. `TEMP=TMP=D:/rc_tmp/tmp bash tools/precommit.sh --base game-v2 > D:/rc_tmp/port_b/s0b_precommit.log`, read it, commit with `QUICK=1 git commit`, tag `port_b_s0b`.
6. Switch back: `git checkout claude/port-campaign-b-358860`.

## Notes
- Heredocs through the Bash tool mangle backslashes (`\\n` becomes a newline); write patch scripts with the Write tool.
- Scratch scripts: D:/rc_tmp/port_b (lib.js, x*.js, edit*.js).
