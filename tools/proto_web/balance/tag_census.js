#!/usr/bin/env node
/* V58a: power growth tag census (designer K5 / T1, 2026-11-30). Reads only tools/proto_web/export/data/*.json.
     node tools/proto_web/balance/tag_census.js            section 1 (tag table, markdown)
     node tools/proto_web/balance/tag_census.js --all      sections 1, 2 (matrices), 3 (gaps), 4 (sizes), 5 (framings), 6 (bounds data)
   Tags: FIGHT tags (the 12 build tags of cards / uniques / implants), RAID tags (the 10 wheel tags + REDIRECT, the
   role of a weapon), WEAPON TYPE tags (type_tags of weapons), CAMPAIGN tags (the sticker tags of cell_doctrine).
   An element "has" a tag by its own field (card builds, implant build, unique build, talent tag, weapon roles,
   sticker tags). The tag x tag matrix also counts a tag the element's TEXT names (KEYWORDS below): coarse, listed here
   so it can be read and changed. Judgment tables (DOC_MAP, FRAME) are marked and live in this file. */
"use strict";
const fs = require("fs"), path = require("path");
const D = path.join(__dirname, "..", "export", "data");
const J = f => JSON.parse(fs.readFileSync(path.join(D, f + ".json"), "utf8"));
const cards = J("cards"), uniques = J("uniques"), implants = J("implants"), talents = J("talents"), wheel = J("talent_wheel"),
  wcfg = J("talent_wheel_config"), cdoc = J("cell_doctrine"), weapons = J("weapons"), roles = J("roles"), levers = J("levers"), classes = J("classes");
const LV = {}; for (const l of levers.levers) LV[l.id] = l.default;
const ALL = process.argv.includes("--all");
const sortBy = (a, f) => [...a].sort((x, y) => (f(x) < f(y) ? -1 : f(x) > f(y) ? 1 : 0));
const med = a => { if (!a.length) return null; a = [...a].sort((x, y) => x - y); const m = a.length >> 1; return a.length % 2 ? a[m] : (a[m - 1] + a[m]) / 2; };
const r1 = x => (x === null || x === undefined ? "n/a" : Math.round(x * 10) / 10);

/* ---------- elements ---------- */
// fight side
const FIGHT = [...new Set(cards.cards.flatMap(c => c.builds))].sort();
const fcards = cards.cards.filter(c => c.builds.length && c.rarity !== "unique").map(c => ({ kind: "card", id: c.id, name: c.name, tags: c.builds, text: c.text_base, rarity: c.rarity, c }));
const funiq = uniques.uniques.filter(u => FIGHT.includes(u.build)).map(u => ({ kind: "unique", id: u.id, name: u.name, tags: [u.build], text: u.effect_text, rarity: "unique" }));
const fimp = implants.implants.map(i => ({ kind: "implant", id: i.id, name: i.name, tags: [i.build], text: i.text, rarity: i.rarity, i }));
const fightEls = [...fcards, ...funiq, ...fimp];
// raid side
const pool = wcfg.config.pool;
const rtal = [];
for (const t of talents.talents) { const p = pool[t.id]; rtal.push({ kind: "talent", id: t.id, name: t.n, tags: [p.tag], tier: p.tier, text: t.tx, ops: t.ops.base, cls: t.c || "" }); }
for (const t of wheel.talents) { rtal.push({ kind: "talent", id: t.proto_id, name: t.display_name, tags: t.tag ? [t.tag] : [], tier: t.tier || "SEAM", text: t.text, ops: t.ops.base, cls: t.class_id }); }
const BENCH = ["BANK", "LEARN", "MENDER"]; // levers.json: BENCH talents (BANKER, FAST LEARNER, MENDER)
const RAID = [...new Set([...wcfg.config.tags, ...Object.keys(roles.roles)])].sort();
const wpn = weapons.weapons.map(w => ({ kind: "weapon", id: w.id, name: w.name, tags: w.roles.length ? w.roles : ["DAMAGE"], plain: !w.roles.length, types: w.type_tags, text: (w.text || "") + " " + (w.star3_rider && typeof w.star3_rider.tx === "string" ? w.star3_rider.tx : "") + " " + (w.star4_rider ? (w.star4_rider.tx.text || w.star4_rider.tx) : ""), w }));
const WTYPES = [...new Set(weapons.weapons.flatMap(w => w.type_tags))].sort();
// campaign stickers (JUDGMENT: DOC_MAP = which raid tag the sticker's number moves, by the sticker's effect text)
const DOC_MAP = { HARDLINE: "BLOCK", ENTRENCH: "DAMAGE", CELL_DISCIPLINE: "KIT" };
const docs = cdoc.rows.map(d => ({ kind: "doctrine", id: d.proto_id, name: d.display_name, tags: d.tags, raid: DOC_MAP[d.proto_id] || "", text: d.text, effect: d.effect, amount: d.amount, combo: d.combo_of.length > 0 }));
const CAMP = [...new Set(docs.flatMap(d => d.tags))].sort();

/* ---------- keywords for "names the other tag" (coarse, text only) ---------- */
const KW_FIGHT = {
  BLOCK: /\bGUARD|PLATING|SHROUD|THORNS|\bWALL|BARRICADE|blocks?\b/i, DELAY: /charge|TIME BOMB|DELAYED|bomb|fuse/i,
  VIRUS: /virus|CORRODE|EXPOSED/i, POINTER: /pointer/i, DRAW: /\bdraw/i, MARK: /\bMARK|TETHER|TRACED/i,
  SPLASH: /splash|\barea\b|neighbors?/i, ENERGY: /energy/i, DISABLE: /WEAKEN|JAMMED|STUN|BRITTLE|disable|DISARM|no base/i,
  CHAIN: /\bNEXT\b|\bchain/i, FIRE: /\bFIRES?\b|FOCUS/i, POWER: /\bPOWER\b/i };
const KW_RAID = {
  BLOCK: /barricade|\bwall|barrier/i, BOMBARD: /splash|blast|behind the target/i, SNIPE: /4 or more nodes|LONG|2 hp or less/i,
  SHRED: /armor|already hit|hurt/i, SLOW: /\bjam/i, MEND: /\bmend/i, SUPPORT: /device|TINKER|\baura/i,
  ECON: /credit|pays|costs? 1 less|interest/i, KIT: /\btraits?\b|\bXP\b|holds one more|star higher|drafted weapon|one more weapon/i,
  REDIRECT: /\blure|decoy|reroute/i, DAMAGE: /\bshots?\b|action on tick|damage per hit|\+\d damage/i };
function tagsOf(e, KW, own) { const s = new Set(own || e.tags); for (const k of Object.keys(KW)) if (KW[k].test(e.text || "")) s.add(k); return [...s].sort(); }

/* ---------- section 1 ---------- */
function row(label, desc, cells) { return "| " + [label, desc, ...cells].join(" | ") + " |"; }
const FIGHT_DESC = { BLOCK: "GUARD / PLATING / THORNS: absorb corp hits, punish them", DELAY: "charges that go off in N END TURNs", VIRUS: "CORRODE / EXPOSED stacks that tick damage",
  POINTER: "the corp spin: move or use where pointers land", DRAW: "draw payloads, recycle the discard", MARK: "put marks / statuses on corp wedges, then cash them in",
  SPLASH: "damage to neighbors of a wedge", ENERGY: "extra energy, refunds", DISABLE: "WEAKENED / JAMMED / STUN / walls: switch corp actions off",
  CHAIN: "[NEXT] segment chains: hit, take, keep going", FIRE: "FIRES twice, FOCUS, repeat triggers", POWER: "POWER cards that last the fight" };
const RAID_DESC = { BLOCK: "barricades: hp, mend, placement", BOMBARD: "splash / blast / hits behind", DAMAGE: "plain damage, shots, actions per tick", ECON: "credits, shop prices, interest",
  KIT: "weapon slots, stars, XP, traits", MEND: "repair barricades", REDIRECT: "lures / decoys: change where units go", SHRED: "armor ignore, bonus to hurt or jammed units",
  SLOW: "jams: hold units in place", SNIPE: "long reach, execute low-hp units", SUPPORT: "reach, device boosts" };
const WT_DESC = { AUTO: "many cheap shots a tick", BUILD: "barricade and wall weapons", EXPLOSIVE: "splash weapons", HEAVY: "few big hits", SILENT: "no noise, no reveal", TECH: "jams, reach, tricks" };
const CAMP_DESC = { CREW: "bench and crew XP", INFO: "route / reward / first-fight information", WAR: "raid numbers and HQ integrity" };

const censusRows = { fight: [], raid: [], wtype: [], camp: [] };
function fightRow(t) {
  const c = fcards.filter(e => e.tags.includes(t)).length, u = funiq.filter(e => e.tags.includes(t)).length, i = fimp.filter(e => e.tags.includes(t)).length;
  return { t, c, u, i, tot: c + u + i };
}
function raidRow(t) {
  const tl = rtal.filter(e => e.tags.includes(t)); const n = tier => tl.filter(e => e.tier === tier).length;
  const sig = n("SIGNATURE"), maj = n("MAJOR"), min = n("MINOR"), bench = tl.filter(e => BENCH.includes(e.id)).length;
  const dc = docs.filter(d => d.raid === t).length, w = wpn.filter(e => e.tags.includes(t)).length;
  return { t, sig, maj, min, bench, dc, w, tot: sig + maj + min + dc + w };
}
const frow = FIGHT.map(fightRow), rrow = RAID.map(raidRow);
function printSection1() {
  const out = [];
  out.push("### Fight tags (netrun fights)");
  out.push("", "| tag | what it does | cards | uniques | implants | total |", "|---|---|---|---|---|---|");
  for (const r of frow) out.push(row(r.t, FIGHT_DESC[r.t] || "", [r.c, r.u, r.i, r.tot]));
  out.push(row("**all**", "", [frow.reduce((a, r) => a + r.c, 0), frow.reduce((a, r) => a + r.u, 0), frow.reduce((a, r) => a + r.i, 0), frow.reduce((a, r) => a + r.tot, 0)]));
  out.push("", "Fight tags have no talent, doctrine sticker, bench or weapon element (those are raid / campaign objects): the columns are left out. Cards with two tags count under both (DETONATE, SALVO, TIME BOMB); " + fcards.length + " tagged cards, " + (cards.cards.filter(c => c.rarity !== "unique" && !c.builds.length).length) + " cards with no tag (neutral / junk / starter helpers), unique cards are in the uniques column.");
  out.push("", "### Raid tags (a role of a weapon, the tag of a talent)");
  out.push("", "| tag | what it does | talents sig / major / minor | doctrine sticker | bench talent | weapons | total |", "|---|---|---|---|---|---|---|");
  for (const r of rrow) out.push(row(r.t, RAID_DESC[r.t] || "", [`${r.sig} / ${r.maj} / ${r.min}`, r.dc, r.bench, r.w, r.tot]));
  const S = k => rrow.reduce((a, r) => a + r[k], 0);
  out.push(row("**all**", "", [`${S("sig")} / ${S("maj")} / ${S("min")}`, S("dc"), S("bench"), S("w"), S("tot")]));
  const tagless = rtal.filter(e => !e.tags.length).map(e => e.id);
  out.push("", `Total = sig + major + minor + doctrine + weapons (bench talents are already inside the major column, shown again for reference). Weapons with no role (${wpn.filter(e => e.plain).map(e => e.name).join(", ")}) count under DAMAGE. Untagged talent: ${tagless.join(", ")} (the chain seam effect). Doctrine stickers counted by effect text (HARDLINE -> BLOCK, ENTRENCH -> DAMAGE, CELL DISCIPLINE -> KIT); the other four stickers are campaign tags below. Implants and cards carry no raid tag.`);
  out.push("", "### Weapon type tags (type_tags of a weapon; classes pick weapon types)");
  out.push("", "| tag | what it does | weapons | classes that favor it | talents naming it | total |", "|---|---|---|---|---|---|");
  for (const t of WTYPES) {
    const w = wpn.filter(e => e.types.includes(t)).length, cl = classes.classes.filter(c => c.weapon_types.some(id => { const w = weapons.weapons.find(x => x.id === id); return w && w.type_tags.includes(t); })).map(c => c.id);
    const re = new RegExp("\\b" + t + "\\b", "i"); const tn = rtal.filter(e => re.test(e.text)).length;
    out.push(row(t, WT_DESC[t] || "", [w, cl.join(", ") || "-", tn, w + tn]));
  }
  out.push("", "### Campaign tags (sticker tags of cell_doctrine)");
  out.push("", "| tag | what it does | stickers | combo stickers | total |", "|---|---|---|---|---|");
  for (const t of CAMP) { const s = docs.filter(d => d.tags.includes(t)); out.push(row(t, CAMP_DESC[t] || "", [s.map(d => d.name + (d.combo ? " (combo)" : "")).join(", "), s.filter(d => d.combo).length, s.length])); }
  out.push("", `Tag count: ${FIGHT.length} fight + ${RAID.length} raid + ${WTYPES.length} weapon type + ${CAMP.length} campaign = ${FIGHT.length + RAID.length + WTYPES.length + CAMP.length}.`);
  console.log(out.join("\n"));
}
printSection1();
if (!ALL) process.exit(0);

/* ---------- section 2: tag x tag ---------- */
function matrix(els, TAGS, KW, title, nameOf) {
  const cnt = {}, who = {};
  for (const a of TAGS) for (const b of TAGS) if (a < b) { cnt[a + "|" + b] = 0; who[a + "|" + b] = []; }
  for (const e of els) {
    const ts = tagsOf(e, KW).filter(t => TAGS.includes(t));
    for (let i = 0; i < ts.length; i++) for (let j = i + 1; j < ts.length; j++) { const k = ts[i] + "|" + ts[j]; cnt[k]++; who[k].push({ e, n: ts.length }); }
  }
  const out = ["", "### " + title, "", "| | " + TAGS.join(" | ") + " |", "|---|" + TAGS.map(() => "---").join("|") + "|"];
  for (const a of TAGS) out.push("| **" + a + "** | " + TAGS.map(b => a === b ? "-" : (cnt[(a < b ? a + "|" + b : b + "|" + a)] || "0")).join(" | ") + " |");
  const ks = sortBy(Object.keys(cnt).filter(k => cnt[k] > 0), k => [-cnt[k], k].join(","));
  const byCnt = Object.keys(cnt).filter(k => cnt[k] > 0).sort((x, y) => cnt[y] - cnt[x] || (x < y ? -1 : 1));
  out.push("", "Pairs with elements (count, strongest 1-3 named: the elements that name the most tags; ties by id):", "", "| pair | n | strongest |", "|---|---|---|");
  for (const k of byCnt) { const w = who[k].sort((x, y) => y.n - x.n || (x.e.id < y.e.id ? -1 : 1)).slice(0, 3).map(x => nameOf(x.e)); out.push(`| ${k.replace("|", " + ")} | ${cnt[k]} | ${w.join("; ")} |`); }
  const empty = Object.keys(cnt).filter(k => cnt[k] === 0).map(k => k.replace("|", "+"));
  out.push("", `Empty pairs (${empty.length} of ${Object.keys(cnt).length}): ${empty.join(", ") || "none"}`);
  return { text: out.join("\n"), cnt };
}
const nm = e => `${e.name} (${e.kind})`;
console.log("\n## Section 2 data");
const M1 = matrix(fightEls, FIGHT, KW_FIGHT, "Fight tags: cards, uniques, implants (own tag + tags the text names)", nm);
console.log(M1.text);
const raidEls = [...rtal.map(e => ({ ...e, tags: e.tags })), ...wpn, ...docs.filter(d => d.raid).map(d => ({ ...d, tags: [d.raid] }))];
const M2 = matrix(raidEls, RAID, KW_RAID, "Raid tags: talents, weapons, doctrine stickers (own tag + tags the text names)", nm);
console.log(M2.text);
const chain = roles.engine_tables.chain_order;
console.log("\nDesigned cross-tag seams (chain_order; two overlapping non-minor talents whose role groups cover both halves add one W_CHAIN, +1 damage a hit, max " + wcfg.config.chain_max + " per operative): " + chain.join(", "));
const tT = roles.role_tab.T; const seamTalents = {}; for (const id of Object.keys(tT)) seamTalents[tT[id][0]] = (seamTalents[tT[id][0]] || []).concat(id);
console.log("Talents by chain role (role_tab T): " + Object.keys(seamTalents).sort().map(k => k + " " + seamTalents[k].join("/")).join("; "));
console.log("Minors boost only same-tag talents they touch (wheel rule 'synergy'): every minor is a same-tag enhancer, so the wheel itself never links two tags except through the chain seam.");

/* ---------- section 3: gaps (computed lists) ---------- */
console.log("\n## Section 3 data");
const gaps = [];
for (const r of frow) {
  if (r.c < 3) gaps.push({ s: `${r.t} (fight): ${r.c} cards`, k: "few cards" });
  if (r.i < 3) gaps.push({ s: `${r.t} (fight): ${r.i} implants`, k: "few implants" });
  if (r.u < 1) gaps.push({ s: `${r.t} (fight): no unique`, k: "no capstone" });
}
for (const r of rrow) {
  if (r.sig + r.maj + r.min < 3) gaps.push({ s: `${r.t} (raid): ${r.sig + r.maj + r.min} talents (sig ${r.sig} / maj ${r.maj} / min ${r.min})`, k: "few talents" });
  if (r.sig < 1) gaps.push({ s: `${r.t} (raid): no signature`, k: "no capstone" });
  if (r.min < 1) gaps.push({ s: `${r.t} (raid): no minor`, k: "no minor" });
  if (r.maj < 1) gaps.push({ s: `${r.t} (raid): no major`, k: "no major" });
  if (r.w < 3) gaps.push({ s: `${r.t} (raid): ${r.w} weapons`, k: "few weapons" });
  if (r.dc < 1) gaps.push({ s: `${r.t} (raid): no doctrine sticker`, k: "no sticker" });
  if (r.bench < 1) gaps.push({ s: `${r.t} (raid): no bench talent`, k: "no bench" });
}
for (const g of gaps) console.log(`- [${g.k}] ${g.s}`);
// setup vs payoff for fight tags: count card kinds by text role
const SETUP = /put|give|apply|\+\d|raise|add|STARTS?|charge|mark/i;
console.log("\nFight tag shape (cards, rarity common / uncommon / rare; implants rarity):");
for (const t of FIGHT) { const cs = fcards.filter(e => e.tags.includes(t)); const q = x => cs.filter(c => c.rarity === x).length; const ii = fimp.filter(e => e.tags.includes(t)); const p = x => ii.filter(c => c.rarity === x).length; console.log(`  ${t}: cards ${q("common")}/${q("uncommon")}/${q("rare")}${cs.filter(c => c.rarity === "start").length ? " +" + cs.filter(c => c.rarity === "start").length + " start" : ""}; implants ${p("common")}/${p("uncommon")}/${p("rare")}; unique ${funiq.filter(u => u.tags.includes(t)).map(u => u.name).join(",") || "none"}`); }
// payoff / setup by cross-tag text reads
console.log("\nFight tags: cards that READ another tag's state (text names a tag other than their own), by own tag:");
for (const t of FIGHT) { const cs = fcards.filter(e => e.tags.includes(t)); const rd = cs.filter(e => tagsOf(e, KW_FIGHT).some(x => !e.tags.includes(x))); console.log(`  ${t}: ${rd.length} of ${cs.length} read another tag`); }
console.log("\nRaid tags: talents that carry a bonus only when another tag's state holds (text names a different raid tag):");
for (const t of RAID) { const tl = rtal.filter(e => e.tags.includes(t)); const rd = tl.filter(e => tagsOf(e, KW_RAID).some(x => !e.tags.includes(x) && x !== "DAMAGE")); console.log(`  ${t}: ${rd.length} of ${tl.length}: ${rd.map(e => e.name).join(", ")}`); }

/* ---------- section 4: sizes ---------- */
console.log("\n## Section 4 data");
const wsh = weapons.weapons.filter(w => w.shots && w.damage);
const perTick = wsh.map(w => w.shots * w.damage), perHit = wsh.map(w => w.damage);
console.log(`Reference shooting weapon (${wsh.length} weapons with shots and damage): damage per tick min/median/max ${Math.min(...perTick)} / ${med(perTick)} / ${Math.max(...perTick)}; damage per hit ${Math.min(...perHit)} / ${med(perHit)} / ${Math.max(...perHit)}; shots ${med(wsh.map(w => w.shots))} median.`);
const refHit = med(perHit), refShots = med(wsh.map(w => w.shots)), refTick = med(perTick);
const num = n => (n && typeof n === "object" ? (n.lv ? LV[n.lv] : null) : n);
const DMGF = { dmg: 1, far_dmg: 1, near_dmg: 1, vs_hurt_dmg: 1, vs_jam_dmg: 1, skeet_dmg: 1, tank_dmg: 1, splash_add: 1, jam_dmg: 1, head_pay: 0 };
const tsize = [];
for (const e of rtal) {
  if (e.tier === "SEAM") { tsize.push({ e, pct: 100 / refHit, how: "+1 dmg per hit per seam (max 3)" }); continue; }
  let best = null, how = "";
  for (const o of e.ops) {
    if (o.op !== "r_act" && o.op !== "r_aura") continue;
    const n = typeof o.n === "object" && o.n && o.n.count ? null : num(o.n);
    if (DMGF[o.field] && n !== null && (o.mode === "add" || o.mode === undefined)) { const p = 100 * n / refHit; if (best === null || p > best) { best = p; how = `+${n} ${o.field} / ref hit ${refHit}`; } }
    if (o.field === "shots" && n !== null) { const p = 100 * n / refShots; if (best === null || p > best) { best = p; how = `+${n} shot / ref shots ${refShots}`; } }
    if (o.field === "t1extra" && n !== null) { const p = 100 * n / 2; best = best === null || p > best ? p : best; how = "+1 action on tick 1 (about one tick of two)"; }
  }
  tsize.push({ e, pct: best, how: best === null ? "not computable (rule / economy / reach / XP)" : how });
}
for (const s of tsize) console.log(`${s.e.tier}\t${s.e.id}\t${s.e.name}\t${s.pct === null ? "n/a" : r1(s.pct) + "%"}\t${s.how}`);
for (const tier of ["SIGNATURE", "MAJOR", "MINOR"]) { const v = tsize.filter(s => s.e.tier === tier && s.pct !== null).map(s => s.pct); console.log(`${tier}: computable ${v.length} of ${tsize.filter(s => s.e.tier === tier).length}; min / median / max ${r1(Math.min(...v))} / ${r1(med(v))} / ${r1(Math.max(...v))} % of a reference hit`); }
// cards
const atk = fcards.map(e => { const m = /(\d+) damage/.exec(e.text); return m ? { e, d: +m[1] } : null; }).filter(Boolean);
const refCard = 3; // FOLLOWUP, the GUNNER starter attack
console.log(`\nCards with a base "N damage" figure: ${atk.length} of ${fcards.length}: damage min / median / max ${Math.min(...atk.map(x => x.d))} / ${med(atk.map(x => x.d))} / ${Math.max(...atk.map(x => x.d))} = ${r1(100 * Math.min(...atk.map(x => x.d)) / refCard)} / ${r1(100 * med(atk.map(x => x.d)) / refCard)} / ${r1(100 * Math.max(...atk.map(x => x.d)) / refCard)} % of FOLLOWUP (3, a starter attack). Energy cost median ${med(fcards.map(e => e.c.cost).filter(x => typeof x === "number"))} (min ${Math.min(...fcards.map(e => e.c.cost).filter(x => typeof x === "number"))}, max ${Math.max(...fcards.map(e => e.c.cost).filter(x => typeof x === "number"))}).`);
const up = atk.map(x => { const m = /(\d+) damage/.exec(x.e.c.text_up1 || ""); return m ? +m[1] / x.d : null; }).filter(x => x); console.log(`Upgrade '+': damage x${r1(med(up))} median (${up.length} cards).`);
console.log("Cards by rarity: " + ["common", "uncommon", "rare"].map(k => k + " " + fcards.filter(e => e.rarity === k).length).join(", ") + "; price median " + med(fcards.map(e => e.c.price_credits || 0).filter(x => x)));
// implants
const imp = implants.implants;
const opk = {}; for (const i of imp) { const k = i.ops.base.map(o => o.op + (o.st ? ":" + o.st : "")).join("+"); opk[k] = (opk[k] || 0) + 1; }
console.log(`\nImplants: ${imp.length}; price min / median / max ${Math.min(...imp.map(i => i.price_credits))} / ${med(imp.map(i => i.price_credits))} / ${Math.max(...imp.map(i => i.price_credits))}; rarity common/uncommon/rare ${["common", "uncommon", "rare"].map(k => imp.filter(i => i.rarity === k).length).join("/")}; spike ${imp.filter(i => i.spike).length}`);
console.log("Implant op kinds: " + Object.keys(opk).sort().map(k => k + " x" + opk[k]).join("; "));
const iprice = imp.map(i => i.price_credits), cprice = fcards.map(e => e.c.price_credits).filter(x => x), wcost = weapons.weapons.map(w => w.cost);
console.log(`Prices (credits): implant median ${med(iprice)} (max ${Math.max(...iprice)}); card median ${med(cprice)} (max ${Math.max(...cprice)}); weapon cost median ${med(wcost)} (max ${Math.max(...wcost)}, weapon cost units, WCOST ${LV.WCOST}).`);
// uniques
console.log(`Uniques: ${uniques.uniques.length} (one per fight tag plus 2 class), pct1/pct2/pct3 per campaign: ${JSON.stringify(uniques.roll)}`);
// weapons
console.log(`\nWeapons: ${weapons.weapons.length}; rarity ${["common", "uncommon", "rare"].map(k => weapons.weapons.filter(w => w.rarity === k).length).join("/")}; cost min/median/max ${Math.min(...wcost)} / ${med(wcost)} / ${Math.max(...wcost)}; damage per tick (shooters) ${Math.min(...perTick)} / ${med(perTick)} / ${Math.max(...perTick)}; no damage figure (builders / jammers): ${weapons.weapons.filter(w => !(w.shots && w.damage)).map(w => w.name).join(", ")}`);
console.log(`Weapon merge: damage = base x stars (wCalc: r.dmg = d.dmg * st): star 2 +100%, star 3 +200% (+50% over star 2), star 4 +300% (+33% over star 3) plus a rider at star 3 and 4; starMax ${LV.starMax}; STAR talent adds a star.`);
const r3 = weapons.weapons.filter(w => w.star3_rider).length, r4 = weapons.weapons.filter(w => w.star4_rider).length; console.log(`Riders: star 3 on ${r3} of ${weapons.weapons.length}, star 4 on ${r4}.`);
// doctrine + bench
console.log("\nDoctrine stickers: " + docs.map(d => `${d.name}: ${d.effect} ${d.amount}${d.combo ? " (combo)" : ""}`).join("; "));
console.log("Bench talents (levers.json cellRule: BENCH talents): " + rtal.filter(e => BENCH.includes(e.id)).map(e => `${e.name}: ${e.text.slice(0, 90)}`).join(" | "));

/* ---------- section 5: framings (JUDGMENT table, one row per talent) ---------- */
// A: MULT = multiplies the weapon's output (shots, stars, per-count scaling, double); ADD = flat bonus; OTH = changes a rule / economy.
// B: RULE = changes a rule; NUM = a number.
const FRAME = { AP: ["OTH", "RULE"], BANK: ["OTH", "RULE"], COMBO: ["ADD", "NUM"], CQB: ["ADD", "NUM"], CROSS: ["OTH", "RULE"], DMG: ["ADD", "NUM"], EXEC: ["OTH", "RULE"], FORT: ["ADD", "NUM"],
  HAGGLE: ["ADD", "NUM"], HEAD: ["ADD", "NUM"], HOLSTER: ["OTH", "RULE"], LEARN: ["MULT", "NUM"], MENDER: ["ADD", "NUM"], OVERRIDE: ["ADD", "NUM"], OVERSEER: ["OTH", "RULE"],
  PACK: ["OTH", "RULE"], PIERCE: ["OTH", "RULE"], QUICK: ["MULT", "NUM"], RANGEFINDER: ["OTH", "RULE"], REACH: ["ADD", "NUM"], RESON: ["MULT", "NUM"], SCOPE: ["ADD", "NUM"],
  SHOT: ["MULT", "NUM"], SHRAPNEL: ["ADD", "NUM"], SIGNAL: ["ADD", "NUM"], SKEET: ["ADD", "NUM"], STAR: ["MULT", "NUM"], STATIC: ["ADD", "NUM"], SWARMTAC: ["MULT", "NUM"],
  TANK: ["ADD", "NUM"], TRAINER: ["ADD", "NUM"], VETHANDS: ["MULT", "NUM"], W_DEADSHOT: ["ADD", "RULE"], W_FOREMAN: ["ADD", "NUM"], W_GHOST: ["ADD", "NUM"], W_WRECK: ["ADD", "NUM"] };
for (const e of rtal) if (e.tier === "MINOR") FRAME[e.id] = ["ADD", "NUM"];
console.log("\n## Section 5 data");
const fr = { A: { fit: [], change: [] }, B: { fit: [], change: [] } };
console.log("tier\tid\tname\tA\tB");
for (const e of rtal) { if (e.tier === "SEAM") continue; const f = FRAME[e.id]; if (!f) { console.log("MISSING FRAME " + e.id); continue; }
  console.log(`${e.tier}\t${e.id}\t${e.name}\t${f[0]}\t${f[1]}`);
  if (e.tier === "MAJOR") { (f[0] === "MULT" ? fr.A.fit : fr.A.change).push(e.id); (f[1] === "RULE" ? fr.B.fit : fr.B.change).push(e.id); }
  if (e.tier === "MINOR") { (f[0] === "ADD" ? fr.A.fit : fr.A.change).push(e.id); (f[1] === "NUM" ? fr.B.fit : fr.B.change).push(e.id); } }
// B reads minors as "small rule changers": a minor whose effect is a plain number does not fit
const minors = rtal.filter(e => e.tier === "MINOR"), majors = rtal.filter(e => e.tier === "MAJOR");
const aMajFit = majors.filter(e => FRAME[e.id][0] === "MULT").length, aMajChg = majors.length - aMajFit;
const bMajFit = majors.filter(e => FRAME[e.id][1] === "RULE").length, bMajChg = majors.length - bMajFit;
console.log(`Framing A: majors ${majors.length}: fit ${aMajFit}, rewrite ${aMajChg}; minors ${minors.length}: fit ${minors.length} (all flat adds), rewrite 0; total rewrites ${aMajChg}.`);
console.log(`Framing B: majors ${majors.length}: fit ${bMajFit}, rewrite ${bMajChg}; minors ${minors.length}: fit 0 (all are +1 per same-tag talent numbers, none changes a rule), rewrite ${minors.length}; total rewrites ${bMajChg + minors.length}.`);
console.log("A fit majors: " + majors.filter(e => FRAME[e.id][0] === "MULT").map(e => e.id).join(", "));
console.log("B fit majors: " + majors.filter(e => FRAME[e.id][1] === "RULE").map(e => e.id).join(", "));
console.log("Signatures (core talents, outside both framings): " + rtal.filter(e => e.tier === "SIGNATURE").map(e => e.id).join(", "));

/* ---------- section 6: bounds (needs bot runs on file: --cover <cover.json from balance/cover.js>) ---------- */
console.log("\n## Section 6 data");
const ci = process.argv.indexOf("--cover");
if (ci < 0) console.log("no --cover file given: implant / offer counts per campaign not computed");
else {
  const cov = JSON.parse(fs.readFileSync(process.argv[ci + 1], "utf8")), crew = LV.activeMax;
  const st = a => [Math.min(...a), med(a), Math.max(...a)].map(r1).join(" / ");
  console.log(`campaigns on file: ${cov.length} (won ${cov.filter(c => c.won).length}); crew places ${crew} (activeMax)`);
  console.log("implants held at campaign end, min / median / max: " + st(cov.map(c => c.imps.length)));
  console.log("netruns per campaign: " + st(cov.map(c => c.netruns)));
  console.log("implants per netrun: " + st(cov.map(c => c.imps.length / c.netruns)) + "; campaigns above 3 per netrun: " + cov.filter(c => c.imps.length / c.netruns > 3).length + " of " + cov.length);
  console.log("implants per operative lifetime if shared by " + crew + " places (upper bound, implants are held by the campaign): " + st(cov.map(c => c.imps.length / crew)) + "; campaigns above 10: " + cov.filter(c => c.imps.length / crew > 10).length);
  const nr = k => cov.map(c => (c.seen.nr || {})[k] || 0);
  console.log("reward offers seen per campaign (min / median / max): " + ["offer_imp", "offer_impup", "offer_op", "offer_wpn", "offer_upg"].map(k => k + " " + st(nr(k))).join("; "));
  console.log("distinct seen per campaign: cards " + st(cov.map(c => Object.keys(c.seen.cards).length)) + "; talents " + st(cov.map(c => Object.keys(c.seen.tal).length)) + "; weapons " + st(cov.map(c => Object.keys(c.seen.wpn).length)) + "; stickers " + st(cov.map(c => Object.keys(c.seen.doc).length)));
  const tc = {}; for (const c of cov) for (const k of Object.keys(c.seen.tal)) tc[k] = (tc[k] || 0) + 1;
  const allT = rtal.map(e => e.id);
  console.log("talents never held in " + cov.length + " campaigns: " + allT.filter(k => !tc[k]).join(", "));
  console.log("talents held, campaigns of " + cov.length + ": " + Object.keys(tc).sort((a, b) => tc[b] - tc[a] || (a < b ? -1 : 1)).map(k => k + " " + tc[k]).join(", "));
  const wc = {}; for (const c of cov) for (const k of Object.keys(c.seen.wpn)) wc[k] = (wc[k] || 0) + 1;
  console.log("weapons never seen: " + weapons.weapons.map(w => w.id).filter(k => !wc[k]).join(", "));
}
