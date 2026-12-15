// Node check for Mock O (Raid Roguelike). Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./rogue_sim.js');
const L = S.LEVERS, BASE = JSON.parse(JSON.stringify(L));
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const resetL = () => { Object.keys(BASE).forEach(k => { L[k] = JSON.parse(JSON.stringify(BASE[k])); }); };
const digest = s => JSON.stringify([s.result, s.scrubBonus, s.tick, s.will, s.van.hp, s.firedLog, s.spins, s.coreLog, s.owned, s.corpN, s.hackN, s.jackFired, s.log.map(e => e.tick + ':' + e.kind + ':' + e.text)]);
const TYPES = ['A', 'D', 'S', 'H'];
/** A started raid with installations on the given blocks (types cycle A D S H). */
function started(seed, blocks, decks, opts) { const s = S.newRaid(seed, decks, opts); blocks.forEach((b, i) => S.place(s, b, TYPES[i % 4])); const r = S.startRaid(s); if (r) throw new Error(r); return s; }
const B8 = [7, 9, 14, 16, 21, 23, 28, 30];
/** Two side-by-side rooftops that share a street (the river row has none). */
const PA = (() => { for (let b = 0; b < S.NB - 1; b++) if (b % 6 < 5 && S.BLOCKSEGS[b].some(x => S.BLOCKSEGS[b + 1].includes(x))) return [b, b + 1]; })();
const touches = (a, b) => S.BLOCKSEGS[a].some(x => S.BLOCKSEGS[b].includes(x));
/** Fillers: rooftops that share no street with the given ones (nor with each other). */
function fillers(avoid, n) { const out = []; for (let b = S.NB - 1; b >= 0 && out.length < n; b--) if (avoid.indexOf(b) < 0 && avoid.concat(out).every(x => !touches(x, b))) out.push(b); return out; }
/** A raid with the two given installations (types ta, tb) on blocks pa, pb and fillers of types S / H far away. */
function pairRaid(seed, pa, pb, ta, tb) { const f = fillers([pa, pb], 6), s = S.newRaid(seed); S.place(s, pa, ta); S.place(s, pb, tb); f.forEach((b, i) => S.place(s, b, i % 2 ? 'H' : 'S')); const r = S.startRaid(s); if (r) throw new Error(r); return s; }
const farFrom = a => { for (let b = 0; b < S.NB; b++) if (b !== a && !touches(a, b)) return b; };

// 1. the district, the crew, the cards
{ ok(S.R === 7 && S.NB === 36 && S.BRIDGES.length === 2 && S.FRONTS[0].length >= 4, 'mock N\'s district: 6x6 blocks (' + S.SEGS.length + ' street segments), river with 2 bridges, an entry pool of ' + S.FRONTS[0].length + ' nodes');
  ok(S.OPR.join() === 'GUNNER,SAPPER,HACKER,FIXER' && S.OPR.every(k => S.STARTER[k].length === 6 && S.STARTER[k].every(id => S.CARDS[id].cls === k)), 'four operatives, each with a 6-card starter deck of its own class');
  ok(Object.keys(S.CARDS).every(id => S.CARDS[id].str === ({ C: 1, U: 2, R: 3 })[S.CARDS[id].rar]) && S.CARD_LIST.length === 58, 'rarity sets strength (common 1, uncommon 2, rare 3) over the ' + S.CARD_LIST.length + ' cards of the 12 raid families');
  const dataDir = path.join(__dirname, '..', 'export_fourwedge', 'data');
  if (fs.existsSync(path.join(dataDir, 'families.json')) && fs.existsSync(path.join(dataDir, 'cards.json'))) {
    const fam = JSON.parse(fs.readFileSync(path.join(dataDir, 'families.json'), 'utf8')).families, cards = JSON.parse(fs.readFileSync(path.join(dataDir, 'cards.json'), 'utf8')).cards, names = {};
    Object.keys(fam).forEach(k => { names[fam[k].name] = fam[k].cls; });
    ok(S.FAMILY_ORDER.length === 12 && S.FAMILY_ORDER.every(n => names[n] === S.FAMILIES[n].cls), 'the real family names of families.json, three per class: ' + S.FAMILY_ORDER.join(' '));
    const exp = Object.keys(cards).filter(k => names[cards[k].family] && 'CUR'.indexOf(cards[k].rarity) >= 0).map(k => cards[k].id + ':' + cards[k].family + ':' + cards[k].rarity).sort().join(' ');
    ok(exp === S.CARD_LIST.map(c => c.id + ':' + c.fam + ':' + c.rar).sort().join(' '), 'the card list equals cards.json (family, rarity) for the 12 raid families');
  } else ok(true, '(cards.json not found, data comparison skipped)');
  ok(S.CORE.length === 12 && ['REINFORCE', 'ARMOR', 'HACK', 'RUSH', 'SIGHT', 'EMP'].every(n => S.CORE.some(w => S.coreName(w) === n)), 'the corp pool is mock N\'s: REINFORCE, ARMOR, HACK, RUSH, SIGHT, EMP (and a quiet wedge that is never drawn)');
  ok(L.SQUAD_AT.length === 5 && Object.keys(S.COMBOS).length === 6, 'five pauses (five squads) so a build can grow; six combos'); }

// 2. installation count = sum of operative levels; setup rules
{ const s = S.newRaid(1); ok(s.n === 8 && S.totalLevels(s.levels) === 8 && s.insts.length === 8, 'installations = sum of the four operative levels (2 each = 8)');
  S.place(s, 7, 'A'); ok(S.place(s, 7, 'D') !== '' && S.startRaid(s) !== '' && s.phase === 'setup', 'a rooftop holds one installation; the raid will not start until all 8 are placed');
  for (let i = 1; i < 8; i++) S.place(s, B8[i], TYPES[i % 4]); ok(S.place(s, 35, 'A') !== '', 'a ninth installation is refused'); ok(S.startRaid(s) === '' && s.phase === 'plan', 'with all 8 placed the raid starts at pause 1'); }

// 3. offers: three per pause, one per operative, seeded and shown before acting
{ const a = started(3, B8), b = started(3, B8), c = started(4, B8), view = s => JSON.stringify([s.rt, s.offers, s.core]);
  ok(view(a) === view(b) && view(a) !== view(c), 'offers are seeded by the deal: same deal same offers, another deal other offers');
  ok(a.phase === 'plan' && a.offers.length === 3 && new Set(a.offers.map(o => o.op)).size === 3 && a.tick === 0 && /Offers:/.test(a.log.map(e => e.text).join(' ')), 'pause 1 shows 3 offers from 3 different operatives before the player acts');
  ok(a.offers.every(o => S.OPR.indexOf(o.op) >= 0 && S.FAMILIES[o.fam].cls === o.op && o.type === a.rt[o.op] && S.CARDS[o.card].fam === o.fam && S.CARDS[o.card].rar === o.rar && S.CARDS[o.card].str === o.str), 'each offer is a family of its operative\'s class, with a real card of that family and rarity, and goes to the type its operative sits on');
  ok(a.offers.map(o => o.id).join() === 'O1,O2,O3', 'offers are identified in a fixed order (O1, O2, O3)');
  const rar = { C: 0, U: 0, R: 0 }; for (let sd = 1; sd <= 40; sd++) { const s = started(sd, B8); s.offers.forEach(o => rar[o.rar]++); } ok(rar.C > rar.U && rar.U > 0 && rar.R > 0, 'rarities C / U / R all appear, commons most (' + rar.C + ' / ' + rar.U + ' / ' + rar.R + ' in 40 deals)');
  const d = S.starterDecks(); d.GUNNER = ['AIM']; d.SAPPER = ['AIM'.length ? 'BLAST' : 'BLAST']; d.HACKER = ['MARK', 'MARK', 'MARK']; d.FIXER = ['DRAIN', 'DRAIN', 'DRAIN'];
  let only = true; for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8, d); s.offers.forEach(o => { if (!{ AIM: 1, BLAST: 1, MARK: 1, DRAIN: 1 }[o.fam]) only = false; }); } ok(only, 'offers are drawn from the operatives\' decks (a thinned deck only offers its own families)');
  const e = started(3, B8), e0 = JSON.stringify(e.offers); S.undo(e); ok(true, 'undo with nothing to undo is harmless'); ok(JSON.stringify(e.offers) === e0, 'the offers do not change by themselves'); }

// 4. a pick installs on its type for the raid and stacks
{ const s = started(5, B8), o = s.offers[1];
  ok(S.begin(s) !== '' && s.phase === 'plan', 'Run is refused until a pick or a skip is made, with the reason');
  ok(S.pick(s, o.id) === '' && s.decided && s.owned[o.type].length === 1 && s.stack[o.type][0].fam === o.fam && s.stack[o.type][0].str === o.str, 'a pick installs the offer on its type as a lasting upgrade');
  ok(S.pick(s, s.offers[0].id) !== '' && /already chose/.test(S.pick(s, s.offers[0].id)), 'a second pick in the same pause is refused with the reason');
  ok(S.undo(s) && !s.decided && s.owned[o.type].length === 0 && s.stack[o.type].length === 0, 'undo takes the pick back');
  S.pick(s, o.id); s.units.forEach(u => { u.out = 1; }); s.van.hp = 1e9; S.resume(s);
  ok(s.phase === 'plan' && s.owned[o.type].some(p => p.card === o.card) && !s.decided && s.offers.length === 3, 'the pick persists into the next pause, which brings 3 new offers');
  const t = started(6, B8); S.give(t, 'A', 'FOLLOWUP'); ok(t.stack.A[0].str === 1, 'a common is strength 1'); S.give(t, 'A', 'RAMPAGE'); ok(t.stack.A.length === 1 && t.stack.A[0].n === 2 && t.stack.A[0].str === 3 && t.stack.A[0].rar === 'U', 'a second pick of the same family on the same type stacks: one effect, strength 1 + 2 = 3 (best card shown)');
  S.give(t, 'A', 'BREACH'); ok(t.stack.A[0].str === L.STR_MAX && t.stack.A[0].n === 3, 'strength is the sum up to ' + L.STR_MAX + ' (1 + 2 + 3 = 6)');
  const c = started(6, B8); c.offers[0] = { id: 'O1', op: 'GUNNER', cls: 'GUNNER', fam: 'HOT', rar: 'C', str: 1, card: 'HOT', type: 'S' }; for (let k = 0; k < 3; k++) S.give(c, 'S', 'HOT');
  const r = S.pick(c, 'O1'); ok(/stacked 3 deep/.test(r) && c.owned.S.length === 3 && !c.decided, 'the cap is ' + L.FAM_CAP + ' picks of one family per type: a fourth is refused with the reason');
  const u = started(6, B8); S.give(u, 'A', 'FOLLOWUP'); S.give(u, 'D', 'FOLLOWUP'); ok(u.stack.A[0].uid !== u.stack.D[0].uid && S.famCount(u, 'A', 'FOLLOW-UP') === 1, 'the same family on two types is two separate upgrades');
  const w = started(6, B8); S.give(w, 'A', 'FOLLOWUP'); S.give(w, 'A', 'HOT'); ok(w.stack.A.length === 2 && w.landed.I1 === w.stack.A[w.stack.A.length - 1] && !w.landed.I3, 'a type holds several families; installations of a type carry them, other types carry none'); }

// 5. combos: only on a shared street
{ const [pa, pb] = PA, far = farFrom(pa);
  const near = pairRaid(1, pa, pb, 'A', 'D'); S.give(near, 'A', 'FOLLOWUP'); S.give(near, 'D', 'BLAST');
  const live = S.liveCombos(near), sh = S.shared(near, 'I1', 'I2');
  ok(sh.length > 0 && live.KILLBOX && live.KILLBOX.join() === sh.slice().sort().join() && Object.keys(live).length === 1, 'KILL BOX (FOLLOW-UP + BLAST) is live on exactly the street the two installations share (' + sh.join() + ')');
  ok(S.comboOn(near, 'KILLBOX', sh[0]) && S.mine(near, 'I1').filter(x => sh.indexOf(x) < 0).every(x => !S.comboOn(near, 'KILLBOX', x)), 'streets covered by only one of them are not in the combo');
  const apart = pairRaid(1, pa, far, 'A', 'D'); S.give(apart, 'A', 'FOLLOWUP'); S.give(apart, 'D', 'BLAST');
  ok(!touches(pa, far) && Object.keys(S.liveCombos(apart)).length === 0 && S.comboStatus(apart, 'KILLBOX').state === 'apart', 'both families owned, but installations that share no street: no combo (the build panel says so)');
  const one = pairRaid(1, pa, pb, 'A', 'D'); S.give(one, 'A', 'FOLLOWUP'); const st = S.comboStatus(one, 'KILLBOX'); ok(st.state === 'one' && st.need === 'BLAST', 'one piece owned: the build panel says which piece is missing (' + st.need + ')');
  const same = pairRaid(1, pa, pb, 'A', 'D'); S.give(same, 'A', 'FOLLOWUP'); S.give(same, 'A', 'BLAST'); ok(S.liveCombos(same).KILLBOX && S.liveCombos(same).KILLBOX.length === S.mine(same, 'I1').length, 'both families on one type: its installations cover them all');
  const conv = pairRaid(1, pa, pb, 'A', 'D'); S.give(conv, 'A', 'FOLLOWUP'); S.give(conv, 'D', 'BLAST'); S.convert(conv, 'I2', 'S'); ok(!S.liveCombos(conv).KILLBOX, 'changing an installation\'s type away breaks the combo');
  const sigs = Object.keys(S.COMBO_PAIRS); let n = 0, names = [];
  sigs.forEach(k => { const g = S.COMBO_SIG[k], c = (fam, ops) => { for (const o of ops) for (const id of S.STARTER[o]) if (S.CARDS[id].fam === fam) return id; return S.CARD_LIST.filter(x => x.fam === fam)[0].id; };
    const s = pairRaid(1, pa, pb, 'A', 'D'); S.give(s, 'A', c(g[0], S.OPR)); S.give(s, 'D', c(g[1], S.OPR)); if (S.liveCombos(s)[k] && S.comboStatus(s, k).state === 'live') { n++; names.push(S.COMBOS[k]); } });
  ok(n === 6, 'all six combos (' + names.join(', ') + ') go live when their two signature families sit on touching installations (' + n + '/6)');
  const pinned = withBlast => { const s = pairRaid(1, pa, pb, 'A', 'D'); S.give(s, 'A', 'FOLLOWUP'); S.give(s, 'D', withBlast ? 'BLAST' : 'VIRUS'); S.forceCore(s, 'LULL'); S.skip(s); S.begin(s); s.units.forEach((u, i) => { if (i) u.out = 1; }); const u = s.units[0], z = S.shared(s, 'I1', 'I2')[0];
    u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = S.SEGBY[z].len; u.ct = 'S'; s.blocks[z] = { dmg: 0, max: 99, src: 'X', op: 'I2', opn: 'SAPPER', type: 'D' }; S.step(s); return u.stop; };
  const pa1 = pinned(false), pb1 = pinned(true); ok(pa1 > 0 && pb1 >= pa1 * 2, 'the live KILL BOX pins a unit held at a barricade much longer than the plain FOLLOW-UP (' + pb1 + ' ticks instead of ' + pa1 + ')'); }

// 6. reroll once per raid; skip for an extra type change; one type change per pause
{ const s = started(7, B8), before = JSON.stringify(s.offers);
  ok(S.rerollsLeft(s) === 1 && S.reroll(s) === '' && JSON.stringify(s.offers) !== before && S.rerollsLeft(s) === 0 && s.offers.length === 3, 'the reroll draws 3 new offers');
  ok(/spent/.test(S.reroll(s)) && JSON.stringify(s.offers) !== before, 'a second reroll in the same raid is refused with the reason');
  const t = started(7, B8), t2 = started(7, B8); S.reroll(t); S.reroll(t2); ok(JSON.stringify(t.offers) === JSON.stringify(t2.offers), 'the rerolled offers are seeded too');
  S.pick(s, s.offers[0].id); s.units.forEach(u => { u.out = 1; }); s.van.hp = 1e9; S.resume(s); ok(s.phase === 'plan' && S.rerollsLeft(s) === 0 && /spent/.test(S.reroll(s)), 'the reroll is once per raid, not once per pause');
  const k = started(7, B8), id = k.insts[0], to = k.itype[id] === 'A' ? 'D' : 'A';
  ok(S.skip(k) === '' && k.decided && k.pickedId === null && k.owned.A.length + k.owned.D.length + k.owned.S.length + k.owned.H.length === 0 && S.typeChangesLeft(k) === L.TYPE_CHANGES + L.SKIP_TYPE, 'skipping takes no upgrade and gives ' + L.SKIP_TYPE + ' extra type change');
  ok(S.convert(k, id, to) === '' && S.convert(k, k.insts[1], k.itype[k.insts[1]] === 'D' ? 'A' : 'D') === '' && /No installation type change left/.test(S.convert(k, k.insts[2], k.itype[k.insts[2]] === 'S' ? 'H' : 'S')), 'after a skip two type changes are allowed, a third is refused');
  const m = started(7, B8); ok(S.convert(m, id, to) === '' && /No installation type change left/.test(S.convert(m, m.insts[1], m.itype[m.insts[1]] === 'D' ? 'A' : 'D')), 'without a skip: one type change per pause');
  m.units.forEach(u => { u.out = 1; }); m.van.hp = 1e9; S.resume(m); ok(m.phase === 'plan' && S.typeChangesLeft(m) === L.TYPE_CHANGES, 'the allowance returns at the next pause');
  const sd = started(8, B8), types = [Object.assign({}, sd.rt)]; sd.van.hp = 1e9; for (let p = 0; p < 4; p++) { sd.units.forEach(u => { u.out = 1; }); S.resume(sd); if (sd.phase === 'plan') types.push(Object.assign({}, sd.rt)); }
  ok(types.length === 5 && types.every(x => S.OPR.map(o => x[o]).sort().join('') === 'ADHS') && types.every((x, i) => !i || JSON.stringify(x) !== JSON.stringify(types[i - 1])), 'the operatives sit on the four types, one each, and swap seats at every pause'); }

// 7. the corp gains one visible buff per pause, announced a pause ahead, and it stacks
{ let announced = true, quiet = true, varied = new Set(), diff = true;
  for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8); s.van.hp = 1e9; for (let p = 0; p < L.SQUAD_AT.length; p++) { const b = S.buffAt(sd, p); if (b === 'LULL') quiet = false; if (p && b === S.buffAt(sd, p - 1)) diff = false; varied.add(S.coreName(b)); if (s.core !== b) announced = false; if (p < L.SQUAD_AT.length - 1) { s.units.forEach(u => { u.out = 1; }); S.resume(s); } } }
  ok(announced && quiet && diff && varied.size >= 4, 'the buff of every pause is known a pause ahead (buffAt), never the quiet wedge, never the same twice in a row, and it varies (' + [...varied].join(' ') + ')');
  const mk = () => { const s = started(8, B8); S.give(s, 'A', 'FOLLOWUP'); S.give(s, 'D', 'VIRUS'); S.give(s, 'S', 'MARK'); S.give(s, 'H', 'DRAIN'); S.pick(s, s.offers[0].id); return s; };
  { const s = mk(); S.forceCore(s, 'REINFORCE'); const n0 = s.units.length; S.begin(s); ok(s.units.length === n0 + L.EXTRA_UNITS && s.corpN.REINFORCE === 1, 'buff REINFORCE: an extra corp unit joins and the buff is counted'); }
  { const pin = arm => { const s = mk(); S.forceCore(s, arm ? 'ARMOR' : 'LULL'); S.begin(s); const id = s.insts.filter(i => s.itype[i] === 'A')[0]; s.units.forEach((x, i) => { if (i) x.out = 1; }); const u = s.units[0], z = S.mine(s, id)[0]; u.seg = z; u.node = S.SEGBY[z].a; u.to = S.SEGBY[z].b; u.prog = 0; u.ct = 'S'; S.step(s); return u.stop; };
    const a = pin(false), b = pin(true); ok(a > 0 && b > 0 && b < a, 'buff ARMOR: our effects weaken (pin ' + a + ' ticks -> ' + b + ')'); }
  { const s = mk(); s.van.hp = 1e9; S.forceCore(s, 'ARMOR'); S.begin(s); s.units.forEach(u => { u.out = 1; }); S.resume(s); S.pick(s, s.offers[0].id); S.forceCore(s, 'ARMOR'); S.begin(s); s.units.forEach(u => { u.out = 1; }); S.resume(s); S.pick(s, s.offers[0].id); S.forceCore(s, 'LULL'); S.begin(s);
    ok(s.corpN.ARMOR === 2 && s.armor === true, 'corp buffs stack and persist: ARMOR x2 after two landings, still in force on a later quiet round'); }
  { const s = mk(); s.van.hp = 1e9; S.forceCore(s, 'HACK:A'); const offA = s.insts.filter(i => s.itype[i] === 'A'); ok(offA.length > 0 && offA.every(i => s.off[i]) && s.insts.filter(i => s.itype[i] !== 'A').every(i => !s.off[i]), 'buff HACK ATTACK: every ATTACK installation is offline, the others work');
    S.begin(s); ok(s.hackN.A === 1, 'the landed HACK is counted'); s.units.forEach(u => { u.out = 1; }); S.resume(s); S.pick(s, s.offers[0].id); S.forceCore(s, 'LULL'); S.begin(s); const id = offA[0];
    const t0 = s.roundT0; s.tick = t0; const early = !S.acts(s, id); s.tick = t0 + L.HACK_TICKS * s.hackN.A; ok(early && S.acts(s, id), 'an earlier HACK still bites the first ' + (L.HACK_TICKS * s.hackN.A) + ' ticks of a later round, then the type comes back'); }
  { const mkF = h => { const s = started(8, B8); S.give(s, 'A', 'FOLLOWUP'); S.give(s, 'D', 'HAYWIRE'); S.give(s, 'S', 'TURRET'); S.give(s, 'H', 'MARK'); S.forceCore(s, 'HACK:A'); return s; };
    const fw = pairRaid(8, PA[0], PA[1], 'D', 'S'); S.give(fw, 'D', 'HAYWIRE'); S.give(fw, 'S', 'TURRET'); S.give(fw, 'A', 'FOLLOWUP'); S.forceCore(fw, 'HACK:D'); ok(!!fw.jack.FIREWALL && fw.insts.every(i => !fw.off[i]), 'the FIREWALL combo (HAYWIRE + REWIRE on touching installations) blocks a corp HACK');
    const nf = pairRaid(8, PA[0], PA[1], 'D', 'S'); S.give(nf, 'D', 'HAYWIRE'); S.give(nf, 'A', 'FOLLOWUP'); S.forceCore(nf, 'HACK:D'); ok(!nf.jack.FIREWALL && nf.insts.some(i => nf.off[i]), 'without it the same HACK takes the type offline'); }
  { const mv = rush => { const s = mk(); S.forceCore(s, rush ? 'RUSH' : 'LULL'); S.begin(s); S.step(s); return s.units[0].prog; }; const a = mv(false), b = mv(true); ok(b > a && Math.abs(b / a - (1 + L.RUSH_STEP)) < 1e-9, 'buff RUSH: corp units move faster (' + a + ' -> ' + b + ' per tick)'); }
  { const nav = sight => { const s = mk(); S.forceCore(s, sight ? 'SIGHT' : 'LULL'); S.begin(s); const r0 = S.route(s, 3, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]); s.blocks[sg] = { dmg: 0, max: 200, src: 'DELAY', op: 'I1', opn: 'SAPPER', type: 'D', hidden: true }; return { r0: r0.join(), r1: S.route(s, 3, 'PATROL', 45).join(), sight: s.sight }; };
    const a = nav(false), b = nav(true); ok(a.sight === false && b.sight === true && a.r1 === a.r0 && b.r1 !== b.r0, 'buff SIGHT: a hidden barricade is invisible to the corp nav until SIGHT has landed'); }
  { const s = S.newRaid(2); [7, 8, 13, 20, 26, 5, 35, 3].forEach((b, i) => S.place(s, b, TYPES[i % 4])); S.startRaid(s); TYPES.forEach(t => S.give(s, t, 'FOLLOWUP')); S.forceCore(s, 'EMP');
    const dense = S.densest2x2(s).slice().sort().join(), want = ['I1', 'I2', 'I3'].join(); ok(dense === want && s.insts.every(i => !!s.off[i] === (want.split(',').indexOf(i) >= 0)), 'buff EMP knocks out the densest 2x2 cluster (' + dense + ') and nothing else'); } }

// 8. entries change per pause and are shown a pause ahead
{ let diff = true, two = true, ahead = true; for (let sd = 1; sd <= 12; sd++) { const s = started(sd, B8); s.van.hp = 1e9; for (let p = 0; p < L.SQUAD_AT.length; p++) { const e = S.entriesAt(sd, p); if (e.length !== L.ENTRIES_PER) two = false; if (p > 0 && e.join() === S.entriesAt(sd, p - 1).join()) diff = false; if (JSON.stringify(s.entries) !== JSON.stringify(e)) ahead = false; if (p < L.SQUAD_AT.length - 1) { s.units.forEach(u => { u.out = 1; }); S.resume(s); } } }
  ok(two && diff && ahead, 'corp entries are ' + L.ENTRIES_PER + ' nodes per pause, a different pair each pause, and the squad appears exactly at the entries that were telegraphed'); }

// 9. a barricade reroutes a unit
{ const s = started(11, B8); S.begin(s); const e = S.entriesAt(11, 0)[0], r0 = S.route(s, e, 'PATROL', 45), sg = S.segBetween(r0[0], r0[1]);
  s.blocks[sg] = { dmg: 0, max: 200, src: 'VIRUS', op: 'I1', opn: 'SAPPER', type: 'D' }; const r1 = S.route(s, e, 'PATROL', 45);
  ok(r1 && r0.join() !== r1.join() && S.segBetween(r1[0], r1[1]) !== sg, 'a barricade on the first street of the shortest path reroutes the unit the long way (' + r0.length + ' -> ' + r1.length + ' nodes)'); }

// 10. each of the three win paths can end a raid; a raid with none ends at the first arrival
{ const base = () => { resetL(); L.SCRUB_N = 1000; L.UPLINK_HP = 100000; L.WILL = 100000; };
  base(); { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'arrive' && !s.result.win && s.result.lost === 10 && /reaches the site/.test(s.log[s.log.length - 1].text), 'with all three paths out of reach the first corp arrival ends the raid and costs the unscrubbed evidence (lost ' + s.result.lost + ')'); }
  base(); L.SCRUB_N = 1; { const s = started(9, B8); while (s.phase !== 'done') S.resume(s); ok(s.result.kind === 'hold' && s.result.win && s.result.lost === 0, 'HOLD: the scrub finishes before the first arrival (tick ' + s.result.tick + ')'); }
  base(); { const s = started(9, B8); S.pick(s, s.offers[0].id); S.begin(s); s.will = 0.5; s.units[0].stop = 5; S.step(s); ok(s.phase === 'done' && s.result.kind === 'rout' && s.result.win && s.result.lost === 0, 'ROUT: stall dealt drains the corp will to 0 and the squads pull back'); }
  base(); { const s = S.newRaid(9); const vb = S.SEGBLOCKS[s.van.seg][0]; S.place(s, vb, 'A'); B8.filter(b => b !== vb).slice(0, 7).forEach((b, i) => S.place(s, b, TYPES[(i + 1) % 4])); S.startRaid(s); S.give(s, 'A', 'MARK'); s.van.hp = 1; S.skip(s); S.begin(s); S.step(s);
    ok(s.phase === 'done' && s.result.kind === 'uplink' && s.result.win && /command van/.test(s.log[s.log.length - 1].text), 'BURN THE UPLINK: installations whose zone touches the van destroy it and the raid is called off'); }
  resetL(); }

// 11. five pauses play out; replay: same script, same raid; a different deal differs
{ const s = started(12, B8); s.van.hp = 1e9; let pauses = 1; while (s.phase !== 'done') { s.units.forEach(u => { u.out = 1; }); S.resume(s); if (s.phase === 'plan') pauses++; } ok(pauses === 5 && s.spins.length === 5, 'a raid with the corp held off sees all 5 pauses and 5 sets of offers (' + pauses + ')'); }
const SCRIPT = { setup: B8.map((b, i) => [b, TYPES[i % 4]]), pauses: [{ pick: 1 }, { reroll: true, pick: 0, convert: ['I1', 'D'] }, { skip: true, convert: ['I3', 'A'] }, { pick: 2 }, {}] };
{ const a = S.playScript(3, SCRIPT), b = S.playScript(3, SCRIPT), c = S.playScript(4, SCRIPT);
  ok(digest(a) === digest(b), 'the scripted raid (picks, a reroll, a skip, type changes) replays with an equal digest twice (' + a.result.kind + ' at tick ' + a.result.tick + ', lost ' + a.result.lost + ', ' + a.firedLog.length + ' effects)');
  ok(digest(a) !== digest(c), 'a different deal gives a different raid'); }

// 12. nothing predictive is on offer during planning
{ ok(!S.eta && !S.preview && !S.project && !S.forecast, 'the sim API has no ETA, preview or projection function for a page to show'); }

// 13. page smoke with a stub DOM: load index.html, click every handler
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, timers = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => { if (t === 'keydown') keyHandlers.push(f); } }, setInterval: () => ++intervals, clearInterval: () => {}, setTimeout: f => { timers++; f(); return 1; }, clearTimeout: () => {}, console, Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'rogue_sim.js'), 'utf8'), ctx);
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
    ok(/@media \(min-width: 1100px\)[^}]*#main \{ flex-direction: row/.test(html) && /#main \{ display: flex; flex-direction: column/.test(html) && /id="mapcol"/.test(html) && /id="offercol"/.test(html), 'layout: map and the offer / build panel side by side from 1100 px, stacked below that');
    const bd = els.board.innerHTML;
    ok(!/<(g|span)[^>]*onclick=/.test(bd + els.insts.innerHTML) && /onmousedown=/.test(bd) && /onmousedown=/.test(els.insts.innerHTML), 'board and chip handlers fire on mousedown (a redraw between down and up cannot lose a click)');
    ok(/blockClick\(35\)/.test(bd) && /zg0/.test(bd) && /zg35/.test(bd) && !/zg3" style="display:block/.test(bd), '36 rooftops have a handler and a pre-drawn hidden zone outline');
    ok(/Corp briefing/.test(els.brief.innerHTML) && S.briefing(run('raid.seed')).squads.every(q => els.brief.innerHTML.indexOf('Squad ' + q.squad + ' ') >= 0), 'the start screen shows the corp briefing (unit types per squad, no routes)');
    ok(/FIRST ENTRY/.test(bd) && /NEXT PAUSE/.test(bd) && /FIRST BUFF/.test(els.tray.innerHTML) && /NEXT PAUSE/.test(els.tray.innerHTML), 'the map marks this pause\'s corp entries and the next pause\'s one pause ahead; the tray announces the corp buffs the same way');
    run("pickType('D'); blockClick(7)"); ok(run('raid.ops.I1') === 7 && run('raid.itype.I1') === 'D', 'setup: pick a type, click a rooftop: the installation stands there');
    run('startClick()'); ok(run('raid.phase') === 'setup' && /more installation/.test(run('msg')), 'Start is refused until all are placed, with the reason');
    run('undoPlay()'); ok(run('raid.ops.I1') === null, 'Undo takes the placement back');
    B8.forEach((b, i) => run("pickType('" + TYPES[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); ok(run('raid.phase') === 'plan' && /pickOffer\('O1'\)/.test(els.offers.innerHTML), 'all 8 placed: Start shows the three offers');
    const of = els.offers.innerHTML;
    ok((of.match(/class="offer/g) || []).length === 3 && /pickOffer\('O2'\)/.test(of) && /pickOffer\('O3'\)/.test(of) && S.OPR.filter(o => of.indexOf(o) >= 0).length >= 3 && /goes to/.test(of) && /strength \d/.test(of) && /(COMMON|UNCOMMON|RARE)/.test(of), 'three offer cards: family, rarity, strength, the operative and the installation type each goes to');
    ok(!/class="offer[^"]*"[^>]*reel/.test(of) && !/reel|nudge|hold/i.test(els.offerbtns.innerHTML + of), 'no reels, holds or nudges anywhere');
    const bld = els.build.innerHTML; ok((bld.match(/class="tc/g) || []).length === 4 && S.TYPE_LETTERS.every(t => bld.indexOf(S.TYPE_NAME[t]) >= 0) && Object.keys(S.COMBOS).every(k => bld.indexOf(S.COMBOS[k]) >= 0) && /needs /.test(bld), 'the build panel shows the four types with their upgrades and all six combos (live, one piece away or needed)');
    const planText = [html.replace(/<script>[\s\S]*?<\/script>/, ''), ...Object.keys(els).filter(k => k !== 'tip').map(k => els[k].innerHTML + ' ' + els[k].textContent)].join(' ').replace(/<[^>]*>/g, ' ');
    ok(!/\bETA\b|you lose|would lose|evidence lost|lost \d|if you run|preview|projected|forecast|will arrive/i.test(planText), 'during planning the page text has no ETA, no projection and no preview');
    run('goRun()'); ok(run('raid.phase') === 'plan' && /Pick one/.test(run('msg')) && run('msgBad') === true, 'Run before a pick is refused on the page with the reason');
    run('pickOffer(\'O1\')'); const o1 = run('raid.offers[0]'); ok(run('raid.decided') === true && run('raid.owned.' + o1.type + '.length') === 1 && /installed on/.test(run('msg')) && /TAKEN/.test(els.offers.innerHTML), 'click an offer: it installs on its type, the card is marked TAKEN');
    run("pickOffer('O2')"); ok(/already chose/.test(run('msg')) && run('msgBad') === true, 'a second pick is refused on the page with the reason');
    run('undoPlay()'); ok(run('raid.decided') === false, 'Undo takes the pick back'); run('rerollClick()'); ok(run('raid.rerolls') === 1, 'the reroll button draws new offers'); run('rerollClick()'); ok(/spent/.test(run('msg')) && run('msgBad') === true, 'a second reroll is refused with the reason');
    run('skipClick()'); ok(run('raid.decided') === true && run('GA.typeChangesLeft(raid)') === 2, 'the skip button gives up the pick for an extra type change'); run('undoPlay()');
    run('tipBlock(3)'); const before = els.board.innerHTML; run('tipBlock(3)'); ok(els.board.innerHTML === before && els.zg3.style.display === 'block' && timers >= 1, 'hover only shows a pre-drawn zone outline through a debounce timer, never rebuilding the board'); run('tipBlock(4)'); ok(els.zg3.style.display === 'none' && els.zg4.style.display === 'block', 'the hover outline follows the rooftop');
    run("blockClick(7); convertTo('H')"); ok(run('raid.itype.I1') === 'H' && run('raid.converted') === 1, 'select an installation, pick a type: one change');
    run("selectInst('I2'); convertTo('A')"); ok(/No installation type change left/.test(run('msg')) && run('msgBad') === true, 'a second change this pause is refused with the reason');
    ok(/class="band"[^>]*stroke-width="12" stroke-opacity="0.4"/.test(els.board.innerHTML), 'every installation draws a zone band in its type color'); ok(/CORP VAN/.test(els.board.innerHTML) && /\(\w+ unit\)/.test(els.board.innerHTML), 'the van is on the map and every corp unit carries its type icon');
    ok(/HOLD/.test(els.meters.innerHTML) && /ROUT/.test(els.meters.innerHTML) && /UPLINK/.test(els.meters.innerHTML) && !/ETA/.test(els.meters.innerHTML), 'all three win meters are shown (progress only)');
    run('raid.will = LV.WILL * 0.1; drawMeters(); render()'); ok(/class="meter pulse"><b>ROUT/.test(els.meters.innerHTML), 'a meter within 20% of done pulses'); run('raid.will = LV.WILL; render()');
    ok(/DEFEND &gt; ATTACK &gt; HEAL &gt; STATUS &gt; DEFEND/.test(els.brief.innerHTML) && Object.keys(S.COMBOS).every(k => els.legend.innerHTML.indexOf(S.COMBOS[k]) >= 0) && /Corp buffs/.test(els.tray.innerHTML), 'the counter cycle, the six-combo legend and the corp buff tray are on the page');
    keyHandlers.forEach(f => f({ key: '2', preventDefault() {} })); ok(run('raid.decided') === true && run('raid.pickedId') === 'O2', 'the number keys pick an offer');
    ok(/pips/.test('pips') && (els.board.innerHTML.match(/class="mpip"/g) || []).length === 8 * 5 && /class="pip on"/.test(els.build.innerHTML), 'map icons and the build panel show the stack pips');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); ok(run('raid.phase') === 'run' && intervals >= 1, 'Space starts the run');
    ok(/BUILD going into the run/.test(els.log.innerHTML) && /CORP BUFF lands/.test(els.log.innerHTML) && /PICK /.test(els.log.innerHTML), 'at Run the log says what was picked, the build, and what the corp gained');
    run('pickOffer(\'O1\')'); ok(/Picks are for the pause/.test(run('msg')), 'picks are refused while the corp walks, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipRun()'); ok(run('raid.phase') === 'plan' && run('raid.squadNext') === 2 && run('raid.owned.A.length + raid.owned.D.length + raid.owned.S.length + raid.owned.H.length') === 1, 'it runs to the next pause, with the earlier pick kept and three new offers');
    run('skipRun()'); ok(/Pick one of the offers/.test(run('msg')), 'skipping ahead without a pick is refused with the reason');
    ok(/buff/.test(els.tray.innerHTML) && run('Object.keys(raid.corpN).length') >= 1, 'the corp buff tray shows what the corp has landed so far');
    let lit = false; run("pickOffer('O1')"); run('goRun()'); for (let k = 0; k < 60 && run('raid.phase') === 'run'; k++) { run('tickOnce()'); if (/F-UP|HOT|AIM|VIRUS|DELAY|BLAST|MARK|JAM|HAYWIRE|REFLECT|DRAIN|REWIRE|COMBO|BARRICADE/.test(els.board.innerHTML)) lit = true; }
    ok(lit, 'during playback the street shows the carried effect');
    for (let k = 0; k < 12 && run('raid.phase') !== 'done'; k++) { if (run('raid.phase') === 'plan' && !run('raid.decided')) run("pickOffer('O1')"); if (run('raid.phase') === 'plan' && !run('raid.decided')) run('skipClick()'); run('skipRun()'); } ok(run('raid.phase') === 'done' && els.banner.textContent.length > 10 && els.log.innerHTML.length > 200 && /stalled \d+ ticks/.test(els.recap.innerHTML) && run('raid.recaps.length') >= 1, 'a whole raid plays to the end by the page handlers (' + els.banner.textContent + ')');
    ok(els.moment.className === 'win' || els.moment.className === 'lose', 'the end of the raid shows a big moment banner (' + els.moment.className + ': ' + els.moment.innerHTML.replace(/<[^>]*>/g, ' ').slice(0, 60) + ')');
    ['hold', 'rout', 'uplink'].forEach(k => { run("raid.result = { kind: '" + k + "', win: true, tick: 7, lost: 0 }; raid.phase = 'done'; drawMoment()"); ok(els.moment.className === 'win' && els.moment.innerHTML.indexOf(S.WIN_KINDS[k] + '!') === 0, 'win path ' + k + ' ends the raid with the banner "' + S.WIN_KINDS[k] + '!"'); });
    run("raid.result = { kind: 'arrive', win: false, tick: 9, lost: 4 }; drawMoment()"); ok(els.moment.className === 'lose' && /CORP REACHED/.test(els.moment.innerHTML), 'a lost raid shows its own banner');
    run('render()'); ok(/Draft/.test(els.draft.innerHTML) && /takeCard\(/.test(els.draft.innerHTML) && /removeCard\(/.test(els.draft.innerHTML) && /raidAgain\(/.test(els.draft.innerHTML) && /Corp briefing/.test(els.draft.innerHTML), 'after the raid the draft screen offers cards, removal, the briefing and "Raid again"');
    const n0 = run('decks.GUNNER.length'), offer = run('draft.offers.GUNNER[0]'); run("takeCard('GUNNER','" + offer + "')"); ok(run('decks.GUNNER.length') === n0 + 1, 'taking a card changes the deck the offers are drawn from');
    run("removeCard('SAPPER', 0)"); ok(run('decks.SAPPER.length') === 5, 'removing a card thins the deck'); run("takeCard('HACKER','" + run('draft.offers.HACKER[0]') + "')"); ok(/No draft action left/.test(run('msg')), 'the draft refuses a third action with the reason');
    run('raidAgain()'); ok(run('raid.phase') === 'setup' && run('seed') === run('raid.seed') && run('raid.decks.GUNNER.length') === n0 + 1, 'Raid again starts the same deal with the drafted decks');
    clickAll(); B8.forEach((b, i) => run("pickType('" + TYPES[i % 4] + "'); blockClick(" + b + ")")); run('startClick()'); clickAll(); run('skipClick()'); run('skipRun()'); run("pickOffer('O1')"); run('skipRun()'); clickAll(); clickAll();
    ok(clicked >= 15, 'clicked every handler on the page without an exception (' + clicked + ' distinct clicks)');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}
resetL();
if (LOG) S.playScript(3, SCRIPT).log.forEach(e => console.log('t' + e.tick + ' ' + e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
