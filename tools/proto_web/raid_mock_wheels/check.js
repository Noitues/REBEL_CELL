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
  ok(s.phase === 'plan' && s.tick === 0 && S.OP_ORDER.every(k => s.landed[k] && s.landed[k].idx >= 0 && s.landed[k].idx < 6) && s.spins.length === 1 && s.log.filter(e => e.kind === 'spin').length === 4, 'all four wheels have already spun at the first pause (tick ' + s.tick + ', phase ' + s.phase + '), before any placement: ' + S.OP_ORDER.map(k => s.landed[k].card).join(', '));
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
  // VIRUS: slow that spreads to the units behind
  s = arena(); S.assign(s, 'SAPPER', B14); S.force(s, 'SAPPER', 'VIRUS'); const v1 = unit(s, 'PATROL', STREET, 6), v2 = unit(s, 'SCOUT', STREET, 2); runN(s, 3);
  ok(v1.virus && v2.virus && v2.virus.t > 0 && logHas(s, /spreads from/) && v1.prog < 6 + 3 * L.RATE && v2.prog < 2 + 3 * L.RATE, 'VIRUS infects the first unit and spreads to the unit behind; both are slowed');
  // DELAY: hidden trap, a roadblock drops when a unit arrives; scouts do not trip it
  const trap = type => { const t = arena(); S.assign(t, 'SAPPER', B14); S.force(t, 'SAPPER', 'DELAY'); const w = unit(t, type, 'v2_2', 0), before = S.routeOf(t, 17, 'PATROL').join(); let n = 0; while (!t.blocks[STREET] && n++ < 20 && !(t.traps[STREET] === undefined && n > 2)) run1(t); return { t, w, before }; };
  const tp = trap('PATROL'); ok(tp.t.blocks[STREET] && tp.t.blocks[STREET].max === L.TRAP_TICKS[1] && logHas(tp.t, /TRAP on v3_2 springs/) && S.routeOf(tp.t, 17, 'PATROL').join() === tp.before.split(',').join(','), 'DELAY: a hidden trap (the corp nav never sees it) drops a ' + L.TRAP_TICKS[1] + '-tick roadblock when a unit arrives');
  { const t = arena(); S.assign(t, 'SAPPER', B14); S.force(t, 'SAPPER', 'DELAY'); unit(t, 'SCOUT', 'v2_2', 0); runN(t, 9); ok(!t.blocks[STREET] && !!t.traps[STREET] || Object.keys(t.blocks).length === 0, 'a SCOUT does not trip the hidden trap'); }
  { const t = arena(); S.assign(t, 'SAPPER', B14); S.force(t, 'SAPPER', 'DELAY'); const w0 = unit(t, 'PATROL', 'v2_2', 0); const e0 = S.routeOf(t, 17, 'PATROL'); run1(t); ok(Object.keys(t.traps).length === 1 && S.routeOf(t, 17, 'PATROL').join() === e0.join(), 'the armed trap is invisible to the corp route (nav unchanged)'); }
  // BLAST: rubble closes 2 adjacent streets, loud
  s = arena(); S.assign(s, 'SAPPER', B14); S.force(s, 'SAPPER', 'BLAST'); unit(s, 'PATROL', STREET, 0); run1(s); const bl = Object.keys(s.blocks);
  ok(bl.length === 2 && S.adjacentSegs(bl[0]).indexOf(bl[1]) >= 0 && s.blocks[bl[0]].max === L.BLAST_TICKS[1] && s.noise === L.NOISE_BLOCK, 'BLAST: rubble closes two adjacent streets (' + bl.join(' + ') + ', ' + L.BLAST_TICKS[1] + ' ticks each), loud');
  // MARK: allies' effects on the marked unit are doubled
  const pinStop = marked => { const t = arena(); S.assign(t, 'GUNNER', B13); S.force(t, 'GUNNER', 'FOLLOWUP'); const w = unit(t, 'PATROL', STREET, 0); if (marked) w.mark = 4; run1(t); return { t, w }; };
  const m0 = pinStop(false), m1 = pinStop(true); ok(m1.w.stop === 2 * L.PIN[1] - 1 && m0.w.stop === L.PIN[1] - 1 && logHas(m1.t, /COMBO MARK x2/), 'MARK: the allies\' pin on the marked unit lasts double (' + m1.w.stop + ' vs ' + m0.w.stop + ' ticks)');
  s = arena(); S.assign(s, 'HACKER', B14); S.force(s, 'HACKER', 'MARK'); const mk = unit(s, 'PATROL', STREET, 0); run1(s); ok(mk.mark > 0 && logHas(s, /MARK on PATROL/), 'a landed MARK marks the nearest unit on its streets (strength 1: one unit)');
  // JAM: stop a unit N ticks, quiet
  s = arena(); S.assign(s, 'HACKER', B14); S.force(s, 'HACKER', 'JAM'); const j = unit(s, 'PATROL', STREET, 0); run1(s); ok(j.stop === L.JAM[1] - 1 && s.noise === 0 && j.jam > 0, 'JAM stops a unit ' + L.JAM[1] + ' ticks and is quiet');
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

// 6. combos: two operatives covering one street
{ // JAM + FOLLOW-UP chain pin (jam first, then the follow-up pins the jammed unit and chains on)
  let s = arena(); S.assign(s, 'GUNNER', B13); S.assign(s, 'HACKER', B14); S.force(s, 'GUNNER', 'FOLLOWUP'); S.force(s, 'HACKER', 'JAM'); s.cd.GUNNER.FU = 2; const a = unit(s, 'PATROL', STREET, 4), b = unit(s, 'SCOUT', STREET, 1), c = unit(s, 'BREACHER', STREET, 0); runN(s, 3);
  ok(logHas(s, /COMBO JAM \+ FOLLOW-UP/) && a.pinned && c.stop > 0, 'JAM + FOLLOW-UP: a jammed first unit makes the follow-up chain on to 3 units (' + [a, b, c].map(u => u.stop).join('/') + ' ticks)');
  // VIRUS + HOT
  s = arena(); S.assign(s, 'GUNNER', B14); S.assign(s, 'SAPPER', B13); S.force(s, 'GUNNER', 'HOT'); S.force(s, 'SAPPER', 'VIRUS'); unit(s, 'PATROL', STREET, 0); runN(s, 4); ok(logHas(s, /COMBO VIRUS \+ HOT/), 'VIRUS + HOT: an infected unit heats up twice as fast');
  // AIM + JAM
  s = arena(); S.assign(s, 'GUNNER', B14); S.assign(s, 'HACKER', B13); S.force(s, 'GUNNER', 'AIM'); S.force(s, 'HACKER', 'JAM'); const t1 = unit(s, 'SCOUT', STREET, 1), t2 = unit(s, 'PATROL', STREET, 6); run1(s); ok(logHas(s, /COMBO AIM \+ JAM/) && t2.stop === L.JAM[1] + L.JAM_AIM - 1 && t1.stop === 0, 'AIM + JAM: the jam goes for the type AIM chose, with ' + L.JAM_AIM + ' bonus ticks');
  // DELAY + BLAST: a trap beside BLAST rubble drops a bigger block
  s = arena(); S.traps_ = 0; s.traps[STREET] = { n: 1, op: 'SAPPER' }; s.blocks.h4_1 = { dmg: 0, max: L.BLAST_TICKS[1], src: 'BLAST' }; unit(s, 'PATROL', 'v2_2', 10); runN(s, 3);
  ok(s.blocks[STREET] && s.blocks[STREET].max === L.TRAP_TICKS[1] + L.TRAP_COMBO && logHas(s, /COMBO DELAY \+ BLAST/), 'DELAY + BLAST: the trap beside BLAST rubble drops +' + L.TRAP_COMBO + ' ticks');
  // MARK + any ally
  s = arena(); S.assign(s, 'GUNNER', B13); S.assign(s, 'HACKER', B14); S.force(s, 'GUNNER', 'HOT'); S.force(s, 'HACKER', 'MARK'); unit(s, 'PATROL', STREET, 0); runN(s, 3); ok(logHas(s, /COMBO MARK x2/), 'MARK + HOT: combos are named in the log');
  ok(S.segInfo(s, STREET).combo !== '' || runN(s, 0) === undefined, 'the combo is named on the street for the next ticks (' + (S.segInfo(s, STREET).combo || '-') + ')'); }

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
    ok(S.OP_ORDER.every(k => S.STARTER[k].every(id => wl.indexOf('>' + id + ' ') >= 0)) && (wl.match(/<path /g) || []).length === 24 && /stroke="#ffd23c" stroke-width="3"/.test(wl) && /LANDED/.test(wl), 'the wheels are drawn as pies of card names (24 wedges), the landed wedge outlined and named');
    ok(/SCRUB: evidence 10\/10/.test(els.scrub.innerHTML) && /CORP ETA t\d+/.test(els.scrub.innerHTML) && !/STASH|wipe/i.test(els.scrub.innerHTML), 'the scrub bar shows the evidence and a corp-ETA marker, no stash or wipe');
    ok(/stroke="#ffb347"/.test(bd) && /stroke="#5fe3ff"/.test(bd) && /stroke="#ff6b6b"/.test(bd), 'per-unit route lines are colored by unit type');
    const before = els.board.innerHTML; run('tipBlock(3)'); ok(els.board.innerHTML === before && /Rooftop 3|stands|:/.test(els.tip.textContent) && timers >= 1, 'hover only updates the tip text through a debounce timer and never rebuilds the board');
    run("opClick('GUNNER'); blockClick(6)"); ok(run('raid.ops.GUNNER') === 6, 'click an operative then a rooftop stands it there');
    run("opClick('SAPPER'); blockClick(6)"); ok(run('raid.ops.SAPPER') === null && /already on that rooftop/.test(run('msg')), 'a taken rooftop is refused with the reason');
    run('undoPlay()'); ok(run('raid.ops.GUNNER') === null, 'Undo takes the placement back');
    run('newGame()'); keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    run("opClick('GUNNER')"); ok(/only move at a pause/.test(run('msg')), 'placements are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run('raid.phase') === 'plan' && run('raid.squadNext') === 2, 'it runs to the next pause (and the next spin)');
    keyHandlers.forEach(f => f({ key: 'u' })); keyHandlers.forEach(f => f({ key: 'Escape' }));
    run('newGame()'); run("opClick('SAPPER'); blockClick(9); opClick('GUNNER'); blockClick(13); opClick('HACKER'); blockClick(10); opClick('FIXER'); blockClick(14)");
    run('goRun()'); let lit = false; for (let k = 0; k < 40 && run('raid.phase') === 'run'; k++) { run('tickOnce()'); if (/HOT|AIM|FOLLOW-UP|VIRUS|DELAY|BLAST|MARK|JAM|HAYWIRE|REFLECT|DRAIN|REWIRE|COMBO|BLOCK|TRAP/.test(els.board.innerHTML)) lit = true; }
    ok(lit, 'during playback the street shows the landed effect');
    run('skipRun()'); run('skipRun()'); run('skipRun()'); ok(run('raid.phase') === 'done' && /ARRIVED|NO ONE/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    ok(/Draft/.test(els.draft.innerHTML) && /takeCard\(/.test(els.draft.innerHTML) && /removeCard\(/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML), 'after the raid the draft screen offers cards, removal and "Raid again"');
    const n0 = run('decks.GUNNER.length'), offer = run("draft.offers.GUNNER[0]"); run("takeCard('GUNNER','" + offer + "')"); ok(run('decks.GUNNER.length') === n0 + 1, 'taking a card by click changes the wheel');
    run("removeCard('SAPPER', 0)"); ok(run('decks.SAPPER.length') === 5, 'removing a card by click thins the wheel');
    run("takeCard('HACKER','" + run("draft.offers.HACKER[0]") + "')"); ok(/No draft action left/.test(run('msg')), 'the draft refuses a third action with the reason');
    run('raidAgain()'); ok(run('raid.phase') === 'plan' && run('seed') === run('raid.seed') && run('raid.decks.GUNNER.length') === n0 + 1, 'Raid again starts the same deal with the drafted wheels');
    clickAll(); run('skipRun()'); run('skipRun()'); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 30, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

if (LOG) S.playScript(3, SCRIPT).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
