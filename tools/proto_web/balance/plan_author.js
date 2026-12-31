/* Fight plan author (v45, designer 2026-11-16): regenerates the fixed fight plans of campaign_auto.html from the v44 seeded behavior.
   node tools/proto_web/balance/plan_author.js gen [--part i/n] [--out file.json] [--keys a:1,b:e2] [--seeds 30]
   node tools/proto_web/balance/plan_author.js inject file.json [file2.json ...]     (writes the PLANS data into the page)
   node tools/proto_web/balance/plan_author.js check                                  (the opening rule over every plan in the page)

   How a plan is made (per wheel x strength row; rows 1-6, e1-e6 = elite on that strength row, boss):
   1. Raw v44 behavior: planRule 0, no opening guard, no start table: for each of 30 seeds the wheel layout, the spins (turns 1..60), the
      escalation order, from the real seeded fight (TK.newFight).
   2. Per seed: the smallest start-segment bonus b (0..14) with which the first END TURN with nothing played costs at most openMaxLoss run
      health and does not break the start segment for all 4 classes x 6 start implants x Heat 0 / 100; and the pressure = run health lost by
      a player who plays nothing for 12 turns (health 999, start bonus b), which includes the wipes.
   3. The plan seed: among the seeds whose b is at most (smallest b over all seeds) + 1 (at least the 3 smallest), the one whose pressure is
      nearest the median pressure of all 30 seeds (ties: the lower seed).
   4. Record: setup (that seed's wheel, integrity, start = startHp + b, escalation order), opening = its first openLen turns, loop = the next
      P turns of the same seed (P = the plan step cycle, widened to a multiple of 3 when the wheel has the signature step every 3rd turn, at
      least 3; 4 when the wheel has no steps), enrageTurn = today's escalation start, and the enrage pressure rows from the engine formulas.
   `loopOff` in plan_overrides.json (key -> n) moves the loop window n * P turns further along the same seed (used when the difficulty table
   says a row moved by more than about 15 points). */
"use strict";
const fs = require("fs"), path = require("path");
const HERE = __dirname, PAGE = process.env.HTML || path.resolve(HERE, "..", "campaign_auto.html");
const CLS = ["SAPPER", "HACKER", "GUNNER", "FIXER"];
const STATES = [["none", []], ["SLEEPER", ["SLEEPER"]], ["PLATED", ["PLATED"]], ["EMITTER", ["EMITTER"]], ["THORNCOAT", ["THORNCOAT"]], ["CORTEX", ["CORTEX"]]];
const gcd = (a, b) => b ? gcd(b, a % b) : a, lcm = (a, b) => a * b / gcd(a, b);

function setup() {
  const X = require("./load.js"); const TK = X.TK;
  TK.LV.planRule = 0; X.CL.openGuard = 0; for (const k of Object.keys(TK.OPEN_START)) delete TK.OPEN_START[k];
  const ops = {};
  for (const cls of CLS) { const C = X.newCampaign(1); const other = CLS.find(x => x !== cls); X.doMove0(C, "op:" + cls); X.doMove0(C, "op:" + other); X.doMove0(C, "start"); ops[cls] = { C, op: C.crew.find(x => x.cls === cls) }; }
  return { X, TK, ops };
}
const nodeOf = key => { const [arch, row] = key.split(":"); if (arch === "boss") return { type: "boss", tier: 6, f: 6, arch, pv: "" }; if (row[0] === "e") return { type: "elite", tier: +row.slice(1), f: +row.slice(1), arch, pv: "" }; return { type: "fight", tier: +row, f: +row, arch, pv: "" }; };
const allKeys = TK => { const k = []; for (const a of Object.keys(TK.ARCHS)) { if (a === "boss") continue; for (let r = 1; r <= 6; r++) k.push(a + ":" + r); for (let r = 1; r <= 6; r++) k.push(a + ":e" + r); } k.push("boss:boss"); return k; };

function authorKey(Z, key, o) {
  const { X, TK, ops } = Z; const node = nodeOf(key), NS = o.seeds || 30, openLen = TK.LV.openLen, maxLoss = X.CL.openMaxLoss;
  // the real campaign cfgs of every start state (as the opening check builds them)
  const cases = [];
  for (const cls of CLS) { const { C, op } = ops[cls]; for (const [sn, imps] of STATES) for (const h of [0, 100]) { const save = { imps: C.imps, heat: C.heat }; C.imps = imps; C.heat = h; const cfg = X.streetCfg(C, node, op, X.runMaxHp(op), X.runMaxHp(op)); C.imps = save.imps; C.heat = save.heat; cases.push({ cls, cfg, deck: op.deck }); } }
  const passes = (sd, b) => { for (const c of cases) { const cfg = JSON.parse(JSON.stringify(c.cfg)); cfg.startHp += b; const S = TK.newFight(cfg, sd, c.deck.map(x => ({ ...x }))); const h0 = S.rhp; const ev = TK.endTurn(S); if (h0 - S.rhp > maxLoss || ev.thrown || S.segs[0].owner !== "us") return false; } return true; };
  const pressure = (sd, b) => { const c = cases.find(x => x.cls === "GUNNER" && x.cfg.imp && !Object.keys(x.cfg.imp).length); const cfg = JSON.parse(JSON.stringify(c.cfg)); cfg.startHp += b; cfg.rhp0 = 999; cfg.rhpMax = 999; const S = TK.newFight(cfg, sd, c.deck.map(x => ({ ...x }))); for (let t = 0; t < 12 && !S.outcome; t++)TK.endTurn(S); return 999 - S.rhp; };
  const rows = [];
  for (let sd = 1; sd <= NS; sd++) { let b = 0; while (b <= 14 && !passes(sd, b)) b++; rows.push({ sd, b, p: pressure(sd, Math.min(b, 14)) }); }
  const bmin = Math.min(...rows.map(r => r.b)), ps = rows.map(r => r.p).sort((a, b) => a - b), med = (ps[Math.floor((ps.length - 1) / 2)] + ps[Math.ceil((ps.length - 1) / 2)]) / 2;
  let cand = rows.filter(r => r.b <= bmin + 1); if (cand.length < 3) cand = rows.slice().sort((a, b) => a.b - b.b || a.sd - b.sd).slice(0, 3);
  cand.sort((a, b) => Math.abs(a.p - med) - Math.abs(b.p - med) || a.sd - b.sd);
  const pick = cand[0];
  // the plan from the picked seed
  const R0 = { imps: [], ops: ["SAPPER"], crew: [], first: false };
  const cfgA = TK.fightCfg(R0, node); const hpBonus0 = cfgA.hpBonus;
  const cfgS = JSON.parse(JSON.stringify(cases[0].cfg)); cfgS.startHp += pick.b;
  const S0 = TK.newFight(cfgS, pick.sd, cases[0].deck.map(x => ({ ...x })));
  TK.intentTo(S0, 80);
  const types = S0.segs.slice(1).map(g => g.type);
  const cnt = cfgA.cnt;
  const hp = types.map(t => TK.TYPES[t].hp + hpBonus0 + (cnt && cnt.type === t ? TK.LV.cntKeyHp + (cnt.x || 0) : 0));
  const isBoss = node.type === "boss", gy = node.arch === "gyro";
  const lists = isBoss ? TK.BOSSSEQ.map(l => l.slice()) : [cfgA.seqOn ? TK.seqOf(cfgA) : null];
  const sig = !!cfgA.sig;
  const mk = (list, t, spinT) => [S0.intent[spinT - 1], gy ? S0.intent2[spinT - 1] : 0, list ? list[(t - 1) % list.length] : null, sig && t % 3 === 0 ? 1 : 0];
  const off = (o.over && o.over[key]) || 0;
  const tl = list => { const Ls = list ? list.length : 4; let P = list ? (sig ? lcm(Ls, 3) : Ls) : 4; while (P < 3) P *= 2;
    const opening = [], loop = []; for (let t = 1; t <= openLen; t++)opening.push(mk(list, t, t)); for (let j = 0; j < P; j++) { const t = openLen + 1 + j; loop.push(mk(list, t, t + off * P)); }
    return { openLen, opening, loop } };
  const plan = { setup: { types, hp, hpBonus0, start: TK.LV.startHp + pick.b, escOrder: S0.escOrder.slice() }, enrageTurn: cfgA.escFrom, seed: pick.sd, startBonus: pick.b };
  // enrage pressure rows from the engine's own formulas (the engine still computes them; see the export notes)
  const L = TK.LV, K = L.escCapTurns;
  if (cfgA.escFrom > 0) { const e = { arm: [], hp: [], dmg: [], tail: { from: K + 1, armStep: cfgA.escArm, hpStep: cfgA.escHp, dmgStep: cfgA.escDmg } }; /* v48: past the caps the engine arms min(n * armStep, escalation order length) types (NOT the last row + 1 a turn), integrity +hpStep and the ramp +dmgStep a turn; checked turn by turn in export sequence_check.json */
    for (let k = 0; k < K; k++) { const st = { cfg: cfgA, turn: cfgA.escFrom + k, escDelay: 0 }; const n = TK.escN(st); e.arm.push(Math.min(Math.min(n * cfgA.escArm, cfgA.escArmMax), S0.escOrder.length)); e.hp.push(Math.min(n * cfgA.escHp, cfgA.escHpMax)); e.dmg.push(TK.rampDmg(st, TK.rampN(st))); }
    plan.enrage = e; }
  if (isBoss) plan.phases = lists.map(l => tl(l)); else Object.assign(plan, tl(lists[0]));
  plan.meta = { b: pick.b, pressure: pick.p, median: med, seedsB: rows.map(r => r.b).join(""), loopOff: off };
  return plan;
}

function main() {
  const a = process.argv.slice(2), cmd = a[0];
  const arg = n => { const i = a.indexOf(n); return i >= 0 ? a[i + 1] : null; };
  if (cmd === "gen") {
    const Z = setup(); let keys = arg("--keys") ? arg("--keys").split(",") : allKeys(Z.TK);
    const part = arg("--part"); if (part) { const [i, n] = part.split("/").map(Number); keys = keys.filter((k, j) => j % n === i); }
    let over = {}; const op = path.join(HERE, "plan_overrides.json"); if (fs.existsSync(op)) over = JSON.parse(fs.readFileSync(op, "utf8"));
    const out = {}; const t0 = Date.now();
    for (const k of keys) { out[k] = authorKey(Z, k, { seeds: +(arg("--seeds") || 30), over }); if (process.env.V) console.error(k, out[k].meta.b, out[k].seed, Math.round((Date.now() - t0) / 1000) + "s"); }
    fs.writeFileSync(arg("--out") || "plans.json", JSON.stringify(out)); console.log("authored", keys.length, "plans in", Math.round((Date.now() - t0) / 1000), "s");
  } else if (cmd === "inject") {
    let all = {}; const html0 = fs.readFileSync(PAGE, "utf8"); const m0 = html0.match(/const PLANS=\/\*PLANS\*\/([\s\S]*?)\/\*PLANS_END\*\//); if (m0 && !a.includes("--replace")) all = JSON.parse(m0[1]); /* merge into the plans already in the page unless --replace */ for (const f of a.slice(1).filter(x => !x.startsWith("--"))) Object.assign(all, JSON.parse(fs.readFileSync(f, "utf8")));
    const keys = Object.keys(all).sort(); const sorted = {}; for (const k of keys) { const p = all[k]; const q = { ...p }; delete q.meta; sorted[k] = q; }
    let html = fs.readFileSync(PAGE, "utf8");
    const m = html.match(/const PLANS=\/\*PLANS\*\/[\s\S]*?\/\*PLANS_END\*\/;/); if (!m) throw new Error("no PLANS marker");
    html = html.replace(m[0], () => "const PLANS=/*PLANS*/" + JSON.stringify(sorted) + "/*PLANS_END*/;");
    fs.writeFileSync(PAGE, html); console.log("injected", keys.length, "plans");
  } else if (cmd === "check") {
    const X = require("./load.js"); const oc = X.openingCheck(); console.log("rows", oc.rows.length, "violations", oc.violations.length); for (const v of oc.violations.slice(0, 40)) console.log(JSON.stringify(v));
  } else console.log("usage: plan_author.js gen|inject|check");
}
main();
