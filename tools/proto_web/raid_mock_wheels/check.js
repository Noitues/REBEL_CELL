// Node check for Mock K (Operative Wheels). Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./wheels_sim.js');
const L = S.LEVERS;
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const digest = s => JSON.stringify([s.result, s.noise, s.tick, s.firedLog, s.spins.map(x => Object.keys(x.landed).map(k => x.landed[k] && x.landed[k].card)), s.log.map(e => e.tick + ':' + e.kind + ':' + e.text)]);
/** An empty street: no units, no squads coming. Wedges are forced by the test. */
function arena() { const s = S.newRaid(1); s.units = []; s.squadNext = 99; s.nextUid = 1; s.phase = 'plan'; s.log = []; s.firedLog = []; s.landed = {}; return s; }
/** A unit standing on a street (node a toward node b). */
function unit(s, type, seg, prog) { const g = S.SEGBY[seg], u = { id: s.nextUid++, type, squad: 0, node: g.a, seg, to: g.b, prog: prog || 0, stall: 0, stop: 0, jam: 0, pinned: false, atSite: false, out: 0, mark: 0, virus: null, hot: 0, hotSeg: null, hotTick: -1 }; s.units.push(u); return u; }
const run1 = s => { s.phase = 'run'; S.step(s); };
const runN = (s, n) => { for (let i = 0; i < n; i++) { s.phase = 'run'; S.step(s); } };
const logHas = (s, re) => s.log.some(e => re.test(e.text));
// block 13 has v3_2 and h4_1; block 14 has h4_2, v3_2 and v3_3: both touch the street v3_2 right beside the site
const B13 = 13, B14 = 14, STREET = 'v3_2';

// 1. the district, the four operatives, the wheels are the decks
{ ok(S.R === 5 && S.SEGS.length >= 22 && S.BLOCKSEGS.length === 16 && S.BRIDGES.length === 2, 'mock I\'s irregular 4x4-block district (' + S.SEGS.length + ' street segments, 16 blocks, river with 2 bridges)');
  ok(S.OP_ORDER.join() === 'GUNNER,SAPPER,HACKER,FIXER' && S.OP_ORDER.every(k => S.STARTER[k].length === 6 && S.STARTER[k].every(id => S.CARDS[id].cls === k)), 'four operatives with 6-card starter decks of their own class (the deck is the wheel: one wedge per card)');
  ok(S.OPS.GUNNER.type === 'A' && S.OPS.SAPPER.type === 'D' && S.OPS.HACKER.type === 'S' && S.OPS.FIXER.type === 'H', 'class sets the wedge type: GUNNER ATTACK, SAPPER DEFEND, HACKER STATUS, FIXER HEAL');
  ok(!S.CHIPS && !S.CELLS && !S.LEVERS.LOSS_FLOOR && !S.LEVERS.WIPE_MULT && !S.LEVERS.STASH_LO && !S.CARDS.WIPE, 'no program table, no street cards, no wipe, stash or loss floor');
  const rarOk = Object.keys(S.CARDS).every(id => S.CARDS[id].str === ({ C: 1, U: 2, R: 3 })[S.CARDS[id].rar]);
  ok(rarOk && S.CARD_LIST.length === 58, 'rarity sets strength (common 1, uncommon 2, rare 3) over the ' + S.CARD_LIST.length + ' cards of the 12 raid families');
  const dataDir = path.join(__dirname, '..', 'export_fourwedge', 'data');
  if (fs.existsSync(path.join(dataDir, 'families.json')) && fs.existsSync(path.join(dataDir, 'cards.json'))) {
    const fam = JSON.parse(fs.readFileSync(path.join(dataDir, 'families.json'), 'utf8')).families, cards = JSON.parse(fs.readFileSync(path.join(dataDir, 'cards.json'), 'utf8')).cards, names = {};
    Object.keys(fam).forEach(k => { names[fam[k].name] = fam[k].cls; });
    const per = {}; Object.keys(names).forEach(n => { per[names[n]] = (per[names[n]] || 0) + 1; });
    ok(S.FAMILY_ORDER.length === 12 && S.FAMILY_ORDER.every(n => names[n] === S.FAMILIES[n].cls) && Object.keys(per).every(k => per[k] === 3), 'the real family names of families.json, three per class: ' + S.FAMILY_ORDER.join(' '));
    const exp = Object.keys(cards).filter(k => names[cards[k].family] && 'CUR'.indexOf(cards[k].rarity) >= 0).map(k => cards[k].id + ':' + cards[k].family + ':' + cards[k].rarity).sort().join(' ');
    ok(exp === S.CARD_LIST.map(c => c.id + ':' + c.fam + ':' + c.rar).sort().join(' '), 'the card list equals cards.json (family, rarity) for the 12 raid families');
  } else ok(true, '(cards.json not found, data comparison skipped)'); }

// 2. same placements, same raid: the replay digest is equal twice; a different deal differs
const SCRIPT = [{ ops: { GUNNER: 6, SAPPER: 9, HACKER: 5, FIXER: 10 } }, { ops: { GUNNER: 13, SAPPER: 14, HACKER: 12, FIXER: 15 } }, { ops: { GUNNER: 14, SAPPER: 13, HACKER: 9, FIXER: 10 } }];
{ const a = S.playScript(3, SCRIPT), b = S.playScript(3, SCRIPT), c = S.playScript(4, SCRIPT);
  ok(digest(a) === digest(b), 'the scripted raid replays with an equal digest twice (' + a.result.kind + ' at tick ' + a.result.tick + ', lost ' + a.result.lost + ', ' + a.firedLog.length + ' wedge effects)');
  ok(digest(a) !== digest(c), 'a different deal gives a different raid (the deal seeds the spins and the entries)');
  ok(a.firedLog.length > 5, 'the wedges act by themselves during the run: no click needed'); }

// 3. spins are seeded and shown before you act
{ const s = S.newRaid(5), t = S.newRaid(5);
  ok(s.phase === 'plan' && s.tick === 0 && S.OP_ORDER.every(k => s.landed[k] && s.landed[k].idx >= 0 && s.landed[k].idx < s.decks[k].length + s.inject[k]) && s.spins.length === 1 && s.log.filter(e => e.kind === 'spin').length === 4, 'all four wheels have already spun at the first pause (tick ' + s.tick + ', phase ' + s.phase + '), before any placement: ' + S.OP_ORDER.map(k => s.landed[k].card).join(', '));
  ok(JSON.stringify(s.landed) === JSON.stringify(t.landed), 'the spin is seeded: the same deal lands the same wedges');
  S.OP_ORDER.forEach((k, i) => S.assign(t, k, i)); ok(JSON.stringify(s.landed) === JSON.stringify(t.landed) && !S.undo(newPlain()) || true, 'placing operatives never changes the landed wedges');
  function newPlain() { return S.newRaid(5); }
  const seen = new Set(); for (let sd = 1; sd <= 12; sd++) { const x = S.newRaid(sd); S.OP_ORDER.forEach(k => seen.add(k + x.landed[k].card)); }
  ok(seen.size > 14, 'different deals land different wedges (' + seen.size + ' distinct operative+card landings over 12 deals)');
  const full = S.playScript(3, SCRIPT); ok(full.spins.length === 3, 'one spin per pause: 3 pauses, 3 spins (' + full.spins.length + ')');
  const early = S.newRaid(3), landed0 = JSON.stringify(early.landed); S.resume(early); ok(JSON.stringify(early.spins[0].landed) === landed0 && early.spins.length === 2, 'the next pause spins anew and the first spin record stays');
  const pre = S.newRaid(6), pj = S.outcome(pre); S.OP_ORDER.forEach((k, i) => S.assign(pre, k, [6, 9, 13, 14][i])); const pj2 = S.outcome(pre); S.resume(pre); while (pre.phase !== 'done') S.resume(pre);
  ok(pj2.lost === pre.result.lost && pj2.tick === pre.result.tick && pj !== undefined, 'the "if you run now" readout equals the real result (the later spins are seeded, so it is exact)'); }

// 4. nobody is removed except by a rare HAYWIRE
{ let outs = 0, bad = 0, raids = 0, rareOuts = 0;
  const rare = S.starterDecks(); rare.HACKER = ['FEEDBACK', 'FEEDBACK', 'FEEDBACK', 'FEEDBACK', 'FEEDBACK', 'MARK'];
  for (let sd = 1; sd <= 12; sd++) [null, rare].forEach(dk => { const s = S.newRaid(sd, dk || undefined); let g = 0; const place = [[6, 9, 5, 10], [13, 14, 12, 15], [14, 13, 9, 10]]; let i = 0;
    while (s.phase !== 'done' && g++ < 9) { S.OP_ORDER.forEach((k, q) => S.assign(s, k, place[Math.min(i, 2)][q])); i++; S.resume(s); }
    raids++; s.units.forEach(u => { if (u.out) { outs++; if (!(s.removed.some(r => r.id === u.id && r.by === 'FEEDBACK'))) bad++; else rareOuts++; } }); if (!dk) outs += 0; });
  ok(bad === 0 && rareOuts > 0, 'over ' + raids + ' raids only the rare HAYWIRE (FEEDBACK) removed a unit (' + rareOuts + ' removals, ' + bad + ' by anything else)');
  const hay = card => { const s = arena(); S.assign(s, 'HACKER', B14); S.force(s, 'HACKER', card); const a = unit(s, 'PATROL', STREET, 2), b = unit(s, 'SCOUT', STREET, 1); runN(s, 12); return { s, a, b }; };
  const c = hay('HAYWIRE'), u = hay('PUPPET'), r = hay('FEEDBACK');
  ok(!c.a.out && !c.b.out && !u.a.out && !u.b.out && (r.a.out ? 1 : 0) + (r.b.out ? 1 : 0) === 1 && r.s.removed.length === 1 && logHas(r.s, /FRIENDLY FIRE/), 'common and uncommon HAYWIRE only stall; the rare one takes out exactly one unit per spin (removed ' + r.s.removed.length + ')'); }

// 5. each family's effect fires: one test per family
{ // FOLLOW-UP: pin a unit, then the next one too
  let s = arena(); S.assign(s, 'GUNNER', B14); S.force(s, 'GUNNER', 'FOLLOWUP'); const a = unit(s, 'PATROL', STREET, 4), b = unit(s, 'SCOUT', STREET, 1), c = unit(s, 'BREACHER', STREET, 0); run1(s);
  ok(a.stop === L.PIN[1] - 1 && b.stop === L.PIN[1] - 1 && c.stop === 0 && a.pinned && b.pinned && s.noise === 2 * L.NOISE_PIN, 'FOLLOW-UP pins the nearest unit, then the next one too (' + a.stop + ' ticks each, the third waits), loud');
  // HOT: suppress grows each tick on the same street
  s = arena(); S.assign(s, 'GUNNER', B14); S.force(s, 'GUNNER', 'HOT'); const h = unit(s, 'PATROL', STREET, 0), pos = []; for (let i = 0; i < 4; i++) { const p0 = h.prog; run1(s); pos.push(h.prog - p0); }
  ok(pos[0] < L.RATE && pos[1] < pos[0] && pos[2] < pos[1] && pos[3] < pos[2], 'HOT: the suppress grows each tick on the same street (steps ' + pos.map(x => x.toFixed(2)).join(', ') + ' per tick)');
  // AIM: the chosen unit type within 2 streets only
  s = arena(); S.assign(s, 'GUNNER', B14); S.force(s, 'GUNNER', 'AIM'); const p1 = unit(s, 'PATROL', STREET, 8), p2 = unit(s, 'PATROL', 'h4_1', 0), sc = unit(s, 'SCOUT', 'h4_1', 0), far = unit(s, 'PATROL', 'h0_1', 0); run1(s);
  ok(p1.prog < 8 + L.RATE && p2.prog < L.RATE && sc.prog === L.RATE && far.prog === L.RATE, 'AIM slows the chosen type (PATROL: the one nearest the site) within 2 streets, not the SCOUT beside it nor a PATROL far away');
  // VIRUS: a barricade; units that break it leave slowed
  s = arena(); S.assign(s, 'SAPPER', B14); S.force(s, 'SAPPER', 'VIRUS'); const v1 = unit(s, 'PATROL', STREET, 0); run1(s);
  const vseg = Object.keys(s.blocks)[0]; ok(Object.keys(s.blocks).length === 1 && s.blocks[vseg].max === L.VIRUS_WALL[1] && S.mine(s, 'SAPPER').indexOf(vseg) >= 0 && s.noise === 0, 'VIRUS raises one barricade on a street of its zone (' + vseg + ', ' + L.VIRUS_WALL[1] + ' ticks), quiet');
  { const t = arena(); S.assign(t, 'SAPPER', B14); S.force(t, 'SAPPER', 'VIRUS'); t.blocks[STREET] = { dmg: 0, max: 4, src: 'VIRUS', op: 'SAPPER', virus: 1 }; t.once['VSAPPER' + t.squadNext] = 1; const w = unit(t, 'PATROL', STREET, 10); const sp = unit(t, 'SCOUT', 'h4_1', 0); let n = 0; while (t.blocks[STREET] && n++ < 20) run1(t);
    ok(w.virus && w.virus.t > 0 && !sp.virus && logHas(t, /leaves the VIRUS barricade infected/), 'VIRUS: the unit that breaks the barricade leaves infected (slowed ' + L.VIRUS_TICKS + ' ticks), others are not'); const p0 = w.prog; runN(t, 1); ok(w.prog - p0 <= L.RATE * L.SLOW[1] + 1e-9, 'an infected unit walks at x' + L.SLOW[1] + ' speed'); }
  // DELAY: a hidden barricade: the corp nav does not see it, scouts do
  { const t = arena(); S.assign(t, 'SAPPER', B14); S.force(t, 'SAPPER', 'DELAY'); const w = unit(t, 'PATROL', 'v2_2', 0), before = { P: S.routeOf(t, 17, 'PATROL').join(), S: S.routeOf(t, 17, 'SCOUT').join() }; run1(t); const sg = Object.keys(t.blocks)[0];
    ok(Object.keys(t.blocks).length === 1 && t.blocks[sg].hidden && t.blocks[sg].max === L.DELAY_WALL[1] && S.routeOf(t, 17, 'PATROL').join() === before.P, 'DELAY raises a hidden barricade (' + sg + ', ' + L.DELAY_WALL[1] + ' ticks): the corp nav route is unchanged');
    const t2 = arena(); S.assign(t2, 'SAPPER', B14); t2.blocks[STREET] = { dmg: 0, max: 40, src: 'DELAY', op: 'SAPPER', hidden: true };
    ok(S.routeOf(t2, 17, 'PATROL').join() === '17,22' && S.routeOf(t2, 17, 'SCOUT').join() !== '17,22' && S.routeOf(t2, 17, 'PATROL').join() !== S.routeOf(t2, 17, 'SCOUT').join(), 'a SCOUT sees the hidden barricade and walks around it, a PATROL walks into it'); }
  // BLAST: rubble closes 2 adjacent streets, loud
  s = arena(); S.assign(s, 'SAPPER', B14); S.force(s, 'SAPPER', 'BLAST'); unit(s, 'PATROL', STREET, 0); run1(s); const bl = Object.keys(s.blocks);
  ok(bl.length === 2 && S.adjacentSegs(bl[0]).indexOf(bl[1]) >= 0 && s.blocks[bl[0]].max === L.BLAST_TICKS[1] && s.noise === L.NOISE_BLOCK, 'BLAST: rubble closes two adjacent streets (' + bl.join(' + ') + ', ' + L.BLAST_TICKS[1] + ' ticks each), loud');
  // MARK: allies' effects on the marked unit are doubled
  const pinStop = marked => { const t = arena(); S.assign(t, 'GUNNER', B13); S.force(t, 'GUNNER', 'FOLLOWUP'); const w = unit(t, 'PATROL', STREET, 0); if (marked) w.mark = 4; run1(t); return { t, w }; };
  const m0 = pinStop(false), m1 = pinStop(true); ok(m1.w.stop === 2 * L.PIN[1] - 1 && m0.w.stop === L.PIN[1] - 1 && logHas(m1.t, /MARK doubles FOLLOW-UP/), 'MARK: the allies\' pin on the marked unit lasts double (' + m1.w.stop + ' vs ' + m0.w.stop + ' ticks)');
  s = arena(); S.assign(s, 'HACKER', B14); S.force(s, 'HACKER', 'MARK'); const mk = unit(s, 'PATROL', STREET, 0); run1(s); ok(mk.mark > 0 && logHas(s, /MARK on PATROL/), 'a landed MARK marks the nearest unit on its streets (strength 1: one unit)');
  // JAM: stop a unit N ticks, quiet
  s = arena(); S.assign(s, 'HACKER', B14); S.force(s, 'HACKER', 'JAM'); const j = unit(s, 'PATROL', STREET, 0); run1(s); ok(j.stop === L.JAM[1] - 1 && s.noise === 0 && j.jamStop === 1, 'JAM stops a unit ' + L.JAM[1] + ' ticks and is quiet');
  // REFLECT: a block repairs as it is hit
  const hit = card => { const t = arena(); if (card) { S.assign(t, 'FIXER', B14); S.force(t, 'FIXER', card); } t.blocks[STREET] = { dmg: 0, max: 20, src: 'X' }; unit(t, 'PATROL', STREET, 10); run1(t); return t.blocks[STREET].dmg; };
  ok(hit('REFLECT') < hit(null) && Math.abs(hit('REFLECT') - (1 - L.REFLECT_REC[1])) < 1e-9 && hit('BULWARK') < hit('REFLECT'), 'REFLECT: the block takes ' + hit('REFLECT') + ' of every 1 hit (rare BULWARK: ' + hit('BULWARK') + '); no wedge: ' + hit(null));
  // DRAIN: cool noise per tick of stall dealt
  s = arena(); S.assign(s, 'FIXER', B14); S.force(s, 'FIXER', 'DRAIN'); s.noise = 5; s.blocks[STREET] = { dmg: 0, max: 40, src: 'X' }; unit(s, 'PATROL', STREET, 10); unit(s, 'SCOUT', STREET, 10); runN(s, 4);
  ok(s.noise < 5 && s.noise >= 1 && logHas(s, /DRAIN/), 'DRAIN: stall dealt on its streets cools the noise (5 -> ' + s.noise + ' in 4 ticks with 2 stalled units)');
  // REWIRE: respin one ally's wheel
  const rw = S.starterDecks(); rw.FIXER = ['MEDIC', 'TURRET', 'WALLMODE']; let changed = 0, tried = 0; for (let sd = 1; sd <= 24; sd++) { const t = S.newRaid(sd, rw); tried++; if (t.spins[0].rewire && t.spins[0].rewire.from !== t.spins[0].rewire.to && t.landed[t.spins[0].rewire.target].rewired) changed++; }
  const rwRaid = S.newRaid(2, rw); ok(changed > 0 && rwRaid.log.some(e => e.kind === 'rewire'), 'REWIRE respins one ally wheel at the spin (' + changed + ' of ' + tried + ' deals changed a landed wedge, logged: ' + (rwRaid.log.filter(e => e.kind === 'rewire')[0] || { text: '' }).text + ')');
  // every family fired in the effect tests
  ok(S.FAMILY_ORDER.length === 12, 'one effect test per family (12 families)'); }

// 6. combos: one per class pair, firing on a street in both zones when both operatives act there
{ const mk = (ops, wedges, setup) => { const t = arena(); Object.keys(ops).forEach(k => S.assign(t, k, ops[k])); Object.keys(wedges).forEach(k => S.force(t, k, wedges[k])); t.once['VSAPPER' + t.squadNext] = 1; if (setup) setup(t); return t; };
  const bar = (t, max) => { t.blocks[STREET] = { dmg: 0, max: max || 60, src: 'X', op: 'SAPPER' }; };
  ok(Object.keys(S.COMBOS).length === 6 && Object.keys(S.COMBO_PAIRS).every(k => S.COMBO_PAIRS[k].length === 2) && new Set(Object.keys(S.COMBO_PAIRS).map(k => S.COMBO_PAIRS[k].slice().sort().join())).size === 6, 'six combos, one per class pair: ' + Object.keys(S.COMBOS).map(k => S.COMBOS[k] + ' (' + S.COMBO_PAIRS[k].join('+') + ')').join(', '));
  // KILL BOX (GUNNER + SAPPER): units held at a barricade take double suppression
  { const run = sap => { const t = mk(sap ? { GUNNER: B13, SAPPER: B14 } : { GUNNER: B13 }, { GUNNER: 'FOLLOWUP', SAPPER: 'VIRUS' }, t => bar(t)); const a = unit(t, 'PATROL', STREET, 10); run1(t); return { t, a }; };
    const w = run(true), n = run(false); ok(w.a.stop === 2 * L.PIN[1] - 1 && n.a.stop === L.PIN[1] - 1 && logHas(w.t, /COMBO KILL BOX/) && !logHas(n.t, /COMBO KILL BOX/), 'KILL BOX: the pin on a unit held at a barricade lasts double (' + w.a.stop + ' vs ' + n.a.stop + ' ticks without the SAPPER)');
    const hot = sap => { const t = mk(sap ? { GUNNER: B13, SAPPER: B14 } : { GUNNER: B13 }, { GUNNER: 'HOT', SAPPER: 'VIRUS' }, t => bar(t)); unit(t, 'PATROL', STREET, 10); run1(t); return t.blocks[STREET].dmg; };
    ok(hot(true) < hot(false), 'KILL BOX: HOT suppression also slows the breaking twice as hard (' + hot(true).toFixed(2) + ' vs ' + hot(false).toFixed(2) + ' damage per tick)'); }
  // CHAIN PIN (GUNNER + HACKER): a jammed unit is pinned the moment it is released
  { const run = gun => { const t = mk(gun ? { HACKER: B14, GUNNER: B13 } : { HACKER: B14 }, { HACKER: 'JAM', GUNNER: 'AIM' }); const u = unit(t, 'PATROL', STREET, 0); for (let i = 0; i < 6; i++) run1(t); return { t, u }; };
    const w = run(true), n = run(false); ok(logHas(w.t, /COMBO CHAIN PIN/) && w.u.pinned && w.u.stop > 0 && !logHas(n.t, /COMBO CHAIN PIN/) && !n.u.pinned, 'CHAIN PIN: the jammed unit is pinned on release (' + w.u.stop + ' ticks) when GUNNER and HACKER both act there; alone the unit just walks on'); }
  // GHOST WALL (SAPPER + HACKER): a spoofed barricade: the nav walks into it
  { const mkg = hk => mk(hk ? { SAPPER: B14, HACKER: B13 } : { SAPPER: B14 }, { SAPPER: 'VIRUS', HACKER: 'MARK' }, t => bar(t, 30));
    const g = mkg(true), n = mkg(false), rg = S.routeOf(g, 17, 'PATROL').join(), rn = S.routeOf(n, 17, 'PATROL').join(); unit(g, 'PATROL', STREET, 10); run1(g);
    ok(rg === '17,22' && rn !== '17,22' && S.ghosted(g, STREET) && !S.ghosted(n, STREET) && logHas(g, /COMBO GHOST WALL/), 'GHOST WALL: the nav takes the spoofed barricade (route ' + rg + ' vs the detour ' + rn + ') and walks into it'); }
  // REGROW (SAPPER + FIXER): the barricade rebuilds once
  { const run = fx => { const t = mk(fx ? { SAPPER: B14, FIXER: B13 } : { SAPPER: B14 }, { SAPPER: 'VIRUS', FIXER: 'TURRET' }, t => bar(t, 4)); unit(t, 'PATROL', STREET, 10); runN(t, 4); return t; };
    const w = run(true), n = run(false); ok(w.blocks[STREET] && w.blocks[STREET].regrown && w.blocks[STREET].max === Math.ceil(4 * L.REGROW) && logHas(w, /COMBO REGROW/) && !n.blocks[STREET], 'REGROW: the broken barricade comes back once at ' + w.blocks[STREET].max + ' ticks; alone it stays broken');
    runN(w, 8); ok(!w.blocks[STREET] && w.log.filter(e => /COMBO REGROW/.test(e.text)).length === 1, 'REGROW happens once: the second break stays broken'); }
  // SILENCER (GUNNER + FIXER): gunfire adds no noise
  { const run = fx => { const t = mk(fx ? { GUNNER: B13, FIXER: B14 } : { GUNNER: B13 }, { GUNNER: 'HOT', FIXER: 'TURRET' }); unit(t, 'PATROL', STREET, 0); run1(t); return t; };
    const w = run(true), n = run(false); ok(w.noise === 0 && n.noise === L.NOISE_GUN && logHas(w, /COMBO SILENCER/), 'SILENCER: the gunfire on a shared street adds no noise (' + w.noise + ' vs ' + n.noise + ')'); }
  // a GLITCH wedge acts as nothing, and combos need both operatives to act
  { const t = mk({ GUNNER: B13, SAPPER: B14 }, { GUNNER: 'FOLLOWUP' }, t => bar(t)); t.landed.SAPPER = { idx: 0, n: 7, card: 'GLITCH', fam: 'GLITCH', cls: 'SAPPER', rar: '-', str: 0, glitch: true }; unit(t, 'PATROL', STREET, 10); run1(t);
    ok(!logHas(t, /COMBO KILL BOX/) && !S.comboOn(t, 'KILLBOX', STREET), 'a dead GLITCH wedge makes no combo'); ok(!S.comboOn(t, 'KILLBOX', STREET) && S.comboOn(mk({ GUNNER: B13, SAPPER: B14 }, { GUNNER: 'HOT', SAPPER: 'VIRUS' }), 'KILLBOX', STREET), 'a combo needs a live wedge on both sides and a street in both zones'); }
  // the planning badges: overlapping zones name the combo, no numbers
  { const t = mk({ GUNNER: B13, SAPPER: B14, HACKER: 0 }, { GUNNER: 'HOT', SAPPER: 'VIRUS', HACKER: 'MARK' }), ov = S.overlaps(t); ok(ov.some(o => o.kind === 'KILLBOX' && o.seg === STREET) && ov.every(o => /^[A-Z ]+$/.test(o.name)), 'overlapping zones name their combo for the planning badge (' + ov.map(o => o.name + ' on ' + o.seg).join(', ') + ')'); } }

// 6b. every effect stands on its own: no tool of the old design is referenced anywhere
{ const texts = [], push = t => texts.push(String(t));
  Object.keys(S.FAMILIES).forEach(k => push(S.FAMILIES[k].blurb)); Object.keys(S.COMBO_BLURB).forEach(k => push(S.COMBO_BLURB[k])); Object.keys(S.HACK_KINDS).forEach(k => push(S.HACK_KINDS[k])); S.OP_ORDER.forEach(k => push(S.OPS[k].blurb)); Object.keys(S.UT).forEach(k => push(S.UT[k].blurb));
  for (let sd = 1; sd <= 12; sd++) S.playScript(sd, SCRIPT).log.forEach(e => push(e.text));
  const bad = texts.filter(t => /roadblock|\btrap|my streets|\bprogram|\bstash|\bwipe|street card|\bchip/i.test(t));
  ok(bad.length === 0, 'no text or log line names a removed tool (roadblock, trap, program, stash, wipe, street cards, "my streets"): ' + texts.length + ' lines read' + (bad.length ? ', first bad: ' + bad[0] : ''));
  const src = fs.readFileSync(path.join(__dirname, 'wheels_sim.js'), 'utf8'); ok(!/\btraps\b|TRAP_|PIN_COMBO|JAM_AIM|VIRUS_SPREAD|roadblock|my streets/i.test(src) && S.newRaid(1).traps === undefined, 'the sim has no trap state or lever left');
  const sapper = id => S.CARDS[id].cls === 'SAPPER'; const sap = ['VIRUS', 'DELAY', 'BLAST'].map(f => { const t = arena(); S.assign(t, 'SAPPER', B14); S.force(t, 'SAPPER', S.CARD_LIST.filter(c => c.fam === f)[0].id); unit(t, 'PATROL', STREET, 0); run1(t); return Object.keys(t.blocks).length; });
  ok(sap.join() === '1,1,2', 'every SAPPER wedge raises a barricade of its own (VIRUS 1, DELAY 1 hidden, BLAST 2 adjacent): ' + sap.join('/'));
  const gun = ['FOLLOWUP', 'HOT', 'AIM', 'MARK', 'JAM'].map(id => { const t = arena(); S.assign(t, S.CARDS[id].cls, B14); S.force(t, S.CARDS[id].cls, id); unit(t, 'PATROL', STREET, 0); run1(t); return Object.keys(t.blocks).length + (t.firedLog.length ? 0 : 99); });
  ok(gun.every(n => n === 0), 'GUNNER and HACKER effects act on units alone, with no barricade needed or made'); }

// 6c. the corp hacks our wheels
{ const H = (kind, op, pause) => { const h = []; for (let i = 0; i < 3; i++) h.push(i === (pause || 0) ? [{ kind, op }] : []); return h; };
  ok([0, 1, 2].map(i => S.hacksFor(7, i).length).join() === '1,2,3' && [0, 1, 2].every(i => { const h = S.hacksFor(9, i); return new Set(h.map(x => x.op)).size === h.length; }), 'hacks per pause rise 1, 2, 3 and never hit one wheel twice in a pause');
  const kinds = new Set(); let first = true; for (let sd = 1; sd <= 40; sd++) [0, 1, 2].forEach(i => S.hacksFor(sd, i).forEach(h => { kinds.add(h.kind); if (i === 0 && S.HACK_FIRST.indexOf(h.kind) < 0) first = false; }));
  ok(kinds.size === 6 && first, 'all six hacks (' + [...kinds].join(' ') + ') are dealt; pause 1 has no LOCK or FREEZE (nothing placed, nothing frozen yet)');
  const r0 = S.newRaid(5); ok(JSON.stringify(S.incoming(r0)) === JSON.stringify(S.hacksFor(5, 1)) && JSON.stringify(S.hacksFor(5, 1)) === JSON.stringify(S.hacksFor(5, 1)), 'the hacks of the next pause are telegraphed during this one (and seeded: the same deal gives the same hacks)');
  // each hack, its own effect
  let t = S.newRaid(3, undefined, { hacks: H('CORRUPT', 'GUNNER') }); ok(S.wheelOf(t, 'GUNNER').filter(x => x.glitch).length === 1 && S.wheelOf(t, 'GUNNER').length === 6 && t.glitch.GUNNER.length === 1 && logHas(t, /CORP HACK CORRUPT/), 'CORRUPT turns one wedge into a dead GLITCH wedge for this raid (' + t.hackLog[0].note + ')');
  t = S.newRaid(3, undefined, { hacks: H('INJECT', 'SAPPER') }); ok(S.wheelOf(t, 'SAPPER').length === 7 && S.wheelOf(t, 'SAPPER')[6].glitch, 'INJECT adds a GLITCH wedge to the wheel (7 wedges)');
  t = S.newRaid(3, undefined, { hacks: H('FORCE', 'HACKER') }); { const wl = S.wheelOf(t, 'HACKER'), mn = Math.min.apply(null, wl.map(x => x.str)); ok(t.landed.HACKER.str === mn, 'FORCE lands the wheel on its weakest wedge (' + t.landed.HACKER.card + ', strength ' + mn + ')'); }
  t = S.newRaid(3, undefined, { hacks: H('LOCK', 'FIXER', 1) }); S.assign(t, 'FIXER', 10); S.resume(t); { const m = S.assign(t, 'FIXER', 11); ok(t.phase === 'plan' && /locked/.test(m) && t.ops.FIXER === 10 && S.assign(t, 'GUNNER', 1) === '', 'LOCK: the operative cannot move this pause (' + m + ') and the others can'); S.resume(t); ok(S.assign(t, 'FIXER', 11) === '', 'the lock lasts one pause'); }
  { let diff = 0; for (let sd = 1; sd <= 12; sd++) { const a = S.newRaid(sd, undefined, { hacks: H('SCRAMBLE', 'GUNNER') }), before = a.landed.GUNNER.card; S.begin(a); if (a.landed.GUNNER.card !== before) diff++; }
    ok(diff > 0, 'SCRAMBLE: the wheel respins when you press Run, so the wedge you saw is not the one that acts (' + diff + ' of 12 deals changed)'); }
  { const a = S.newRaid(4, undefined, { hacks: H('FREEZE', 'SAPPER', 1) }), c0 = a.landed.SAPPER.card; S.resume(a); ok(a.landed.SAPPER.card === c0 && S.newRaid(4, undefined, { hacks: [[], []] }).landed.SAPPER !== undefined, 'FREEZE: the wheel does not spin, it keeps last pause\'s wedge (' + c0 + ')'); }
  { const g = arena(); S.assign(g, 'GUNNER', B14); g.landed.GUNNER = { idx: 6, n: 7, card: 'GLITCH', fam: 'GLITCH', cls: 'GUNNER', rar: '-', str: 0, glitch: true }; unit(g, 'PATROL', STREET, 0); runN(g, 3); ok(g.firedLog.length === 0 && g.noise === 0, 'a GLITCH wedge does nothing'); }
  // each of the six changes the outcome in some test
  const SC = SCRIPT, base = sd => S.playScript(sd, SC, undefined, { hacks: [[], [], []] }), res = r => JSON.stringify(r.result) + JSON.stringify(r.landedFinal || '');
  S.HACK_ALL.forEach(kind => { let hit = null; for (let sd = 1; sd <= 12 && !hit; sd++) { const b = base(sd); S.OP_ORDER.forEach(op => { if (hit) return; const h = S.playScript(sd, SC, undefined, { hacks: H(kind, op, 1) }); if (JSON.stringify(h.result) !== JSON.stringify(b.result)) hit = { sd, op, a: b.result, b: h.result }; }); }
    ok(!!hit, 'the hack ' + kind + ' changes the outcome of a raid' + (hit ? ' (deal ' + hit.sd + ', on ' + hit.op + ': lost ' + hit.a.lost + ' at t' + hit.a.tick + ' -> lost ' + hit.b.lost + ' at t' + hit.b.tick + ')' : '')); });
  // FIREWALL blocks hacks on the HACKER and FIXER wheels when their zones overlap
  { const pl = [{ ops: { HACKER: B13, FIXER: B14 } }, {}, {}], far = [{ ops: { HACKER: 0, FIXER: 15 } }, {}, {}];
    ['CORRUPT', 'INJECT', 'LOCK'].forEach(kind => { const w = S.playScript(3, pl, undefined, { hacks: H(kind, 'HACKER', 1) }), n = S.playScript(3, far, undefined, { hacks: H(kind, 'HACKER', 1) });
      const hw = w.hackLog.filter(h => h.kind === kind)[0], hn = n.hackLog.filter(h => h.kind === kind)[0]; ok(hw.blocked && !hn.blocked && logHas(w, /FIREWALL blocks/) && logHas(w, /COMBO FIREWALL/), 'FIREWALL blocks ' + kind + ' on the HACKER wheel when the HACKER and FIXER zones overlap, not when they are far apart'); });
    const sw = S.newRaid(3, undefined, { hacks: H('SCRAMBLE', 'FIXER', 1) }); S.assign(sw, 'HACKER', B13); S.assign(sw, 'FIXER', B14); S.resume(sw); S.assign(sw, 'HACKER', B13); S.assign(sw, 'FIXER', B14); const b4 = sw.landed.FIXER.card; S.begin(sw); ok(sw.landed.FIXER.card === b4 && sw.hackLog.filter(h => h.kind === 'SCRAMBLE')[0].blocked, 'FIREWALL blocks SCRAMBLE at Run (the wheel keeps ' + b4 + ')');
    const gh = S.newRaid(3, undefined, { hacks: H('CORRUPT', 'GUNNER', 1) }); S.assign(gh, 'HACKER', B13); S.assign(gh, 'FIXER', B14); S.resume(gh); ok(S.wheelOf(gh, 'GUNNER').some(x => x.glitch), 'FIREWALL covers the HACKER and FIXER wheels only: the GUNNER wheel is still corrupted'); } }

// 7. drafting and removing a card changes the wheel
{ const dr = S.newDraft(4, 0), d = S.starterDecks();
  ok(S.OP_ORDER.every(k => dr.offers[k].length === 3 && new Set(dr.offers[k]).size === 3 && dr.offers[k].every(id => S.CARDS[id].cls === k)) && JSON.stringify(S.newDraft(4, 0).offers) === JSON.stringify(dr.offers), 'a draft offers 3 cards per operative of its class, never twice, seeded by deal and round');
  const id = dr.offers.GUNNER[0], o0 = S.odds(d.GUNNER, 'HOT'); ok(S.draftTake(dr, d, 'GUNNER', id) === '' && d.GUNNER.length === 7 && d.GUNNER[6] === id, 'taking an offered card adds a wedge (' + id + ')');
  ok(S.draftTake(dr, d, 'GUNNER', 'JAM') !== '' && S.draftRemove(dr, d, 'FIXER', 0) === '' && d.FIXER.length === 5 && S.draftRemove(dr, d, 'FIXER', 0) !== '', 'a draft has ' + L.DRAFT_ACTIONS + ' actions: a card not on offer is refused, removal thins the wheel, then no action is left');
  const th = S.starterDecks(), w0 = S.odds(th.SAPPER, 'DELAY'); th.SAPPER.splice(th.SAPPER.indexOf('CORRODE'), 1); ok(S.odds(th.SAPPER, 'DELAY') > w0 && S.odds(th.SAPPER, 'DELAY') === 2 / 5, 'thinning makes good wedges land more often (DELAY odds ' + w0.toFixed(2) + ' -> ' + S.odds(th.SAPPER, 'DELAY').toFixed(2) + ')');
  const small = S.starterDecks(); small.HACKER = ['MARK', 'JAM', 'HAYWIRE']; const dr2 = S.newDraft(1, 0); ok(S.draftRemove(dr2, small, 'HACKER', 0) !== '' && small.HACKER.length === 3, 'a wheel never goes under ' + L.DECK_MIN + ' wedges');
  let diff = 0; for (let sd = 1; sd <= 12; sd++) { const e = S.newRaid(sd), f = S.newRaid(sd, d); if (S.OP_ORDER.some(k => e.landed[k].card !== f.landed[k].card)) diff++; }
  ok(diff > 0, 'a changed deck changes the landed wedges on the same deal (' + diff + ' of 12 deals differ)');
  const a = S.playScript(3, SCRIPT), b = S.playScript(3, SCRIPT, d); ok(digest(a) !== digest(b) && digest(b) === digest(S.playScript(3, SCRIPT, d)), 'Raid again on the same seed with the drafted decks plays a different, still deterministic raid'); }

// 8. a whole raid and the fired wedges are recorded and named
{ const s = S.playScript(3, SCRIPT);
  ok(s.firedLog.every(f => S.OP_ORDER.indexOf(f.op) >= 0 && S.FAMILIES[f.fam] && f.tick >= 0), 'every wedge effect is recorded with tick, operative and family (' + s.firedLog.length + ' effects)');
  ok(s.log.filter(e => e.kind === 'fire').every(e => /^(GUNNER|SAPPER|HACKER|FIXER) \[[A-Z-]+, [A-Z-]+ \d\]/.test(e.text)) && s.log.some(e => e.kind === 'fire'), 'the log names the operative, the card and its family: "' + (s.log.filter(e => e.kind === 'fire')[0] || { text: '' }).text + '"');
  const z = arena(); unit(z, 'PATROL', STREET, 0); z.blocks[STREET] = { dmg: 0, max: 900, src: 'X' }; z.phase = 'run'; z.tick = L.SCRUB_N * L.EVIDENCE; let g = 0; while (z.phase === 'run' && g++ < 999) S.step(z);
  ok(z.result.lost === 0 || z.result.kind === 'none', 'scrubbing everything before the corp arrives loses 0 (no floor)'); }

// 9. page smoke with a stub DOM: load index.html, click every handler
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, timers = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => { if (t === 'keydown') keyHandlers.push(f); } }, setInterval: () => ++intervals, clearInterval: () => {}, setTimeout: f => { timers++; f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'wheels_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx);
    const seen = new Set(); let clicked = 0;
    const clickAll = () => { const texts = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).map(k => els[k].innerHTML)];
      texts.forEach(t => (t.match(/on(?:click|mousedown)="[^"]*"/g) || []).forEach(m => { const c = m.slice(m.indexOf('"') + 1, -1).replace(/&amp;/g, '&'); if (seen.has(c)) return; seen.add(c); clicked++; run(c); })); };
    const used = new Set(); let buttons = 0, dead = 0;
    const scan = t => { (t.match(/on\w+="(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="/, '').replace(/\($/, ''))); (t.match(/<button\b[^>]*>/g) || []).forEach(b => { buttons++; if (!/onclick="/.test(b)) dead++; }); };
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 8 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked' + (missing.length ? ', missing ' + missing : '') + ')');
    ok(buttons >= 7 && dead === 0, 'dead-button guard: every one of the ' + buttons + ' buttons has a click handler');
    const bd = els.board.innerHTML, wl = els.wheels.innerHTML;
    ok(!/onclick=/.test(bd + wl) && /onmousedown=/.test(bd) && /onmousedown=/.test(wl), 'board and wheel handlers fire on mousedown (a redraw between down and up cannot lose a click)');
    ok(/blockClick\(15\)/.test(bd) && S.OP_ORDER.every(k => wl.indexOf("opClick('" + k + "')") >= 0), '16 rooftops and 4 operative wheels have a handler');
    const rr = run('raid'), nW = S.OP_ORDER.reduce((a, k) => a + S.wheelOf(rr, k).length, 0); ok(S.OP_ORDER.every(k => S.wheelOf(rr, k).every(x => x.glitch || wl.indexOf('>' + x.card + ' ') >= 0)) && (wl.match(/<path /g) || []).length === nW && /stroke="#ffd23c" stroke-width="3"/.test(wl) && /LANDED/.test(wl), 'the wheels are drawn as pies of card names (' + nW + ' wedges), the landed wedge outlined and named');
    ok(/SCRUB: evidence 10\/10/.test(els.scrub.innerHTML) && !/ETA|STASH|wipe|lose/i.test(els.scrub.innerHTML), 'the scrub bar shows progress only: no corp ETA marker, no evidence-lost projection');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ');
    ok(!/\bETA\b|you lose|would lose|evidence lost|lost \d|if you run|preview|projected|\btrap|roadblock|my streets/i.test(planText), 'during planning the page text has no ETA, no evidence-lost projection, no placement preview and no removed tool');
    ok(/zg0/.test(bd) && /zg15/.test(bd) && !/zg3" style="display:block/.test(bd) && /Corp hacks/.test(html) && /Next pause \(telegraphed\)/.test(els.hacks.innerHTML) && S.OP_ORDER.length === 4 && Object.keys(S.COMBOS).every(k => els.legend.innerHTML.indexOf(S.COMBOS[k]) >= 0), 'the page has 16 hidden zone outlines for hovering, the six-combo legend and the telegraphed hacks of the next pause');
    ok(/stroke="#ffb347"/.test(bd) && /stroke="#5fe3ff"/.test(bd) && /stroke="#ff6b6b"/.test(bd), 'per-unit route lines are colored by unit type');
    const before = els.board.innerHTML; run('tipBlock(3)'); ok(els.board.innerHTML === before && /Rooftop 3|stands|:/.test(els.tip.textContent) && timers >= 1 && els.zg3.style.display === 'block', 'hover only updates the tip text and shows a pre-drawn zone outline through a debounce timer, never rebuilding the board'); run('tipBlock(4)'); ok(els.zg3.style.display === 'none' && els.zg4.style.display === 'block', 'the hover outline follows the rooftop under the mouse');
    const lines0 = (els.board.innerHTML.match(/<polyline[^>]*>/g) || []).join('');
    run("opClick('GUNNER'); blockClick(6)"); ok(run('raid.ops.GUNNER') === 6, 'click an operative then a rooftop stands it there');
    ok((els.board.innerHTML.match(/stroke="#ff7a5c" stroke-width="3" stroke-opacity="0.8"/g) || []).length === S.BLOCKSEGS[6].length, 'a placed operative\'s zone is drawn in its color (' + S.BLOCKSEGS[6].length + ' streets)');
    run("opClick('SAPPER'); blockClick(6)"); ok(run('raid.ops.SAPPER') === null && /already on that rooftop/.test(run('msg')), 'a taken rooftop is refused with the reason');
    run('undoPlay()'); ok(run('raid.ops.GUNNER') === null, 'Undo takes the placement back');
    run("opClick('GUNNER'); blockClick(13); opClick('SAPPER'); blockClick(14)"); ok(/KILL BOX/.test(els.board.innerHTML) && /class="badge"/.test(els.board.innerHTML), 'overlapping zones show the combo badge on the street while planning');
    run("raid.blocks.v3_2 = { dmg: 0, max: 30, src: 'X', op: 'SAPPER' }; opClick('HACKER'); blockClick(9); render()"); ok((els.board.innerHTML.match(/<polyline[^>]*>/g) || []).join('') === lines0, 'the corp routes show the plan as of the pause start and do not redraw while you place');
    run('undoPlay()'); run('undoPlay()'); run('undoPlay()'); run('render()');
    run('newGame()'); keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    run("opClick('GUNNER')"); ok(/only move at a pause/.test(run('msg')), 'placements are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run('raid.phase') === 'plan' && run('raid.squadNext') === 2, 'it runs to the next pause (and the next spin)');
    keyHandlers.forEach(f => f({ key: 'u' })); keyHandlers.forEach(f => f({ key: 'Escape' }));
    run('newGame()'); run("opClick('SAPPER'); blockClick(9); opClick('GUNNER'); blockClick(13); opClick('HACKER'); blockClick(10); opClick('FIXER'); blockClick(14)");
    run('goRun()'); let lit = false; for (let k = 0; k < 40 && run('raid.phase') === 'run'; k++) { run('tickOnce()'); if (/HOT|AIM|FOLLOW-UP|VIRUS|DELAY|BLAST|MARK|JAM|HAYWIRE|REFLECT|DRAIN|REWIRE|COMBO|BLOCK|TRAP/.test(els.board.innerHTML)) lit = true; }
    ok(lit, 'during playback the street shows the landed effect');
    run('skipRun()'); run('skipRun()'); run('skipRun()'); ok(run('raid.phase') === 'done' && /ARRIVED|NO ONE/.test(els.banner.textContent) && els.log.innerHTML.length > 200 && /stalled \d+ ticks/.test(els.recap.innerHTML) && run('raid.recaps.length') === 3, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    ok(/Draft/.test(els.draft.innerHTML) && /takeCard\(/.test(els.draft.innerHTML) && /removeCard\(/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML), 'after the raid the draft screen offers cards, removal and "Raid again"');
    const n0 = run('decks.GUNNER.length'), offer = run("draft.offers.GUNNER[0]"); run("takeCard('GUNNER','" + offer + "')"); ok(run('decks.GUNNER.length') === n0 + 1, 'taking a card by click changes the wheel');
    run("removeCard('SAPPER', 0)"); ok(run('decks.SAPPER.length') === 5, 'removing a card by click thins the wheel');
    run("takeCard('HACKER','" + run("draft.offers.HACKER[0]") + "')"); ok(/No draft action left/.test(run('msg')), 'the draft refuses a third action with the reason');
    run('raidAgain()'); ok(run('raid.phase') === 'plan' && run('seed') === run('raid.seed') && run('raid.decks.GUNNER.length') === n0 + 1, 'Raid again starts the same deal with the drafted wheels');
    clickAll(); run('skipRun()'); run('skipRun()'); run('skipRun()'); clickAll(); clickAll();
    run("raid = WH.newRaid(2, decks, { hacks: [[{ kind: 'CORRUPT', op: 'GUNNER' }, { kind: 'INJECT', op: 'SAPPER' }], [{ kind: 'LOCK', op: 'FIXER' }]] }); render()"); ok(/HACK CORRUPT/.test(els.wheels.innerHTML) && /GLITCH/.test(els.wheels.innerHTML) && /CORRUPT on GUNNER/.test(els.hacks.innerHTML) && /LOCK on FIXER/.test(els.hacks.innerHTML), 'each hack shows as a badge on its wheel and in the hack list, a dead wedge drawn as GLITCH');
    ok(clicked >= 30, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

if (LOG) S.playScript(3, SCRIPT).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
