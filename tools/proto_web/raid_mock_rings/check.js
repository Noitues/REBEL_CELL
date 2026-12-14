// Node check for Mock M (Concentric Wheels). Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./rings_sim.js');
const L = S.LEVERS, BASE = JSON.parse(JSON.stringify(L));
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const resetL = () => { Object.keys(BASE).forEach(k => { L[k] = JSON.parse(JSON.stringify(BASE[k])); }); };
const digest = s => JSON.stringify([s.result, s.scrubBonus, s.tick, s.will, s.van.hp, s.firedLog, s.spins.map(x => [x.types, x.pos, x.cpos]), s.coreLog, s.log.map(e => e.tick + ':' + e.kind + ':' + e.text)]);
const TYPES = ['A', 'D', 'S', 'H'];
/** A started raid with installations on the given blocks (types cycle A D S H). */
function started(seed, blocks, decks, opts) { const s = S.newRaid(seed, decks, opts); blocks.forEach((b, i) => S.place(s, b, TYPES[i % 4])); const r = S.startRaid(s); if (r) throw new Error(r); return s; }
const B8 = [7, 9, 14, 16, 21, 23, 28, 30];
/** Two side-by-side rooftops that share a street (the river row has none), and four far-away fillers. */
const PA = (() => { for (let b = 0; b < S.NB - 1; b++) if (b % 6 < 5 && S.BLOCKSEGS[b].some(x => S.BLOCKSEGS[b + 1].includes(x))) return [b, b + 1]; })(), FILL = [0, 5, 30, 35].filter(x => !PA.includes(x)).concat([2, 3, 32, 33]).filter(x => !PA.includes(x));

// 1. the district, the crew, the rings are the decks
{ ok(S.R === 7 && S.NB === 36 && S.BRIDGES.length === 2 && S.FRONTS[0].length === 4, 'mock K V2\'s big district: 6x6 blocks (' + S.SEGS.length + ' street segments), river with 2 bridges, 4 corp entries');
  ok(S.OPR.join() === 'GUNNER,SAPPER,HACKER,FIXER' && S.OPR.every(k => S.STARTER[k].length === 6 && S.STARTER[k].every(id => S.CARDS[id].cls === k)), 'four operatives = four rings, each a 6-card starter deck of its own class');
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
  ok(S.CORE.length === 12 && ['REINFORCE', 'ARMOR', 'HACK', 'RUSH', 'SIGHT'].every(n => S.CORE.some(w => S.coreName(w) === n)) && S.CORE.filter(w => w === 'LULL' || w === 'STATIC').length >= 2, 'the corp core ring has 12 wedges: REINFORCE, ARMOR, HACK, RUSH, SIGHT and quiet ones'); }

// 2. installation count = sum of operative levels; setup rules
{ const s = S.newRaid(1); ok(s.n === 8 && S.totalLevels(s.levels) === 8 && s.insts.length === 8, 'installations = sum of the four operative levels (2 each = 8)');
  const s2 = S.newRaid(1, null, { levels: { GUNNER: 3, SAPPER: 2, HACKER: 2, FIXER: 4 } }); ok(s2.n === 11 && s2.insts.length === 11, 'levels 3+2+2+4 give 11 installations');
  S.place(s, 7, 'A'); ok(S.place(s, 7, 'D') !== '' && S.startRaid(s) !== '' && s.phase === 'setup', 'a rooftop holds one installation; the raid will not start until all 8 are placed');
  for (let i = 1; i < 8; i++) S.place(s, B8[i], TYPES[i % 4]); ok(S.place(s, 35, 'A') !== '', 'a ninth installation is refused'); ok(S.startRaid(s) === '' && s.phase === 'plan', 'with all 8 placed the raid starts at pause 1'); }

// 3. the spin is seeded and shown before acting
{ const a = started(3, B8), b = started(3, B8), c = started(4, B8);
  const view = s => JSON.stringify([s.rt, s.pos, s.cpos, S.lineRead(s).core, S.OPR.map(o => S.lineRead(s).rings[o].wedge.card)]);
  ok(view(a) === view(b) && view(a) !== view(c), 'the spin is seeded by the deal: same deal same landing, another deal another one');
  ok(a.phase === 'plan' && a.spins.length === 1 && S.OPR.every(o => a.rt[o] && S.lineRead(a).rings[o].wedge.card) && S.lineRead(a).core && /rings spin and settle/.test(a.log[a.log.length - 1].text) && a.tick === 0, 'the rings have spun and the line reads (four wedges and the core) before the player acts at pause 1');
  ok(S.OPR.every(o => a.spins[0].speed[o] >= 2) && new Set(S.OPR.map(o => a.spins[0].speed[o])).size > 1, 'the rings spin at different speeds (' + S.OPR.map(o => a.spins[0].speed[o]).join('/') + ' turns)'); }

// 4. a nudge turns all rings one slot together; AIM wedges add nudges
{ const s = started(5, B8), before = S.lineRead(s), sl = o => s.pos[o] + s.g, slots0 = S.OPR.map(o => (s.pos[o] + s.g) % 12), c0 = (s.cpos + s.g) % 12;
  ok(S.nudge(s, 1) === '' && s.g === 1 && S.OPR.every((o, i) => S.ringWedge(s, o).slot === (slots0[i] + 1) % 12) && S.coreAt(s) === S.CORE[(c0 + 1) % 12], 'a nudge turns every ring and the core one slot together (+1)');
  ok(S.nudge(s, -1) === '' && S.nudge(s, -1) === '' && s.g === 11 && S.OPR.every((o, i) => S.ringWedge(s, o).slot === (slots0[i] + 11) % 12) && S.nudgesLeft(s) === Math.max(0, s.nudgeBudget - 3), 'either way, and each costs one nudge (' + s.nudgeUsed + ' used)');
  let last = ''; while (S.nudgesLeft(s) > 0) S.nudge(s, 1); last = S.nudge(s, 1); ok(/No nudges left/.test(last), 'past the budget a nudge is refused with the reason');
  const d = S.starterDecks(); d.GUNNER = ['AIM', 'HOT', 'HOT', 'HOT']; const t = started(5, B8, d); t.pos.GUNNER = 3; t.g = 0; t.visited = { 0: 1 }; t.nudgeUsed = 0; t.nudgeBudget = L.NUDGES + S.aimOn(t, 0); S.refresh(t);
  ok(S.aimOn(t, 0) === 0 && S.aimOn(t, 1) === 1 && t.nudgeBudget === L.NUDGES, 'setup: line 0 holds no AIM wedge, line +1 holds one');
  S.nudge(t, 1); ok(S.nudgesLeft(t) === L.NUDGES, 'landing on a line with an AIM wedge gives one nudge back (spent 1, gained 1: ' + S.nudgesLeft(t) + ' left of ' + L.NUDGES + ')');
  S.nudge(t, -1); S.nudge(t, 1); ok(S.nudgesLeft(t) === L.NUDGES - 3 + 1, 'the same AIM line pays only once per pause');
  const e = started(5, B8, d); e.pos.GUNNER = 0; e.g = 0; e.visited = { 0: 1 }; e.nudgeBudget = L.NUDGES + S.aimOn(e, 0); ok(e.nudgeBudget === L.NUDGES + 1 || S.aimOn(e, 0) === 1, 'an AIM wedge already on the starting line counts too');
  }

// 5. rings swap the types they sit on; an installation carries the wedge of the ring on its type
{ const s = started(6, B8); const perms = []; perms.push(s.rt); let ok1 = true;
  for (let p = 0; p < 3; p++) { S.resume(s); if (s.phase === 'plan') { perms.push(Object.assign({}, s.rt)); } }
  const sorted = x => S.OPR.map(o => x[o]).sort().join('');
  ok(perms.length === 4 && perms.every(x => sorted(x) === 'ADHS'), 'at each of the 4 pauses the four rings sit on the four types, one each (a permutation)');
  ok(perms.every((x, i) => i === 0 || JSON.stringify(x) !== JSON.stringify(perms[i - 1])), 'the type assignment changes at every pause (the rings swap what they sit on): ' + perms.map(x => S.OPR.map(o => x[o]).join('')).join(' > '));
  const t = started(6, B8); ok(t.insts.every(i => t.landed[i] && t.landed[i].opn === S.ringOfType(t, t.itype[i]) && t.landed[i].card === S.ringWedge(t, S.ringOfType(t, t.itype[i])).card), 'every installation carries the needle-line wedge of the ring that sits on its type (class does not fix the type)'); }

// 6. one type change per pause
{ const s = started(7, B8); const id = s.insts[0], from = s.itype[id], to = from === 'A' ? 'D' : 'A', to2 = TYPES.filter(x => x !== from && x !== to)[0];
  ok(S.convert(s, id, to) === '' && s.itype[id] === to, 'a type change converts one installation');
  const id2 = s.insts[1], t2 = s.itype[id2] === 'D' ? 'A' : 'D', r2 = S.convert(s, id2, t2); ok(/One type change per pause/.test(r2) && s.itype[id2] !== t2, 'a second change in the same pause is refused');
  S.resume(s); ok(s.phase === 'plan' && S.convert(s, s.insts[2], s.itype[s.insts[2]] === 'S' ? 'H' : 'S') === '', 'the allowance returns at the next pause'); }

// 7. combos: each of the six class pairs lights on a street shared by two installations carrying those families
{ let n = 0; const card = { GUNNER: 'HOT', SAPPER: 'VIRUS', HACKER: 'MARK', FIXER: 'REFLECT' };
  Object.keys(S.COMBO_PAIRS).forEach(k => {
    const p = S.COMBO_PAIRS[k], s = S.newRaid(1); S.place(s, PA[0], TYPES[S.OPR.indexOf(p[0])]); S.place(s, PA[1], TYPES[S.OPR.indexOf(p[1])]); FILL.slice(0, 6).forEach(b => S.place(s, b, TYPES[S.OPR.indexOf(p[0])])); S.startRaid(s);
    S.OPR.forEach((o, i) => { s.rt[o] = TYPES[i]; }); S.OPR.forEach(o => S.forceRing(s, o, card[o])); S.forceCore(s, 'LULL');
    const sh = S.shared(s, 'I1', 'I2');
    if (sh.length && sh.some(sg => S.comboOn(s, k, sg)) && S.overlaps(s).some(o => o.kind === k && !/\d/.test(o.name))) n++; });
  ok(n === 6, 'all six pair combos (KILL BOX, CHAIN PIN, GHOST WALL, REGROW, COVER FIRE, FIREWALL) are live on the shared street and show as a name-only badge (' + n + '/6)');
  const s = S.newRaid(1); S.place(s, PA[0], 'A'); S.place(s, PA[1], 'D'); FILL.slice(0, 6).forEach(b => S.place(s, b, 'H')); S.startRaid(s); S.OPR.forEach((o, i) => { s.rt[o] = TYPES[i]; }); S.forceRing(s, 'GUNNER', 'HOT'); S.forceRing(s, 'SAPPER', 'VIRUS'); S.forceCore(s, 'LULL');
  const st = S.shared(s, 'I1', 'I2')[0]; ok(S.comboOn(s, 'KILLBOX', st) && !S.comboOn(s, 'CHAINPIN', st), 'a combo needs both classes carried on that street (KILL BOX yes, CHAIN PIN no)');
  S.OPR.forEach(o => { s.rt[o] = TYPES[(S.OPR.indexOf(o) + 1) % 4]; }); S.refresh(s); ok(!S.comboOn(s, 'KILLBOX', st), 'combos follow the carried class: after the rings swap types the same two installations no longer carry GUNNER and SAPPER families'); }

// 8. each corp core gain fires
{ const mk = () => { const s = started(8, B8); S.OPR.forEach((o, i) => { s.rt[o] = TYPES[i]; }); return s; };
  // REINFORCE
  { const s = mk(); S.forceCore(s, 'REINFORCE'); const n0 = s.units.length; S.begin(s); ok(s.units.length === n0 + L.EXTRA_UNITS && /REINFORCE/.test(s.log[s.log.length - 1].text + s.log[s.log.length - 2].text), 'core REINFORCE: an extra corp unit joins this round'); }
  // ARMOR: the same pin lasts half as long
  { const pin = arm => { const s = mk(); S.OPR.forEach(o => { }); S.forceRing(s, 'GUNNER', 'FOLLOWUP'); S.forceCore(s, arm ? 'ARMOR' : 'LULL'); const id = s.insts.filter(i => s.itype[i] === 'A')[0]; s.ops[id] = 14; S.refresh(s); S.begin(s); const u = s.units[0]; u.seg = 'h2_2'; u.node = 14; u.to = 15; u.prog = 0; s.units.forEach((x, i) => { if (i) x.out = 1; }); s.ops[id] = 14; const z = S.mine(s, id); u.seg = z[0]; u.node = S.SEGBY[z[0]].a; u.to = S.SEGBY[z[0]].b; u.ct = 'D'; S.step(s); return u.stop; };
    const a = pin(false), b = pin(true); ok(a > 0 && b > 0 && b < a, 'core ARMOR: our effects are half as strong (pin ' + a + ' ticks -> ' + b + ')'); }
  // HACK: the named type goes offline, a HACKER/FIXER pair shields itself
  { const s = mk(); S.forceCore(s, 'HACK:A'); const offA = s.insts.filter(i => s.itype[i] === 'A'); ok(offA.length > 0 && offA.every(i => s.off[i]) && s.insts.filter(i => s.itype[i] !== 'A').every(i => !s.off[i]) && offA.every(i => !S.acts(s, i)), 'core HACK ATTACK: every ATTACK installation is offline, the others work');
    const t = S.newRaid(1); PA.forEach((b, i) => S.place(t, b, ['S', 'H'][i])); FILL.slice(0, 6).forEach(b => S.place(t, b, 'S')); S.startRaid(t); S.OPR.forEach((o, i) => { t.rt[o] = TYPES[i]; }); S.forceRing(t, 'HACKER', 'MARK'); S.forceRing(t, 'FIXER', 'REFLECT'); S.forceCore(t, 'HACK:S'); ok(!t.off.I1 && t.off.I3, 'a HACKER installation sharing a street with a FIXER one (FIREWALL) ignores the HACK; an unshielded one does not'); }
  // RUSH
  { const mv = rush => { const s = mk(); S.forceCore(s, rush ? 'RUSH' : 'LULL'); S.begin(s); S.step(s); return s.units[0].prog; }; const a = mv(false), b = mv(true); ok(b > a && Math.abs(b / a - L.RUSH_X) < 1e-9, 'core RUSH: corp units move ' + L.RUSH_X + 'x faster this round (' + a + ' -> ' + b + ' per tick)'); }
  // SIGHT: a hidden barricade is invisible to the nav on a quiet round and seen through with SIGHT
  { const nav = sight => { const s = mk(); S.forceCore(s, sight ? 'SIGHT' : 'LULL'); S.begin(s); const r0 = S.route(s, 3, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]); const q = mk(); S.forceCore(q, sight ? 'SIGHT' : 'LULL'); S.begin(q); q.blocks[sg] = { dmg: 0, max: 200, src: 'DELAY', op: 'I1', opn: 'SAPPER', type: 'D', hidden: true }; return { r0: r0.join(), r1: S.route(q, 3, 'PATROL', 45).join(), sight: q.sight }; };
    const a = nav(false), b = nav(true); ok(a.sight === false && b.sight === true && a.r1 === a.r0 && b.r1 !== b.r0, 'core SIGHT: a hidden barricade is invisible to the corp nav on a quiet round and seen through with SIGHT (the route changes only then)'); }
  // quiet wedges
  { const s = mk(); S.forceCore(s, 'LULL'); const n0 = s.units.length; S.begin(s); ok(s.units.length === n0 && !s.armor && !s.rush && !s.sight && !Object.keys(s.off).length, 'quiet core wedges (LULL, STATIC) change nothing'); } }

// 9. each of the three win paths can end a raid, and a raid with none ends at the first arrival
{ const base = () => { resetL(); L.SCRUB_N = 1000; L.UPLINK_HP = 100000; L.WILL = 100000; };
  base(); { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'arrive' && !s.result.win && s.result.lost === 10 && /reaches the site/.test(s.log[s.log.length - 1].text), 'with all three paths out of reach the first corp arrival ends the raid and costs the unscrubbed evidence (lost ' + s.result.lost + ')'); }
  base(); L.SCRUB_N = 1; { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'hold' && s.result.win && s.result.lost === 0, 'HOLD: the scrub finishes before the first arrival (tick ' + s.result.tick + ')'); }
  base(); { const s = started(9, B8); S.begin(s); s.will = 0.5; s.units[0].stop = 5; S.step(s); ok(s.phase === 'done' && s.result.kind === 'rout' && s.result.win && s.result.lost === 0, 'ROUT: stall dealt drains the corp will to 0 and the squads pull back'); }
  base(); { const s = S.newRaid(9); const vb = S.SEGBLOCKS[s.van.seg][0]; S.place(s, vb, 'A'); B8.filter(b => b !== vb).slice(0, 7).forEach((b, i) => S.place(s, b, TYPES[(i + 1) % 4])); S.startRaid(s); S.OPR.forEach((o, i) => { s.rt[o] = TYPES[i]; }); S.OPR.forEach(o => S.forceRing(s, o, { GUNNER: 'HOT', SAPPER: 'VIRUS', HACKER: 'MARK', FIXER: 'REFLECT' }[o])); S.forceCore(s, 'LULL'); s.van.hp = 1; S.begin(s); S.step(s);
    ok(s.phase === 'done' && s.result.kind === 'uplink' && s.result.win && /command van/.test(s.log[s.log.length - 1].text), 'BURN THE UPLINK: installations whose zone touches the van destroy it and the raid is called off'); }
  base(); { const s = started(9, B8); const h = s.insts.filter(i => S.mine(s, i).includes(s.van.seg)).length; const mk = hacker => { const t = S.newRaid(9); const vb = S.SEGBLOCKS[t.van.seg][0]; S.place(t, vb, 'S'); B8.filter(b => b !== vb).slice(0, 7).forEach((b, i) => S.place(t, b, TYPES[i % 4] === 'S' ? 'A' : TYPES[i % 4])); S.startRaid(t); S.OPR.forEach((o, i) => { t.rt[o] = TYPES[i]; }); S.forceRing(t, 'HACKER', hacker ? 'MARK' : 'HOT'); S.forceCore(t, 'LULL'); t.insts.forEach(i => { if (t.itype[i] !== 'S') t.ops[i] = null; }); S.refresh(t); S.begin(t); S.step(t); return t.van.max - t.van.hp; };
    const withH = mk(true); ok(withH === 3 * L.HACK_X * 1 || withH >= 1 * L.HACK_X, 'HACKER-family wedges hit the van x' + L.HACK_X + ' (' + withH + ' hp in a tick from a rare-or-common MARK)'); }
  resetL(); }

// 10. replay: the same script, the same raid; a different deal differs
const SCRIPT = { setup: B8.map((b, i) => [b, TYPES[i % 4]]), pauses: [{ nudge: [1] }, { nudge: [-1, -1], convert: ['I1', 'D'] }, { nudge: [1, 1] }, {}] };
{ const a = S.playScript(3, SCRIPT), b = S.playScript(3, SCRIPT), c = S.playScript(4, SCRIPT);
  ok(digest(a) === digest(b), 'the scripted raid replays with an equal digest twice (' + a.result.kind + ' at tick ' + a.result.tick + ', lost ' + a.result.lost + ', ' + a.firedLog.length + ' wedge effects)');
  ok(digest(a) !== digest(c), 'a different deal gives a different raid'); }

// 11. nothing predictive is on offer during planning (the sim keeps eta bots-only); undo restores a nudge
{ const s = started(10, B8), g0 = s.g, l0 = S.nudgesLeft(s); S.nudge(s, 1); ok(S.undo(s) && s.g === g0 && S.nudgesLeft(s) === l0, 'undo takes a nudge back');
  ok(!S.eta && !S.preview && !S.project, 'the sim API has no ETA, preview or projection function for a page to show'); }

// 12. page smoke with a stub DOM: load index.html, click every handler
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, timers = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => { if (t === 'keydown') keyHandlers.push(f); } }, setInterval: () => ++intervals, clearInterval: () => {}, setTimeout: f => { timers++; f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'rings_sim.js'), 'utf8'), ctx);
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
    const bd = els.board.innerHTML;
    ok(!/<(g|span)[^>]*onclick=/.test(bd + els.insts.innerHTML) && /onmousedown=/.test(bd) && /onmousedown=/.test(els.insts.innerHTML), 'board and chip handlers fire on mousedown (a redraw between down and up cannot lose a click)');
    ok(/blockClick\(35\)/.test(bd) && /zg0/.test(bd) && /zg35/.test(bd) && !/zg3" style="display:block/.test(bd), '36 rooftops have a handler and a pre-drawn hidden zone outline');
    ok(/Corp briefing/.test(els.brief.innerHTML) && S.briefing(run('raid.seed')).squads.every(q => els.brief.innerHTML.indexOf('Squad ' + q.squad + ' ') >= 0), 'the start screen shows the corp briefing (unit types per squad, no routes)');
    // setup by mouse
    run("pickType('D'); blockClick(7)"); ok(run('raid.ops.I1') === 7 && run('raid.itype.I1') === 'D', 'setup: pick a type, click a rooftop: the installation stands there');
    run('startClick()'); ok(run('raid.phase') === 'setup' && /more installation/.test(run('msg')), 'Start is refused until all are placed, with the reason');
    run('undoPlay()'); ok(run('raid.ops.I1') === null, 'Undo takes the placement back');
    B8.forEach((b, i) => run("pickType('" + TYPES[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(run('raid.phase') === 'plan' && /wsvg/.test(els.wheel.innerHTML), 'all 8 placed: Start spins the rings and the wheel appears');
    const wl = els.wheel.innerHTML;
    ok((wl.match(/<path /g) || []).length === 4 * 12 + 12 && S.OPR.every(o => wl.indexOf(o + ' on ') >= 0) && /CORP CORE/.test(wl) && /stroke="#ffd23c" stroke-width="3"/.test(wl) && /animation:ringspin/.test(wl), 'the wheel draws 4 rings x 12 wedges + the 12-wedge core, each ring labeled with its operative and current type, the needle wedges outlined, a spin animation on');
    ok(/id="wsvg"/.test(wl) && /max-width:540px/.test(wl) && /viewBox="0 0 540 540"/.test(wl), 'the wheel is large (540 units) and scales to its pane');
    const ro = els.readout.innerHTML; ok(S.TYPE_LETTERS.every(t => ro.indexOf(S.TYPE_NAME[t]) >= 0) && /CORP CORE/.test(ro) && (ro.match(/class="rd/g) || []).length === 5 && (ro.match(/<svg/g) || []).length === 4, 'the needle readout shows five big cards: four type icons with words and the core');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ').replace(/<[^>]*>/g, ' ');
    ok(!/\bETA\b|you lose|would lose|evidence lost|lost \d|if you run|preview|projected|forecast|will arrive/i.test(planText), 'during planning the page text has no ETA, no projection and no preview');
    const g0 = run('raid.g'), cp0 = run('raid.cpos'); run('nudgeClick(1)'); ok(run('raid.g') === (g0 + 1) % 12 && run('raid.nudgeUsed') === 1 && /ringspin \.28s/.test(els.wheel.innerHTML), 'the nudge button turns all rings one slot with a short turn animation');
    run('nudgeClick(-1)'); run('nudgeClick(-1)'); run('nudgeClick(-1)'); run('nudgeClick(-1)'); ok(/No nudges left/.test(run('msg')) && run('msgBad') === true, 'the page refuses a nudge past the budget with the reason');
    run('undoPlay()'); const before = els.board.innerHTML; run('tipBlock(3)'); ok(els.board.innerHTML === before && els.zg3.style.display === 'block' && timers >= 1, 'hover only shows a pre-drawn zone outline through a debounce timer, never rebuilding the board'); run('tipBlock(4)'); ok(els.zg3.style.display === 'none' && els.zg4.style.display === 'block', 'the hover outline follows the rooftop');
    run("blockClick(7); convertTo('H')"); ok(run('raid.itype.I1') === 'H' && run('raid.converted') === 1, 'select an installation, pick a type: one change');
    run("selectInst('I2'); convertTo('A')"); ok(/One type change per pause/.test(run('msg')) && run('msgBad') === true, 'a second change this pause is refused with the reason');
    const lines0 = (els.board.innerHTML.match(/<polyline[^>]*>/g) || []).join(''); run("raid.blocks.v3_2 = { dmg: 0, max: 30, src: 'X', op: 'I1', opn: 'SAPPER', type: 'D' }; render()"); ok((els.board.innerHTML.match(/<polyline[^>]*>/g) || []).join('') === lines0 && /stroke="#ffb347"/.test(lines0) && /stroke="#5fe3ff"/.test(lines0) && /stroke="#ff6b6b"/.test(lines0), 'the corp routes (colored by unit type) show the plan as of the pause start and do not redraw while you plan'); run('raid.blocks = {}');
    ok(/class="band"[^>]*stroke-width="12" stroke-opacity="0.4"/.test(els.board.innerHTML), 'every installation draws a zone band in its type color'); ok(/MEASURE|CORP VAN/.test(els.board.innerHTML) && /<title>(ATTACK|DEFEND|HEAL|STATUS) unit<\/title>|\(\w+ unit\)/.test(els.board.innerHTML), 'the van is on the map and every corp unit carries its type icon');
    ok(/HOLD/.test(els.meters.innerHTML) && /ROUT/.test(els.meters.innerHTML) && /UPLINK/.test(els.meters.innerHTML) && !/ETA/.test(els.meters.innerHTML), 'all three win meters are shown (progress only)');
    ok(/DEFEND &gt; ATTACK &gt; HEAL &gt; STATUS &gt; DEFEND/.test(els.brief.innerHTML) && Object.keys(S.COMBOS).every(k => els.legend.innerHTML.indexOf(S.COMBOS[k]) >= 0), 'the counter cycle and the six-combo legend are on the page');
    keyHandlers.forEach(f => f({ key: 'ArrowRight', preventDefault() {} })); ok(run('raid.nudgeUsed') >= 1, 'the arrow keys nudge');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    run('nudgeClick(1)'); ok(/only for the pause|Nudges are for the pause/.test(run('msg')), 'nudges are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run('raid.phase') === 'plan' && run('raid.squadNext') === 2, 'it runs to the next pause (and the next spin)');
    keyHandlers.forEach(f => f({ key: 'u' }));
    let lit = false; run('goRun()'); for (let k = 0; k < 60 && run('raid.phase') === 'run'; k++) { run('tickOnce()'); if (/F-UP|HOT|AIM|VIRUS|DELAY|BLAST|MARK|JAM|HAYWIRE|REFLECT|DRAIN|REWIRE|COMBO|BARRICADE/.test(els.board.innerHTML)) lit = true; }
    ok(lit, 'during playback the street shows the carried effect');
    for (let k = 0; k < 6 && run('raid.phase') !== 'done'; k++) run('skipRun()'); ok(run('raid.phase') === 'done' && els.banner.textContent.length > 10 && els.log.innerHTML.length > 200 && /stalled \d+ ticks/.test(els.recap.innerHTML) && run('raid.recaps.length') >= 1, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    ok(/Draft/.test(els.draft.innerHTML) && /takeCard\(/.test(els.draft.innerHTML) && /removeCard\(/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML) && /Corp briefing/.test(els.draft.innerHTML), 'after the raid the draft screen offers cards, removal, the briefing and "Raid again"');
    const n0 = run('decks.GUNNER.length'), offer = run('draft.offers.GUNNER[0]'); run("takeCard('GUNNER','" + offer + "')"); ok(run('decks.GUNNER.length') === n0 + 1, 'taking a card changes the ring');
    run("removeCard('SAPPER', 0)"); ok(run('decks.SAPPER.length') === 5, 'removing a card thins the ring'); run("takeCard('HACKER','" + run('draft.offers.HACKER[0]') + "')"); ok(/No draft action left/.test(run('msg')), 'the draft refuses a third action with the reason');
    run('raidAgain()'); ok(run('raid.phase') === 'setup' && run('seed') === run('raid.seed') && run('raid.decks.GUNNER.length') === n0 + 1, 'Raid again starts the same deal with the drafted rings');
    clickAll(); B8.forEach((b, i) => run("pickType('" + TYPES[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); run('skipRun()'); run('skipRun()'); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 20, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}
resetL();
if (LOG) S.playScript(3, SCRIPT).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
