// Records whole netrun fights of the browser build's four-wedge fight as JSON. Node only, nothing is rendered.
// Usage: node tools/fight_lab/export_fights.js <browser build folder> <out folder>
// Every fact comes from the browser build's rules (state, info, preview, resolve). No rule is computed here.
// Fields: tools/fight_lab/README.md. Rules in words: tools/fight_lab/RULES.md.
const fs = require('fs'), path = require('path'), vm = require('vm');
const src = path.resolve(process.argv[2]), out = path.resolve(process.argv[3]);

function load() {
  const ctx = { console };
  vm.createContext(ctx);
  vm.runInContext('var self = globalThis, window = globalThis;', ctx);
  ['growth', 'raid', 'fw', 'streetgen', 'street', 'joined'].forEach(f => vm.runInContext(fs.readFileSync(path.join(src, f + '.js'), 'utf8') + (f === 'fw' ? '\n;globalThis.FW = FW;' : ''), ctx, { filename: f + '.js' }));
  const J = ctx.Joined(ctx.SlowBurn, ctx.Street(ctx.FW, ctx.StreetGen, ctx.Growth), ctx.Growth);
  return { FW: ctx.FW, J, proto: vm.runInContext('Array.prototype', ctx) };
}
const { FW, J, proto } = load();
const N = FW.N;
const nz = o => Object.fromEntries(Object.entries(o).filter(([, v]) => v));
const posOf = (s, i) => (i + s.rot) % N;

function wedge(s, i) {
  const w = s.w[i], I = FW.info(s, i);
  return { id: i, position: posOf(s, i), side: w.o === 'P' ? 'yours' : 'corp', kind: w.t, acts_as: I.t, health: w.hp, max: w.max, block: w.blk,
    statuses: nz(w.st), buffs: w.b.slice(), acts: I.acts, amount: I.val, adds_statuses: I.sts.slice(),
    under_needle: FW.needles(s).includes(posOf(s, i)), sleeping: !!(I.off || w.sl > 0), just_taken: !!w.fl, reach: I.tg.slice() };
}
const ring = s => s.w.map((w, i) => wedge(s, i));
const owners = s => s.w.map(w => (w.o === 'P' ? 'yours' : 'corp'));
const health = s => ({ health: s.integ, shields: s.ib });
function forecast(s) {
  const a = FW.preview(s).after;
  return Object.assign(health(a), { outcome: a.outcome, sides: owners(a), yours: FW.owned(a, 'P'), corp: FW.owned(a, 'C'), wedge_health: a.w.map(w => w.hp) });
}

/** The events of SEND IT, read from a copy of the state resolved by the rules. */
function sendIt(s) {
  const c = FW.clone(s);
  c.lite = false;
  // health lost is counted as it happens and handed to the next event the rules write down
  let integ = c.integ, pending = 0, ev = null;
  Object.defineProperty(c, 'integ', { enumerable: true, configurable: true, get: () => integ, set: v => { if (v < integ) pending += integ - v; integ = v; } });
  const push = proto.push;
  proto.push = function (...a) { for (const e of a) if (e && typeof e === 'object' && 'fx' in e && 'snap' in e) { e.lost = pending; pending = 0; } return push.apply(this, a); };
  try { ev = FW.resolve(c); } finally { proto.push = push; }
  let prev = s.w.map(x => x);
  const events = ev.map(e => {
    const changes = [];
    if (e.snap) e.snap.forEach((w, i) => {
      const p = prev[i], d = {};
      if (w.o !== p.o) d.side = w.o === 'P' ? 'yours' : 'corp';
      if (w.hp !== p.hp) d.health = [p.hp, w.hp];
      if (w.blk !== p.blk) d.block = [p.blk, w.blk];
      for (const k in w.st) if (w.st[k] !== p.st[k]) (d.statuses = d.statuses || {})[k] = [p.st[k], w.st[k]];
      if (Object.keys(d).length) changes.push(Object.assign({ id: i }, d));
    });
    if (e.snap) prev = e.snap;
    const targets = (e.fx || []).map(f => {
      const t = { to: f.j };
      if (f.d !== undefined) Object.assign(t, { what: f.tx ? 'heal_turned_to_damage' : f.v ? 'virus' : 'damage', amount: f.d, blocked: f.b || 0 });
      else if (f.h !== undefined) Object.assign(t, { what: 'heal', amount: f.h });
      else if (f.blk !== undefined) Object.assign(t, { what: 'block', amount: f.blk });
      else Object.assign(t, { what: 'status', amount: 0 });
      if (f.st) t.statuses = f.st;
      if (f.pc) t.past_target = true;
      t.killed = !!f.flip;
      t.flipped = f.flip ? (f.flip === 'P' ? 'yours' : 'corp') : null;
      const back = (f.th || 0) + (f.kw || 0) + (f.tn || 0) + (f.rf || 0);
      if (back) t.hurts_attacker = back;
      if (f.hl) t.healed_by_block = f.hl;
      return t;
    });
    const r = { type: e.k, from: e.i >= 0 ? e.i : null, side: e.o ? (e.o === 'P' ? 'yours' : 'corp') : null, late: !!e.late, targets, changes, health_lost: e.lost || 0 };
    if (e.id) r.id = e.id;
    if (e.arm) r.charges = true;
    return r;
  });
  return { events, after: c, rest_lost: pending };
}

const score = a => (a.outcome === 'win' ? 1e6 : a.outcome === 'lose' ? -1e6 : 0) + 100 * (FW.owned(a, 'P') - FW.owned(a, 'C')) + 150 * a.integ + 100 * a.ib +
  a.w.reduce((n, w) => n + (w.o === 'P' ? w.hp + 0.1 * w.blk : -2 * w.hp), 0);
/** The next move of the player: the one whose preview is best; null = SEND IT. Free draw and energy cards first. */
function best(s) {
  const moves = FW.moves(s);
  const free = moves.find(m => ['BATTERY', 'BOOTSTRAP', 'OVERDRIVE'].includes(s.hand[m.h]));
  if (free) return { card: free };
  let top = score(FW.preview(s).after), pick = null;
  const tryIt = (m, f) => { const c = FW.clone(s); if (!f(c)) return; const v = score(FW.preview(c).after); if (v > top + 1e-9) { top = v; pick = m; } };
  moves.forEach(m => tryIt({ card: m }, c => FW.play(c, m.h, m.i)));
  FW.assists(s).forEach(m => tryIt({ assist: m }, c => FW.assist(c, m.a, m.i)));
  return pick;
}

function turnStart(s) {
  const E = FW.ENEMIES[s.eid];
  const r = ring(s);
  return {
    turn: s.turn, turned_by: s.rot, enrage: s.enr, energy: s.en, you: health(s), hand: s.hand.slice(), draw_pile: s.draw.length, discard_pile: s.discard.length,
    ring: r, needles: FW.needles(s).map(p => (p - s.rot % N + 2 * N) % N), threats: r.filter(w => w.side === 'corp' && w.under_needle).map(w => w.id),
    reach_lines: r.filter(w => w.acts > 0 && w.reach.length).map(w => ({ from: w.id, to: w.reach })),
    helpers: Object.keys(s.as).map(id => { const h = FW.helperOf(s, id); return { who: id, cls: h.c, amount: h.n, uses_left: s.as[id], rests: h.rest || 0 }; }),
    preview_before_cards: forecast(s), enemy_rule: E.say || ''
  };
}

/** Plays the fight the game stands in, to its end, and returns the record. */
function record(node) {
  const s0 = J.game.C.S, E = FW.ENEMIES[s0.eid], turns = [];
  const start = { seed: J.game.seed, jump: J.game.jump, enemy: s0.eid };
  let guard = 0;
  while (!J.game.C.S.outcome && guard++ < 60) {
    const t = turnStart(J.game.C.S);
    t.cards = [];
    let m, k = 0;
    while (!J.game.C.S.outcome && k++ < 20 && (m = best(J.game.C.S))) {
      const s = J.game.C.S;
      const was = J.game.moves.length;
      let err;
      if (m.card) {
        const card = s.hand[m.card.h];
        t.cards.push({ card, on: m.card.i < 0 ? null : m.card.i, cost: s.en });
        err = J.move('net', 'play:' + m.card.h + (m.card.i < 0 ? '' : '@' + m.card.i));
        t.cards[t.cards.length - 1].cost -= J.game.C.S.en;
      } else {
        t.cards.push({ helper: m.assist.a, on: m.assist.i });
        err = J.move('net', 'assist:' + m.assist.a + '@' + m.assist.i);
      }
      if (err || J.game.moves.length === was) throw new Error('move refused: ' + err);
    }
    const s = J.game.C.S;
    if (s.outcome) { turns.push(t); break; }
    t.energy_left = s.en;
    t.preview = forecast(s);
    const sent = sendIt(s);
    t.send_it = sent.events;
    t.health_after_send = health(sent.after);
    const spin = FW.spinsOf(s, 1)[0];
    const err = J.move('net', 'end');
    if (err) throw new Error('end refused: ' + err);
    const after = J.game.C.S;
    if (!sent.after.outcome) t.wheel = { steps: spin, health_lost: sent.after.integ - after.integ, sides_after: owners(after) };
    if (JSON.stringify(t.preview.sides) !== JSON.stringify(owners(sent.after))) throw new Error("preview and SEND IT differ");
    turns.push(t);
  }
  const s = J.game.C.S;
  return Object.assign(start, {
    node, enemy_name: E.nm, tier: E.tier, rule: E.say || '', signature_status: E.sig || null, power: E.pw || null,
    end: { result: s.outcome, turns: s.turn, you: health(s), sides: owners(s) },
    turns, fight_digest: FW.digest(s), game_digest: J.digest(), log: J.game.moves.map(e => { const c = Object.assign({}, e); delete c.t; return c; })
  });
}

/** One netrun from the start of a game, the fights recorded as they come. want(rec) keeps one. */
function netrun(seed, jump, want) {
  J.begin(seed, jump);
  let g = 0;
  while (g++ < 12 && J.phase() !== 'net') {
    const c = J.game.c, ph = J.phase();
    if (ph === 'gain') J.move('pick', c.offer[0]);
    else if (ph === 'map') J.move(jump === 'last' ? 'hq' : 'run', ...(jump === 'last' ? [] : [0]));
    else if (ph === 'runner') J.move('runner', c.crew[0].sign);
    else break;
  }
  g = 0;
  while (J.phase() === 'net' && g++ < 400) {
    const C = J.game.C;
    if (C.screen === 'fight') {
      if (!C.S.outcome) {
        const node = (C.run.sg.layers.flat().find(n => n.id === C.run.pos) || {}).type;
        const rec = record(node);
        want(rec);
      }
      J.move('net', 'continue');
      continue;
    }
    const ids = J.N.moves(C).map(m => m.id);
    const pick = ids.find(i => i.startsWith('card:') && i !== 'card:skip') || ids.find(i => i.startsWith('imp:')) || ids.find(i => i === 'leave') || ids.find(i => i.startsWith('go:')) || ids[0];
    if (!pick || J.move('net', pick)) break;
  }
}

const NAMES = { fight: 'router', elite: 'elite', rack: 'server_rack', lost: 'lost', boss: 'boss' };
const got = {};
const keep = (slot, rec) => { if (!got[slot]) got[slot] = rec; };
for (let seed = 1; seed <= 60 && !(got.fight && got.elite && got.rack && got.lost); seed++) {
  netrun(seed, false, rec => { if (rec.end.result === 'win') { if (NAMES[rec.node]) keep(rec.node, rec); } else keep('lost', rec); });
}
// The boss: netruns to the corp HQ until the player gets through to AUTOCLAVE (the greedy player dies on the way in most).
for (let seed = 1; seed <= 250 && !got.boss; seed++) netrun(seed, 'last', rec => { if (rec.enemy === 'autoclave') keep('boss', rec); });

/** The log played again in a fresh copy of the build: the same digests, or the record is wrong. */
function proof(rec) {
  const b = load();
  b.J.replay({ seed: rec.seed, jump: rec.jump, moves: rec.log });
  return b.J.digest() === rec.game_digest && b.FW.digest(b.J.game.C.S) === rec.fight_digest;
}
fs.mkdirSync(out, { recursive: true });
let bad = 0;
for (const [slot, name] of Object.entries(NAMES)) {
  const rec = got[slot];
  if (!rec) { console.log('nothing for', name); bad++; continue; }
  const ok = proof(rec);
  if (!ok) bad++;
  fs.writeFileSync(path.join(out, 'solace_' + name + '.json'), JSON.stringify(rec) + '\n');
  console.log(name, rec.enemy_name, rec.tier, 'seed', rec.seed, rec.end.result, 'turns', rec.end.turns, 'replay', ok ? 'same' : 'DIFFERS');
}
process.exit(bad ? 1 : 0);
