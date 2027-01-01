#!/usr/bin/env node
/* TS-B: proves every SAME row of docs/design/v2/TAG_READS.md and lists the DIFF rows with the objects that would enter or leave.
     node tools/proto_web/export/tag_reads_check.js        exit 0 = every SAME row selects exactly the same objects by tag as by name
   Loads the page in a vm. A SAME row is checked by evaluating the name read (CL.tagHooks 0) and the tag read (1) over EVERY object the row can see. */
"use strict";
const fs = require("fs"), vm = require("vm"), path = require("path");
const HTML = process.env.HTML || path.join(__dirname, "..", "campaign_auto.html");
const html = fs.readFileSync(HTML, "utf8");
const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
vm.runInContext(html.slice(html.indexOf("<script>") + 8, html.lastIndexOf("</script>")), ctx);
const ev = e => vm.runInContext(e, ctx);
const hooks = v => ev("CL.tagHooks=" + v);
const t2 = v => ev("CL.tagReads2=" + v); /* FX1 (page v67-1): lever tagReads2 1 moves three name reads to the tag (SAME2 rows) */
const AM = ev("AM"), TK = ev("TK"), TD = ev("TAGDATA");
let bad = 0; const rows = [];
const row = (id, kind, what, detail, side) => { rows.push({ id, kind, what, detail, side }); if ((kind === "SAME" || kind === "SAME2") && detail.length) { bad++; } };
const subsets = a => { const o = []; for (let m = 0; m < (1 << a.length); m++) o.push(a.filter((_, i) => m >> i & 1)); return o; };

/* W1 weapon type tags: every weapon x every tag the page knows */
{ const diff = []; const all = new Set(); for (const k of Object.keys(AM.WPN)) for (const t of AM.WPN[k].tags) all.add(t);
  for (const k of Object.keys(AM.WPN)) for (const t of all) { hooks(0); const a = ev("wHas(AM.WPN." + k + ".tags," + JSON.stringify(t) + ")"); hooks(1); const b = ev("wHas(AM.WPN." + k + ".tags," + JSON.stringify(t) + ")"); if (a !== b) diff.push(k + ":" + t); }
  row("W1", "SAME", "weapon type tags (AUTO HEAVY BUILD TECH EXPLOSIVE SILENT) -> fire_pattern / damage_tags, " + Object.keys(AM.WPN).length + " weapons x " + all.size + " tags", diff); }
/* R1 item roles -> family: every item row of the role tables, plus every subset of roles */
{ const diff = []; const roles = Object.keys(TD.raid_role_family); const pairs = [["MARK", "SNIPE"], ["VIRUS", "SHRED"], ["ENERGY", "ECON"]];
  for (const rl of subsets(roles.filter(r => r !== "KIT" && r !== "TRAP" && r !== "RATE"))) for (const [f, o] of pairs) { hooks(0); const a = ev("rolesFam(" + JSON.stringify(rl) + ",'" + f + "','" + o + "')"); hooks(1); const b = ev("rolesFam(" + JSON.stringify(rl) + ",'" + f + "','" + o + "')"); if (a !== b) diff.push(o + ":" + rl.join("+")); }
  row("R1", "SAME", "item role SNIPE / SHRED / ECON -> family MARK / VIRUS / ENERGY (every subset of the 10 roles)", diff); }
/* R1b econ line of an operative (traits SCAVENGER INVESTOR, talents HEAD BANK HAGGLE PACK vs the roles of the traits and talents) */
{ const diff = []; const T = AM.ROLE_TAB;
  const nameSet = { R: ["SCAVENGER", "INVESTOR"], T: ["HEAD", "BANK", "HAGGLE", "PACK"] };
  for (const kind of ["R", "T"]) for (const k of new Set([...Object.keys(T[kind]), ...nameSet[kind]])) { const byName = nameSet[kind].includes(k); const byTag = ((T[kind][k]) || []).some(r => TD.raid_role_family[r] === "ENERGY"); if (byName !== byTag) diff.push(kind + ":" + k); }
  row("R1b", "SAME", "operative econ: trait / talent names -> the ENERGY family of their roles (" + Object.keys(T.R).length + " traits, " + Object.keys(T.T).length + " talents)", diff); }
/* R2 chain groups: every group of every chain, every subset of the crew's roles */
{ const roles = ["SLOW", "BLOCK", "MEND", "BOMBARD", "SNIPE", "SHRED", "REDIRECT", "SUPPORT", "ECON", "DAMAGE"];
  for (const c of AM.CHAINS) c.need.forEach((gr, gi) => { t2(0); const exact = AM.grpFamExact(gr); t2(1); const exact1 = AM.grpFamExact(gr); const enter = [], leave = [];
    for (const rl of subsets(roles)) { const have = {}; for (const r of rl) have[r] = 1; const rf = TD.raid_role_family; const hf = new Set(Object.keys(have).map(r => rf[r]).filter(Boolean)); const b = gr.filter(r => rf[r]).some(r => hf.has(rf[r])); const a = gr.some(r => have[r]); if (a !== b) (b ? enter : leave).push(rl.join("+")); }
    const items = [];
    if (enter.length) { const gf = new Set(gr.map(r => TD.raid_role_family[r])); const extra = roles.filter(r => !gr.includes(r) && gf.has(TD.raid_role_family[r]));
      for (const kind of Object.keys(AM.ROLE_TAB)) for (const k of Object.keys(AM.ROLE_TAB[kind])) if (AM.ROLE_TAB[kind][k].some(r => extra.includes(r))) items.push(kind + ":" + k); }
    const id = "C:" + c.id + "#" + (gi + 1);
    if (exact) row(id, "SAME", "chain group " + JSON.stringify(gr) + " -> family (exact), 1024 role sets", [...enter, ...leave]);
    else if (exact1) { /* FX1: BLOCK and MEND are one REFLECT group. The engine at tagReads2 1 (AM.grpHas) must equal the family read; what enters / leaves against the name read is the ruled side effect */ hooks(1); const eng = []; for (const rl of subsets(roles)) { const have = {}; for (const r of rl) have[r] = 1; const rf = TD.raid_role_family; const hf = new Set(Object.keys(have).map(r => rf[r]).filter(Boolean)); const b = gr.filter(r => rf[r]).some(r => hf.has(rf[r])); if (AM.grpHas(have, gr) !== b) eng.push(rl.join("+")); } t2(0); for (const rl of subsets(roles)) { const have = {}; for (const r of rl) have[r] = 1; if (AM.grpHas(have, gr) !== gr.some(r => have[r])) eng.push("lever0:" + rl.join("+")); } t2(1);
      row(id, "SAME2", "chain group " + JSON.stringify(gr) + " -> family REFLECT (BLOCK and MEND one group), 1024 role sets, engine at tagReads2 1 = the family read, at 0 = the name read", eng, { enter: enter.length, leave: leave.length, items }); }
    else rows.push({ id, kind: "DIFF", what: "chain group " + JSON.stringify(gr) + " stays on role names (" + (gr.includes("DAMAGE") ? "DAMAGE has no family" : "REFLECT holds BLOCK and MEND") + "); a tag read would let " + (items.join(" ") || "no item") + " enter (" + enter.length + " role sets of 1024 gain it, " + leave.length + " lose it)", detail: items }); }); }
/* U1 tank talent: enemy armor > 0 vs units H, R */
{ const diff = []; for (const k of Object.keys(AM.UNITS).filter(k => !AM.UNITS[k].new_1201)) { const a = k === "H" || k === "R"; const b = (AM.UNITS[k].armor || 0) > 0; if (a !== b) diff.push(k); } row("U1", "SAME", "tank talent: units H and R -> enemy armor > 0 (" + Object.keys(AM.UNITS).filter(k => !AM.UNITS[k].new_1201).length + " units)", diff); const nw = Object.keys(AM.UNITS).filter(k => AM.UNITS[k].new_1201 && AM.UNITS[k].armor > 0); rows.push({ id: "U1b", kind: "DIFF", what: "tank talent, v65 (C5) units with armor (new_1201, behaviorRule): the tag read applies to " + nw.join(",") + "; a name list H, R would not (the C5 Crawler K has armor 1)", detail: nw }); }
/* U2 skeet talent (and the ANTIAIR mod): units B, D -> enemy layer FLYING or speed FAST (FX2, page v67-2: the Bike stays through the FAST tag) */
{ const by = ["B", "D"], enemies = JSON.parse(fs.readFileSync(path.join(__dirname, "data", "enemies.json"), "utf8")).rows; const tagged = enemies.filter(r => r.layer === "FLYING" || r.body === "FLYING" || r.speed === "FAST").map(r => r.id); const eng = Object.keys(AM.UNITS).filter(k => AM.UNITS[k].air || AM.UNITS[k].fast); const enter = tagged.filter(k => !by.includes(k)), leave = by.filter(k => !tagged.includes(k)); const bad2 = [...eng.filter(k => !tagged.includes(k)), ...tagged.filter(k => !eng.includes(k))];
  /* the real resolver: +2 damage of SKEET (talent) and of Flak Rounds (mod) on every unit, at both lever values (one 4-damage shot, bands off) */
  const smg0 = { ...AM.WPN.SMG }; AM.WPN.SMG.shots = 1; AM.WPN.SMG.dmg = 4; const hit = (lever, k, o) => { t2(lever); const s = AM.newState(7, { roster: [{ cs: "Ref", cls: "GUNNER", traits: [], lv: 3, xp: 0, tal: o.tal || [], offers: [], starters: ["SMG"], sst: [1], smod: [o.mod || null] }], lv: { TICKS: 1, shortDmgPct: 0, longDmgPct: 0, snipeSup: 0, mortarSup: 0, empSup: 0, flankSup: 0 } }); s.hpPct = 1000; s.ops[0].spot = 27; s.ops[0].last = 27; s.waves[0] = [{ k, cut: false, lane: 1 }]; const hp0 = AM.unitHp(s, k) * 1; const c = structuredClone(s); AM.resolveRound(c); return hp0 - c.corp.reduce((t, u) => t + u.hp, 0); };
  const dmgBad = []; const want1 = new Set(tagged), want0 = new Set(by); const units = Object.keys(AM.UNITS).filter(k => !AM.UNITS[k].new_1201 || tagged.includes(k));
  for (const [lever, want] of [[1, want1], [0, want0]]) for (const k of units) for (const o of [{ tal: ["SKEET"] }, { mod: "ANTIAIR" }]) { const base = hit(lever, k, {}), got = hit(lever, k, o); const exp = want.has(k) ? 2 : 0; if (got - base !== exp) dmgBad.push(lever + ":" + (o.mod || "SKEET") + ":" + k + " +" + (got - base) + " want +" + exp); }
  Object.assign(AM.WPN.SMG, smg0); t2(1);
  row("U2", "SAME2", "skeet talent (and the ANTIAIR mod): units B, D -> enemy layer FLYING or speed FAST (enemies.json; page UNITS[k].air or .fast), engine at tagReads2 1 = the tags; the real resolver adds +2 for SKEET and for Flak Rounds on exactly those units at 1 and on B, D at 0 (" + units.length + " units); side effect: enters " + (enter.join(",") || "-") + ", leaves " + (leave.join(",") || "-") + " (the Bike stays: FAST)", [...bad2, ...dmgBad, ...(/tagReads2On\(\)\?\(UNITS\[u\.k\]\.air\|\|UNITS\[u\.k\]\.fast\):\(u\.k==="B"\|\|u\.k==="D"\)/.test(html) ? [] : ["dmgOf source does not read UNITS[u.k].air || .fast under tagReads2"])], { enter, leave }); }
/* K1 fight card families: every card, MARK / CHAIN / POWER */
{ const diff = []; for (const [fam, old] of [["MARK", "MARK"], ["FOLLOW-UP", "CHAIN"], ["REWIRE", "POWER"]]) for (const k of Object.keys(TK.CARDS)) { const kd = TK.CARDS[k].kd; hooks(0); const a = ev("famIs(" + JSON.stringify(kd) + ",'" + fam + "','" + old + "')"); hooks(1); const b = ev("famIs(" + JSON.stringify(kd) + ",'" + fam + "','" + old + "')"); if (a !== b) diff.push(old + ":" + k); }
  row("K1", "SAME", "fight card kind MARK / CHAIN / POWER -> family MARK / FOLLOW-UP / REWIRE (" + Object.keys(TK.CARDS).length + " cards)", diff); }
/* PGA2 (Q5): the OLD name lists of the nine name reads, frozen here as the reference; the page reads TK.CARDTAGS now */
const OLD = { disabler: ["SCRAMBLE", "DISARM", "SPOOF", "LOCKDOWN", "STALL", "SIGNALLOSS", "FLATLINE"], aoe: ["OVERLOAD", "SALVO", "DETONATE", "SHRAPNEL", "BARRAGE", "FIRESTORM", "ORBITAL", "SCATTER", "SHOCKWAVE", "FALLOUT", "DOMINO", "BROADCAST", "GUNLINE"], breach: ["BREACH"], splice: ["SPLICE"], nudge: ["NUDGE"], spin: ["NUDGE", "CALIBRATE"] };
/* K2 DISABLERS and AOE_CARDS: name sets vs the family JAM / BLAST of the card kind */
{ const byName = OLD.disabler, byTag = Object.keys(TK.CARDS).filter(k => TD.fight_tag_family[TK.CARDS[k].kd] === "JAM"); const eng = [];
  t2(1); for (const k of new Set([...byName, ...Object.keys(TK.CARDS)])) if (TK.isDisabler(k) !== byTag.includes(k)) eng.push("1:" + k); t2(0); for (const k of new Set([...byName, ...Object.keys(TK.CARDS)])) if (TK.isDisabler(k) !== byName.includes(k)) eng.push("0:" + k); t2(1);
  const enter = byTag.filter(k => !byName.includes(k)), leave = byName.filter(k => !byTag.includes(k));
  row("K2", "SAME2", "disable payoffs (ROOT ACCESS draw, SNARE weak): DISABLERS names -> family JAM (fight tag DISABLE), " + Object.keys(TK.CARDS).length + " cards, engine isDisabler at tagReads2 1 = the tag, at 0 = the name list; side effect: enters " + (enter.join(",") || "-") + "; leaves " + (leave.join(",") || "-") + " (no card row: inert)", eng, { enter, leave }); }
for (const [id, set, fam, nm] of [["K3", Object.fromEntries(OLD.aoe.map(k => [k, 1])), "BLAST", "AOE_CARDS (shield cut, CLUSTER PACK; PGA2: now the card tag aoe = keyword AREA)"]]) {
  const byName = Object.keys(set), byTag = Object.keys(TK.CARDS).filter(k => TD.fight_tag_family[TK.CARDS[k].kd] === fam);
  const enter = byTag.filter(k => !byName.includes(k)), leave = byName.filter(k => !byTag.includes(k));
  rows.push({ id, kind: "DIFF", what: nm + " -> family " + fam + ": enters " + (enter.join(",") || "-") + "; leaves " + leave.join(",") + (leave.filter(k => !TK.CARDS[k]).length ? " (" + leave.filter(k => !TK.CARDS[k]).join(",") + " have no card row)" : ""), detail: [...enter, ...leave] }); }
/* PGA2 Q5 (page v77-1): the nine name reads are tag reads. old set (the name list the page read) = new set (the cards carrying the tag), per object; and no name read comes back in the page source */
{ const tagSet = t => Object.keys(TK.CARDTAGS).filter(k => TK.CARDTAGS[k].includes(t)).sort(); const same = (a, b) => JSON.stringify([...a].sort()) === JSON.stringify([...b].sort());
  const adj = Object.keys(TK.CARDS).filter(k => TK.CARDS[k].t === "adj");
  const NINE = [["TWIN", "breach", OLD.breach], ["U_KEY", "splice", OLD.splice], ["BACKDOOR", "backdoor_ok", adj], ["GYROSTAB", "nudge", OLD.nudge], ["LONGNUDGE", "spin", OLD.spin], ["SNAPNUDGE", "spin", OLD.spin], ["ROOTACCESS", "disabler", OLD.disabler], ["SNARE", "disabler", OLD.disabler], ["SHAPED", "aoe", OLD.aoe], ["CLUSTERPACK", "aoe", OLD.aoe]];
  for (const [obj, tag, old] of NINE) { const got = tagSet(tag), diff = [...got.filter(k => !old.includes(k)).map(k => "+" + k), ...old.filter(k => !got.includes(k)).map(k => "-" + k)]; row("P:" + obj, "SAME", obj + " reads the card tag " + tag + ": old set " + old.length + " = new set " + got.length, diff); }
  /* the engine: the tag read answers like the old name read for every card */
  { const diff = []; for (const k of Object.keys(TK.CARDS)) { if (TK.hasTag(k, "aoe") !== OLD.aoe.includes(k)) diff.push("aoe:" + k); t2(0); if (TK.isDisabler(k) !== OLD.disabler.includes(k)) diff.push("disabler:" + k); t2(1); } row("P:engine", "SAME", "hasTag / isDisabler answer like the old name lists for every card", diff); }
  /* no name read comes back: the page source must not name these cards in a payoff */
  { const src = html, bad = []; const FORBID = [/c\.k\s*===\s*"BREACH"(?!&&deck)/, /c\.k\s*[!=]==\s*"SPLICE"/, /\bAOE_CARDS\b/, /\bDISABLERS\b/, /GYROSTAB\?1:0/, /im\.(LONGNUDGE|SNAPNUDGE)\)/, /imp\.(SNARE|ROOTACCESS)&&\(?c\.k/];
    for (const re of FORBID) if (re.test(src)) bad.push(String(re)); row("P:names", "SAME", "no name read of BREACH / SPLICE / NUDGE / the disabler or area lists is left in the page", bad); } }
/* S1 stackSum status names vs state_id */
{ const SS = TD.status_state, set = ["EXPOSED", "WEAKENED", "CORRODE", "TETHER", "BRITTLE"], sid = new Set(set.map(k => SS[k])); const enter = Object.keys(TK.ST).filter(k => sid.has(SS[k]) && !set.includes(k));
  rows.push({ id: "S1", kind: "DIFF", what: "stackSum status names " + set.join(",") + " -> state_id in " + [...sid].join(",") + ": enters " + (enter.join(",") || "-"), detail: enter }); }
for (const r of rows) console.log(((r.kind === "SAME" || r.kind === "SAME2") && r.detail.length ? "FAIL " : "") + r.kind + " " + r.id + " " + r.what + ((r.kind === "SAME" || r.kind === "SAME2") && r.detail.length ? " DIFFERS: " + r.detail.slice(0, 6).join(" ") : "") + (r.side ? " | side effects: enter " + JSON.stringify(r.side.enter) + (r.side.items ? " items " + r.side.items.join(" ") : "") + " leave " + JSON.stringify(r.side.leave) : ""));
console.log("SAME rows " + rows.filter(r => r.kind === "SAME").length + ", SAME2 rows (tagReads2) " + rows.filter(r => r.kind === "SAME2").length + ", DIFF rows " + rows.filter(r => r.kind === "DIFF").length + ", failing " + bad);
process.exit(bad ? 1 : 0);
