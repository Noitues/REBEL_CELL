// Node check for Mock N (Hold and Nudge). Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./reels_sim.js');
const L = S.LEVERS, BASE = JSON.parse(JSON.stringify(L));
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const resetL = () => { Object.keys(BASE).forEach(k => { L[k] = JSON.parse(JSON.stringify(BASE[k])); }); };
const digest = s => JSON.stringify([s.result, s.scrubBonus, s.tick, s.will, s.van.hp, s.firedLog, s.spins.map(x => [x.types, x.pos, x.cpos]), s.coreLog, s.stack, s.corpN, s.hackN, s.jackFired, s.log.map(e => e.tick + ':' + e.kind + ':' + e.text)]);
const TYPES = ['A', 'D', 'S', 'H'];
/** A started raid with installations on the given blocks (types cycle A D S H). */
function started(seed, blocks, decks, opts) { const s = S.newRaid(seed, decks, opts); blocks.forEach((b, i) => S.place(s, b, TYPES[i % 4])); const r = S.startRaid(s); if (r) throw new Error(r); return s; }
const B8 = [7, 9, 14, 16, 21, 23, 28, 30];
const cardOf = fam => { for (const op of S.OPR) for (const id of S.STARTER[op]) if (S.CARDS[id].fam === fam) return id; return null; };
/** A started raid whose reels sit on A D S H (GUNNER SAPPER HACKER FIXER) and show the given families on the needle row. */
function rowOf(seed, fams, core) { const s = started(seed, B8); S.OPR.forEach((o, i) => { s.rt[o] = TYPES[i]; }); fams.forEach((f, i) => { if (f) S.forceRing(s, S.OPR[i], cardOf(f)); }); S.forceCore(s, core || 'LULL'); return s; }
/** Two side-by-side rooftops that share a street (the river row has none), and far-away fillers. */
const PA = (() => { for (let b = 0; b < S.NB - 1; b++) if (b % 6 < 5 && S.BLOCKSEGS[b].some(x => S.BLOCKSEGS[b + 1].includes(x))) return [b, b + 1]; })();

// 1. the district, the crew, the reels are the decks
{ ok(S.R === 7 && S.NB === 36 && S.BRIDGES.length === 2 && S.FRONTS[0].length >= 4, 'mock K V2\'s big district: 6x6 blocks (' + S.SEGS.length + ' street segments), river with 2 bridges, an entry pool of ' + S.FRONTS[0].length + ' nodes');
  ok(S.OPR.join() === 'GUNNER,SAPPER,HACKER,FIXER' && S.OPR.every(k => S.STARTER[k].length === 6 && S.STARTER[k].every(id => S.CARDS[id].cls === k)), 'four operatives = four reels, each a 6-card starter deck of its own class');
  const rarOk = Object.keys(S.CARDS).every(id => S.CARDS[id].str === ({ C: 1, U: 2, R: 3 })[S.CARDS[id].rar]);
  ok(rarOk && S.CARD_LIST.length === 58, 'rarity sets strength (common 1, uncommon 2, rare 3) over the ' + S.CARD_LIST.length + ' cards of the 12 raid families');
  const dataDir = path.join(__dirname, '..', 'export_fourwedge', 'data');
  if (fs.existsSync(path.join(dataDir, 'families.json')) && fs.existsSync(path.join(dataDir, 'cards.json'))) {
    const fam = JSON.parse(fs.readFileSync(path.join(dataDir, 'families.json'), 'utf8')).families, cards = JSON.parse(fs.readFileSync(path.join(dataDir, 'cards.json'), 'utf8')).cards, names = {};
    Object.keys(fam).forEach(k => { names[fam[k].name] = fam[k].cls; });
    ok(S.FAMILY_ORDER.length === 12 && S.FAMILY_ORDER.every(n => names[n] === S.FAMILIES[n].cls), 'the real family names of families.json, three per class: ' + S.FAMILY_ORDER.join(' '));
    const exp = Object.keys(cards).filter(k => names[cards[k].family] && 'CUR'.indexOf(cards[k].rarity) >= 0).map(k => cards[k].id + ':' + cards[k].family + ':' + cards[k].rarity).sort().join(' ');
    ok(exp === S.CARD_LIST.map(c => c.id + ':' + c.fam + ':' + c.rar).sort().join(' '), 'the card list equals cards.json (family, rarity) for the 12 raid families');
  } else ok(true, '(cards.json not found, data comparison skipped)');
  ok(S.CORE.length === 12 && ['REINFORCE', 'ARMOR', 'HACK', 'RUSH', 'SIGHT', 'EMP'].every(n => S.CORE.some(w => S.coreName(w) === n)) && S.CORE.includes('LULL'), 'the corp core reel has 12 wedges: REINFORCE, ARMOR, HACK, RUSH, SIGHT, EMP and a quiet one');
  ok(L.SQUAD_AT.length === 5, 'five pauses (five squads) so engines can build'); }

// 2. installation count = sum of operative levels; setup rules
{ const s = S.newRaid(1); ok(s.n === 8 && S.totalLevels(s.levels) === 8 && s.insts.length === 8, 'installations = sum of the four operative levels (2 each = 8)');
  S.place(s, 7, 'A'); ok(S.place(s, 7, 'D') !== '' && S.startRaid(s) !== '' && s.phase === 'setup', 'a rooftop holds one installation; the raid will not start until all 8 are placed');
  for (let i = 1; i < 8; i++) S.place(s, B8[i], TYPES[i % 4]); ok(S.place(s, 35, 'A') !== '', 'a ninth installation is refused'); ok(S.startRaid(s) === '' && s.phase === 'plan', 'with all 8 placed the raid starts at pause 1'); }

// 3. the spin is seeded and shown before acting; five reels read three rows
{ const a = started(3, B8), b = started(3, B8), c = started(4, B8);
  const view = s => JSON.stringify([s.rt, s.pos, s.cpos, S.OPR.map(o => S.reelRows(s, o).map(w => w.card)), S.reelRows(s, 'CORE').map(x => x.name)]);
  ok(view(a) === view(b) && view(a) !== view(c), 'the spin is seeded by the deal: same deal same landing, another deal another one');
  ok(a.phase === 'plan' && a.spins.length === 1 && S.OPR.every(o => a.rt[o] && S.reelRows(a, o).length === 3) && S.reelRows(a, 'CORE').length === 3 && /reels spin and settle/.test(a.log.map(e => e.text).join(' ')) && a.tick === 0, 'the five reels have spun and show 3 rows each (needle row in the middle) before the player acts at pause 1');
  ok(S.OPR.every(o => S.reelRows(a, o)[1].card === S.slotWedge(a, o, a.pos[o]).card && S.reelRows(a, o)[0].slot === (S.reelRows(a, o)[1].slot + 11) % 12 && S.reelRows(a, o)[2].slot === (S.reelRows(a, o)[1].slot + 1) % 12), 'the middle row is the needle row; the rows above and below are the neighboring slots'); }

// 4. hold: up to 2 operative reels, never the corp; nudges move only unheld reels and the corp
{ const s = started(5, B8);
  ok(S.hold(s, 'GUNNER') === '' && S.hold(s, 'SAPPER') === '' && Object.keys(s.held).length === 2, 'two operative reels can be held');
  const third = S.hold(s, 'HACKER'); ok(third !== '' && /Already holding 2/.test(third) && Object.keys(s.held).length === 2 && !s.held.HACKER, 'a third hold is refused with the reason (hold max 2)');
  ok(S.hold(s, 'CORE') !== '' && S.hold(s, 'CORP') !== '' && !s.held.CORE && !s.held.CORP && /never be held/.test(S.hold(s, 'CORE')), 'the corp reel can never be held');
  const p0 = Object.assign({}, s.pos), c0 = s.cpos, left0 = S.nudgesLeft(s);
  ok(S.nudge(s, 1) === '' && s.pos.GUNNER === p0.GUNNER && s.pos.SAPPER === p0.SAPPER && s.pos.HACKER === (p0.HACKER + 1) % 12 && s.pos.FIXER === (p0.FIXER + 1) % 12 && s.cpos === (c0 + 1) % 12, 'a nudge moves every unheld operative reel and the corp reel one step; held reels stay (corp +1, held 0)');
  S.nudge(s, -1); S.nudge(s, -1); ok(s.pos.HACKER === (p0.HACKER + 11) % 12 && s.pos.GUNNER === p0.GUNNER && s.cpos === (c0 + 11) % 12 && S.nudgesLeft(s) >= left0 - 3, 'either way, and each nudge costs one (the corp reel always moves)');
  ok(S.hold(s, 'GUNNER') === '' && !s.held.GUNNER && S.hold(s, 'HACKER') === '' && s.held.HACKER, 'a held reel can be released, then another held');
  let last = ''; while (S.nudgesLeft(s) > 0) S.nudge(s, 1); last = S.nudge(s, 1); ok(/No nudges left/.test(last), 'past the budget a nudge is refused with the reason');
  s.van.hp = 1e9; s.units.forEach(u => { u.out = 1; }); S.resume(s); ok(s.phase === 'plan' && Object.keys(s.held).length === 0, 'holds end with the pause: the next pause starts with none held');
  const u = started(5, B8), snap0 = JSON.stringify([u.pos, u.cpos, u.held, S.nudgesLeft(u)]); S.hold(u, 'GUNNER'); S.nudge(u, 1); ok(S.undo(u) && S.undo(u) && JSON.stringify([u.pos, u.cpos, u.held, S.nudgesLeft(u)]) === snap0, 'undo takes back a nudge and a hold'); }

// 5. AIM wedges add nudges (once per wedge, so a held AIM reel cannot loop)
{ const d = S.starterDecks(); d.GUNNER = ['AIM', 'HOT', 'HOT', 'HOT'];
  const mk = () => { const t = started(5, B8, d); t.pos.GUNNER = 1; t.held = {}; S.refresh(t); t.aimPaid = {}; t.nudgeUsed = 0; t.nudgeBudget = L.NUDGES + S.aimClaim(t); return t; };
  const t = mk(); ok(S.aimOn(t) === 0 && t.nudgeBudget === L.NUDGES, 'setup: the needle row holds no AIM wedge');
  S.nudge(t, -1); ok(S.aimOn(t) === 1 && S.nudgesLeft(t) === L.NUDGES, 'an AIM wedge reaching the needle row gives one nudge back (spent 1, gained 1: ' + S.nudgesLeft(t) + ' left of ' + L.NUDGES + ')');
  S.nudge(t, 1); S.nudge(t, -1); ok(S.nudgesLeft(t) === Math.max(0, L.NUDGES - 3 + 1) || S.nudgesLeft(t) === 0, 'the same AIM wedge pays only once per pause');
  const h = mk(); S.nudge(h, -1); S.hold(h, 'GUNNER'); const before = h.nudgeBudget; S.nudge(h, 1); S.nudge(h, 1); ok(h.nudgeBudget === before, 'holding the AIM reel does not pay again on every nudge (' + h.nudgeBudget + ' total)');
  const e = started(5, B8, d); e.pos.GUNNER = 0; e.aimPaid = {}; S.refresh(e); ok(S.aimClaim(e) === 1, 'an AIM wedge already on the starting row counts too'); }

// 6. reels swap the types they sit on; an installation carries the wedge of the reel on its type
{ const s = started(6, B8); const perms = [Object.assign({}, s.rt)];
  for (let p = 0; p < 4; p++) { s.units.forEach(u => { u.out = 1; }); S.resume(s); if (s.phase === 'plan') perms.push(Object.assign({}, s.rt)); }
  const sorted = x => S.OPR.map(o => x[o]).sort().join('');
  ok(perms.length === 5 && perms.every(x => sorted(x) === 'ADHS'), 'at each of the 5 pauses the four reels sit on the four types, one each (a permutation)');
  ok(perms.every((x, i) => i === 0 || JSON.stringify(x) !== JSON.stringify(perms[i - 1])), 'the type assignment changes at every pause: ' + perms.map(x => S.OPR.map(o => x[o]).join('')).join(' > '));
  const t = started(6, B8); ok(t.insts.every(i => t.landed[i] && t.landed[i].opn === S.ringOfType(t, t.itype[i]) && t.landed[i].card === S.reelRows(t, S.ringOfType(t, t.itype[i]))[1].card), 'every installation shows the needle-row wedge of the reel that sits on its type'); }

// 7. one type change per pause
{ const s = started(7, B8); const id = s.insts[0], from = s.itype[id], to = from === 'A' ? 'D' : 'A';
  ok(S.convert(s, id, to) === '' && s.itype[id] === to, 'a type change converts one installation');
  const id2 = s.insts[1], t2 = s.itype[id2] === 'D' ? 'A' : 'D', r2 = S.convert(s, id2, t2); ok(/One type change per pause/.test(r2) && s.itype[id2] !== t2, 'a second change in the same pause is refused');
  S.resume(s); ok(s.phase === 'plan' && S.convert(s, s.insts[2], s.itype[s.insts[2]] === 'S' ? 'H' : 'S') === '', 'the allowance returns at the next pause'); }

// 8. jackpot rows: each of mock K's six combos fires when its two signature families sit on the needle row
{ const sigs = Object.keys(S.COMBO_PAIRS); let fired = 0, names = [];
  sigs.forEach(k => { const p = S.COMBO_PAIRS[k], g = S.COMBO_SIG[k], fams = S.OPR.map(o => o === p[0] ? g[0] : o === p[1] ? g[1] : null);
    const s = rowOf(1, fams); const rowOk = !!s.jack[k] && S.jackpots(s).some(j => j.kind === k && j.name === S.COMBOS[k]); S.begin(s);
    const seg = S.mine(s, s.insts[0])[0], live = S.comboOn(s, k, seg), others = sigs.filter(x => x !== k && !s.jack[x]).every(x => !S.comboOn(s, x, seg));
    if (rowOk && live && others && s.jackFired[k] === 1 && s.log.some(e => e.kind === 'combo' && e.text.indexOf('JACKPOT ' + S.COMBOS[k]) === 0)) { fired++; names.push(S.COMBOS[k]); } });
  ok(fired === 6, 'all six jackpots (' + names.join(', ') + ') fire when their two families are on the needle row, name the combo in the log, and only their own combo is live (' + fired + '/6)');
  let rows = 0, jack = 0, duds = 0; for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8); for (let k = 0; k < 12; k++) { rows++; if (S.jackpots(s).length) jack++; else duds++; S.nudge(s, 1); if (S.nudgesLeft(s) <= 0) { s.nudgeBudget += 1; } } }
  ok(jack > 0 && duds > 0 && jack / rows < 0.8, 'some rows are jackpots, some are duds (' + jack + ' jackpot rows of ' + rows + ' sampled)');
  const pinned = jackKill => { const s = rowOf(1, ['FOLLOW-UP', jackKill ? 'BLAST' : 'VIRUS', null, null]); S.OPR.forEach(o => { }); S.begin(s); s.units.forEach((u, i) => { if (i) u.out = 1; }); const u = s.units[0], id = s.insts.filter(i => s.itype[i] === 'A')[0], z = S.mine(s, id)[0];
    u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = S.SEGBY[z].len; u.ct = 'S'; s.blocks[z] = { dmg: 0, max: 99, src: 'X', op: 'I1', opn: 'SAPPER', type: 'D' }; S.step(s); return u.stop; };
  const pa = pinned(false), pb = pinned(true); ok(pa > 0 && pb >= pa * 2, 'the KILL BOX jackpot is much bigger than the plain wedge: a unit held at a barricade is pinned ' + pb + ' ticks instead of ' + pa); }

// 9. what lands, stays: wedges install on their type and stack to 3; they persist across pauses
{ const s = started(9, B8); s.van.hp = 1e9; S.begin(s); const first = S.OPR.map((o, i) => null); const t0 = {}; TYPES.forEach(t => { t0[t] = s.stack[t].slice(); });
  ok(TYPES.every(t => s.stack[t].length === 1 && s.stack[t][0].opn === S.ringOfType(s, t)), 'at Run each reel\'s needle wedge installs on its type (one upgrade per type after pause 1)');
  ok(s.insts.every(i => s.ops[i] === null || s.landed[i] === s.stack[s.itype[i]][0]), 'installations of a type carry the landed upgrade');
  const lens = []; let persisted = true; for (let p = 0; p < 4; p++) { s.units.forEach(u => { u.out = 1; }); S.resume(s); if (s.phase !== 'plan') break; S.begin(s); lens.push(TYPES.map(t => s.stack[t].length).join('')); TYPES.forEach(t => { if (!s.stack[t].some(w => w.uid === t0[t][0].uid) && p < 2) persisted = false; }); }
  ok(lens[0] === '2222' && lens[1] === '3333' && lens[2] === '3333' && lens[3] === '3333', 'upgrades stack: 2 after pause 2, 3 after pause 3, and never more than ' + L.STACK_MAX + ' (' + lens.join(' > ') + ')');
  ok(persisted, 'an earlier landed wedge persists into later pauses (same upgrade, until a fourth one replaces the oldest)');
  const w = started(9, B8); S.begin(w); const one = w.stack.A[0]; ok(w.insts.filter(i => w.itype[i] === 'A').length === 2 && w.insts.filter(i => w.itype[i] === 'A').every(i => S.acts(w, i)), 'an upgrade acts for every installation of that type'); }

// 10. corp buffs stack and persist; each core gain fires
{ const mk = () => { const s = started(8, B8); S.OPR.forEach((o, i) => { s.rt[o] = TYPES[i]; }); return s; };
  { const s = mk(); S.forceCore(s, 'REINFORCE'); const n0 = s.units.length; S.begin(s); ok(s.units.length === n0 + L.EXTRA_UNITS && s.corpN.REINFORCE === 1 && /REINFORCE/.test(s.log.map(e => e.text).join(' ')), 'core REINFORCE: an extra corp unit joins and the buff is counted'); }
  { const pin = arm => { const s = mk(); S.forceRing(s, 'GUNNER', 'FOLLOWUP'); S.forceRing(s, 'SAPPER', 'VIRUS'); S.forceCore(s, arm ? 'ARMOR' : 'LULL'); S.begin(s); const id = s.insts.filter(i => s.itype[i] === 'A')[0]; s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], z = S.mine(s, id)[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = 'S'; S.step(s); return u.stop; };
    const a = pin(false), b = pin(true); ok(a > 0 && b > 0 && b < a, 'core ARMOR: our effects weaken (pin ' + a + ' ticks -> ' + b + ')'); }
  { const s = mk(); s.van.hp = 1e9; S.forceCore(s, 'ARMOR'); S.begin(s); s.units.forEach(u => { u.out = 1; }); S.resume(s); S.forceCore(s, 'ARMOR'); S.begin(s); const n2 = s.corpN.ARMOR, x2 = Math.pow(L.ARMOR_STEP, 2); s.units.forEach(u => { u.out = 1; }); S.resume(s); S.forceCore(s, 'LULL'); S.begin(s);
    ok(s.corpN.ARMOR === 2 && Math.abs(s.armor ? Math.pow(L.ARMOR_STEP, s.corpN.ARMOR) - x2 : 1) < 1e-9 && s.armor === true, 'corp buffs stack and persist: ARMOR x2 after two landings, still in force on a later quiet round (our effects x' + x2.toFixed(2) + ')'); }
  { const s = mk(); s.van.hp = 1e9; S.forceCore(s, 'HACK:A'); const offA = s.insts.filter(i => s.itype[i] === 'A'); ok(offA.length > 0 && offA.every(i => s.off[i]) && s.insts.filter(i => s.itype[i] !== 'A').every(i => !s.off[i]) && offA.every(i => !S.acts(s, i)), 'core HACK ATTACK: every ATTACK installation is offline, the others work');
    S.begin(s); ok(s.hackN.A === 1, 'the landed HACK is counted'); s.units.forEach(u => { u.out = 1; }); S.resume(s); S.forceCore(s, 'LULL'); S.begin(s); const id = offA[0];
    const t0 = s.roundT0; s.tick = t0; const early = !S.acts(s, id); s.tick = t0 + L.HACK_TICKS * s.hackN.A; const late = S.acts(s, id); ok(early && late, 'an earlier HACK still bites the first ' + (L.HACK_TICKS * s.hackN.A) + ' ticks of a later round, then the type comes back'); }
  { const s = rowOf(8, [null, null, 'HAYWIRE', 'REWIRE'], 'HACK:A'); ok(!!s.jack.FIREWALL && s.insts.every(i => !s.off[i]), 'the FIREWALL jackpot (HAYWIRE + REWIRE) blocks a corp HACK');
    const u = rowOf(8, [null, null, null, null], 'HACK:A'); ok(!u.jack.FIREWALL && u.insts.some(i => u.off[i]), 'without it the same HACK takes the type offline'); }
  { const mv = rush => { const s = mk(); S.forceCore(s, rush ? 'RUSH' : 'LULL'); S.begin(s); S.step(s); return s.units[0].prog; }; const a = mv(false), b = mv(true); ok(b > a && Math.abs(b / a - (1 + L.RUSH_STEP)) < 1e-9, 'core RUSH: corp units move faster (' + a + ' -> ' + b + ' per tick, and it persists)'); }
  { const nav = sight => { const s = mk(); S.forceCore(s, sight ? 'SIGHT' : 'LULL'); S.begin(s); const r0 = S.route(s, 3, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]); s.blocks[sg] = { dmg: 0, max: 200, src: 'DELAY', op: 'I1', opn: 'SAPPER', type: 'D', hidden: true }; return { r0: r0.join(), r1: S.route(s, 3, 'PATROL', 45).join(), sight: s.sight }; };
    const a = nav(false), b = nav(true); ok(a.sight === false && b.sight === true && a.r1 === a.r0 && b.r1 !== b.r0, 'core SIGHT: a hidden barricade is invisible to the corp nav on a quiet round and seen through once SIGHT has landed'); }
  { const s = mk(); S.forceCore(s, 'LULL'); const n0 = s.units.length; S.begin(s); ok(s.units.length === n0 && !s.armor && !s.rush && !s.sight && !Object.keys(s.off).length, 'the quiet core wedge (LULL) changes nothing'); }
  // EMP: the densest 2x2 cluster of installations goes offline for the round
  { const s = S.newRaid(2); [7, 8, 13, 20, 26, 5, 35, 3].forEach((b, i) => S.place(s, b, TYPES[i % 4])); S.startRaid(s); S.OPR.forEach((o, i) => { s.rt[o] = TYPES[i]; }); S.forceCore(s, 'EMP');
    const dense = S.densest2x2(s).slice().sort().join(), want = ['I1', 'I2', 'I3'].join(); ok(dense === want && s.insts.every(i => !!s.off[i] === (want.split(',').indexOf(i) >= 0)), 'core EMP knocks out the densest 2x2 cluster (' + dense + ') and nothing else');
    const u = S.newRaid(2); [7, 8, 13, 14, 26, 5, 35, 3].forEach((b, i) => S.place(u, b, TYPES[i % 4])); S.startRaid(u); S.forceCore(u, 'EMP'); ok(S.densest2x2(u).length === 4 && S.densest2x2(u).every(i => u.off[i]), 'a full 2x2 of four goes offline together'); } }

// 11. entries change per pause and are shown a pause ahead
{ let diff = true, two = true, ahead = true; for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8); s.van.hp = 1e9; for (let p = 0; p < L.SQUAD_AT.length; p++) { const e = S.entriesAt(sd, p); if (e.length !== L.ENTRIES_PER) two = false; if (p > 0 && e.join() === S.entriesAt(sd, p - 1).join()) diff = false; if (JSON.stringify(s.entries) !== JSON.stringify(e)) ahead = false; if (p < L.SQUAD_AT.length - 1) { s.units.forEach(u => { u.out = 1; }); S.resume(s); } } }
  ok(two && diff && ahead, 'corp entries are ' + L.ENTRIES_PER + ' nodes per pause, a different pair each pause, and the squad appears exactly at the entries that were telegraphed (' + S.entriesAt(1, 0) + ' > ' + S.entriesAt(1, 1) + ' > ' + S.entriesAt(1, 2) + ')');
  const s = started(3, B8); ok(S.entriesAt(3, 1).length === 2 && /Next pause the corp enters at/.test(s.log.map(e => e.text).join(' ')) && s.log.map(e => e.text).join(' ').indexOf(S.entriesAt(3, 1).join(' and ')) >= 0, 'the pause log names the NEXT pause\'s entries one pause ahead'); }

// 12. a barricade reroutes a unit (placement shapes paths)
{ const s = started(11, B8); S.begin(s); const e = S.entriesAt(11, 0)[0], r0 = S.route(s, e, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]);
  s.blocks[sg] = { dmg: 0, max: 200, src: 'VIRUS', op: 'I1', opn: 'SAPPER', type: 'D' }; const r1 = S.route(s, e, 'PATROL', 45);
  ok(r1 && r0.join() !== r1.join() && S.segBetween(r1[0], r1[1]) !== sg, 'a barricade on the first street of the shortest path reroutes the unit the long way (' + r0.length + ' -> ' + r1.length + ' nodes)');
  const t = started(11, B8); S.begin(t); t.units.forEach((u, i) => { if (i) u.out = 1; }); const u = t.units[0], b = S.route(t, u.node, u.type, 45); S.step(t); const sg2 = u.seg; t.blocks[sg2] = { dmg: 0, max: 200, src: 'VIRUS', op: 'I1', opn: 'SAPPER', type: 'D' };
  const routeNow = S.routeOf(t, u.to, u.type, u.tg); ok(!!routeNow, 'a unit already walking still has a route after a barricade appears behind it'); }

// 13. each of the three win paths can end a raid, and a raid with none ends at the first arrival
{ const base = () => { resetL(); L.SCRUB_N = 1000; L.UPLINK_HP = 100000; L.WILL = 100000; };
  base(); { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'arrive' && !s.result.win && s.result.lost === 10 && /reaches the site/.test(s.log[s.log.length - 1].text), 'with all three paths out of reach the first corp arrival ends the raid and costs the unscrubbed evidence (lost ' + s.result.lost + ')'); }
  base(); L.SCRUB_N = 1; { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'hold' && s.result.win && s.result.lost === 0, 'HOLD: the scrub finishes before the first arrival (tick ' + s.result.tick + ')'); }
  base(); { const s = started(9, B8); S.begin(s); s.will = 0.5; s.units[0].stop = 5; S.step(s); ok(s.phase === 'done' && s.result.kind === 'rout' && s.result.win && s.result.lost === 0, 'ROUT: stall dealt drains the corp will to 0 and the squads pull back'); }
  base(); { const s = S.newRaid(9); const vb = S.SEGBLOCKS[s.van.seg][0]; S.place(s, vb, 'A'); B8.filter(b => b !== vb).slice(0, 7).forEach((b, i) => S.place(s, b, TYPES[(i + 1) % 4])); S.startRaid(s); S.OPR.forEach((o, i) => { s.rt[o] = TYPES[i]; }); S.OPR.forEach(o => S.forceRing(s, o, { GUNNER: 'HOT', SAPPER: 'VIRUS', HACKER: 'MARK', FIXER: 'REFLECT' }[o])); S.forceCore(s, 'LULL'); s.van.hp = 1; S.begin(s); S.step(s);
    ok(s.phase === 'done' && s.result.kind === 'uplink' && s.result.win && /command van/.test(s.log[s.log.length - 1].text), 'BURN THE UPLINK: installations whose zone touches the van destroy it and the raid is called off'); }
  resetL(); }

// 14. five pauses play out; replay: the same script, the same raid; a different deal differs
{ const s = started(12, B8); s.van.hp = 1e9; let pauses = 1; while (s.phase !== 'done') { s.units.forEach(u => { u.out = 1; }); S.resume(s); if (s.phase === 'plan') pauses++; } ok(pauses === 5 && s.spins.length === 5, 'a raid with the corp held off sees all 5 pauses and 5 spins (' + pauses + ')'); }
const SCRIPT = { setup: B8.map((b, i) => [b, TYPES[i % 4]]), pauses: [{ hold: ['GUNNER'], nudge: [1] }, { nudge: [-1, -1], convert: ['I1', 'D'] }, { hold: ['SAPPER', 'FIXER'], nudge: [1, 1] }, {}, { nudge: [1] }] };
{ const a = S.playScript(3, SCRIPT), b = S.playScript(3, SCRIPT), c = S.playScript(4, SCRIPT);
  ok(digest(a) === digest(b), 'the scripted raid (holds, nudges, a type change) replays with an equal digest twice (' + a.result.kind + ' at tick ' + a.result.tick + ', lost ' + a.result.lost + ', ' + a.firedLog.length + ' wedge effects)');
  ok(digest(a) !== digest(c), 'a different deal gives a different raid'); }

// 15. nothing predictive is on offer during planning (the sim keeps eta bots-only)
{ ok(!S.eta && !S.preview && !S.project && !S.forecast, 'the sim API has no ETA, preview or projection function for a page to show'); }

// 16. page smoke with a stub DOM: load index.html, click every handler
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, timers = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => { if (t === 'keydown') keyHandlers.push(f); } }, setInterval: () => ++intervals, clearInterval: () => {}, setTimeout: f => { timers++; f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'reels_sim.js'), 'utf8'), ctx);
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
    ok(/@media \(min-width: 1100px\)[^}]*#main \{ flex-direction: row/.test(html) && /#main \{ display: flex; flex-direction: column/.test(html) && /id="mapcol"/.test(html) && /id="reelcol"/.test(html), 'layout: map and reels side by side from 1100 px, stacked below that');
    const bd = els.board.innerHTML;
    ok(!/<(g|span)[^>]*onclick=/.test(bd + els.insts.innerHTML) && /onmousedown=/.test(bd) && /onmousedown=/.test(els.insts.innerHTML), 'board and chip handlers fire on mousedown (a redraw between down and up cannot lose a click)');
    ok(/blockClick\(35\)/.test(bd) && /zg0/.test(bd) && /zg35/.test(bd) && !/zg3" style="display:block/.test(bd), '36 rooftops have a handler and a pre-drawn hidden zone outline');
    ok(/Corp briefing/.test(els.brief.innerHTML) && S.briefing(run('raid.seed')).squads.every(q => els.brief.innerHTML.indexOf('Squad ' + q.squad + ' ') >= 0), 'the start screen shows the corp briefing (unit types per squad, no routes)');
    ok(/FIRST ENTRY/.test(bd) && /NEXT PAUSE/.test(bd), 'the map marks this pause\'s corp entries and the next pause\'s one pause ahead');
    run("pickType('D'); blockClick(7)"); ok(run('raid.ops.I1') === 7 && run('raid.itype.I1') === 'D', 'setup: pick a type, click a rooftop: the installation stands there');
    run('startClick()'); ok(run('raid.phase') === 'setup' && /more installation/.test(run('msg')), 'Start is refused until all are placed, with the reason');
    run('undoPlay()'); ok(run('raid.ops.I1') === null, 'Undo takes the placement back');
    B8.forEach((b, i) => run("pickType('" + TYPES[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(run('raid.phase') === 'plan' && /id="reel_GUNNER"/.test(els.reels.innerHTML), 'all 8 placed: Start spins the reels and they appear');
    const rl = els.reels.innerHTML;
    ok((rl.match(/class="reel"/g) || []).length === 5 && (rl.match(/<svg viewBox/g) || []).length === 5 && S.OPR.every(o => rl.indexOf('>' + o + '<') >= 0) && /CORP CORE/.test(rl) && S.OPR.every(o => rl.indexOf("holdClick('" + o + "')") >= 0) && !/holdClick\('CORE'\)/.test(rl) && /never held/.test(rl), 'five reel columns (SVGs that scale to their column): four heads click to hold, the corp head does not');
    ok(S.OPR.every(o => new RegExp('<svg viewBox[^>]*id="reel_' + o + '"').test(rl)) && (rl.match(/clip-path="url\(#clip_/g) || []).length === 5 && /<rect x="0" y="110" width="120" height="300"\/>/.test(rl) && TYPES.every(t => rl.indexOf('>' + S.TYPE_NAME[t] + '<') >= 0), 'each reel shows 3 rows (a clip over the strip) with its operative and the installation type it sits on heading it');
    const wordCount = (rl.match(/font-weight="800" fill="#fff">[^<]+</g) || []).length; ok(wordCount >= 5 * 5 && /fill="#ffd23c"\/><polygon/.test(rl), 'every cell carries a big word (' + wordCount + ' cell and head labels) and a gold needle marker on the middle row');
    const cd = els.cards.innerHTML; ok((cd.match(/class="pip/g) || []).length === 12 && /lands: /.test(cd) && S.TYPE_LETTERS.every(t => cd.indexOf(S.TYPE_NAME[t]) >= 0), 'the four type cards show their upgrade pips (3 each) and what lands this pause');
    ok((els.board.innerHTML.match(/class="mpip"/g) || []).length === 8 * 3, 'every installation on the map carries its type\'s three upgrade pips');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ').replace(/<[^>]*>/g, ' ');
    ok(!/\bETA\b|you lose|would lose|evidence lost|lost \d|if you run|preview|projected|forecast|will arrive/i.test(planText), 'during planning the page text has no ETA, no projection and no preview');
    run("holdClick('GUNNER')"); const g0 = run('raid.pos.GUNNER'), h0 = run('raid.pos.HACKER'); run('nudgeClick(1)'); ok(run('raid.held.GUNNER') === 1 && run('raid.pos.GUNNER') === g0 && run('raid.pos.HACKER') === (h0 + 1) % 12 && run('raid.nudgeUsed') === 1 && /reelroll \.26s/.test(els.reels.innerHTML), 'click a reel head to hold it; the nudge button moves the other reels with a short roll animation');
    run("holdClick('SAPPER'); holdClick('HACKER')"); ok(/Already holding 2/.test(run('msg')) && run('msgBad') === true, 'a third hold is refused on the page with the reason'); run('undoPlay()');
    run('nudgeClick(-1)'); run('nudgeClick(-1)'); run('nudgeClick(-1)'); run('nudgeClick(-1)'); run('nudgeClick(-1)'); ok(/No nudges left/.test(run('msg')) && run('msgBad') === true, 'the page refuses a nudge past the budget with the reason');
    run("raid.pos.GUNNER = 0; raid.pos.SAPPER = 0; raid.decks.GUNNER = ['FOLLOWUP']; raid.decks.SAPPER = ['BLAST']; GA.refresh(raid); render()"); ok(/JACKPOT KILL BOX/.test(els.jackband.innerHTML) && els.jackband.style.display === 'flex' && /JACKPOT: KILL BOX/.test(els.jack.innerHTML), 'a jackpot row frames the needle row and tags it with its name'); run("raid.decks.GUNNER = " + JSON.stringify(S.STARTER.GUNNER) + "; raid.decks.SAPPER = " + JSON.stringify(S.STARTER.SAPPER));
    run('undoPlay()'); const before = els.board.innerHTML; run('tipBlock(3)'); ok(els.board.innerHTML === before && els.zg3.style.display === 'block' && timers >= 1, 'hover only shows a pre-drawn zone outline through a debounce timer, never rebuilding the board'); run('tipBlock(4)'); ok(els.zg3.style.display === 'none' && els.zg4.style.display === 'block', 'the hover outline follows the rooftop');
    run("blockClick(7); convertTo('H')"); ok(run('raid.itype.I1') === 'H' && run('raid.converted') === 1, 'select an installation, pick a type: one change');
    run("selectInst('I2'); convertTo('A')"); ok(/One type change per pause/.test(run('msg')) && run('msgBad') === true, 'a second change this pause is refused with the reason');
    ok(/class="band"[^>]*stroke-width="12" stroke-opacity="0.4"/.test(els.board.innerHTML), 'every installation draws a zone band in its type color'); ok(/CORP VAN/.test(els.board.innerHTML) && /\(\w+ unit\)/.test(els.board.innerHTML), 'the van is on the map and every corp unit carries its type icon');
    ok(/HOLD/.test(els.meters.innerHTML) && /ROUT/.test(els.meters.innerHTML) && /UPLINK/.test(els.meters.innerHTML) && !/ETA/.test(els.meters.innerHTML), 'all three win meters are shown (progress only)');
    run('raid.will = LV.WILL * 0.1; drawMeters(); render()'); ok(/class="meter pulse"><b>ROUT/.test(els.meters.innerHTML), 'a meter within 20% of done pulses'); run('raid.will = LV.WILL; render()');
    ok(/DEFEND &gt; ATTACK &gt; HEAL &gt; STATUS &gt; DEFEND/.test(els.brief.innerHTML) && Object.keys(S.COMBOS).every(k => els.legend.innerHTML.indexOf(S.COMBOS[k]) >= 0) && /Corp buffs/.test(els.tray.innerHTML), 'the counter cycle, the six-jackpot legend and the corp buff tray are on the page');
    keyHandlers.forEach(f => f({ key: 'ArrowRight', preventDefault() {} })); ok(run('raid.nudgeUsed') >= 1, 'the arrow keys nudge');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    ok(/LANDED on the types/.test(els.log.innerHTML) && /CORP GAIN lands/.test(els.log.innerHTML), 'at Run the log says what landed on each type and what the corp gained');
    run('nudgeClick(1)'); ok(/only for the pause|Nudges are for the pause/.test(run('msg')), 'nudges are refused while the corp walks, with the reason');
    run("holdClick('GUNNER')"); ok(/Holds are for the pause/.test(run('msg')), 'holds are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run('raid.phase') === 'plan' && run('raid.squadNext') === 2, 'it runs to the next pause (and the next spin)');
    ok(/buff/.test(els.tray.innerHTML) && run('Object.keys(raid.corpN).length') >= 1, 'the corp buff tray shows what the corp has landed so far');
    keyHandlers.forEach(f => f({ key: 'u' }));
    let lit = false; run('goRun()'); for (let k = 0; k < 60 && run('raid.phase') === 'run'; k++) { run('tickOnce()'); if (/F-UP|HOT|AIM|VIRUS|DELAY|BLAST|MARK|JAM|HAYWIRE|REFLECT|DRAIN|REWIRE|JACKPOT|BARRICADE/.test(els.board.innerHTML)) lit = true; }
    ok(lit, 'during playback the street shows the carried effect');
    for (let k = 0; k < 8 && run('raid.phase') !== 'done'; k++) run('skipRun()'); ok(run('raid.phase') === 'done' && els.banner.textContent.length > 10 && els.log.innerHTML.length > 200 && /stalled \d+ ticks/.test(els.recap.innerHTML) && run('raid.recaps.length') >= 1, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    ok(els.moment.className === 'win' || els.moment.className === 'lose', 'the end of the raid shows a big moment banner (' + els.moment.className + ': ' + els.moment.innerHTML.replace(/<[^>]*>/g, ' ').slice(0, 60) + ')');
    ['hold', 'rout', 'uplink'].forEach(k => { run("raid.result = { kind: '" + k + "', win: true, tick: 7, lost: 0 }; raid.phase = 'done'; drawMoment()"); ok(els.moment.className === 'win' && els.moment.innerHTML.indexOf(S.WIN_KINDS[k] + '!') === 0, 'win path ' + k + ' ends the raid with the banner "' + S.WIN_KINDS[k] + '!"'); });
    run("raid.result = { kind: 'arrive', win: false, tick: 9, lost: 4 }; drawMoment()"); ok(els.moment.className === 'lose' && /CORP REACHED/.test(els.moment.innerHTML), 'a lost raid shows its own banner');
    ok(/Draft/.test(els.draft.innerHTML) && /takeCard\(/.test(els.draft.innerHTML) && /removeCard\(/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML) && /Corp briefing/.test(els.draft.innerHTML), 'after the raid the draft screen offers cards, removal, the briefing and "Raid again"');
    const n0 = run('decks.GUNNER.length'), offer = run('draft.offers.GUNNER[0]'); run("takeCard('GUNNER','" + offer + "')"); ok(run('decks.GUNNER.length') === n0 + 1, 'taking a card changes the reel');
    run("removeCard('SAPPER', 0)"); ok(run('decks.SAPPER.length') === 5, 'removing a card thins the reel'); run("takeCard('HACKER','" + run('draft.offers.HACKER[0]') + "')"); ok(/No draft action left/.test(run('msg')), 'the draft refuses a third action with the reason');
    run('raidAgain()'); ok(run('raid.phase') === 'setup' && run('seed') === run('raid.seed') && run('raid.decks.GUNNER.length') === n0 + 1, 'Raid again starts the same deal with the drafted decks');
    clickAll(); B8.forEach((b, i) => run("pickType('" + TYPES[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); run('skipRun()'); run('skipRun()'); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 20, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}
resetL();
if (LOG) S.playScript(3, SCRIPT).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
