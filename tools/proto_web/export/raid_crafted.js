#!/usr/bin/env node
/* Slice S6b (Campaign B port): crafted raid states for the act fields and raid rules no golden raid exercises, read from the page WITHOUT
   changing it (the loaded copy only; hook_proof.js unaffected).
     node tools/proto_web/export/raid_crafted.js [out dir, default tests/fixtures/b_raid]
   Writes crafted.json: per case (one act field or rule each)
   - name, field (the act field or rule it is for), seed, opt: the option record handed to AM.newState; raw: the state it returned;
   - start: the state after the page's raid bot placed the crew (AMR_BOT.setup; the port injects it, as for the goldens);
   - rounds: per round, the page's acts of every fielded operative before the round (AM.opCalc lists) and the whole state after
     AM.resolveRound;
   - costs: the page's shop prices (costOf / devCostS) of the start state, for the shop discount rule.
   The Godot test (tests/unit/test_raid_crafted.gd) builds the state with RaidSetup.new_state (== raw), injects start, resolves the rounds
   and compares the acts and the states. */
"use strict";
const fs = require("fs"), path = require("path");
const HERE = __dirname;
const OUT = process.argv[2] || path.join(HERE, "..", "..", "..", "tests", "fixtures", "b_raid");
let src = fs.readFileSync(path.join(HERE, "replay_golden.js"), "utf8").replace(/^#!.*\n/, "").replace(/const GOLD=[\s\S]*$/, "module.exports={loadPage};");
const M = { exports: {} };
new Function("require", "module", "__dirname", "process", src)(require, M, HERE, process);
function plain(v) {
  if (v === null || v === undefined) return null;
  if (typeof v === "function") return undefined;
  if (Array.isArray(v)) return v.map(x => { const y = plain(x); return y === undefined ? null : y });
  if (typeof v === "object") { const r = {}; for (const k of Object.keys(v).sort()) { if (k === "gk") continue; const y = plain(v[k]); if (y !== undefined) r[k] = y } return r }
  if (typeof v === "number" && !Number.isFinite(v)) return null;
  return v;
}
const op = (cls, cs, starters, sst, tal, traits, smod) => ({ cls, cs, lv: 3, xp: 19, traits: traits || [], tal: tal || [], starters, sst, smod: smod || starters.map(() => null),
  keep: [], home: null, xslot: 0, offers: [], vet: false, deck: [] });
/* one case per field / rule: a crew that carries it, on a library layout, a doctrine whose units it meets */
const CASES = [
  { name: "tank_dmg_talent", field: "tank_dmg", doctrine: "ARMORED", crew: [op("GUNNER", "Ace", ["RAIL"], [2], ["TANK"]), op("SAPPER", "Bo", ["SMG"], [2], ["DMG"])] },
  { name: "tank_dmg_mod", field: "tank_dmg", doctrine: "ARMORED", crew: [op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"], [], ["ANTIARM"]), op("HACKER", "Cy", ["LANCE"], [2], ["DMG"])] },
  { name: "head_pay", field: "head_pay", doctrine: "STANDARD", crew: [op("GUNNER", "Ace", ["RAIL"], [3], ["HEAD"]), op("SAPPER", "Bo", ["SMG"], [2], ["DMG"])] },
  { name: "reson", field: "reson", doctrine: "STANDARD", crew: [op("HACKER", "Cy", ["LANCE"], [3], ["RESON"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
  { name: "cross_splash", field: "cross_splash", doctrine: "STANDARD", crew: [op("GUNNER", "Ace", ["CROSS"], [4], ["DMG"]), op("SAPPER", "Bo", ["SMG"], [2], ["DMG"])] },
  { name: "unpin", field: "unpin", doctrine: "STANDARD", crew: [op("HACKER", "Cy", ["DRONES"], [4], ["DMG"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
  { name: "chain_any", field: "chain_any", doctrine: "STANDARD", crew: [op("SAPPER", "Bo", ["SMG"], [4], ["DMG"]), op("GUNNER", "Ace", ["RAIL"], [3], ["DMG"]), op("HACKER", "Cy", ["LANCE"], [2], ["DMG"])] },
  { name: "crowd", field: "crowd", doctrine: "STANDARD", crew: [op("FIXER", "Wren", ["WIRE"], [4], ["DMG"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
  { name: "jam_dmg_weapon", field: "jam_dmg", doctrine: "STANDARD", crew: [op("HACKER", "Cy", ["JAMMER"], [4], ["DMG"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
  { name: "jam_dmg_talent", field: "jam_dmg", doctrine: "STANDARD", crew: [op("HACKER", "Cy", ["JAMMER"], [2], ["STATIC"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
  { name: "pierce_line", field: "pierce_line", doctrine: "STANDARD", crew: [op("GUNNER", "Ace", ["MARKS"], [4], ["DMG"]), op("SAPPER", "Bo", ["SMG"], [2], ["DMG"])] },
  { name: "reflect", field: "reflect", doctrine: "STANDARD", crew: [op("FIXER", "Wren", ["BARRIER"], [4], ["DMG"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
  { name: "splash_radius_gl", field: "splash_radius", doctrine: "STANDARD", crew: [op("SAPPER", "Bo", ["GL"], [4], ["DMG"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
  { name: "splash_radius_mortar", field: "splash_radius", doctrine: "STANDARD", crew: [op("SAPPER", "Bo", ["MORTAR"], [4], ["DMG"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
  { name: "xp_mul", field: "r_xp_mul", doctrine: "STANDARD", crew: [op("GUNNER", "Ace", ["RAIL"], [3], ["LEARN"]), op("SAPPER", "Bo", ["SMG"], [2], ["DMG"])] },
  { name: "xp_team", field: "r_xp_team", doctrine: "STANDARD", crew: [op("GUNNER", "Ace", ["RAIL"], [3], ["TRAINER"]), op("SAPPER", "Bo", ["SMG"], [2], ["DMG"])] },
  { name: "shop_discount", field: "r_shop_discount", doctrine: "STANDARD", crew: [op("FIXER", "Wren", ["BARRIER"], [2], ["HAGGLE"]), op("GUNNER", "Ace", ["RAIL"], [2], ["DMG"])] },
];
const ROUNDS = 3;
const out = [];
for (let ci = 0; ci < CASES.length; ci++) {
  const K = CASES[ci]; const c = M.exports.loadPage(), AM = c.AM;
  const seed = 1000 + 7 * ci;
  const opt = { fight: "medium", doctrine: K.doctrine, why: "crafted " + K.name, assets: {}, kit: {}, lv: { ROUNDS: 4 }, roster: K.crew, emptyRoster: false, slots: [], raidNo: 2,
    lanes: 3, turretSites: [], gspec: { layout: "cross4", names: [], np: 3, seed, sites: [] } };
  const s = AM.newState(seed, JSON.parse(JSON.stringify(opt)));
  const raw = plain(s);
  AM.BOT.setup(s);
  const start = plain(s);
  const costs = { weapons: Object.fromEntries(AM.WK.map(k => [k, AM.costOf(s, k)])), devices: Object.fromEntries(AM.DEVK.map(k => [k, AM.devCostS(s, k)])), haggle: AM.haggle(s) };
  const rounds = [];
  for (let r = 0; r < ROUNDS && !s.result && s.phase === "plan"; r++) {
    const F = AM.fielded(s), T = AM.teamOf(s, F);
    const acts = F.map(o => ({ id: o.id, list: plain(AM.opCalc(s, o, F, T).list) }));
    const ev = AM.resolveRound(s); if (!ev) break;
    rounds.push({ acts, after: plain(s) });
  }
  out.push({ name: K.name, field: K.field, seed, opt: plain(opt), raw, start, costs, rounds });
}
fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "crafted.json"), JSON.stringify({ about: "crafted raid states of slice S6b, written by tools/proto_web/export/raid_crafted.js from the page; do not edit", cases: out }) + "\n");
console.log("wrote", out.length, "crafted cases");
