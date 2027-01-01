#!/usr/bin/env node
/* TS-B fixture: chargeState 1 (CHARGED state, hooks charge.set / charge.detonate) gives the same record and the same detonation value as the v59-2 inline reads,
   for every kind of charge the cards set, every class / implant combination of the two hooks. Exit 0 = no difference. (The golden fights with TIME BOMB, DEADLINE, the U_DOUBLE unique cover the rest.) */
"use strict";
const fs = require("fs"), vm = require("vm"), path = require("path");
const html = fs.readFileSync(process.env.HTML || path.join(__dirname, "..", "campaign_auto.html"), "utf8");
const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
vm.runInContext(html.slice(html.indexOf("<script>") + 8, html.lastIndexOf("</script>")), ctx);
const ev = e => vm.runInContext(e, ctx);
const TK = ev("TK"); let n = 0, bad = 0;
const ck = (c, m) => { n++; if (!c) { bad++; console.log("FAIL " + m); } };
ck(ev("CL.chargeState") === 1 && ev("CL.tagHooks") === 1, "defaults chargeState 1, tagHooks 1");
const specs = [{ i: 3, turns: 2, cut: true, value: 8, sp: 2, k: "bomb" }, { i: 4, turns: 2, cut: true, value: 5, k: "lock" }, { i: 5, turns: 2, cut: true, value: 3, sp: 0, k: "bomb" },
  { i: 6, turns: 1, cut: false, value: 8, sp: 0, k: "bomb" }, { i: 7, turns: 3, cut: false, value: 8, sp: 2, k: "bomb" }];
for (const syn of [0, 1, 2]) for (const fw of [0, 1]) for (const dem of [0, 1]) for (const sp of specs) {
  const mk = () => ({ cfg: { synDelay: syn, imp: { FUSEWIRE: fw, DEMOLITIONS: dem } }, charges: [] });
  const rec = on => { ev("CL.chargeState=" + on); const s = mk(); TK.chargeSet(s, sp); const c = s.charges[0]; const db = on ? 0 : (dem ? ev("TK.LV.delayImpBonus") : 0); return { c: JSON.stringify(c), v: TK.chargeValue(s, c) + db + (on ? 0 : 0) }; };
  const a = rec(0), b = rec(1);
  ck(a.c === b.c, "record " + JSON.stringify([syn, fw, dem, sp]) + " " + a.c + " vs " + b.c); ck(a.v === b.v, "value " + JSON.stringify([syn, fw, dem, sp]) + " " + a.v + " vs " + b.v);
}
ev("CL.chargeState=1");
console.log(n + " checks, " + bad + " failing"); process.exit(bad ? 1 : 0);
