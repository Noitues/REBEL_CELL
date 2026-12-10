#!/usr/bin/env node
/* Replays every golden fight through a fresh load of the engine and compares the state after each step.
     node tools/proto_web/export_fourwedge/replay_golden.js [substring of a file name]
   Checks per step: the digest; on an end of turn also preview board = result board = the recorded board, and the event list.
   Also replays golden/offers.json. Exit 0 only when everything matches. */
"use strict";
const fs = require("fs"), path = require("path");
const L = require("./fw_load.js");
const { FW } = L.load();
const GOLD = path.join(__dirname, "golden"), only = process.argv[2] || "";
const eq = (a, b) => JSON.stringify(a) === JSON.stringify(b);
let bad = 0, steps = 0, files = 0; const CFG0 = JSON.parse(JSON.stringify(FW.CFG));
const fail = (f, n, what) => { bad++; if (bad <= 20) console.error(`MISMATCH ${f} step ${n}: ${what}`); };
for (const f of fs.readdirSync(GOLD).sort()) { if (!/^\d\d_/.test(f) || !f.includes(only)) continue; files++;
  const g = JSON.parse(fs.readFileSync(path.join(GOLD, f), "utf8"));
  Object.assign(FW.CFG, CFG0, g.cfg || {});/* a lever fight sets some levers off their defaults */
  const s = FW.newFight(g.enemy, g.seed, g.family, g.deck, { mode: g.mode, perks: g.perks, holster: g.holster, enBonus: g.en_bonus, corpHpBonus: g.corp_hp_bonus, enrageShift: g.enrage_shift, held: g.held, bench: g.bench });
  if (!eq(L.digest(FW, s), g.start)) fail(f, 0, "start");
  g.steps.forEach((st, n) => { steps++;
    if (st.play) { if (s.hand[st.play[0]] !== st.card) fail(f, n + 1, "card in hand is " + s.hand[st.play[0]] + ", recorded " + st.card); if (!FW.play(s, st.play[0], st.play[1])) fail(f, n + 1, "move refused"); }
    else if (st.assist) { if (!FW.assist(s, st.assist[0], st.assist[1])) fail(f, n + 1, "assist refused"); }
    else { const pv = FW.preview(s); const r = FW.endTurn(s);
      if (pv.board !== r.board) fail(f, n + 1, "preview != result"); if (!eq(JSON.parse(r.board), st.board)) fail(f, n + 1, "board");
      if (!eq(r.ev.map(e => [e.k, e.i, e.o || "", e.late ? 1 : 0]), st.events)) fail(f, n + 1, "events"); }
    if (!eq(L.digest(FW, s), st.digest)) fail(f, n + 1, "digest"); });
  if (s.outcome !== g.end.outcome || s.turn !== g.end.turn || !eq(s, g.end.state)) fail(f, "end", "end state"); }
Object.assign(FW.CFG, CFG0);
if (!only) { const o = JSON.parse(fs.readFileSync(path.join(GOLD, "offers.json"), "utf8")).offers;
  for (const x of o) { const run = FW.newRun(x.family, x.seed, ""); const o1 = FW.offer(run); if (!eq(o1, x.after_fight_1) || !eq(FW.rewardPool(run), x.reward_pool)) fail("offers.json", x.family + "/" + x.seed, "offer 1"); FW.take(run, x.taken); if (!eq(FW.offer(run), x.after_fight_2)) fail("offers.json", x.family + "/" + x.seed, "offer 2"); } }
console.log(`${files} fights, ${steps} steps replayed: ${bad ? bad + " MISMATCHES" : "all equal, preview = result"}`);
process.exit(bad ? 1 : 0);
